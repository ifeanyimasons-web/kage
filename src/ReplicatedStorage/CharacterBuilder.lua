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
		return color:Lerp(WHITE, amount)
	elseif amount < 0 then
		return color:Lerp(BLACK, -amount)
	end
	return color
end

local function newPart(kind, size, color)
	local part
	if kind == "Wedge" then
		part = Instance.new("WedgePart")
	else
		part = Instance.new("Part")
		if kind == "Ball" then
			part.Shape = Enum.PartType.Ball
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
	return part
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
-- CLOTHES
-- wear(body part, x, y, z, size x, size y, size z, color, tilt)
---------------------------------------------------------------------
local ARMS = { "Left Arm", "Right Arm" }
local LEGS = { "Left Leg", "Right Leg" }

local function sandals(wear, color)
	for _, leg in LEGS do
		wear(leg, 0, -0.94, -0.06, 1.1, 0.14, 1.16, color) -- sole
		wear(leg, 0, -0.62, 0.04, 1.08, 0.5, 1.02, color) -- ankle, toes stay open
		wear(leg, 0, -0.8, -0.3, 1.08, 0.12, 0.5, color) -- strap
	end
end

local function headband(wear, cloth, metal)
	local h = HEAD / 2
	wear("Head", 0, 0.28, 0, 1.25, 0.24, 1.25, cloth)
	wear("Head", 0, 0.28, -(h + 0.045), 0.72, 0.26, 0.05, metal)
	wear("Head", -0.12, -0.02, h + 0.16, 0.16, 0.55, 0.04, cloth, 12)
	wear("Head", 0.12, -0.08, h + 0.16, 0.16, 0.65, 0.04, cloth, -10)
end

local outfits = {}

outfits["Ninja Academy"] = function(wear, paint)
	local navy, cream, grey, dark = rgb(44, 66, 112), rgb(226, 218, 200), rgb(92, 96, 108), rgb(36, 40, 58)
	paint("Torso", navy)
	wear("Torso", 0, 0.96, 0, 1.3, 0.16, 1.06, cream) -- collar
	wear("Torso", 0, 0.05, -0.51, 0.1, 1.7, 0.04, cream) -- front trim
	wear("Torso", 0, -0.78, 0, 2.06, 0.2, 1.06, cream) -- belt
	wear("Torso", 0.55, -1.0, -0.54, 0.2, 0.4, 0.05, cream)
	for _, arm in ARMS do
		wear(arm, 0, 0.55, 0, 1.06, 0.94, 1.06, navy)
		wear(arm, 0, 0.1, 0, 1.08, 0.1, 1.08, cream)
	end
	for _, leg in LEGS do
		wear(leg, 0, 0.42, 0, 1.04, 1.18, 1.04, grey)
	end
	sandals(wear, dark)
end

outfits["Naruto"] = function(wear, paint)
	local orange, black, metal, white = rgb(244, 124, 32), rgb(32, 32, 40), rgb(184, 192, 204), rgb(240, 240, 240)
	paint("Torso", orange)
	wear("Torso", 0, 0.68, 0, 2.04, 0.68, 1.04, black) -- black shoulders
	wear("Torso", 0, 0.12, -0.51, 0.34, 1.76, 0.05, black) -- front stripe
	wear("Torso", 0, 0.12, -0.54, 0.06, 1.7, 0.03, metal) -- zipper
	wear("Torso", 0, 1.02, 0.08, 1.36, 0.2, 1.1, black) -- collar
	wear("Torso", 0, -0.94, 0, 2.06, 0.16, 1.06, black) -- waist
	for _, arm in ARMS do
		wear(arm, 0, 0.6, 0, 1.06, 0.84, 1.06, black)
		wear(arm, 0, -0.18, 0, 1.05, 0.8, 1.05, orange)
		wear(arm, 0, -0.56, 0, 1.08, 0.12, 1.08, black)
	end
	for _, leg in LEGS do
		wear(leg, 0, 0.32, 0, 1.04, 1.38, 1.04, orange)
	end
	wear("Right Leg", 0, 0.35, 0, 1.08, 0.36, 1.08, white) -- bandage
	wear("Right Leg", 0.56, 0.32, 0, 0.16, 0.5, 0.42, black) -- pouch
	sandals(wear, black)
	headband(wear, black, metal)
end

outfits["Rogue"] = function(wear, paint)
	local cloak, inside, dark = rgb(34, 33, 42), rgb(176, 36, 48), rgb(22, 22, 28)
	paint("Torso", cloak)
	wear("Torso", 0, -0.02, 0, 2.08, 2.06, 1.12, cloak)
	-- Skirt of the cloak, open at the front
	wear("Torso", 0, -1.62, 0.5, 2.24, 1.24, 0.12, cloak)
	for _, s in { -1, 1 } do
		wear("Torso", s * 1.07, -1.62, 0, 0.12, 1.24, 1.12, cloak)
		wear("Torso", s * 0.66, -1.62, -0.56, 0.86, 1.24, 0.1, cloak)
		wear("Torso", s * 0.2, -1.62, -0.57, 0.08, 1.24, 0.11, inside)
		-- High collar
		wear("Torso", s * 0.74, 1.22, 0, 0.12, 0.56, 1.5, cloak)
		wear("Torso", s * 0.67, 1.22, 0, 0.04, 0.5, 1.4, inside)
		wear("Torso", s * 0.6, 1.1, -0.72, 0.4, 0.32, 0.1, cloak)
		wear("Torso", s * 0.39, 1.1, -0.73, 0.06, 0.32, 0.11, inside)
	end
	wear("Torso", 0, 1.22, 0.74, 1.6, 0.56, 0.12, cloak)
	wear("Torso", 0, 0, -0.57, 0.08, 1.98, 0.04, inside) -- front line
	for _, arm in ARMS do
		wear(arm, 0, 0.18, 0, 1.12, 1.7, 1.12, cloak)
		wear(arm, 0, -0.66, 0, 1.2, 0.1, 1.2, inside)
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
function CharacterBuilder.Dress(character, look)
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
	local function wear(name, x, y, z, sx, sy, sz, color, tilt)
		local body = character:FindFirstChild(name)
		if not body then
			return
		end
		local part = newPart("Block", V(sx, sy, sz), color)
		part.Name = "Cloth"
		part.CFrame = body.CFrame * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(tilt or 0))
		attach(part, body)
	end
	local outfit = outfits[look.Outfit]
	if outfit then
		outfit(wear, paint)
	end

	for _, part in CharacterBuilder.HairParts(look.Gender, look.Hair, hair, head.CFrame) do
		attach(part, head)
	end
	folder.Parent = character

	local face = Instance.new("SurfaceGui")
	face.Name = "KageFace"
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(240, 240)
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
