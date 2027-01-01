-- CharacterBuilder (ModuleScript, ReplicatedStorage)
-- Builds the player's own ninja: an R6 body, then skin, face, hair and clothes from a "look".
-- The menu uses it for the preview and the server uses it when you spawn, so they always match.

local CreatorConfig = require(script.Parent:WaitForChild("CreatorConfig"))
local HairStyles = require(script.Parent:WaitForChild("HairStyles"))
local FaceArt = require(script.Parent:WaitForChild("FaceArt"))

local CharacterBuilder = {}

local V = Vector3.new
local HEAD = 1.2 -- the head is a 1.2 stud cube
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function shaded(color, amount)
	if amount > 0 then
		-- Dark colors need a bit more light before you can see it
		local brightness = math.max(color.R, color.G, color.B)
		return color:Lerp(WHITE, amount * (1.7 - brightness * 0.7))
	elseif amount < 0 then
		return color:Lerp(BLACK, -amount)
	end
	return color
end

local function newPart(kind, size, color)
	local part
	if kind == "Corner" then
		part = Instance.new("CornerWedgePart")
	else
		part = Instance.new("Part")
		if kind == "Ball" then
			part.Shape = Enum.PartType.Ball
		elseif kind == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		elseif kind == "Dome" then
			local round = Instance.new("SpecialMesh")
			round.MeshType = Enum.MeshType.Sphere
			round.Parent = part
		end
	end
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	-- Only the big pieces cast shadows, so lots of players on screen stays smooth
	part.CastShadow = kind == "Block" and size.X * size.Y * size.Z > 0.2
	return part
end

---------------------------------------------------------------------
-- HEAD
---------------------------------------------------------------------
-- A cube with soft round edges, as loose parts around headCFrame
function CharacterBuilder.HeadParts(color, headCFrame)
	local parts = {}
	local r = 0.17 -- how round the edges are
	local inner = HEAD / 2 - r
	local function add(kind, size, cframe)
		local part = newPart(kind, size, color)
		part.Name = "Skull"
		part.CFrame = headCFrame * cframe
		table.insert(parts, part)
	end
	add("Block", V(HEAD, inner * 2, inner * 2), CFrame.new())
	add("Block", V(inner * 2, HEAD, inner * 2), CFrame.new())
	add("Block", V(inner * 2, inner * 2, HEAD), CFrame.new())
	local quarter = math.pi / 2
	for _, a in { -inner, inner } do
		for _, b in { -inner, inner } do
			local rod = V(inner * 2, r * 2, r * 2)
			add("Cylinder", rod, CFrame.new(0, a, b))
			add("Cylinder", rod, CFrame.new(a, 0, b) * CFrame.Angles(0, 0, quarter))
			add("Cylinder", rod, CFrame.new(a, b, 0) * CFrame.Angles(0, quarter, 0))
			for _, c in { -inner, inner } do
				add("Ball", V(r * 2, r * 2, r * 2), CFrame.new(a, b, c))
			end
		end
	end
	return parts
end

---------------------------------------------------------------------
-- BODY
---------------------------------------------------------------------
-- Standard R6 joints, so every R6 animation works
local function r6Body()
	local quarter = math.pi / 2
	local rootTurn = CFrame.Angles(-quarter, 0, math.pi)
	return {
		{ Name = "Torso", Size = V(2, 2, 1), At = V(0, 0, 0), Joint = "RootJoint", C0 = rootTurn, C1 = rootTurn },
		{
			Name = "Head",
			Size = V(HEAD, HEAD, HEAD),
			At = V(0, 1 + HEAD / 2, 0),
			Joint = "Neck",
			C0 = CFrame.new(0, 1, 0) * rootTurn,
			C1 = CFrame.new(0, -HEAD / 2, 0) * rootTurn,
		},
		{
			Name = "Right Arm",
			Size = V(1, 2, 1),
			At = V(1.5, 0, 0),
			Joint = "Right Shoulder",
			C0 = CFrame.new(1, 0.5, 0) * CFrame.Angles(0, quarter, 0),
			C1 = CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, quarter, 0),
		},
		{
			Name = "Left Arm",
			Size = V(1, 2, 1),
			At = V(-1.5, 0, 0),
			Joint = "Left Shoulder",
			C0 = CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, -quarter, 0),
			C1 = CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0, -quarter, 0),
		},
		{
			Name = "Right Leg",
			Size = V(1, 2, 1),
			At = V(0.5, -2, 0),
			Joint = "Right Hip",
			C0 = CFrame.new(1, -1, 0) * CFrame.Angles(0, quarter, 0),
			C1 = CFrame.new(0.5, 1, 0) * CFrame.Angles(0, quarter, 0),
		},
		{
			Name = "Left Leg",
			Size = V(1, 2, 1),
			At = V(-0.5, -2, 0),
			Joint = "Left Hip",
			C0 = CFrame.new(-1, -1, 0) * CFrame.Angles(0, -quarter, 0),
			C1 = CFrame.new(-0.5, 1, 0) * CFrame.Angles(0, -quarter, 0),
		},
	}
end

-- A plain R6 character with nothing on it
function CharacterBuilder.BuildRig(name)
	local model = Instance.new("Model")
	model.Name = name or "Ninja"

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = V(2, 2, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.CFrame = CFrame.new(0, 3, 0)
	root.Parent = model

	local parts = {}
	for _, spec in r6Body() do
		local part = Instance.new("Part")
		part.Name = spec.Name
		part.Size = spec.Size
		part.Color = CreatorConfig.SkinTones[1].Color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = spec.Name == "Torso" or spec.Name == "Head"
		part.CFrame = root.CFrame * CFrame.new(spec.At)
		part.Parent = model
		parts[spec.Name] = part
	end
	for _, spec in r6Body() do
		local isRoot = spec.Name == "Torso"
		local joint = Instance.new("Motor6D")
		joint.Name = spec.Joint
		joint.Part0 = isRoot and root or parts.Torso
		joint.Part1 = parts[spec.Name]
		joint.C0 = spec.C0
		joint.C1 = spec.C1
		joint.MaxVelocity = 0.1
		joint.Parent = isRoot and root or parts.Torso
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.Parent = model
	model.PrimaryPart = root
	return model
end

---------------------------------------------------------------------
-- CLOTH SHADING
-- Soft shadows and folds painted on see-through covers just above the clothes
---------------------------------------------------------------------
local PIXELS = 100 -- per stud

-- Folds: { x, y, length, thickness, angle, strength }. x and y go from 0 to 1 (the middle of the fold).
-- The dark end is at the left, or at the right when the length is below 0.
local FOLDS = {
	Shirt = {
		{ 0.19, 0.16, 0.34, 0.05, 32, 0.3 },
		{ 0.81, 0.16, -0.34, 0.05, -32, 0.3 },
		{ 0.17, 0.44, 0.3, 0.035, 38, 0.24 },
		{ 0.84, 0.4, -0.28, 0.04, -40, 0.26 },
		{ 0.24, 0.76, 0.4, 0.05, -20, 0.3 },
		{ 0.77, 0.74, -0.38, 0.045, 24, 0.3 },
		{ 0.4, 0.8, 0.22, 0.03, -34, 0.2 },
	},
	Sleeve = {
		{ 0.36, 0.2, 0.62, 0.07, 18, 0.3 },
		{ 0.62, 0.45, -0.66, 0.08, 20, 0.32 },
		{ 0.38, 0.7, 0.66, 0.07, 16, 0.3 },
		{ 0.6, 0.86, -0.6, 0.05, 14, 0.24 },
	},
	Pants = {
		{ 0.4, 0.16, 0.7, 0.07, 24, 0.28 },
		{ 0.62, 0.42, -0.6, 0.06, 20, 0.24 },
		{ 0.4, 0.68, 0.64, 0.08, -12, 0.3 },
		{ 0.6, 0.84, -0.66, 0.07, -14, 0.32 },
	},
	Cloak = {
		{ 0.24, 0.5, 0.8, 0.09, 86, 0.3 },
		{ 0.52, 0.52, 0.86, 0.06, 92, 0.26 },
		{ 0.8, 0.46, 0.76, 0.08, 94, 0.3 },
	},
}

-- ends: "Both" fades out at both ends, otherwise it's strongest at the start
local function shadow(parent, color, strength, x, y, sx, sy, rotation, gradientRotation, ends)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - strength
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromOffset(sx, sy)
	frame.Rotation = rotation
	frame.Parent = parent
	local gradient = Instance.new("UIGradient")
	local points = { NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }
	if ends == "Both" then
		points = {
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0),
			NumberSequenceKeypoint.new(1, 1),
		}
	end
	gradient.Transparency = NumberSequence.new(points)
	gradient.Rotation = gradientRotation
	gradient.Parent = frame
end

-- Paints one side of a cover. flip mirrors the folds so both arms don't look the same.
local function shadeFace(cover, face, wide, tall, folds, flip)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Folds"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(wide * PIXELS, tall * PIXELS)
	gui.LightInfluence = 1
	gui.MaxDistance = 90 -- nobody sees folds from further away
	gui.ClipsDescendants = true
	local w, t = wide * PIXELS, tall * PIXELS
	-- Darker towards the edges, so the body looks round
	local dark = Color3.fromRGB(12, 8, 26)
	shadow(gui, dark, 0.34, 0.13, 0.5, w * 0.26, t, 0, 0)
	shadow(gui, dark, 0.34, 0.87, 0.5, w * 0.26, t, 0, 180)
	shadow(gui, dark, 0.3, 0.5, 0.86, w, t * 0.28, 0, -90)
	shadow(gui, WHITE, 0.1, 0.5, 0.14, w, t * 0.28, 0, 90)
	for _, fold in folds do
		local x, angle, length = fold[1], fold[5], fold[3]
		local size = math.min(w, t)
		if flip then
			x, angle, length = 1 - x, -angle, -length
		end
		local turned = length < 0 and 180 or 0
		length = math.abs(length)
		-- A thin dark crease, a softer shadow around it and a bit of light above
		local long, thick = length * size, fold[4] * size
		shadow(gui, dark, fold[6] * 0.7, x, fold[2] + thick * 0.2 / t, long * 0.95, thick * 1.2, angle, turned, "Both")
		shadow(gui, dark, fold[6] * 1.3, x, fold[2], long * 0.8, thick * 0.3, angle, turned, "Both")
		shadow(gui, WHITE, fold[6] * 0.22, x, fold[2] - thick * 0.7 / t, long * 0.75, thick * 0.6, angle, turned, "Both")
	end
	gui.Parent = cover
end

---------------------------------------------------------------------
-- CLOTHES
-- wear(body part, x, y, z, size x, size y, size z, color, tilt)
-- shade(body part, x, y, z, size x, size y, size z, folds): shadows on a box of clothing
---------------------------------------------------------------------
local ARMS = { "Left Arm", "Right Arm" }
local LEGS = { "Left Leg", "Right Leg" }

local function sandals(wear, color)
	local sole = shaded(color, -0.35)
	for _, leg in LEGS do
		wear(leg, 0, -0.95, -0.07, 1.12, 0.1, 1.2, sole)
		wear(leg, 0, -0.87, -0.05, 1.08, 0.08, 1.14, shaded(color, 0.12))
		wear(leg, 0, -0.58, 0.04, 1.07, 0.56, 1.0, color) -- ankle, toes stay open
		wear(leg, 0, -0.32, 0.02, 1.1, 0.08, 1.05, shaded(color, 0.12)) -- rim
		wear(leg, 0, -0.76, -0.3, 1.08, 0.15, 0.52, color) -- strap
	end
end

local function headband(wear, cloth, metal)
	local h = HEAD / 2
	-- Round at the corners like the head
	wear("Head", 0, 0.29, 0, 1.25, 0.24, 0.88, cloth)
	wear("Head", 0, 0.29, 0, 0.88, 0.24, 1.25, cloth)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			wear("Head", x * 0.49, 0.29, z * 0.49, 0.2, 0.24, 0.2, cloth, 0, 45)
		end
	end
	wear("Head", 0, 0.29, -(h + 0.04), 0.78, 0.26, 0.05, shaded(metal, -0.35))
	wear("Head", 0, 0.295, -(h + 0.05), 0.73, 0.2, 0.05, metal)
	wear("Head", 0, 0.36, -(h + 0.055), 0.73, 0.04, 0.045, shaded(metal, 0.5)) -- shine
	for _, x in { -0.32, 0.32 } do
		wear("Head", x, 0.29, -(h + 0.06), 0.04, 0.04, 0.05, shaded(metal, -0.5)) -- rivets
	end
	wear("Head", -0.12, -0.1, h + 0.2, 0.16, 0.6, 0.04, cloth, 12)
	wear("Head", 0.12, -0.16, h + 0.22, 0.16, 0.72, 0.04, cloth, -10)
end

local outfits = {}

outfits["Ninja Academy"] = function(wear, paint, shade)
	local navy, cream, grey, dark = rgb(48, 72, 124), rgb(232, 224, 206), rgb(98, 102, 116), rgb(38, 42, 62)
	local under, wrap = rgb(40, 40, 50), rgb(214, 206, 190)
	paint("Torso", navy)
	-- Crossed collar with a dark shirt under it
	wear("Torso", 0, 0.8, -0.505, 0.62, 0.38, 0.02, under)
	wear("Torso", 0.21, 0.66, -0.525, 0.13, 0.84, 0.05, cream, -30)
	wear("Torso", -0.13, 0.7, -0.535, 0.13, 0.74, 0.05, cream, 30)
	wear("Torso", 0, 0.97, 0.1, 1.28, 0.14, 0.92, cream)
	wear("Torso", 0.05, -0.2, -0.51, 0.05, 0.96, 0.03, shaded(navy, -0.4)) -- where the shirt closes
	-- Belt with a knot
	wear("Torso", 0, -0.72, 0, 2.06, 0.24, 1.06, cream)
	wear("Torso", 0, -0.72, 0, 2.07, 0.04, 1.07, shaded(cream, -0.3))
	wear("Torso", 0.5, -0.72, -0.56, 0.24, 0.26, 0.1, cream)
	wear("Torso", 0.42, -1.04, -0.58, 0.15, 0.5, 0.04, cream, -8)
	wear("Torso", 0.6, -1.0, -0.57, 0.15, 0.42, 0.04, shaded(cream, -0.12), 12)
	wear("Torso", 0, -0.94, 0, 2.08, 0.2, 1.08, navy)
	for _, arm in ARMS do
		wear(arm, 0, 0.55, 0, 1.06, 0.94, 1.06, navy)
		wear(arm, 0, 0.1, 0, 1.09, 0.1, 1.09, cream)
		-- Bandage on the wrist
		wear(arm, 0, -0.58, 0, 1.04, 0.44, 1.04, wrap)
		for _, y in { -0.46, -0.6, -0.72 } do
			wear(arm, 0, y, 0, 1.05, 0.02, 1.05, shaded(wrap, -0.35))
		end
		shade(arm, 0, 0.55, 0, 1.1, 0.96, 1.1, FOLDS.Sleeve)
	end
	for _, leg in LEGS do
		wear(leg, 0, 0.38, 0, 1.04, 1.24, 1.04, grey)
		wear(leg, 0, -0.22, 0, 1.06, 0.08, 1.06, shaded(grey, -0.25))
		shade(leg, 0, 0.38, 0, 1.08, 1.24, 1.08, FOLDS.Pants)
	end
	wear("Right Leg", 0.56, 0.42, -0.04, 0.16, 0.42, 0.5, dark) -- pouch
	wear("Right Leg", 0, 0.42, 0, 1.07, 0.1, 1.07, dark)
	shade("Torso", 0, 0, 0, 2.02, 2, 1.13, FOLDS.Shirt)
	sandals(wear, dark)
end

outfits["Naruto"] = function(wear, paint, shade)
	local orange, black, metal, white = rgb(246, 128, 34), rgb(34, 34, 44), rgb(188, 196, 208), rgb(238, 236, 230)
	paint("Torso", orange)
	wear("Torso", 0, 0.7, 0, 2.04, 0.64, 1.04, black) -- black shoulders
	wear("Torso", 0.44, 0.34, -0.505, 0.5, 0.36, 0.03, black, -28) -- they run down to a point
	wear("Torso", -0.44, 0.34, -0.505, 0.5, 0.36, 0.03, black, 28)
	wear("Torso", 0, 0, -0.51, 0.32, 1.98, 0.05, black) -- front stripe
	wear("Torso", 0, 0.1, -0.54, 0.05, 1.74, 0.03, metal) -- zipper
	wear("Torso", 0, 0.82, -0.555, 0.1, 0.16, 0.03, shaded(metal, 0.3))
	-- Standing collar
	wear("Torso", 0, 1.05, 0.1, 1.42, 0.24, 1.12, black)
	wear("Torso", 0, 1.17, 0.1, 1.44, 0.04, 1.14, shaded(black, 0.18))
	wear("Torso", 0, -0.92, 0, 2.07, 0.18, 1.07, black) -- waist
	wear("Torso", 0, -0.82, 0, 2.08, 0.03, 1.08, shaded(black, 0.18))
	for _, arm in ARMS do
		wear(arm, 0, 0.62, 0, 1.06, 0.8, 1.06, black)
		wear(arm, 0, -0.16, 0, 1.05, 0.8, 1.05, orange)
		wear(arm, 0, -0.56, 0, 1.09, 0.14, 1.09, black)
		shade(arm, 0, 0.22, 0, 1.1, 1.64, 1.1, FOLDS.Sleeve)
	end
	for _, leg in LEGS do
		wear(leg, 0, 0.32, 0, 1.04, 1.38, 1.04, orange)
		wear(leg, 0, -0.32, 0, 1.07, 0.1, 1.07, shaded(orange, -0.25))
		shade(leg, 0, 0.34, 0, 1.09, 1.32, 1.09, FOLDS.Pants)
	end
	wear("Right Leg", 0, 0.35, 0, 1.07, 0.36, 1.07, white) -- bandage
	wear("Right Leg", 0, 0.35, 0, 1.08, 0.02, 1.08, shaded(white, -0.35))
	wear("Right Leg", 0.58, 0.32, 0, 0.18, 0.5, 0.44, black) -- pouch
	wear("Right Leg", 0.59, 0.46, 0, 0.19, 0.16, 0.46, shaded(black, 0.14))
	shade("Torso", 0, 0, 0, 2.04, 2, 1.13, FOLDS.Shirt)
	sandals(wear, black)
	headband(wear, black, metal)
end

outfits["Rogue"] = function(wear, paint, shade)
	local cloak, inside, dark = rgb(40, 38, 52), rgb(186, 38, 52), rgb(24, 24, 32)
	paint("Torso", cloak)
	wear("Torso", 0, -0.02, 0, 2.08, 2.06, 1.12, cloak)
	-- Skirt of the cloak, open at the front
	wear("Torso", 0, -1.62, 0.5, 2.24, 1.24, 0.12, cloak)
	wear("Torso", 0, -2.2, 0.5, 2.26, 0.06, 0.14, inside)
	for _, s in { -1, 1 } do
		wear("Torso", s * 1.07, -1.62, 0, 0.12, 1.24, 1.12, cloak)
		wear("Torso", s * 0.66, -1.62, -0.56, 0.86, 1.24, 0.1, cloak)
		wear("Torso", s * 0.2, -1.62, -0.57, 0.08, 1.24, 0.11, inside)
		wear("Torso", s * 0.66, -2.2, -0.565, 0.88, 0.06, 0.12, inside)
		-- High collar that leans outwards
		wear("Torso", s * 0.78, 1.2, 0.02, 0.1, 0.6, 1.44, cloak, s * -10)
		wear("Torso", s * 0.71, 1.2, 0.02, 0.05, 0.56, 1.36, inside, s * -10)
		wear("Torso", s * 0.62, 1.05, -0.69, 0.42, 0.34, 0.09, cloak, s * -14)
		wear("Torso", s * 0.42, 1.04, -0.7, 0.05, 0.34, 0.1, inside, s * -14)
		shade("Torso", s * 0.66, -1.62, -0.56, 0.86, 1.24, 0.14, FOLDS.Cloak)
	end
	wear("Torso", 0, 1.2, 0.72, 1.6, 0.6, 0.1, cloak)
	wear("Torso", 0, 0, -0.565, 0.07, 1.98, 0.04, inside) -- front line
	-- Belt
	wear("Torso", 0, -0.62, 0, 2.11, 0.2, 1.16, dark)
	wear("Torso", 0.3, -0.62, -0.6, 0.26, 0.22, 0.04, rgb(170, 176, 188))
	shade("Torso", 0, 0, 0, 2.08, 2, 1.19, FOLDS.Shirt)
	shade("Torso", 0, -1.62, 0.5, 2.24, 1.24, 0.15, FOLDS.Cloak)
	for _, arm in ARMS do
		wear(arm, 0, 0.18, 0, 1.12, 1.7, 1.12, cloak)
		wear(arm, 0, -0.58, 0, 1.2, 0.24, 1.2, cloak)
		wear(arm, 0, -0.68, 0, 1.22, 0.07, 1.22, inside)
		shade(arm, 0, 0.28, 0, 1.16, 1.5, 1.16, FOLDS.Sleeve)
	end
	for _, leg in LEGS do
		wear(leg, 0, 0.32, 0, 1.03, 1.38, 1.03, dark)
	end
	sandals(wear, dark)
end

---------------------------------------------------------------------
-- LOOK
---------------------------------------------------------------------
local function colorOf(list, name)
	local entry = CreatorConfig.Find(list, name) or list[1]
	return entry.Color
end

function CharacterBuilder.GetColors(look)
	return colorOf(CreatorConfig.SkinTones, look.Skin),
		colorOf(CreatorConfig.HairColors, look.HairColor),
		colorOf(CreatorConfig.EyeColors, look.EyeColor)
end

function CharacterBuilder.GetPalette(look)
	return FaceArt.Palette(CharacterBuilder.GetColors(look))
end

-- Loose hair parts placed around headCFrame (also used for the little hair pictures in the menu)
function CharacterBuilder.HairParts(gender, hairName, color, headCFrame)
	local parts = {}
	for _, piece in HairStyles.GetPieces(gender, hairName) do
		local part = newPart(piece.Kind, piece.Size, shaded(piece.Color or color, piece.Shade))
		part.Name = "Hair"
		part.CFrame = headCFrame * piece.CFrame
		table.insert(parts, part)
	end
	return parts
end

-- Puts a look on an R6 character. Can be called again to change it.
-- plain: leaves out the painted folds, for enemies (a lot lighter)
function CharacterBuilder.Dress(character, look, plain)
	local head = character:FindFirstChild("Head")
	if not head then
		return
	end
	local old = character:FindFirstChild("KageLook")
	if old then
		old:Destroy()
	end
	local oldFace = head:FindFirstChild("KageFace")
	if oldFace then
		oldFace:Destroy()
	end

	local skin, hair = CharacterBuilder.GetColors(look)
	for _, name in { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local part = character:FindFirstChild(name)
		if part then
			part.Color = skin
		end
	end

	local folder = Instance.new("Model")
	folder.Name = "KageLook"

	local function attach(part, body)
		part.Parent = folder
		local weld = Instance.new("Weld")
		weld.Part0 = body
		weld.Part1 = part
		weld.C0 = body.CFrame:ToObjectSpace(part.CFrame)
		weld.Parent = part
	end

	local function paint(name, color)
		local part = character:FindFirstChild(name)
		if part then
			part.Color = color
		end
	end
	local function wear(name, x, y, z, sx, sy, sz, color, tilt, turn)
		local body = character:FindFirstChild(name)
		if not body then
			return
		end
		local part = newPart("Block", V(sx, sy, sz), color)
		part.Name = "Cloth"
		part.CFrame = body.CFrame * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(turn or 0), math.rad(tilt or 0))
		attach(part, body)
	end
	local function shade(name, x, y, z, sx, sy, sz, folds)
		local body = character:FindFirstChild(name)
		if not body or plain then
			return
		end
		local cover = newPart("Block", V(sx, sy, sz), WHITE)
		cover.Name = "Shading"
		cover.Transparency = 1
		cover.CastShadow = false
		cover.CFrame = body.CFrame * CFrame.new(x, y, z)
		local flip = name:find("Right") ~= nil or x > 0
		if z <= 0 or name ~= "Torso" then
			shadeFace(cover, Enum.NormalId.Front, sx, sy, folds, flip)
		end
		if z >= 0 then
			shadeFace(cover, Enum.NormalId.Back, sx, sy, folds, not flip)
		end
		if name ~= "Torso" then
			-- The outside of an arm or leg
			local outside = name:find("Right") and Enum.NormalId.Right or Enum.NormalId.Left
			shadeFace(cover, outside, sz, sy, folds, flip)
		end
		attach(cover, body)
	end
	local outfit = outfits[look.Outfit]
	if outfit then
		outfit(wear, paint, shade)
	end

	-- The real head is a hard cube (animations need it), so it's hidden inside a round one
	head.Transparency = 1
	for _, part in CharacterBuilder.HeadParts(skin, head.CFrame) do
		attach(part, head)
	end

	for _, part in CharacterBuilder.HairParts(look.Gender, look.Hair, hair, head.CFrame) do
		attach(part, head)
	end
	folder.Parent = character

	local face = Instance.new("SurfaceGui")
	face.Name = "KageFace"
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(640, 640)
	face.LightInfluence = 1
	FaceArt.DrawFace(look, CharacterBuilder.GetPalette(look), face)
	face.Parent = head
end

-- Checks a look sent by a player. Returns a clean copy, or nil and what's wrong.
function CharacterBuilder.CheckLook(look)
	if type(look) ~= "table" then
		return nil, "Your character is missing"
	end
	if not table.find(CreatorConfig.Genders, look.Gender) then
		return nil, "Pick male or female"
	end
	if type(look.Hair) ~= "string" or not HairStyles.Has(look.Gender, look.Hair) then
		return nil, "Pick a hairstyle"
	end
	local clean = { Gender = look.Gender, Hair = look.Hair }
	for field, list in
		{
			Skin = CreatorConfig.SkinTones,
			HairColor = CreatorConfig.HairColors,
			EyeColor = CreatorConfig.EyeColors,
			Outfit = CreatorConfig.Outfits,
			Mark = CreatorConfig.Marks,
			Eyes = FaceArt.Eyes,
			Nose = FaceArt.Noses,
			Mouth = FaceArt.Mouths,
		}
	do
		if not CreatorConfig.Find(list, look[field]) then
			return nil, "Something is missing: " .. field
		end
		clean[field] = look[field]
	end
	return clean
end

return CharacterBuilder
