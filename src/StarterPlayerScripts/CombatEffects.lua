-- CombatEffects (ModuleScript, StarterPlayerScripts)
-- Everything you see in a fight: moves, damage numbers and jutsu. It never decides damage.
-- Made from simple glowing parts, so nothing has to be uploaded.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))
local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))

local Effects = {}

local player = Players.LocalPlayer
local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)

local folder = Instance.new("Folder")
folder.Name = "KageEffects"
folder.Parent = Workspace

local function tween(thing, time, goal, style)
	local t = TweenService:Create(thing, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function glow(shape, size, cframe, color, transparency)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Transparency = transparency or 0
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = folder
	return part
end

local function colorOf(jutsu)
	local nature = jutsu and KageConfig.GetNature(jutsu.Nature)
	return nature and nature.Color or WHITE
end

function Effects.Sound(name, parent)
	local id = CombatConfig.Sounds[name]
	if not id or id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 0.4
	sound.PlaybackSpeed = 0.9 + math.random() * 0.2
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, 3)
end

---------------------------------------------------------------------
-- MOVES
-- Without an animation ID the joints are moved here. Right limbs go forward with a plus angle,
-- left limbs with a minus angle.
---------------------------------------------------------------------
local function turn(x, y, z)
	return CFrame.Angles(0, math.rad(y), 0) * CFrame.Angles(math.rad(x), 0, math.rad(z))
end
local function twist(degrees)
	return CFrame.Angles(0, 0, math.rad(degrees))
end

local POSES = {
	Punch1 = { Joints = { ["Right Shoulder"] = turn(0, 12, 95), ["Left Shoulder"] = turn(0, 0, 35), RootJoint = twist(28) } },
	Punch2 = { Joints = { ["Left Shoulder"] = turn(0, -12, -95), ["Right Shoulder"] = turn(0, 0, -35), RootJoint = twist(-28) } },
	Punch3 = { Joints = { ["Right Shoulder"] = turn(0, 35, 120), ["Left Shoulder"] = turn(0, 0, 45), RootJoint = twist(40) } },
	Punch4 = {
		Joints = {
			["Right Hip"] = turn(0, 0, 100),
			["Left Hip"] = turn(0, 0, 12),
			["Right Shoulder"] = turn(0, 0, -40),
			["Left Shoulder"] = turn(0, 0, -50),
			RootJoint = twist(20),
		},
		Hold = 0.16,
	},
	Cast = { Joints = { ["Right Shoulder"] = turn(0, 15, 92), ["Left Shoulder"] = turn(0, -15, -92) }, Hold = 0.25 },
	Dash = { Joints = { ["Right Shoulder"] = turn(0, 0, -65), ["Left Shoulder"] = turn(0, 0, 65) }, Hold = 0.25 },
	Block = { Joints = { ["Right Shoulder"] = turn(0, 48, 118), ["Left Shoulder"] = turn(0, -48, -118) }, Stay = true },
	Charge = { Joints = { ["Right Shoulder"] = turn(0, 42, 72), ["Left Shoulder"] = turn(0, -42, -72) }, Stay = true },
	Windup = { Joints = { ["Right Shoulder"] = turn(0, 0, -60), ["Left Shoulder"] = turn(0, 0, -30), RootJoint = twist(-30) }, Stay = true },
}

local moving = {} -- [character] = { Name, Track, Aura }

local function joints(character)
	local found = {}
	for _, holder in { character:FindFirstChild("Torso"), character:FindFirstChild("HumanoidRootPart") } do
		for _, joint in holder:GetChildren() do
			if joint:IsA("Motor6D") then
				found[joint.Name] = joint
				if not joint:GetAttribute("RestC0") then
					joint:SetAttribute("RestC0", joint.C0)
				end
			end
		end
	end
	return found
end

local function makeAura(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local aura = Instance.new("ParticleEmitter")
	aura.Color = ColorSequence.new(Color3.fromRGB(90, 180, 255))
	aura.LightEmission = 1
	aura.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	aura.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	aura.Lifetime = NumberRange.new(0.5, 0.9)
	aura.Speed = NumberRange.new(5, 9)
	aura.Rate = 45
	aura.EmissionDirection = Enum.NormalId.Top
	aura.Parent = root
	return aura
end

function Effects.Pose(character, name)
	if not character or not character:FindFirstChild("Torso") then
		return
	end
	local old = moving[character]
	if old then
		if old.Track then
			old.Track:Stop(0.1)
		end
		if old.Aura then
			old.Aura.Enabled = false
			Debris:AddItem(old.Aura, 1)
		end
	else
		character.AncestryChanged:Connect(function(_, parent)
			if not parent then
				moving[character] = nil
			end
		end)
	end
	local this = { Name = name }
	moving[character] = this
	if name == "Charge" then
		this.Aura = makeAura(character)
	end
	local isPunch = name:sub(1, 5) == "Punch"
	if isPunch then
		Effects.Sound("Swing", character:FindFirstChild("Torso"))
	elseif name == "Cast" then
		Effects.Sound("Cast", character:FindFirstChild("Torso"))
	end

	local id = CombatConfig.Animations[name]
	local owner = Players:GetPlayerFromCharacter(character)
	if id and id ~= "" and owner and owner ~= player then
		return -- their own computer plays it, and Roblox shows it to everyone
	end
	local all = joints(character)
	local pose = POSES[name]
	if id and id ~= "" then
		pose = nil
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			local ok, track = pcall(animator.LoadAnimation, animator, animation)
			if ok then
				track.Priority = Enum.AnimationPriority.Action
				track.Looped = POSES[name] ~= nil and POSES[name].Stay == true
				track:Play(0.05)
				this.Track = track
			end
		end
	end

	-- Joints that aren't in the new pose go back to normal
	for jointName, joint in all do
		local offset = pose and pose.Joints[jointName]
		local rest = joint:GetAttribute("RestC0")
		tween(joint, pose and (pose.Stay and 0.12 or 0.07) or 0.18, { C0 = offset and rest * offset or rest })
	end
	if pose and not pose.Stay then
		task.delay(0.07 + (pose.Hold or 0.1), function()
			if moving[character] == this then
				for _, joint in all do
					tween(joint, 0.2, { C0 = joint:GetAttribute("RestC0") })
				end
			end
		end)
	end
end

---------------------------------------------------------------------
-- TEXT
---------------------------------------------------------------------
function Effects.Text(position, text, color, size)
	local holder = glow(Enum.PartType.Block, V(0.1, 0.1, 0.1), CFrame.new(position), WHITE, 1)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6, (size or 1) * 1.6)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.StudsOffsetWorldSpace = V(math.random() * 3 - 1.5, 2, 0)
	gui.Parent = holder
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Bangers
	label.TextScaled = true
	label.TextColor3 = color or WHITE
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	tween(gui, 0.9, { StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + V(0, 3, 0) })
	task.delay(0.45, function()
		tween(label, 0.45, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	Debris:AddItem(holder, 1)
end

---------------------------------------------------------------------
-- HITS
---------------------------------------------------------------------
local function shake(amount)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.CameraOffset = V(math.random() - 0.5, math.random() - 0.5, 0) * amount
		tween(humanoid, 0.2, { CameraOffset = V(0, 0, 0) })
	end
end

local function sparks(position, color, count, distance)
	for _ = 1, count do
		local direction = V(math.random() - 0.5, math.random() - 0.2, math.random() - 0.5).Unit
		local goal = position + direction * distance
		local spark = glow(Enum.PartType.Block, V(0.18, 0.18, 1.2), CFrame.lookAt(position, goal), color)
		tween(spark, 0.25, { CFrame = CFrame.lookAt(goal, goal + direction), Size = V(0.04, 0.04, 0.3), Transparency = 1 })
		Debris:AddItem(spark, 0.3)
	end
end

local function burst(position, color, size, time)
	local ball = glow(Enum.PartType.Ball, V(1, 1, 1) * size * 0.3, CFrame.new(position), color, 0.25)
	tween(ball, time or 0.35, { Size = V(1, 1, 1) * size, Transparency = 1 })
	Debris:AddItem(ball, (time or 0.35) + 0.05)
end

-- A flat ring of color spreading over the ground
local function wave(position, color, radius, time)
	local lying = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	local disc = glow(Enum.PartType.Cylinder, V(0.5, 2, 2), lying, color, 0.35)
	tween(disc, time, { Size = V(0.2, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(disc, time + 0.05)
end

function Effects.Hit(target, damage, result, strong, nature)
	local root = target and target:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local natureInfo = nature and KageConfig.GetNature(nature)
	local color = natureInfo and natureInfo.Color or Color3.fromRGB(255, 240, 200)
	if result == "Blocked" then
		Effects.Text(root.Position, tostring(damage), Color3.fromRGB(150, 160, 175), 0.8)
		sparks(root.Position, Color3.fromRGB(190, 210, 235), 4, 3)
		Effects.Sound("Blocked", root)
	else
		local isMe = target == player.Character
		Effects.Text(
			root.Position,
			strong and damage .. "!" or tostring(damage),
			isMe and Color3.fromRGB(255, 80, 80) or strong and Color3.fromRGB(255, 205, 70) or WHITE,
			strong and 1.4 or 1
		)
		if result == "Broken" then
			Effects.Text(root.Position + V(0, 2, 0), "GUARD BROKEN", Color3.fromRGB(255, 120, 60), 1.2)
		end
		sparks(root.Position, color, 7, 5)
		burst(root.Position, color, 4, 0.2)
		Effects.Sound("Hit", root)
		local flash = Instance.new("Highlight")
		flash.FillColor = WHITE
		flash.FillTransparency = 0.35
		flash.OutlineTransparency = 1
		flash.DepthMode = Enum.HighlightDepthMode.Occluded
		flash.Parent = target
		tween(flash, 0.18, { FillTransparency = 1 })
		Debris:AddItem(flash, 0.2)
		if isMe then
			shake(1.2)
		end
	end
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if myRoot and target ~= player.Character and (myRoot.Position - root.Position).Magnitude < 12 then
		shake(0.35)
	end
end

function Effects.Reward(position, xp)
	Effects.Text(position + V(0, 2, 0), ("+%d XP"):format(xp), Color3.fromRGB(255, 205, 90), 1.3)
end

-- A "!" over an enemy that is about to attack
function Effects.Warn(model, time)
	local head = model and model:FindFirstChild("Head")
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(1.6, 2.4)
	gui.StudsOffsetWorldSpace = V(0, head.Size.Y * 3.4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 80
	gui.Adornee = head
	gui.Parent = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Bangers
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 70, 50)
	label.TextStrokeTransparency = 0
	label.Text = "!"
	label.Parent = gui
	Debris:AddItem(gui, time)
end

function Effects.Poof(position)
	for _ = 1, 9 do
		local offset = V(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * 3
		local puff = glow(Enum.PartType.Ball, V(1, 1, 1) * 1.5, CFrame.new(position + offset), Color3.fromRGB(232, 232, 236), 0.1)
		puff.Material = Enum.Material.SmoothPlastic
		tween(puff, 0.7, { Size = V(1, 1, 1) * (3 + math.random() * 2), CFrame = puff.CFrame + offset + V(0, 1.5, 0), Transparency = 1 })
		Debris:AddItem(puff, 0.75)
	end
end

---------------------------------------------------------------------
-- JUTSU
---------------------------------------------------------------------
local shots = {} -- [id] = { Part, Velocity, Ends, Jutsu }

function Effects.Shot(id, name, origin, velocity, life)
	local jutsu = CombatConfig.GetJutsu(name)
	if not jutsu then
		return
	end
	local color = colorOf(jutsu)
	local frame = CFrame.lookAt(origin, origin + velocity)
	local part
	if jutsu.Nature == "Wind" then
		part = glow(Enum.PartType.Block, V(jutsu.Size * 2.2, 0.25, jutsu.Size * 0.5), frame * CFrame.Angles(0, 0, math.rad(25)), color, 0.15)
	else
		part = glow(Enum.PartType.Ball, V(1, 1, 1) * jutsu.Size, frame, color, 0.1)
		local core = Instance.new("SelectionSphere") -- a brighter shell around the ball
		core.Adornee = part
		core.Color3 = color:Lerp(WHITE, 0.5)
		core.SurfaceColor3 = core.Color3
		core.SurfaceTransparency = 0.75
		core.Transparency = 1
		core.Parent = part
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = jutsu.Size * 4 + 6
	light.Brightness = 2
	light.Parent = part
	local trail = Instance.new("ParticleEmitter")
	trail.Color = ColorSequence.new(color, color:Lerp(Color3.new(0, 0, 0), 0.5))
	trail.LightEmission = 0.8
	trail.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, jutsu.Size * 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	trail.Lifetime = NumberRange.new(0.25, 0.5)
	trail.Speed = NumberRange.new(1, 4)
	trail.SpreadAngle = Vector2.new(180, 180)
	trail.Rate = 70
	trail.Parent = part
	shots[id] = { Part = part, Velocity = velocity, Ends = os.clock() + life + 0.5, Jutsu = jutsu }
end

function Effects.ShotEnd(id, position)
	local shot = shots[id]
	if not shot then
		return
	end
	shots[id] = nil
	shot.Part:Destroy()
	local color = colorOf(shot.Jutsu)
	burst(position, color, (shot.Jutsu.Blast or shot.Jutsu.Size) * 2, 0.4)
	sparks(position, color, shot.Jutsu.Blast and 12 or 5, shot.Jutsu.Blast or 5)
end

RunService.RenderStepped:Connect(function(dt)
	for id, shot in shots do
		shot.Part.CFrame += shot.Velocity * dt
		if os.clock() > shot.Ends then
			shots[id] = nil
			shot.Part:Destroy()
		end
	end
end)

function Effects.Nova(name, position, radius)
	local color = colorOf(CombatConfig.GetJutsu(name))
	wave(position - V(0, 2, 0), color, radius, 0.5)
	burst(position, color, radius * 1.6, 0.45)
	sparks(position, color, 14, radius)
end

function Effects.Strike(name, spot, radius, delayTime)
	local color = colorOf(CombatConfig.GetJutsu(name))
	local lying = CFrame.new(spot + V(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	local warning = glow(Enum.PartType.Cylinder, V(0.2, radius * 2, radius * 2), lying, color, 0.7)
	tween(warning, delayTime, { Transparency = 0.35 })
	Debris:AddItem(warning, delayTime)
	task.delay(delayTime, function()
		-- A zigzag bolt from the sky
		local from = spot + V(math.random(-8, 8), 55, math.random(-8, 8))
		local pieces = 7
		for i = 1, pieces do
			local to = (spot + V(0, 55 * (1 - i / pieces), 0))
				+ (i < pieces and V(math.random() - 0.5, 0, math.random() - 0.5) * 9 or V(0, 0, 0))
			local length = (to - from).Magnitude
			local bolt = glow(Enum.PartType.Block, V(0.9, 0.9, length), CFrame.lookAt((from + to) / 2, to), color:Lerp(WHITE, 0.4))
			tween(bolt, 0.3, { Size = V(0.1, 0.1, length), Transparency = 1 })
			Debris:AddItem(bolt, 0.35)
			from = to
		end
		wave(spot + V(0, 0.3, 0), color, radius, 0.35)
		sparks(spot + V(0, 1, 0), color, 10, radius)
	end)
end

function Effects.Spike(name, spot, width, direction)
	local color = colorOf(CombatConfig.GetJutsu(name))
	local facing = CFrame.lookAt(spot, spot + direction)
	for i = -1, 1 do
		local height = 5 + math.random() * 3 - math.abs(i) * 1.5
		local spike = Instance.new("WedgePart")
		spike.Size = V(width / 3.4, height, 2.2)
		spike.Color = color:Lerp(Color3.fromRGB(70, 60, 54), math.random() * 0.5)
		spike.Material = Enum.Material.Slate
		spike.Anchored = true
		spike.CanCollide = false
		spike.CanTouch = false
		spike.CanQuery = false
		local stand = facing * CFrame.new(i * width / 3.2, 0, math.random() * 1.5) * CFrame.Angles(math.rad(-18), math.pi, 0)
		spike.CFrame = stand * CFrame.new(0, -height, 0)
		spike.Parent = folder
		tween(spike, 0.12, { CFrame = stand * CFrame.new(0, height / 2 - 0.5, 0) }, Enum.EasingStyle.Back)
		task.delay(0.7, function()
			tween(spike, 0.35, { CFrame = stand * CFrame.new(0, -height, 0) })
		end)
		Debris:AddItem(spike, 1.1)
	end
end

return Effects
