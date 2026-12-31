-- MainMenu (LocalScript, StarterPlayerScripts)
-- The KAGE title screen, the save slots, Shinobi/Akatsuki pick and the Special spin.
-- Also a small in-game HUD (chakra bar + MENU button to go back to your slots).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

print("[KAGE] Menu starting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local SpecialConfig = require(ReplicatedStorage:WaitForChild("SpecialConfig"))
local PixelIcons = require(ReplicatedStorage:WaitForChild("PixelIcons"))
local remotes = ReplicatedStorage:WaitForChild("KageRemotes")
local request = remotes:WaitForChild("Request", 15)
if not request then
	warn("[KAGE] SlotServer never made KageRemotes.Request. Is SlotServer in ServerScriptService and error-free?")
	request = remotes:WaitForChild("Request")
end
local notifyRemote = remotes:WaitForChild("Notify")

-- Fallbacks, in case Studio has an older KageConfig without these settings
local LOGO_IMAGE = KageConfig.LogoImage or ""
local LOGO_SIZE = KageConfig.LogoSize or 0.8
local LOGO_FONT = KageConfig.LogoFont or Enum.Font.Antique
local LOGO_KATAKANA = KageConfig.LogoKatakana or "カ　ゲ"
if KageConfig.LogoSize == nil then
	warn("[KAGE] KageConfig in Studio is out of date. Make sure Rojo is connected and synced.")
end

local TITLE_FONT = KageConfig.TitleFont or Enum.Font.Bangers
local UI_FONT = Enum.Font.GothamBold
local BODY_FONT = Enum.Font.Gotham

local DARK = Color3.fromRGB(14, 12, 16)
local PANEL = Color3.fromRGB(28, 24, 30)
local ORANGE = Color3.fromRGB(255, 130, 30)
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(160, 160, 165)

local state = {
	Slots = {},
	MaxSlots = KageConfig.FreeSlots,
	Busy = false,
}

---------------------------------------------------------------------
-- UI HELPERS
---------------------------------------------------------------------
local function make(className, props, children)
	local instance = Instance.new(className)
	for k, v in props or {} do
		instance[k] = v
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	return instance
end

local function corner(radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

local function stroke(color, thickness)
	return make("UIStroke", {
		Color = color or WHITE,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function label(props)
	local base = {
		BackgroundTransparency = 1,
		TextColor3 = WHITE,
		Font = UI_FONT,
		TextScaled = true,
	}
	for k, v in props do
		base[k] = v
	end
	return make("TextLabel", base)
end

local function button(text, color, props)
	local base = {
		Text = text,
		BackgroundColor3 = color or ORANGE,
		TextColor3 = WHITE,
		Font = UI_FONT,
		TextScaled = true,
		AutoButtonColor = true,
	}
	for k, v in props or {} do
		base[k] = v
	end
	return make("TextButton", base, {
		corner(8),
		make("UITextSizeConstraint", { MaxTextSize = 26 }),
		make("UIPadding", {
			PaddingTop = UDim.new(0.18, 0),
			PaddingBottom = UDim.new(0.18, 0),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}),
	})
end

local function tween(instance, time, goal, style)
	local t = TweenService:Create(instance, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function rarityColor(name)
	local rarity = SpecialConfig.GetRarity(name)
	return rarity and rarity.Color or GREY
end

---------------------------------------------------------------------
-- ROOT
---------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "KageMenu",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 10,
	Parent = playerGui,
})

local blur = Instance.new("BlurEffect")
blur.Size = 18
blur.Parent = Lighting

local background = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = WHITE, -- the gradient below multiplies this, so it must be white
	Parent = gui,
}, {
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 18, 10)),
			ColorSequenceKeypoint.new(0.55, DARK),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(6, 6, 8)),
		}),
	}),
})

-- Toasts (messages at the top)
local toastHolder = make("Frame", {
	Size = UDim2.new(0.5, 0, 0.3, 0),
	Position = UDim2.fromScale(0.25, 0.02),
	BackgroundTransparency = 1,
	ZIndex = 50,
	Parent = gui,
}, {
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}),
})

local function toast(text, color)
	local item = label({
		Text = text,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Color3.fromRGB(10, 10, 12),
		BackgroundTransparency = 0.25,
		TextColor3 = color or WHITE,
		ZIndex = 50,
		Parent = toastHolder,
	})
	corner(8).Parent = item
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }).Parent = item
	task.delay(3.5, function()
		tween(item, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 })
		task.wait(0.45)
		item:Destroy()
	end)
end

notifyRemote.OnClientEvent:Connect(toast)

---------------------------------------------------------------------
-- TITLE LOGO
-- Gothic white lettering with a silver shine, a blade line and katakana underneath.
-- If you make your own logo image, put its ID in KageConfig.LogoImage and it's used instead.
---------------------------------------------------------------------
-- Roblox caps scaled text at 100 pixels, so the logo is built small and blown up with a UIScale
local LOGO_W, LOGO_H = 360, 140
local logo = make("Frame", {
	Size = UDim2.fromOffset(LOGO_W, LOGO_H),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.32),
	BackgroundTransparency = 1,
	Parent = background,
})
local logoScale = make("UIScale", { Parent = logo })
local function fitLogo()
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	-- Up to 80% of the screen width and 44% of its height
	logoScale.Scale = math.max(0.5, math.min(view.X * LOGO_SIZE / LOGO_W, view.Y * 0.44 / LOGO_H))
end
fitLogo()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitLogo)
end

local title -- the part that sways

if LOGO_IMAGE ~= "" then
	title = make("ImageLabel", {
		Image = LOGO_IMAGE,
		ScaleType = Enum.ScaleType.Fit,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = logo,
	})
else
	-- Soft dark glow behind the letters
	label({
		Text = KageConfig.GameName,
		Font = LOGO_FONT,
		TextColor3 = Color3.fromRGB(0, 0, 0),
		TextTransparency = 0.35,
		TextScaled = false,
		TextSize = 100,
		Size = UDim2.fromScale(1, 0.72),
		Position = UDim2.new(0, 2, 0, 3),
		Parent = logo,
	})

	title = label({
		Text = KageConfig.GameName,
		Font = LOGO_FONT,
		-- Fixed size (not TextScaled): UIScale only enlarges fixed-size text past 100 pixels
		TextScaled = false,
		TextSize = 100,
		Size = UDim2.fromScale(1, 0.72),
		Parent = logo,
	})
	local shine = make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(235, 235, 240)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(150, 150, 160)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 230, 235)),
		}),
		Parent = title,
	})
	make("UIStroke", { Color = Color3.fromRGB(10, 10, 12), Thickness = 1.2, Parent = title })

	-- Blade line under the name, thin at both ends
	local line = make("Frame", {
		Size = UDim2.fromScale(0.86, 0.015),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.74),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Parent = logo,
	})
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0),
			NumberSequenceKeypoint.new(0.85, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = line,
	})

	label({
		Text = LOGO_KATAKANA,
		Font = UI_FONT,
		TextColor3 = Color3.fromRGB(225, 225, 230),
		TextScaled = false,
		TextSize = 20,
		Size = UDim2.fromScale(0.4, 0.16),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.8),
		Parent = logo,
	})

	-- A shine that sweeps across the letters
	task.spawn(function()
		while title.Parent do
			shine.Offset = Vector2.new(0, -1)
			tween(shine, 2.5, { Offset = Vector2.new(0, 1) }, Enum.EasingStyle.Sine)
			task.wait(4)
		end
	end)
end

local pressPlay = button("PLAY", ORANGE, {
	Size = UDim2.fromScale(0.2, 0.08),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.68),
	Font = TITLE_FONT,
	Parent = background,
})

-- Logo slowly sways
task.spawn(function()
	while title.Parent do
		tween(title, 1.6, { Rotation = 1 }, Enum.EasingStyle.Sine)
		task.wait(1.6)
		tween(title, 1.6, { Rotation = -1 }, Enum.EasingStyle.Sine)
		task.wait(1.6)
	end
end)

---------------------------------------------------------------------
-- SLOTS SCREEN
---------------------------------------------------------------------
local slotsScreen = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = background,
})

label({
	Text = "CHOOSE YOUR SLOT",
	Font = TITLE_FONT,
	Size = UDim2.fromScale(0.6, 0.09),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.06),
	Parent = slotsScreen,
})

local slotList = make("ScrollingFrame", {
	Size = UDim2.fromScale(0.9, 0.66),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.2),
	BackgroundTransparency = 1,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.X,
	CanvasSize = UDim2.new(),
	ScrollingDirection = Enum.ScrollingDirection.X,
	Parent = slotsScreen,
}, {
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 18),
	}),
})

local backToTitle = button("BACK", Color3.fromRGB(60, 56, 64), {
	Size = UDim2.fromScale(0.12, 0.06),
	Position = UDim2.fromScale(0.03, 0.9),
	Parent = slotsScreen,
})

---------------------------------------------------------------------
-- FACTION PICK SCREEN
---------------------------------------------------------------------
local factionScreen = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = background,
})

label({
	Text = "CHOOSE YOUR PATH",
	Font = TITLE_FONT,
	Size = UDim2.fromScale(0.6, 0.09),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.06),
	Parent = factionScreen,
})

local factionRow = make("Frame", {
	Size = UDim2.fromScale(0.8, 0.6),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.2),
	BackgroundTransparency = 1,
	Parent = factionScreen,
}, {
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.04, 0),
	}),
})

local factionBack = button("BACK", Color3.fromRGB(60, 56, 64), {
	Size = UDim2.fromScale(0.12, 0.06),
	Position = UDim2.fromScale(0.03, 0.9),
	Parent = factionScreen,
})

---------------------------------------------------------------------
-- SPIN SCREEN
---------------------------------------------------------------------
local spinScreen = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = background,
})

local spinHeader = label({
	Text = "SLOT 1",
	Font = TITLE_FONT,
	Size = UDim2.fromScale(0.6, 0.08),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.05),
	Parent = spinScreen,
})

local spinCard = make("Frame", {
	Size = UDim2.fromScale(0.42, 0.42),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.16),
	BackgroundColor3 = PANEL,
	Parent = spinScreen,
}, { corner(14) })
local spinStroke = stroke(GREY, 3)
spinStroke.Parent = spinCard

local spinRarity = label({
	Text = "COMMON",
	Size = UDim2.fromScale(0.8, 0.12),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.08),
	Parent = spinCard,
})
local spinName = label({
	Text = "None",
	Font = TITLE_FONT,
	Size = UDim2.fromScale(0.9, 0.3),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.24),
	Parent = spinCard,
})
local spinDescription = label({
	Text = "",
	Font = BODY_FONT,
	TextColor3 = Color3.fromRGB(210, 210, 215),
	TextWrapped = true,
	Size = UDim2.fromScale(0.88, 0.22),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.58),
	Parent = spinCard,
})
local spinNatures = label({
	Text = "",
	Font = UI_FONT,
	TextColor3 = ORANGE,
	Size = UDim2.fromScale(0.88, 0.09),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.84),
	Parent = spinCard,
})

local spinsLeft = label({
	Text = "Spins: 10",
	TextColor3 = GREY,
	Size = UDim2.fromScale(0.3, 0.04),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.6),
	Parent = spinScreen,
})

local spinButton = button("SPIN", ORANGE, {
	Size = UDim2.fromScale(0.18, 0.075),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.49, 0.66),
	Font = TITLE_FONT,
	Parent = spinScreen,
})
local playButton = button("PLAY", Color3.fromRGB(60, 170, 90), {
	Size = UDim2.fromScale(0.18, 0.075),
	Position = UDim2.fromScale(0.51, 0.66),
	Font = TITLE_FONT,
	Parent = spinScreen,
})

-- Odds list
local oddsText = {}
for _, rarity in SpecialConfig.Rarities do
	table.insert(
		oddsText,
		('<font color="#%s">%s %s%%</font>'):format(rarity.Color:ToHex(), rarity.Name, tostring(rarity.Chance))
	)
end
label({
	Text = table.concat(oddsText, "   "),
	RichText = true,
	Font = UI_FONT,
	Size = UDim2.fromScale(0.7, 0.035),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.77),
	Parent = spinScreen,
})

local spinBack = button("BACK", Color3.fromRGB(60, 56, 64), {
	Size = UDim2.fromScale(0.12, 0.06),
	Position = UDim2.fromScale(0.03, 0.9),
	Parent = spinScreen,
})

---------------------------------------------------------------------
-- HUD (in game)
---------------------------------------------------------------------
local hud = make("ScreenGui", {
	Name = "KageHUD",
	ResetOnSpawn = false,
	Enabled = false,
	Parent = playerGui,
})

local hudInfo = label({
	Text = "",
	RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(0, 320, 0, 22),
	Position = UDim2.new(0, 16, 1, -86),
	Parent = hud,
})
local chakraBack = make("Frame", {
	Size = UDim2.new(0, 320, 0, 20),
	Position = UDim2.new(0, 16, 1, -58),
	BackgroundColor3 = Color3.fromRGB(20, 20, 30),
	Parent = hud,
}, { corner(6), stroke(Color3.fromRGB(0, 0, 0), 2) })
local chakraFill = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(60, 150, 255),
	Parent = chakraBack,
}, { corner(6) })
local chakraText = label({
	Text = "",
	Size = UDim2.fromScale(1, 0.9),
	Position = UDim2.fromScale(0, 0.05),
	ZIndex = 2,
	Parent = chakraBack,
})
local menuButton = button("MENU", Color3.fromRGB(40, 36, 44), {
	Size = UDim2.new(0, 90, 0, 36),
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 60),
	Parent = hud,
})

RunService.RenderStepped:Connect(function()
	if not hud.Enabled then
		return
	end
	local character = player.Character
	local maxChakra = player:GetAttribute("MaxChakra") or 100
	local chakra = character and character:GetAttribute("Chakra") or 0
	chakraFill.Size = UDim2.fromScale(math.clamp(chakra / math.max(maxChakra, 1), 0, 1), 1)
	chakraText.Text = ("CHAKRA %d / %d"):format(math.floor(chakra), maxChakra)
end)

local function refreshHud()
	local special = player:GetAttribute("Special") or "None"
	local faction = player:GetAttribute("Faction") or ""
	local factionInfo = KageConfig.GetFaction(faction)
	hudInfo.Text = ('<font color="#%s">%s</font>  ·  <font color="#%s">%s</font>'):format(
		(factionInfo and factionInfo.Color or WHITE):ToHex(),
		faction:upper(),
		rarityColor(player:GetAttribute("SpecialRarity") or "Common"):ToHex(),
		special
	)
end
player:GetAttributeChangedSignal("Special"):Connect(refreshHud)
player:GetAttributeChangedSignal("Faction"):Connect(refreshHud)

---------------------------------------------------------------------
-- SCREENS
---------------------------------------------------------------------
local currentSlot = nil

local function showScreen(screen)
	for _, s in { slotsScreen, factionScreen, spinScreen } do
		s.Visible = s == screen
	end
	local onTitle = screen == nil
	logo.Visible = onTitle
	pressPlay.Visible = onTitle
end

local function applyReply(reply)
	if not reply then
		toast("No answer from the server", Color3.fromRGB(255, 90, 90))
		return false
	end
	if reply.Message then
		toast(reply.Message, reply.Ok and WHITE or Color3.fromRGB(255, 90, 90))
	end
	if reply.Slots then
		state.Slots = reply.Slots
		state.MaxSlots = reply.MaxSlots or state.MaxSlots
	end
	return reply.Ok
end

local function call(action, ...)
	local ok, reply = pcall(request.InvokeServer, request, action, ...)
	if not ok then
		return nil
	end
	return reply
end

local renderSlots, openSpin, openFaction

local function natureText(slot)
	local parts = {}
	for _, name in slot.Natures or {} do
		local nature = KageConfig.GetNature(name)
		if nature then
			table.insert(parts, ('<font color="#%s">%s</font>'):format(nature.Color:ToHex(), name))
		end
	end
	return table.concat(parts, " · ")
end

function renderSlots()
	for _, child in slotList:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for index = 1, state.MaxSlots do
		local slot = state.Slots[tostring(index)]
		local card = make("Frame", {
			Size = UDim2.new(0, 230, 0.95, 0),
			BackgroundColor3 = PANEL,
			LayoutOrder = index,
			Parent = slotList,
		}, { corner(14) })

		label({
			Text = "SLOT " .. index,
			Font = TITLE_FONT,
			Size = UDim2.fromScale(0.8, 0.12),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.05),
			Parent = card,
		})

		if slot then
			local faction = KageConfig.GetFaction(slot.Faction)
			local special = SpecialConfig.GetSpecial(slot.Special)
			local rarity = special and special.Rarity or "Common"
			stroke(faction and faction.Color or GREY, 3).Parent = card

			label({
				Text = (slot.Faction or "?"):upper(),
				TextColor3 = faction and faction.Color or WHITE,
				Size = UDim2.fromScale(0.8, 0.08),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.2),
				Parent = card,
			})
			label({
				Text = rarity:upper(),
				TextColor3 = rarityColor(rarity),
				Size = UDim2.fromScale(0.8, 0.06),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.33),
				Parent = card,
			})
			label({
				Text = slot.Special or "None",
				Font = TITLE_FONT,
				TextColor3 = rarityColor(rarity),
				Size = UDim2.fromScale(0.9, 0.12),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.39),
				Parent = card,
			})
			label({
				Text = natureText(slot),
				RichText = true,
				Size = UDim2.fromScale(0.9, 0.06),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.53),
				Parent = card,
			})
			label({
				Text = "Spins: " .. (slot.Spins or 0),
				TextColor3 = GREY,
				Size = UDim2.fromScale(0.8, 0.05),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.61),
				Parent = card,
			})

			local select = button("SELECT", ORANGE, {
				Size = UDim2.fromScale(0.8, 0.12),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.7),
				Parent = card,
			})
			select.Activated:Connect(function()
				openSpin(index)
			end)

			local delete = button("DELETE", Color3.fromRGB(150, 40, 45), {
				Size = UDim2.fromScale(0.5, 0.08),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.86),
				Parent = card,
			})
			local armed = false
			delete.Activated:Connect(function()
				if state.Busy then
					return
				end
				if not armed then
					armed = true
					delete.Text = "SURE?"
					task.delay(3, function()
						if delete.Parent then
							armed = false
							delete.Text = "DELETE"
						end
					end)
					return
				end
				state.Busy = true
				applyReply(call("DeleteSlot", index))
				state.Busy = false
				renderSlots()
			end)
		else
			stroke(Color3.fromRGB(70, 66, 74), 2).Parent = card
			label({
				Text = "EMPTY",
				TextColor3 = GREY,
				Size = UDim2.fromScale(0.8, 0.1),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.38),
				Parent = card,
			})
			local create = button("+ NEW", Color3.fromRGB(60, 170, 90), {
				Size = UDim2.fromScale(0.8, 0.12),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.7),
				Parent = card,
			})
			create.Activated:Connect(function()
				openFaction(index)
			end)
		end
	end
end

-- Faction cards
for _, faction in KageConfig.Factions do
	local card = make("Frame", {
		Size = UDim2.fromScale(0.42, 1),
		BackgroundColor3 = PANEL,
		Parent = factionRow,
	}, { corner(16), stroke(faction.Color, 3) })
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(faction.Color:Lerp(PANEL, 0.75), PANEL),
		Parent = card,
	})
	label({
		Text = faction.Name:upper(),
		Font = TITLE_FONT,
		TextColor3 = faction.Color,
		Size = UDim2.fromScale(0.9, 0.18),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.08),
		Parent = card,
	})
	local hasPicture = type(faction.Icon) == "string" and faction.Icon ~= ""
	local hasPixels = not hasPicture and PixelIcons.Icons[faction.PixelIcon or ""] ~= nil
	local hasIcon = hasPicture or hasPixels
	if hasPixels then
		local rows = PixelIcons.Icons[faction.PixelIcon].Rows
		local holder = make("Frame", {
			Size = UDim2.fromScale(0.36 * #rows[1] / #rows, 0.36),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.27),
			BackgroundTransparency = 1,
			Parent = card,
		})
		PixelIcons.Draw(faction.PixelIcon, holder)
	elseif hasPicture then
		-- Round picture under the name (set Icon in KageConfig.Factions)
		local frame = make("Frame", {
			Size = UDim2.fromScale(0.36, 0.36),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.27),
			BackgroundColor3 = Color3.fromRGB(10, 10, 12),
			Parent = card,
		}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(faction.Color, 3) })
		make("ImageLabel", {
			Image = faction.Icon,
			ScaleType = Enum.ScaleType.Crop,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = frame,
		}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	end
	label({
		Text = faction.Description,
		Font = BODY_FONT,
		TextWrapped = true,
		Size = UDim2.fromScale(0.85, hasIcon and 0.14 or 0.4),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, hasIcon and 0.65 or 0.32),
		Parent = card,
	})
	local choose = button("CHOOSE", faction.Color, {
		Size = UDim2.fromScale(0.7, 0.12),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.8),
		Parent = card,
	})
	choose.Activated:Connect(function()
		if state.Busy or not currentSlot then
			return
		end
		state.Busy = true
		local ok = applyReply(call("CreateSlot", currentSlot, faction.Name))
		state.Busy = false
		if ok then
			openSpin(currentSlot)
		end
	end)
end

local function showSlotOnCard(slot)
	local special = SpecialConfig.GetSpecial(slot.Special) or SpecialConfig.Specials[1]
	local color = rarityColor(special.Rarity)
	spinRarity.Text = special.Rarity:upper()
	spinRarity.TextColor3 = color
	spinName.Text = special.Name
	spinName.TextColor3 = color
	spinStroke.Color = color
	spinDescription.Text = special.Description
	spinNatures.RichText = true
	spinNatures.Text = "Chakra natures: " .. natureText(slot)
	spinsLeft.Text = "Spins: " .. (slot.Spins or 0)
	local faction = KageConfig.GetFaction(slot.Faction)
	spinHeader.Text = ("SLOT %d  ·  %s"):format(currentSlot, (slot.Faction or ""):upper())
	spinHeader.TextColor3 = faction and faction.Color or WHITE
end

function openFaction(index)
	currentSlot = index
	showScreen(factionScreen)
end

function openSpin(index)
	currentSlot = index
	local slot = state.Slots[tostring(index)]
	if not slot then
		return
	end
	showSlotOnCard(slot)
	showScreen(spinScreen)
end

-- The spin: flick through random Specials, slow down, land on the result
local function playSpinAnimation(finalName)
	local pool = SpecialConfig.Specials
	local delay = 0.05
	for _ = 1, 22 do
		local pick = pool[math.random(#pool)]
		local color = rarityColor(pick.Rarity)
		spinName.Text = pick.Name
		spinName.TextColor3 = color
		spinRarity.Text = pick.Rarity:upper()
		spinRarity.TextColor3 = color
		spinStroke.Color = color
		spinDescription.Text = ""
		spinNatures.Text = ""
		task.wait(delay)
		delay *= 1.12
	end
	local special = SpecialConfig.GetSpecial(finalName)
	if special then
		local scale = make("UIScale", { Scale = 1.15, Parent = spinCard })
		tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(0.4, function()
			scale:Destroy()
		end)
	end
end

spinButton.Activated:Connect(function()
	if state.Busy or not currentSlot then
		return
	end
	state.Busy = true
	local reply = call("Spin", currentSlot)
	if reply and reply.Ok then
		state.Slots = reply.Slots
		playSpinAnimation(reply.Special)
		local slot = state.Slots[tostring(currentSlot)]
		if slot then
			showSlotOnCard(slot)
		end
		toast(("You got %s (%s)!"):format(reply.Special, reply.Rarity), rarityColor(reply.Rarity))
	else
		applyReply(reply)
	end
	state.Busy = false
end)

local function enterGame()
	gui.Enabled = false
	blur.Enabled = false
	hud.Enabled = true
	refreshHud()
end

local function backToMenu()
	hud.Enabled = false
	gui.Enabled = true
	blur.Enabled = true
	state.Busy = true
	applyReply(call("LeaveSlot"))
	state.Busy = false
	renderSlots()
	showScreen(slotsScreen)
end

playButton.Activated:Connect(function()
	if state.Busy or not currentSlot then
		return
	end
	state.Busy = true
	local ok = applyReply(call("Play", currentSlot))
	state.Busy = false
	if ok then
		enterGame()
	end
end)

menuButton.Activated:Connect(backToMenu)

pressPlay.Activated:Connect(function()
	if state.Busy then
		return
	end
	state.Busy = true
	pressPlay.Text = "LOADING..."
	applyReply(call("GetSlots"))
	pressPlay.Text = "PLAY"
	state.Busy = false
	renderSlots()
	showScreen(slotsScreen)
end)

backToTitle.Activated:Connect(function()
	showScreen(nil)
end)
factionBack.Activated:Connect(function()
	showScreen(slotsScreen)
end)
spinBack.Activated:Connect(function()
	renderSlots()
	showScreen(slotsScreen)
end)

showScreen(nil)
print("[KAGE] Menu ready")
