-- CreatorUI (ModuleScript, StarterPlayerScripts)
-- The character creator: 12 steps with BACK and NEXT, your ninja in the middle,
-- the choices on the left and what they do on the right.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local SpecialConfig = require(ReplicatedStorage:WaitForChild("SpecialConfig"))
local CreatorConfig = require(ReplicatedStorage:WaitForChild("CreatorConfig"))
local HairStyles = require(ReplicatedStorage:WaitForChild("HairStyles"))
local FaceArt = require(ReplicatedStorage:WaitForChild("FaceArt"))
local PixelIcons = require(ReplicatedStorage:WaitForChild("PixelIcons"))
local CharacterBuilder = require(ReplicatedStorage:WaitForChild("CharacterBuilder"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local NinjaPreview = require(script.Parent:WaitForChild("NinjaPreview"))

local CreatorUI = {}

local make, corner, stroke = UIKit.make, UIKit.corner, UIKit.stroke
local WHITE, GREY, ORANGE, PANEL = UIKit.WHITE, UIKit.GREY, UIKit.ORANGE, UIKit.PANEL
local TITLE_FONT = KageConfig.TitleFont or Enum.Font.Bangers
local CARD = Color3.fromRGB(42, 37, 46)
local LINE = Color3.fromRGB(74, 67, 80)
local GOOD = Color3.fromRGB(126, 214, 140)
local BAD = Color3.fromRGB(240, 110, 104)

---------------------------------------------------------------------
-- STATE
---------------------------------------------------------------------
local gui -- the ScreenGui while the creator is open
local host -- functions MainMenu gave us: Call, Toast, GetSlot, Exit, Play
local slotIndex = 1
local step = 1
local furthest = 1
local busy = false
local side, clan
local look = {}
local natures = {}
local drafts = {} -- [slot] = what was picked, so BACK to the menu doesn't lose it

-- Rebuilt every time a step is drawn
local scale = 1
local cards = {} -- [id] = { Stroke, Check }
local hovered = nil -- id of the card under the mouse
local content, detailBox, summaryBox, nextButton
local render

local function px(n)
	return math.max(1, math.floor(n * scale + 0.5))
end

local function textSize(n)
	return math.max(9, px(n))
end

local function percent(n)
	local text = ("%.3f"):format(n):gsub("0+$", ""):gsub("%.$", "")
	return text .. "%"
end

local function rarityColor(name)
	local rarity = SpecialConfig.GetRarity(name)
	return rarity and rarity.Color or GREY
end

local function slotData()
	return host.GetSlot(slotIndex)
end

local function currentSpecial()
	local slot = slotData()
	return SpecialConfig.GetSpecial(slot and slot.Special or "None") or SpecialConfig.Specials[1]
end

local function naturesAllowed()
	return math.clamp(currentSpecial().Effects.ChakraNatures or KageConfig.BaseNatures, 1, #KageConfig.ChakraNatures)
end

---------------------------------------------------------------------
-- UI PIECES
---------------------------------------------------------------------
-- Text with a fixed size
local function text(parent, words, size, props)
	local base = {
		Text = words,
		TextScaled = false,
		TextSize = textSize(size),
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, px(size * 1.35)),
		Parent = parent,
	}
	for k, v in props or {} do
		base[k] = v
	end
	return UIKit.label(base)
end

-- Text that wraps and grows downwards
local function paragraph(parent, words, size, props)
	local base = {
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Font = UIKit.BODY_FONT,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
	}
	for k, v in props or {} do
		base[k] = v
	end
	return text(parent, words, size, base)
end

local function column(parent, gap)
	return make("UIListLayout", {
		Padding = UDim.new(0, px(gap)),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

local function pad(parent, amount)
	local d = UDim.new(0, px(amount))
	make("UIPadding", { PaddingTop = d, PaddingBottom = d, PaddingLeft = d, PaddingRight = d, Parent = parent })
end

local function panel(props)
	props.BackgroundColor3 = PANEL
	props.BackgroundTransparency = 0.12
	props.Active = true -- dragging on a panel doesn't turn the character
	return make("Frame", props, { corner(px(14)), stroke(LINE, 1) })
end

-- Children added to the left panel stay in the order they're made
local order = 0
local function nextOrder()
	order += 1
	return order
end

local function heading(words, color)
	return text(content, words, 15, { TextColor3 = color or GREY, LayoutOrder = nextOrder() })
end

local function grid(columns, height)
	local gap = px(8)
	local frame = make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(),
		Parent = content,
	})
	make("UIGridLayout", {
		CellSize = UDim2.new(1 / columns, -gap, 0, px(height)),
		CellPadding = UDim2.fromOffset(gap, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = frame,
	})
	return frame
end

---------------------------------------------------------------------
-- RIGHT PANEL
---------------------------------------------------------------------
local defaultDetail

-- info: { Title, Sub, Color, Text, Good, Bad }
local function showDetail(info)
	if not detailBox or not info then
		return
	end
	for _, child in detailBox:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	text(detailBox, info.Title, 30, { Font = TITLE_FONT, TextColor3 = info.Color or WHITE, LayoutOrder = 1 })
	if info.Sub then
		paragraph(detailBox, info.Sub, 14, { Font = UIKit.UI_FONT, TextColor3 = GREY, LayoutOrder = 2 })
	end
	if info.Text then
		paragraph(detailBox, info.Text, 17, { TextColor3 = Color3.fromRGB(224, 222, 228), LayoutOrder = 3 })
	end
	for i, line in info.Good or {} do
		paragraph(detailBox, "+ " .. line:gsub("^%+", ""), 16, { Font = UIKit.UI_FONT, TextColor3 = GOOD, LayoutOrder = 10 + i })
	end
	for i, line in info.Bad or {} do
		paragraph(detailBox, "- " .. line, 16, { Font = UIKit.UI_FONT, TextColor3 = BAD, LayoutOrder = 30 + i })
	end
end

local function specialDetail(special)
	return {
		Title = special.Name,
		Sub = ("%s  ·  %s of spins"):format(special.Rarity:upper(), percent(SpecialConfig.ChanceOf(special))),
		Color = rarityColor(special.Rarity),
		Text = special.Description,
	}
end

local function clanDetail(entry)
	return {
		Title = entry.Name,
		Sub = entry.Big3 and "BIG 3 CLAN" or "CLAN",
		Text = entry.Description,
		Good = entry.Good,
		Bad = entry.Bad,
	}
end

local function refreshSummary()
	for _, child in summaryBox:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local special = currentSpecial()
	local faction = KageConfig.GetFaction(side or "")
	local rows = {
		{ "Side", side or "-", faction and faction.Color },
		{ "Special", special.Name, rarityColor(special.Rarity) },
		{ "Body", look.Gender .. ", " .. look.Skin },
		{ "Hair", look.Hair .. ", " .. look.HairColor },
		{ "Eyes", look.Eyes .. ", " .. look.EyeColor },
		{ "Face", look.Nose .. ", " .. look.Mouth },
		{ "Outfit", look.Outfit },
		{ "Marks", look.Mark },
		{ "Clan", clan or "-" },
		{ "Element", #natures > 0 and table.concat(natures, ", ") or "-" },
	}
	for i, row in rows do
		local line = make("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, px(21)),
			LayoutOrder = i,
			Parent = summaryBox,
		})
		text(line, row[1], 14, { TextColor3 = GREY, Size = UDim2.fromScale(0.28, 1) })
		text(line, row[2], 14, {
			TextColor3 = row[3] or WHITE,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromScale(0.28, 0),
			Size = UDim2.fromScale(0.72, 1),
		})
	end
end

---------------------------------------------------------------------
-- CARDS (things you can pick)
---------------------------------------------------------------------
local function setPicked(id, picked)
	local card = cards[id]
	if card then
		card.Stroke.Color = picked and ORANGE or LINE
		card.Stroke.Thickness = picked and math.max(2, px(3)) or 1
		if card.Check then
			card.Check.Visible = picked
		end
	end
end

-- An empty clickable card. info shows on the right while the mouse is on it.
local function newCard(parent, id, info, onClick, props)
	local base = {
		Text = "",
		BackgroundColor3 = CARD,
		AutoButtonColor = onClick ~= nil,
		LayoutOrder = nextOrder(),
		Parent = parent,
	}
	for k, v in props or {} do
		base[k] = v
	end
	local line = stroke(LINE, 1)
	local card = make("TextButton", base, { corner(px(8)), line })
	local check = make("Frame", {
		BackgroundColor3 = ORANGE,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -px(5), 0, px(5)),
		Size = UDim2.fromOffset(px(12), px(12)),
		Visible = false,
		ZIndex = 5,
		Parent = card,
	}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	cards[id] = { Stroke = line, Check = check }
	card.MouseEnter:Connect(function()
		hovered = id
		showDetail(info)
	end)
	card.MouseLeave:Connect(function()
		if hovered == id then -- not already on another card
			hovered = nil
			showDetail(defaultDetail())
		end
	end)
	card.Activated:Connect(function()
		showDetail(info)
		if onClick and not busy then
			onClick()
		end
	end)
	return card
end

-- One group where exactly one card is picked. draw(card, entry) fills the card.
local function chooser(parent, prefix, entries, getPicked, setValue, draw, infoOf)
	for _, entry in entries do
		local card = newCard(parent, prefix .. entry.Name, infoOf(entry), function()
			setPicked(prefix .. (getPicked() or ""), false)
			setValue(entry.Name)
			setPicked(prefix .. entry.Name, true)
			refreshSummary()
		end)
		draw(card, entry)
	end
	setPicked(prefix .. (getPicked() or ""), true)
end

local function cardName(card, words, size)
	text(card, words, size or 14, {
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -px(5)),
	})
end

local function setLook(field)
	return function(value)
		look[field] = value
		NinjaPreview.SetLook(look)
	end
end

local function getLook(field)
	return function()
		return look[field]
	end
end

local function colorSwatches(prefix, list, field, afterwards)
	local colors = grid(8, 40)
	chooser(colors, prefix, list, getLook(field), function(value)
		setLook(field)(value)
		if afterwards then
			afterwards()
		end
	end, function(card, entry)
		card.BackgroundColor3 = entry.Color
	end, function(entry)
		return { Title = entry.Name, Sub = "COLOR", Text = "" }
	end)
end

-- Pixel art pieces (eyes, noses, mouths, marks) drawn on a square of skin
local function pixelCards(kind, list, field, columns, height, window)
	local palette = CharacterBuilder.GetPalette(look)
	local skin = CharacterBuilder.GetColors(look)
	chooser(grid(columns, height), kind, list, getLook(field), setLook(field), function(card, entry)
		local square = make("Frame", {
			BackgroundColor3 = skin,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, px(8)),
			Size = UDim2.new(1, -px(16), 1, -px(36)),
			Parent = card,
		}, { corner(px(5)) })
		-- Keeps the pixels square whatever shape the card is
		local art = make("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.94, 0.94),
			Parent = square,
		}, { make("UIAspectRatioConstraint", { AspectRatio = window.W / window.H }) })
		local rows = FaceArt.GetRows(kind, entry.Name)
		local width = rows[1] and #rows[1] or 1
		PixelIcons.DrawRows(
			rows,
			palette,
			art,
			window.W,
			window.H,
			math.floor((window.W - width) / 2),
			math.floor((window.H - #rows) / 2)
		)
		cardName(card, entry.Name)
	end, function(entry)
		return { Title = entry.Name, Sub = window.Label, Text = entry.Description or "" }
	end)
end

---------------------------------------------------------------------
-- STEPS
---------------------------------------------------------------------
local steps = {}

local function addStep(info)
	table.insert(steps, info)
end

-- 1. Shinobi or Akatsuki
addStep({
	Name = "Side",
	Text = "Choose who you fight for. This also decides where you spawn.",
	Draw = function()
		chooser(grid(1, 236), "side", KageConfig.Factions, function()
			return side
		end, function(value)
			side = value
		end, function(card, faction)
			local art = make("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, px(14)),
				Size = UDim2.fromOffset(px(164), px(158)),
				Parent = card,
			})
			if (faction.Icon or "") ~= "" then
				make("ImageLabel", {
					Image = faction.Icon,
					ScaleType = Enum.ScaleType.Fit,
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Parent = art,
				})
			else
				PixelIcons.Draw(faction.PixelIcon, art)
			end
			text(card, faction.Name:upper(), 34, {
				Font = TITLE_FONT,
				TextColor3 = faction.Color,
				TextXAlignment = Enum.TextXAlignment.Center,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, -px(8)),
			})
		end, function(faction)
			return {
				Title = faction.Name,
				Sub = "SPAWNS IN THE " .. faction.PlaceName:upper(),
				Color = faction.Color,
				Text = faction.Description,
			}
		end)
	end,
	Detail = function()
		local faction = KageConfig.GetFaction(side or "")
		if not faction then
			return { Title = "Pick a side", Text = "Shinobi protect the village. The Akatsuki hunt the tailed beasts." }
		end
		return {
			Title = faction.Name,
			Sub = "SPAWNS IN THE " .. faction.PlaceName:upper(),
			Color = faction.Color,
			Text = faction.Description,
		}
	end,
	Problem = function()
		return not side and "Pick Shinobi or Akatsuki" or nil
	end,
	-- The slot is saved here, because the Special spins belong to it
	Leave = function()
		local slot = slotData()
		if slot and slot.Faction == side then
			return true
		end
		return host.Call(slot and "ChangeSide" or "CreateSlot", slotIndex, side)
	end,
})

-- 2. The Special spin, with every Special and its odds
addStep({
	Name = "Special",
	Text = "Spin for a special power. Hover over one to see what it does.",
	Draw = function()
		local mine = make("Frame", {
			BackgroundColor3 = CARD,
			Size = UDim2.new(1, 0, 0, px(150)),
			LayoutOrder = nextOrder(),
			Parent = content,
		}, { corner(px(10)) })
		local mineStroke = stroke(GREY, math.max(2, px(3)))
		mineStroke.Parent = mine
		local function centered(size, y, words, props)
			props = props or {}
			props.TextXAlignment = Enum.TextXAlignment.Center
			props.Position = UDim2.fromOffset(0, px(y))
			return text(mine, words, size, props)
		end
		local rarityLabel = centered(14, 12, "")
		local nameLabel = centered(36, 30, "", { Font = TITLE_FONT })
		local spinsLabel = centered(14, 124, "", { TextColor3 = GREY })
		local function show(special)
			local color = rarityColor(special.Rarity)
			rarityLabel.Text = special.Rarity:upper()
			rarityLabel.TextColor3 = color
			nameLabel.Text = special.Name
			nameLabel.TextColor3 = color
			mineStroke.Color = color
		end
		local spin = make("TextButton", {
			Text = "SPIN",
			Font = TITLE_FONT,
			TextSize = textSize(24),
			TextColor3 = WHITE,
			BackgroundColor3 = ORANGE,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, px(82)),
			Size = UDim2.fromOffset(px(150), px(38)),
			Parent = mine,
		}, { corner(px(8)) })
		local function showSpins()
			local slot = slotData()
			spinsLabel.Text = ("%d spins left"):format(slot and slot.Spins or 0)
		end
		show(currentSpecial())
		showSpins()

		heading("THE ODDS")
		-- Rarest first
		for i = #SpecialConfig.Rarities, 1, -1 do
			local rarity = SpecialConfig.Rarities[i]
			heading(("%s   %s"):format(rarity.Name:upper(), percent(rarity.Chance)), rarity.Color)
			for _, special in SpecialConfig.InRarity(rarity.Name) do
				local card = newCard(content, "special" .. special.Name, specialDetail(special), nil, {
					Size = UDim2.new(1, 0, 0, px(36)),
				})
				text(card, special.Name, 16, {
					TextColor3 = rarity.Color,
					Position = UDim2.fromOffset(px(12), 0),
					Size = UDim2.new(0.7, -px(12), 1, 0),
				})
				text(card, percent(SpecialConfig.ChanceOf(special)), 15, {
					TextXAlignment = Enum.TextXAlignment.Right,
					Position = UDim2.fromScale(0.6, 0),
					Size = UDim2.new(0.4, -px(26), 1, 0),
				})
			end
		end
		setPicked("special" .. currentSpecial().Name, true)

		spin.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			local before = currentSpecial().Name
			local reply = host.Call("Spin", slotIndex)
			if reply then
				setPicked("special" .. before, false)
				local wait = 0.05
				for _ = 1, 20 do
					show(SpecialConfig.Specials[math.random(#SpecialConfig.Specials)])
					task.wait(wait)
					wait *= 1.12
				end
				if not mine.Parent then -- the screen was redrawn meanwhile
					busy = false
					return
				end
				local special = currentSpecial()
				show(special)
				showSpins()
				setPicked("special" .. special.Name, true)
				showDetail(specialDetail(special))
				host.Toast(("You got %s (%s)!"):format(special.Name, special.Rarity), rarityColor(special.Rarity))
				-- A new Special can change how many elements you get
				table.clear(natures)
				refreshSummary()
			end
			busy = false
		end)
	end,
	Detail = function()
		return specialDetail(currentSpecial())
	end,
})

-- 3. Male or female
addStep({
	Name = "Gender",
	Text = "Male and female have different hairstyles.",
	Draw = function()
		local entries = {}
		for _, name in CreatorConfig.Genders do
			table.insert(entries, { Name = name })
		end
		chooser(grid(2, 110), "gender", entries, getLook("Gender"), function(value)
			if look.Gender ~= value then
				look.Gender = value
				look.Hair = HairStyles.Names[value][value == "Male" and 10 or 2]
				if look.Eyes == "Calm" or look.Eyes == "Lashed" then -- keep eyes they picked themselves
					look.Eyes = value == "Female" and "Lashed" or "Calm"
				end
				NinjaPreview.SetLook(look)
			end
		end, function(card, entry)
			text(card, entry.Name:upper(), 30, {
				Font = TITLE_FONT,
				TextXAlignment = Enum.TextXAlignment.Center,
				Size = UDim2.fromScale(1, 1),
			})
		end, function(entry)
			return {
				Title = entry.Name,
				Sub = ("%d HAIRSTYLES"):format(#HairStyles.Names[entry.Name]),
				Text = "You pick everything else in the next steps.",
			}
		end)
	end,
	Detail = function()
		return { Title = look.Gender, Sub = ("%d HAIRSTYLES"):format(#HairStyles.Names[look.Gender]) }
	end,
})

-- 4. Skin
addStep({
	Name = "Skin",
	Text = "Pick your skin color.",
	Draw = function()
		chooser(grid(1, 62), "skin", CreatorConfig.SkinTones, getLook("Skin"), setLook("Skin"), function(card, entry)
			make("Frame", {
				BackgroundColor3 = entry.Color,
				Position = UDim2.fromOffset(px(10), px(10)),
				Size = UDim2.fromOffset(px(42), px(42)),
				Parent = card,
			}, { corner(px(6)) })
			text(card, entry.Name, 20, {
				Position = UDim2.fromOffset(px(66), 0),
				Size = UDim2.new(1, -px(70), 1, 0),
			})
		end, function(entry)
			return { Title = entry.Name, Sub = "SKIN COLOR" }
		end)
	end,
	Detail = function()
		return { Title = look.Skin, Sub = "SKIN COLOR" }
	end,
})

-- 5. Hair and hair color
local function hairPicture(card, name)
	local view = make("ViewportFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, px(4)),
		Size = UDim2.new(1, 0, 1, -px(26)),
		Ambient = Color3.fromRGB(170, 170, 176),
		LightColor = Color3.fromRGB(255, 250, 240),
		LightDirection = Vector3.new(0.4, -0.8, 1),
		Parent = card,
	})
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(2.6, 0.9, -5.6), Vector3.new(0, 0, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	local skin, hair = CharacterBuilder.GetColors(look)
	local head = Instance.new("Part")
	head.Size = Vector3.new(1.2, 1.2, 1.2)
	head.Color = skin
	head.Material = Enum.Material.SmoothPlastic
	head.CFrame = CFrame.new()
	head.Parent = view
	for _, part in CharacterBuilder.HairParts(look.Gender, name, hair, CFrame.new()) do
		part.Anchored = true
		part.Parent = view
	end
end

addStep({
	Name = "Hair",
	Text = "Pick a hairstyle and a hair color.",
	CloseUp = true,
	Draw = function()
		heading("HAIR COLOR")
		colorSwatches("haircolor", CreatorConfig.HairColors, "HairColor", function()
			-- Recolor the little pictures without redrawing the whole step
			local _, hair = CharacterBuilder.GetColors(look)
			for _, view in content:GetDescendants() do
				if view:IsA("ViewportFrame") then
					local fresh = CharacterBuilder.HairParts(look.Gender, view.Name, hair, CFrame.new())
					for _, old in view:GetChildren() do
						if old.Name == "Hair" then
							old:Destroy()
						end
					end
					for _, part in fresh do
						part.Parent = view
					end
				end
			end
		end)
		heading("HAIRSTYLE")
		local entries = {}
		for _, name in HairStyles.Names[look.Gender] do
			table.insert(entries, { Name = name })
		end
		chooser(grid(4, 112), "hair", entries, getLook("Hair"), setLook("Hair"), function(card, entry)
			hairPicture(card, entry.Name)
			card:FindFirstChildOfClass("ViewportFrame").Name = entry.Name
			cardName(card, entry.Name, 13)
		end, function(entry)
			return { Title = entry.Name, Sub = "HAIRSTYLE" }
		end)
	end,
	Detail = function()
		return { Title = look.Hair, Sub = "HAIRSTYLE  ·  " .. look.HairColor:upper() }
	end,
})

-- 6. Eyes and eye color
addStep({
	Name = "Eyes",
	Text = "Pick your eyes and your eye color.",
	CloseUp = true,
	Draw = function()
		heading("EYE COLOR")
		colorSwatches("eyecolor", CreatorConfig.EyeColors, "EyeColor", function()
			render(true)
		end)
		heading("EYES")
		pixelCards("Eyes", FaceArt.Eyes, "Eyes", 3, 94, { W = 24, H = 9, Label = "EYES" })
	end,
	Detail = function()
		return { Title = look.Eyes, Sub = "EYES  ·  " .. look.EyeColor:upper() }
	end,
})

-- 7. Nose
addStep({
	Name = "Nose",
	Text = "Pick a nose.",
	CloseUp = true,
	Draw = function()
		pixelCards("Noses", FaceArt.Noses, "Nose", 3, 116, { W = 12, H = 8, Label = "NOSE" })
	end,
	Detail = function()
		return { Title = look.Nose, Sub = "NOSE" }
	end,
})

-- 8. Mouth
addStep({
	Name = "Mouth",
	Text = "Pick a mouth.",
	CloseUp = true,
	Draw = function()
		pixelCards("Mouths", FaceArt.Mouths, "Mouth", 2, 110, { W = 16, H = 7, Label = "MOUTH" })
	end,
	Detail = function()
		return { Title = look.Mouth, Sub = "MOUTH" }
	end,
})

-- 9. Outfit
addStep({
	Name = "Outfit",
	Text = "Pick what you wear.",
	Draw = function()
		chooser(grid(1, 72), "outfit", CreatorConfig.Outfits, getLook("Outfit"), setLook("Outfit"), function(card, entry)
			text(card, entry.Name, 22, {
				Position = UDim2.fromOffset(px(16), 0),
				Size = UDim2.new(1, -px(20), 1, 0),
			})
		end, function(entry)
			return { Title = entry.Name, Sub = "OUTFIT", Text = entry.Description }
		end)
	end,
	Detail = function()
		local outfit = CreatorConfig.Find(CreatorConfig.Outfits, look.Outfit)
		return { Title = look.Outfit, Sub = "OUTFIT", Text = outfit and outfit.Description }
	end,
})

-- 10. Marks
addStep({
	Name = "Marks",
	Text = "Marks on your face.",
	CloseUp = true,
	Draw = function()
		pixelCards("Marks", CreatorConfig.Marks, "Mark", 2, 150, { W = 24, H = 12, Label = "MARKS" })
	end,
	Detail = function()
		local mark = CreatorConfig.Find(CreatorConfig.Marks, look.Mark)
		return { Title = look.Mark, Sub = "MARKS", Text = mark and mark.Description }
	end,
})

-- 11. Clan
addStep({
	Name = "Clan",
	Text = "The family you were born in. Hover over one to see what it does.",
	Draw = function()
		local function list(big3)
			local entries = {}
			for _, entry in CreatorConfig.Clans do
				if (entry.Big3 == true) == big3 then
					table.insert(entries, entry)
				end
			end
			chooser(grid(1, 58), "clan", entries, function()
				return clan
			end, function(value)
				clan = value
			end, function(card, entry)
				text(card, entry.Name, 19, {
					TextColor3 = big3 and Color3.fromRGB(255, 206, 110) or WHITE,
					Position = UDim2.fromOffset(px(14), px(7)),
					Size = UDim2.new(1, -px(30), 0, px(24)),
				})
				local parts = {}
				for _, line in entry.Good do
					table.insert(parts, ('<font color="#%s">+ %s</font>'):format(GOOD:ToHex(), (line:gsub("^%+", ""))))
				end
				for _, line in entry.Bad do
					table.insert(parts, ('<font color="#%s">- %s</font>'):format(BAD:ToHex(), line))
				end
				text(card, table.concat(parts, "   "), 13, {
					RichText = true,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.fromOffset(px(14), px(32)),
					Size = UDim2.new(1, -px(20), 0, px(18)),
				})
			end, clanDetail)
		end
		heading("CLANS")
		list(false)
		heading("THE BIG 3", Color3.fromRGB(255, 206, 110))
		list(true)
	end,
	Detail = function()
		local entry = clan and CreatorConfig.GetClan(clan)
		if entry then
			return clanDetail(entry)
		end
		return { Title = "Pick a clan", Text = "Every clan has its own powers." }
	end,
	Problem = function()
		return not clan and "Pick a clan" or nil
	end,
})

-- 12. Elements
addStep({
	Name = "Element",
	Text = "Your chakra nature. Kekkei Genkai lets you pick 2, Kekkei Tota 3 and the Rinnegan all 5.",
	Draw = function()
		local allowed = naturesAllowed()
		while #natures > allowed do
			table.remove(natures)
		end
		if allowed == #KageConfig.ChakraNatures and #natures < allowed then
			table.clear(natures)
			for _, nature in KageConfig.ChakraNatures do
				table.insert(natures, nature.Name)
			end
			refreshSummary()
		end
		local counter = heading("")
		local function count()
			counter.Text = ("PICKED %d OF %d"):format(#natures, allowed)
			counter.TextColor3 = #natures == allowed and GOOD or GREY
		end
		local holder = grid(1, 76)
		for _, nature in KageConfig.ChakraNatures do
			local id = "nature" .. nature.Name
			local info = {
				Title = nature.Name,
				Sub = "CHAKRA NATURE",
				Color = nature.Color,
				Text = ("Lets you learn %s jutsu."):format(nature.Name:lower()),
			}
			local card = newCard(holder, id, info, function()
				local at = table.find(natures, nature.Name)
				if at then
					table.remove(natures, at)
					setPicked(id, false)
				else
					if #natures >= allowed then
						-- Full: swap out the one picked first
						setPicked("nature" .. table.remove(natures, 1), false)
					end
					table.insert(natures, nature.Name)
					setPicked(id, true)
				end
				count()
				refreshSummary()
			end)
			make("Frame", {
				BackgroundColor3 = nature.Color,
				Position = UDim2.new(0, px(12), 0.5, -px(22)),
				Size = UDim2.fromOffset(px(44), px(44)),
				Parent = card,
			}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
			text(card, nature.Name:upper(), 30, {
				Font = TITLE_FONT,
				TextColor3 = nature.Color,
				Position = UDim2.fromOffset(px(72), 0),
				Size = UDim2.new(1, -px(80), 1, 0),
			})
			setPicked(id, table.find(natures, nature.Name) ~= nil)
		end
		count()
	end,
	Detail = function()
		local allowed = naturesAllowed()
		return {
			Title = allowed == 1 and "Pick 1 element" or ("Pick %d elements"):format(allowed),
			Sub = "BECAUSE OF YOUR SPECIAL: " .. currentSpecial().Name:upper(),
			Text = "When you're happy with your ninja, press FINISH. You can't change it after that.",
		}
	end,
	Problem = function()
		local allowed = naturesAllowed()
		if #natures ~= allowed then
			return ("Pick %d element%s"):format(allowed, allowed == 1 and "" or "s")
		end
		return nil
	end,
})

---------------------------------------------------------------------
-- MOVING BETWEEN STEPS
---------------------------------------------------------------------
local function saveDraft()
	drafts[slotIndex] = { Side = side, Clan = clan, Look = table.clone(look), Natures = table.clone(natures) }
end

local function finish()
	for i, info in steps do
		local problem = info.Problem and info.Problem()
		if problem then
			host.Toast(problem, UIKit.RED)
			step = i
			render()
			return
		end
	end
	busy = true
	nextButton.Text = "SAVING..."
	local reply = host.Call("Finish", slotIndex, { Look = look, Clan = clan, Natures = natures })
	busy = false
	if reply then
		drafts[slotIndex] = nil
		CreatorUI.Close()
		host.Play(reply)
	else
		nextButton.Text = "FINISH"
	end
end

local function goNext()
	if busy then
		return
	end
	local info = steps[step]
	local problem = info.Problem and info.Problem()
	if problem then
		host.Toast(problem, UIKit.RED)
		return
	end
	if info.Leave then
		busy = true
		local ok = info.Leave()
		busy = false
		if not ok then
			return
		end
	end
	if step == #steps then
		finish()
		return
	end
	step += 1
	furthest = math.max(furthest, step)
	render()
end

local function goBack()
	if busy then
		return
	end
	if step == 1 then
		saveDraft()
		CreatorUI.Close()
		host.Exit()
		return
	end
	step -= 1
	render()
end

---------------------------------------------------------------------
-- DRAWING THE SCREEN
---------------------------------------------------------------------
local function bigButton(words, color, props)
	local base = {
		Text = words,
		Font = TITLE_FONT,
		TextSize = textSize(26),
		TextColor3 = WHITE,
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(px(190), px(50)),
	}
	for k, v in props do
		base[k] = v
	end
	return make("TextButton", base, { corner(px(10)) })
end

local function drawStepBar(parent)
	local bar = make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, math.max(px(62), 46)),
		Size = UDim2.new(1, -px(48), 0, px(44)),
		Parent = parent,
	})
	local width = 1 / #steps
	make("Frame", {
		BackgroundColor3 = LINE,
		BorderSizePixel = 0,
		Position = UDim2.new(width / 2, 0, 0, px(6)),
		Size = UDim2.new(1 - width, 0, 0, math.max(1, px(2))),
		Parent = bar,
	})
	for i, info in steps do
		local reached = i <= furthest
		local dot = make("TextButton", {
			Text = "",
			BackgroundTransparency = 1,
			Position = UDim2.fromScale((i - 1) * width, 0),
			Size = UDim2.fromScale(width, 1),
			ZIndex = 2,
			Parent = bar,
		})
		local size = px(i == step and 16 or 12)
		make("Frame", {
			BackgroundColor3 = i == step and ORANGE or (reached and WHITE or LINE),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, px(7)),
			Size = UDim2.fromOffset(size, size),
			ZIndex = 2,
			Parent = dot,
		}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		text(dot, info.Name:upper(), 13, {
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = i == step and ORANGE or (reached and WHITE or GREY),
			Position = UDim2.fromOffset(0, px(20)),
			ZIndex = 2,
		})
		dot.Activated:Connect(function()
			-- Side has to go through NEXT so the slot gets saved
			if not busy and i <= furthest and i ~= step and (step ~= 1 or (slotData() and slotData().Faction == side)) then
				step = i
				render()
			end
		end)
	end
end

function render(keepScroll)
	if not gui then
		return
	end
	local scrolled = keepScroll and content and content.CanvasPosition or nil
	gui:ClearAllChildren()
	table.clear(cards)
	hovered = nil
	order = 0

	local view = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale = math.clamp(math.min(view.X / 1500, view.Y / 860), 0.48, 1.6)
	local info = steps[step]
	NinjaPreview.Zoom(info.CloseUp == true)

	-- Drag anywhere that isn't a panel to turn the character
	local drag = make("TextButton", {
		Text = "",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 0,
		Parent = gui,
	})
	drag.InputBegan:Connect(function(input)
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end
		local lastX = input.Position.X
		local moved, ended
		moved = UserInputService.InputChanged:Connect(function(change)
			if
				change.UserInputType == Enum.UserInputType.MouseMovement
				or change.UserInputType == Enum.UserInputType.Touch
			then
				NinjaPreview.Turn((change.Position.X - lastX) * 0.01)
				lastX = change.Position.X
			end
		end)
		ended = UserInputService.InputEnded:Connect(function(done)
			if done.UserInputType == input.UserInputType then
				moved:Disconnect()
				ended:Disconnect()
			end
		end)
	end)

	-- Dark strip so the step names are easy to read
	make("Frame", {
		BackgroundColor3 = UIKit.DARK,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, math.max(px(62), 46) + px(44)),
		Parent = gui,
	})
	text(gui, ("SLOT %d   NEW NINJA"):format(slotIndex), 30, {
		Font = TITLE_FONT,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(0, px(14)),
	})
	drawStepBar(gui)

	local top = math.max(px(62), 46) + px(54)
	local bottom = px(80)
	local leftWidth = math.min(px(450), math.floor(view.X * 0.36))
	local rightWidth = math.min(px(350), math.floor(view.X * 0.29))

	-- Left: the choices
	local left = panel({
		Position = UDim2.fromOffset(px(24), top),
		Size = UDim2.new(0, leftWidth, 1, -(top + bottom)),
		Parent = gui,
	})
	pad(left, 16)
	text(left, info.Name, 34, { Font = TITLE_FONT, TextColor3 = ORANGE, Size = UDim2.new(1, 0, 0, px(38)) })
	text(left, ("%d / %d"):format(step, #steps), 14, {
		TextColor3 = GREY,
		TextXAlignment = Enum.TextXAlignment.Right,
		Size = UDim2.new(1, 0, 0, px(38)),
	})
	text(left, info.Text, 15, {
		Font = UIKit.BODY_FONT,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Position = UDim2.fromOffset(0, px(42)),
		Size = UDim2.new(1, 0, 0, px(40)),
	})
	content = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, px(88)),
		Size = UDim2.new(1, 0, 1, -px(88)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = px(6),
		ScrollBarImageColor3 = ORANGE,
		Parent = left,
	})
	column(content, 8)
	-- Room for outlines and the scroll bar
	make("UIPadding", {
		PaddingTop = UDim.new(0, 3),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 3),
		PaddingRight = UDim.new(0, px(10)),
		Parent = content,
	})

	-- Right: what it does, and everything picked so far
	local right = panel({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -px(24), 0, top),
		Size = UDim2.new(0, rightWidth, 1, -(top + bottom)),
		Parent = gui,
	})
	pad(right, 16)
	local summaryHeight = px(10 * 21 + 34)
	detailBox = make("Frame", {
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 1, -(summaryHeight + px(14))),
		Parent = right,
	})
	column(detailBox, 6)
	make("Frame", {
		BackgroundColor3 = LINE,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -(summaryHeight + px(7))),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = right,
	})
	text(right, "Your ninja", 20, {
		Font = TITLE_FONT,
		TextColor3 = ORANGE,
		Position = UDim2.new(0, 0, 1, -summaryHeight),
	})
	summaryBox = make("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 1, -(summaryHeight - px(32))),
		Size = UDim2.new(1, 0, 0, summaryHeight - px(32)),
		Parent = right,
	})
	column(summaryBox, 0)

	-- Bottom buttons
	bigButton("BACK", UIKit.BUTTON_GREY, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, px(24), 1, -px(16)),
		Parent = gui,
	}).Activated:Connect(goBack)
	nextButton = bigButton(step == #steps and "FINISH" or "NEXT", UIKit.GREEN, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -px(24), 1, -px(16)),
		Parent = gui,
	})
	nextButton.Activated:Connect(goNext)
	text(gui, "Drag to turn your ninja", 15, {
		TextColor3 = Color3.fromRGB(230, 226, 232),
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -px(28)),
		Size = UDim2.fromOffset(px(300), px(20)),
	})

	defaultDetail = info.Detail
	refreshSummary()
	info.Draw()
	showDetail(info.Detail())
	if scrolled then
		local target = content
		task.defer(function() -- after the list knows its new height
			target.CanvasPosition = scrolled
		end)
	end
end

---------------------------------------------------------------------
-- OPEN / CLOSE
---------------------------------------------------------------------
local resizeConnection

-- functions: Call(action, ...) -> reply or nil, Toast(text, color), GetSlot(index), Exit(), Play(reply)
function CreatorUI.Open(index, functions)
	CreatorUI.Close()
	host = functions
	slotIndex = index
	busy = false

	local slot = slotData()
	local draft = drafts[index] or {}
	side = slot and slot.Faction or draft.Side
	clan = draft.Clan
	look = table.clone(draft.Look or CreatorConfig.DefaultLook)
	natures = table.clone(draft.Natures or {})
	step = slot and 2 or 1
	furthest = step

	gui = make("ScreenGui", {
		Name = "KageCreator",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 5, -- under the menu's messages
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	NinjaPreview.Open(look)
	render()

	-- Redraw at the new size when the window changes
	local waiting = false
	local camera = Workspace.CurrentCamera
	if camera then
		resizeConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if waiting then
				return
			end
			waiting = true
			task.wait(0.3)
			while busy do -- don't redraw in the middle of a spin
				task.wait(0.1)
			end
			waiting = false
			render(true)
		end)
	end
end

function CreatorUI.Close()
	if resizeConnection then
		resizeConnection:Disconnect()
		resizeConnection = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
		NinjaPreview.Close()
	end
end

-- A deleted slot starts from zero
function CreatorUI.Forget(index)
	drafts[index] = nil
end

return CreatorUI
