-- EnemyServer (Script, ServerScriptService)
-- Makes the enemies, moves them, lets them fight and gives the rewards.
-- Where they stand: parts named EnemySpawn on your map (text attribute Enemy = which one),
-- or the camps in CombatConfig if the map has none.
-- Enemies only exist while a player is near them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))
local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local CharacterBuilder = require(ReplicatedStorage:WaitForChild("CharacterBuilder"))
local SimpleAnimate = require(ReplicatedStorage:WaitForChild("SimpleAnimate"))
local Combat = require(ServerScriptService:WaitForChild("Combat"))
local Jutsu = require(ServerScriptService:WaitForChild("Jutsu"))
local Progress = require(ServerScriptService:WaitForChild("Progress"))

local WAKE_RANGE = 230 -- a player this close makes the enemy appear
local SLEEP_RANGE = 300 -- nobody this close: it disappears
local SEE_RANGE = 24 -- bosses see a bit further
local TURN_GAP = 0.8 -- enemies take turns: this long between two attacks on the same player
local GIVE_UP_RANGE = 85 -- how far it follows you from its home
local PUNCH_RANGE = 6
local WINDUP = 0.45 -- time you have to block or dodge
local FLAT = Vector3.new(1, 0, 1)

local folder = Instance.new("Folder")
folder.Name = "KageEnemies"
folder.Parent = Workspace

---------------------------------------------------------------------
-- MAKING AN ENEMY
---------------------------------------------------------------------
local templates = {} -- [enemy name] = finished model to copy

local function templateFor(info)
	if templates[info.Name] then
		return templates[info.Name]
	end
	local model = CharacterBuilder.BuildRig(info.Name)
	CharacterBuilder.Dress(model, info.Look, true)
	local humanoid = model.Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	if info.Size then
		model:ScaleTo(info.Size)
	end
	templates[info.Name] = model
	return model
end

-- Name, level and health bar above the head
local function makeNameTag(model, info, humanoid)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(info.Boss and 8 or 5.5, info.Boss and 1.9 or 1.3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, info.Boss and 3.6 or 2.6, 0)
	gui.MaxDistance = 90
	gui.Adornee = model.Head

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 0.62)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = info.Boss and Color3.fromRGB(255, 190, 70) or Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.Text = info.Dummy and info.Name or ("%s  Lv %d"):format(info.Name, info.Level)
	text.Parent = gui

	local back = Instance.new("Frame")
	back.BackgroundColor3 = Color3.fromRGB(20, 16, 20)
	back.BorderSizePixel = 0
	back.Position = UDim2.fromScale(0.1, 0.7)
	back.Size = UDim2.fromScale(0.8, 0.22)
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(226, 58, 58)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = back
	humanoid.HealthChanged:Connect(function(health)
		fill.Size = UDim2.fromScale(math.clamp(health / humanoid.MaxHealth, 0, 1), 1)
	end)
	gui.Parent = model
end

local function onDeath(point, enemy)
	local model, info = enemy.Model, enemy.Info
	if not Combat.Enemies[model] then
		return
	end
	Combat.Enemies[model] = nil
	point.Enemy = nil
	point.Ready = os.clock() + (info.Respawn or 15)
	for player, damage in enemy.Damagers do
		-- Everyone who did at least a tenth of the work gets the full reward
		if player.Parent == Players and damage >= info.Health * 0.1 then
			Progress.Defeated(player, info)
			Combat.Remote:FireClient(player, "Reward", model:GetPivot().Position, info.XP)
		end
	end
	task.wait(0.5)
	local position = model:GetPivot().Position
	Combat.Effect(position, "Poof", position)
	model:Destroy()
end

local function spawnEnemy(point)
	local info = point.Info
	local model = templateFor(info):Clone()
	local humanoid = model.Humanoid
	humanoid.MaxHealth = info.Health
	humanoid.Health = info.Health
	humanoid.WalkSpeed = info.Speed or 0
	local height = 3 * (info.Size or 1)
	model:PivotTo(CFrame.new(point.Position + Vector3.new(0, height, 0)) * CFrame.Angles(0, point.Facing, 0))
	makeNameTag(model, info, humanoid)
	local enemy = {
		Model = model,
		Info = info,
		Home = point.Position,
		Damagers = {},
		NextPunch = 0,
		NextJutsu = os.clock() + 3,
		Combo = 0,
	}
	Combat.Enemies[model] = enemy
	point.Enemy = enemy
	if info.Dummy then
		model.HumanoidRootPart.Anchored = true
	end
	model.Parent = folder
	if not info.Dummy then
		model.HumanoidRootPart:SetNetworkOwner(nil) -- the server moves it, so nobody can cheat with it
	end
	SimpleAnimate.Start(model)
	humanoid.Died:Connect(function()
		onDeath(point, enemy)
	end)
	-- Fell off the map
	model.AncestryChanged:Connect(function(_, parent)
		if not parent and Combat.Enemies[model] then
			Combat.Enemies[model] = nil
			point.Enemy = nil
			point.Ready = os.clock() + (info.Respawn or 15)
		end
	end)
end

local function removeEnemy(point)
	local model = point.Enemy.Model
	Combat.Enemies[model] = nil
	point.Enemy = nil
	model:Destroy()
end

---------------------------------------------------------------------
-- WHERE THEY STAND
---------------------------------------------------------------------
local points = {} -- { Info, Position, Facing, Enemy, Ready }
local mapHasSpawns = false
local campMade = {} -- [faction name] = true

local function addPoint(info, position, facing)
	table.insert(points, { Info = info, Position = position, Facing = facing or 0, Ready = 0 })
end

local function addSpawnPart(part)
	if part.Name ~= "EnemySpawn" or not part:IsA("BasePart") then
		return
	end
	mapHasSpawns = true
	local name = part:GetAttribute("Enemy") or "Bandit"
	local info = CombatConfig.GetEnemy(name)
	if not info then
		warn(("[KAGE] EnemySpawn has Enemy = %s, but CombatConfig has no enemy with that name"):format(tostring(name)))
		return
	end
	local _, facing = part.CFrame:ToOrientation()
	addPoint(info, part.Position + Vector3.new(0, part.Size.Y / 2, 0), facing)
end

for _, thing in Workspace:GetDescendants() do
	addSpawnPart(thing)
end

-- The camp around a side's spawn, made once somebody of that side plays
local function makeCamp(faction)
	local spawnPart = Workspace:FindFirstChild(faction.SpawnName, true)
	if spawnPart and not spawnPart:IsA("BasePart") then
		spawnPart = spawnPart:FindFirstChildWhichIsA("BasePart", true)
	end
	if not spawnPart then
		return
	end
	campMade[faction.Name] = true
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Combat.Fighters()
	params.RespectCanCollide = true
	for _, spot in CombatConfig.Camps[faction.Name] or {} do
		local info = CombatConfig.GetEnemy(spot[1])
		local top = spawnPart.Position + Vector3.new(spot[2], spawnPart.Size.Y / 2 + 12, spot[3])
		local ground = Workspace:Raycast(top, Vector3.new(0, -90, 0), params)
		if info and ground then -- no ground there: leave that one out
			addPoint(info, ground.Position, math.atan2(spot[2], spot[3]))
		end
	end
end

---------------------------------------------------------------------
-- THINKING
---------------------------------------------------------------------
local function nearestPlayer(position, range)
	local best, bestDistance = nil, range
	for _, player in Players:GetPlayers() do
		local root = Combat.Alive(player.Character)
		if root then
			local distance = (root.Position - position).Magnitude
			if distance < bestDistance then
				best, bestDistance = player.Character, distance
			end
		end
	end
	return best, bestDistance
end

local function face(root, position)
	local flat = Vector3.new(position.X, root.Position.Y, position.Z)
	if (flat - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, flat)
	end
end

local function punch(enemy, target)
	local model, info = enemy.Model, enemy.Info
	enemy.Busy = true
	Combat.Pose(model, "Windup")
	Combat.Effect(model:GetPivot().Position, "Warn", model, WINDUP)
	task.wait(WINDUP)
	enemy.Busy = false
	local root = Combat.Alive(model)
	local targetRoot = Combat.Alive(target)
	-- A hit during the windup cancels it (not for bosses)
	if not root or not targetRoot or (Combat.IsStunned(model) and not info.Boss) then
		return
	end
	enemy.Combo = enemy.Combo % 3 + 1
	Combat.Pose(model, "Punch" .. enemy.Combo)
	local path = (targetRoot.Position - root.Position) * FLAT
	if path.Magnitude <= (PUNCH_RANGE + 2.5) * (info.Size or 1) and root.CFrame.LookVector:Dot(path) >= 0 then
		Combat.Hit(model, target, {
			Damage = info.Damage,
			Taijutsu = true,
			Stun = 0.25,
			Knockback = info.Boss and 40 or 12,
		})
	end
end

local function castJutsu(enemy, target)
	local model, info = enemy.Model, enemy.Info
	enemy.Busy = true
	Combat.Pose(model, "Charge")
	Combat.Effect(model:GetPivot().Position, "Warn", model, 0.7)
	task.wait(0.7)
	enemy.Busy = false
	local root, targetRoot = Combat.Alive(model), Combat.Alive(target)
	if not root or not targetRoot or (Combat.IsStunned(model) and not info.Boss) then
		return
	end
	face(root, targetRoot.Position)
	Jutsu.Cast(model, CombatConfig.GetJutsu(info.Jutsu), targetRoot.Position, info.JutsuDamage)
end

local function think(enemy)
	local model, info = enemy.Model, enemy.Info
	local root, humanoid = Combat.Alive(model)
	if not root or info.Dummy then
		return
	end
	local now = os.clock()
	if Combat.IsStunned(model) or enemy.Busy then
		humanoid.WalkSpeed = 0
		return
	end
	humanoid.WalkSpeed = info.Speed

	-- Keep chasing the same player until they're gone or too far from home
	local targetRoot = Combat.Alive(enemy.Target)
	if not targetRoot or ((targetRoot.Position - enemy.Home) * FLAT).Magnitude > GIVE_UP_RANGE then
		enemy.Target = nearestPlayer(root.Position, info.Boss and SEE_RANGE + 10 or SEE_RANGE)
		targetRoot = Combat.Alive(enemy.Target)
		if targetRoot and ((targetRoot.Position - enemy.Home) * FLAT).Magnitude > GIVE_UP_RANGE then
			enemy.Target, targetRoot = nil, nil
		end
	end

	if not targetRoot then
		-- Walk home and heal
		if ((root.Position - enemy.Home) * FLAT).Magnitude > 4 then
			humanoid:MoveTo(enemy.Home)
		end
		if humanoid.Health < humanoid.MaxHealth then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.03)
			if humanoid.Health >= humanoid.MaxHealth then
				enemy.Damagers = {}
			end
		end
		return
	end

	local distance = (targetRoot.Position - root.Position).Magnitude
	local reach = PUNCH_RANGE * (info.Size or 1)
	local targetState = Combat.State(enemy.Target)
	local myTurn = now >= (targetState.NextAttacker or 0)
	if
		info.Jutsu
		and myTurn
		and now >= enemy.NextJutsu
		and distance > reach + 3
		and distance < 55
		and Jutsu.CanSee(root.Position, targetRoot.Position)
	then
		targetState.NextAttacker = now + TURN_GAP
		enemy.NextJutsu = now + info.JutsuCooldown * (0.8 + math.random() * 0.5)
		face(root, targetRoot.Position)
		task.spawn(castJutsu, enemy, enemy.Target)
	elseif distance <= reach then
		humanoid:MoveTo(root.Position)
		face(root, targetRoot.Position)
		if myTurn and now >= enemy.NextPunch then
			targetState.NextAttacker = now + TURN_GAP
			enemy.NextPunch = now + 1.1 + math.random() * 0.7
			task.spawn(punch, enemy, enemy.Target)
		end
	else
		humanoid:MoveTo(targetRoot.Position)
	end
end

---------------------------------------------------------------------
-- LOOPS
---------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		if not mapHasSpawns then
			for _, player in Players:GetPlayers() do
				local faction = KageConfig.GetFaction(player:GetAttribute("Faction"))
				if faction and player.Character and not campMade[faction.Name] then
					makeCamp(faction)
				end
			end
		end
		for _, point in points do
			if point.Enemy then
				if not nearestPlayer(point.Enemy.Model:GetPivot().Position, SLEEP_RANGE) then
					removeEnemy(point)
				end
			elseif os.clock() >= point.Ready and nearestPlayer(point.Position, WAKE_RANGE) then
				spawnEnemy(point)
				task.wait() -- spread them out so making a whole camp doesn't freeze the game
			end
		end
	end
end)

while true do
	task.wait(0.15)
	for _, enemy in Combat.Enemies do
		local ok, problem = pcall(think, enemy)
		if not ok then
			warn("[KAGE] " .. enemy.Info.Name .. " had a problem: " .. tostring(problem))
		end
	end
end
