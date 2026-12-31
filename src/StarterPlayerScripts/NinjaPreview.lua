-- NinjaPreview (ModuleScript, StarterPlayerScripts)
-- The 3D part of the character creator: a little stage far above the map with your ninja on it.
-- Only you can see it. Drag to turn the character.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterBuilder = require(ReplicatedStorage:WaitForChild("CharacterBuilder"))

local NinjaPreview = {}

local STAGE = Vector3.new(0, 3000, 0) -- where the stage is built
local IDLE_ANIMATION = "rbxassetid://180435571" -- Roblox's normal R6 idle

local V = Vector3.new
local folder, rig, connection
local yaw, yawGoal = 0, 0
local zoomedIn = false

local function block(size, position, color, props)
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = CFrame.new(STAGE + position)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do
		part[k] = v
	end
	part.Parent = folder
	return part
end

-- A stone circle in front of a gate and a big sunset. The character looks towards -Z.
local function buildStage()
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	local facing = CFrame.Angles(0, math.pi / 2, 0)
	local cylinder = Enum.PartType.Cylinder

	local floor = block(V(1, 13, 13), V(0, -0.5, 0), Color3.fromRGB(92, 88, 98), { Shape = cylinder })
	floor.Material = Enum.Material.Slate
	floor.CFrame = CFrame.new(STAGE + V(0, -0.5, 0)) * flat
	local rim = block(V(0.9, 14.4, 14.4), V(0, -0.65, 0), Color3.fromRGB(52, 48, 58), { Shape = cylinder })
	rim.CFrame = CFrame.new(STAGE + V(0, -0.65, 0)) * flat
	block(V(240, 1, 120), V(0, -1.6, 40), Color3.fromRGB(38, 30, 40), { Material = Enum.Material.Ground })

	-- Sky, from dark at the top to orange at the bottom
	local bands = {
		Color3.fromRGB(236, 128, 62),
		Color3.fromRGB(206, 92, 60),
		Color3.fromRGB(150, 60, 66),
		Color3.fromRGB(94, 42, 66),
		Color3.fromRGB(52, 28, 54),
		Color3.fromRGB(30, 20, 40),
	}
	for i, color in bands do
		local height = i == #bands and 60 or 6
		block(V(260, height, 1), V(0, (i - 1) * 6 + height / 2 - 2, 70), color, {
			Material = Enum.Material.Neon,
			CastShadow = false,
		})
	end
	local sun = block(V(0.5, 30, 30), V(0, 12, 68), Color3.fromRGB(255, 196, 96), {
		Shape = cylinder,
		Material = Enum.Material.Neon,
		CastShadow = false,
	})
	sun.CFrame = CFrame.new(STAGE + V(0, 12, 68)) * facing

	-- Hills
	for _, hill in { { -46, 40, 13 }, { -20, 26, 7 }, { 24, 34, 9 }, { 52, 44, 15 } } do
		for _, side in { -1, 1 } do
			local slope = Instance.new("WedgePart")
			slope.Size = V(2, hill[3], hill[2] / 2)
			slope.CFrame = CFrame.new(STAGE + V(hill[1] + side * hill[2] / 4, hill[3] / 2 - 1.2, 60))
				* CFrame.Angles(0, side * -math.pi / 2, 0)
			slope.Color = Color3.fromRGB(40, 24, 40)
			slope.Material = Enum.Material.SmoothPlastic
			slope.Anchored = true
			slope.CanCollide = false
			slope.CastShadow = false
			slope.Parent = folder
		end
	end

	-- Gate
	local red, dark = Color3.fromRGB(156, 42, 38), Color3.fromRGB(40, 32, 38)
	for _, side in { -1, 1 } do
		block(V(1, 13, 1), V(side * 7, 5.5, 13), red)
		block(V(1.5, 1.2, 1.5), V(side * 7, -0.4, 13), dark)
		-- Lanterns
		block(V(0.12, 1.4, 0.12), V(side * 5, 8.4, 13), dark)
		local lantern = block(V(1, 1.4, 1), V(side * 5, 7.1, 13), Color3.fromRGB(255, 182, 92), {
			Material = Enum.Material.Neon,
		})
		local glow = Instance.new("PointLight")
		glow.Color = lantern.Color
		glow.Range = 16
		glow.Brightness = 1.2
		glow.Parent = lantern
	end
	block(V(17, 0.8, 1), V(0, 9.4, 13), red)
	block(V(20, 1, 1.4), V(0, 12.2, 13), red)
	block(V(21, 0.5, 1.8), V(0, 12.9, 13), dark)

	-- Light on the character's face
	for _, spot in { { V(-5, 8, -9), 1.6 }, { V(6, 4, -8), 0.8 } } do
		local holder = block(V(0.2, 0.2, 0.2), spot[1], dark, { Transparency = 1 })
		local light = Instance.new("PointLight")
		light.Range = 24
		light.Brightness = spot[2]
		light.Color = Color3.fromRGB(255, 240, 220)
		light.Parent = holder
	end
end

function NinjaPreview.Open(look)
	NinjaPreview.Close()
	folder = Instance.new("Folder")
	folder.Name = "KageCreatorStage"
	buildStage()

	rig = CharacterBuilder.BuildRig("Preview")
	rig.HumanoidRootPart.Anchored = true
	rig.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	rig:PivotTo(CFrame.new(STAGE + V(0, 3, 0)))
	CharacterBuilder.Dress(rig, look)
	rig.Parent = folder
	folder.Parent = Workspace

	pcall(function()
		local animator = Instance.new("Animator")
		animator.Parent = rig.Humanoid
		local animation = Instance.new("Animation")
		animation.AnimationId = IDLE_ANIMATION
		local track = animator:LoadAnimation(animation)
		track.Looped = true
		track:Play()
	end)

	yaw, yawGoal = 0.35, 0.35
	zoomedIn = false
	local zoom = 0
	connection = RunService.RenderStepped:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera or not rig then
			return
		end
		local ease = 1 - math.exp(-9 * dt)
		zoom += ((zoomedIn and 1 or 0) - zoom) * ease
		yaw += (yawGoal - yaw) * ease
		rig:PivotTo(CFrame.new(STAGE + V(0, 3, 0)) * CFrame.Angles(0, yaw, 0))
		local height = 3.1 + zoom * 1.5
		local distance = 11.5 - zoom * 5.7
		local target = STAGE + V(0, height, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 40
		camera.CFrame = CFrame.lookAt(target + V(0, 0.5, -distance), target)
	end)
end

function NinjaPreview.SetLook(look)
	if rig then
		CharacterBuilder.Dress(rig, look)
	end
end

-- Closer for the face, further back for the whole body
function NinjaPreview.Zoom(closeUp)
	zoomedIn = closeUp
end

function NinjaPreview.Turn(radians)
	yawGoal += radians
end

function NinjaPreview.Close()
	if connection then
		connection:Disconnect()
		connection = nil
		local camera = Workspace.CurrentCamera
		if camera then
			camera.FieldOfView = 70
			camera.CameraType = Enum.CameraType.Custom
		end
	end
	if folder then
		folder:Destroy()
		folder = nil
		rig = nil
	end
end

return NinjaPreview
