-- Jutsu (ModuleScript, ServerScriptService)
-- What every kind of jutsu does. The numbers are in CombatConfig, the visuals in CombatClient.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Combat = require(script.Parent:WaitForChild("Combat"))

local Jutsu = {}

local FLAT = Vector3.new(1, 0, 1)
local LIFETIME = 2.2 -- seconds a projectile flies

-- Rays that only hit the map, never characters
local function mapRay(from, direction)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Combat.Fighters()
	params.RespectCanCollide = true
	return Workspace:Raycast(from, direction, params)
end

-- The ground under a position (or the same position if there's none)
local function groundAt(position)
	local result = mapRay(position + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0))
	return result and result.Position or position - Vector3.new(0, 3, 0)
end

-- Which way to aim, flat on the ground
local function flatAim(root, aim)
	local direction = (aim - root.Position) * FLAT
	return direction.Magnitude > 1 and direction.Unit or (root.CFrame.LookVector * FLAT).Unit
end

local function hitOf(jutsu, damage, from)
	return {
		Damage = damage or jutsu.Damage,
		Nature = jutsu.Nature,
		Stun = jutsu.Stun,
		Knockback = jutsu.Knockback,
		From = from,
	}
end

---------------------------------------------------------------------
-- PROJECTILES
---------------------------------------------------------------------
local flying = {}
local nextId = 0

local function launch(caster, jutsu, origin, direction, damage)
	nextId += 1
	local shot = {
		Id = nextId,
		Caster = caster,
		Jutsu = jutsu,
		Damage = damage,
		Position = origin,
		Velocity = direction * jutsu.Speed,
		Ends = os.clock() + LIFETIME,
		Already = {}, -- who it already hit
	}
	table.insert(flying, shot)
	Combat.Effect(origin, "Shot", shot.Id, jutsu.Name, origin, shot.Velocity, LIFETIME)
end

local function land(shot, position)
	shot.Done = true
	Combat.Effect(position, "ShotEnd", shot.Id, position)
	local blast = shot.Jutsu.Blast
	if blast then
		for _, target in Combat.InRadius(shot.Caster, position, blast) do
			if not shot.Already[target] then
				Combat.Hit(shot.Caster, target, hitOf(shot.Jutsu, shot.Damage, position))
			end
		end
	end
end

-- Moves one projectile. Checks the whole path, so fast ones can't skip past someone.
local function moveShot(shot, dt)
	local from = shot.Position
	local step = shot.Velocity * dt
	local wall = mapRay(from, step)
	local length = wall and (wall.Position - from).Magnitude or step.Magnitude
	local direction = step.Unit
	local nearest, nearestDistance
	for _, target in Combat.Fighters() do
		local root = target:FindFirstChild("HumanoidRootPart")
		if root and not shot.Already[target] and Combat.CanHurt(shot.Caster, target) then
			local along = math.clamp((root.Position - from):Dot(direction), 0, length)
			local miss = (root.Position - (from + direction * along)).Magnitude
			if miss <= shot.Jutsu.Size / 2 + 2.4 then
				if shot.Jutsu.Pierce then
					shot.Already[target] = true
					Combat.Hit(shot.Caster, target, hitOf(shot.Jutsu, shot.Damage, from))
				elseif not nearest or along < nearestDistance then
					nearest, nearestDistance = target, along
				end
			end
		end
	end
	if nearest then
		local position = from + direction * nearestDistance
		Combat.Hit(shot.Caster, nearest, hitOf(shot.Jutsu, shot.Damage, from))
		shot.Already[nearest] = true
		land(shot, position)
	elseif wall then
		land(shot, wall.Position)
	else
		shot.Position = from + step
		if os.clock() > shot.Ends then
			land(shot, shot.Position)
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	for i = #flying, 1, -1 do
		local shot = flying[i]
		if not shot.Caster.Parent then
			shot.Done = true
			Combat.Effect(shot.Position, "ShotEnd", shot.Id, shot.Position)
		else
			moveShot(shot, math.min(dt, 0.1))
		end
		if shot.Done then
			table.remove(flying, i)
		end
	end
end)

---------------------------------------------------------------------
-- KINDS: function(caster, root, jutsu, aim position, damage)
---------------------------------------------------------------------
local kinds = {}

function kinds.Projectile(caster, root, jutsu, aim, damage)
	local count = jutsu.Count or 1
	for i = 1, count do
		if i > 1 then
			task.wait(0.12)
			if not Combat.Alive(caster) or Combat.IsStunned(caster) then
				return
			end
		end
		local origin = root.Position + flatAim(root, aim) * (2 + jutsu.Size / 2) + Vector3.new(0, 0.5, 0)
		local path = aim - origin
		local direction = path.Magnitude > 3 and path.Unit or flatAim(root, aim)
		if count > 1 then
			local spread = CFrame.Angles(0, math.rad((i - (count + 1) / 2) * 4), 0)
			direction = spread:VectorToWorldSpace(direction)
		end
		launch(caster, jutsu, origin, direction, damage)
	end
end

function kinds.Nova(caster, root, jutsu, _, damage)
	local center = root.Position
	Combat.Effect(center, "Nova", jutsu.Name, center, jutsu.Radius)
	for _, target in Combat.InRadius(caster, center, jutsu.Radius) do
		Combat.Hit(caster, target, hitOf(jutsu, damage, center))
	end
end

function kinds.Strike(caster, root, jutsu, aim, damage)
	local path = aim - root.Position
	if path.Magnitude > jutsu.Range then
		aim = root.Position + path.Unit * jutsu.Range
	end
	local spot = groundAt(aim)
	-- Shows where it lands first, so people can get out
	Combat.Effect(spot, "Strike", jutsu.Name, spot, jutsu.Radius, jutsu.Delay)
	task.wait(jutsu.Delay)
	if not Combat.Alive(caster) then
		return
	end
	for _, target in Combat.InRadius(caster, spot + Vector3.new(0, 3, 0), jutsu.Radius) do
		Combat.Hit(caster, target, hitOf(jutsu, damage, spot))
	end
end

function kinds.Line(caster, root, jutsu, aim, damage)
	local direction = flatAim(root, aim)
	local start = root.Position
	local steps = 6
	local already = {}
	for i = 1, steps do
		local spot = groundAt(start + direction * (3 + (i - 0.5) * jutsu.Length / steps))
		Combat.Effect(spot, "Spike", jutsu.Name, spot, jutsu.Width, direction)
		for _, target in Combat.InRadius(caster, spot + Vector3.new(0, 3, 0), jutsu.Width / 2 + 1) do
			if not already[target] then
				already[target] = true
				Combat.Hit(caster, target, hitOf(jutsu, damage, start))
			end
		end
		task.wait(0.06)
		if not Combat.Alive(caster) then
			return
		end
	end
end

function kinds.Wall(_, root, jutsu, aim)
	local look = flatAim(root, aim)
	local ground = groundAt(root.Position + look * 7)
	local wall = Instance.new("Part")
	wall.Name = "MudWall"
	wall.Size = Vector3.new(16, 11, 2)
	wall.CFrame = CFrame.lookAt(ground + Vector3.new(0, 5, 0), ground + Vector3.new(0, 5, 0) + look)
	wall.Anchored = true
	wall.Material = Enum.Material.Slate
	wall.Color = Color3.fromRGB(124, 92, 62)
	wall.TopSurface = Enum.SurfaceType.Smooth
	wall.BottomSurface = Enum.SurfaceType.Smooth
	wall.Parent = Workspace
	Debris:AddItem(wall, jutsu.Duration)
	Combat.Effect(ground, "Nova", jutsu.Name, ground, 9)
end

function kinds.Heal(caster, root, jutsu)
	Combat.Effect(root.Position, "Nova", jutsu.Name, root.Position, jutsu.Radius)
	local team = Combat.Stats(caster).Team
	for _, ally in Combat.Fighters() do
		local allyRoot, humanoid = Combat.Alive(ally)
		if allyRoot and (allyRoot.Position - root.Position).Magnitude <= jutsu.Radius then
			local stats = Combat.Stats(ally)
			if stats and stats.Team == team then
				local healed = math.min(humanoid.MaxHealth * jutsu.Heal, humanoid.MaxHealth - humanoid.Health)
				if healed >= 1 then
					humanoid.Health += healed
					Combat.Effect(allyRoot.Position, "Text", allyRoot.Position, "+" .. math.floor(healed), Color3.fromRGB(120, 255, 150))
				end
			end
		end
	end
end

-- Uses a jutsu. Cooldowns and chakra are checked before this.
function Jutsu.Cast(caster, jutsu, aim, damage)
	local root = Combat.Alive(caster)
	if not root then
		return
	end
	Combat.Pose(caster, "Cast")
	task.spawn(kinds[jutsu.Kind], caster, root, jutsu, aim, damage)
end

-- Can this spot be seen from there, or is the map in between? (enemies check this)
function Jutsu.CanSee(from, to)
	return mapRay(from, to - from) == nil
end

return Jutsu
