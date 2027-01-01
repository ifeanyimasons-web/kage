-- MainMenu (LocalScript, StarterPlayerScripts)
-- The KAGE title screen and the save slots. New characters are made in CreatorUI.
-- Also the in-game bars (health, chakra, XP) and the MENU button to go back to your slots.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

print("[KAGE] Menu starting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local SpecialConfig = require(ReplicatedStorage:WaitForChild("SpecialConfig"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local CreatorUI = require(script.Parent:WaitForChild("CreatorUI"))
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
local UI_FONT = UIKit.UI_FONT
local DARK, PANEL, ORANGE = UIKit.DARK, UIKit.PANEL, UIKit.ORANGE
local WHITE, GREY = UIKit.WHITE, UIKit.GREY
local make, corner, stroke = UIKit.make, UIKit.corner, UIKit.stroke
local label, button, tween = UIKit.label, UIKit.button, UIKit.tween

local state = {
	Slots = {},
	MaxSlots = KageConfig.FreeSlots,
	Busy = false,
}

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

-- Toasts (messages at the top). They have their own ScreenGui so they also show while you play.
local toastGui = make("ScreenGui", {
	Name = "KageToasts",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 50,
	Parent = playerGui,
})
local toastHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Size = UDim2.new(0.4, 0, 0.3, 0),
	Position = UDim2.fromScale(0.5, 0.02),
	BackgroundTransparency = 1,
	ZIndex = 50,
	Parent = toastGui,
}, {
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}),
})

local toasts = {} -- the ones on screen, oldest first

local function toast(text, color)
	if #toasts >= 3 then
		table.remove(toasts, 1):Destroy()
	end
	local item = label({
		Text = text,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Color3.fromRGB(10, 10, 12),
		BackgroundTransparency = 0.05,
		TextColor3 = color or WHITE,
		ZIndex = 50,
		Parent = toastHolder,
	})
	table.insert(toasts, item)
	corner(8).Parent = item
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }).Parent = item
	task.delay(3.5, function()
		local place = table.find(toasts, item)
		if not place then
			return
		end
		table.remove(toasts, place)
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
-- HUD (in game)
---------------------------------------------------------------------
local hud = make("ScreenGui", {
	Name = "KageHUD",
	ResetOnSpawn = false,
	Enabled = false,
	Parent = playerGui,
})

-- Bottom left on computers, top left on phones (the walking stick is at the bottom there)
local onPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local bars = make("Frame", {
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(320, 98),
	AnchorPoint = onPhone and Vector2.new(0, 0) or Vector2.new(0, 1),
	Position = onPhone and UDim2.fromOffset(12, 6) or UDim2.new(0, 16, 1, -14),
	Parent = hud,
}, { make("UIScale", { Scale = onPhone and 0.7 or 1 }) })

local hudInfo = label({
	Text = "",
	RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.new(1, 0, 0, 22),
	Parent = bars,
})

local function hudBar(y, height, color)
	local back = make("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		Position = UDim2.fromOffset(0, y),
		BackgroundColor3 = Color3.fromRGB(20, 20, 30),
		Parent = bars,
	}, { corner(6), stroke(Color3.fromRGB(0, 0, 0), 2) })
	local fill = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		Parent = back,
	}, { corner(6) })
	local text = label({
		Text = "",
		Size = UDim2.fromScale(1, 0.9),
		Position = UDim2.fromScale(0, 0.05),
		ZIndex = 2,
		Parent = back,
	})
	return function(amount, most, words)
		fill.Size = UDim2.fromScale(math.clamp(amount / math.max(most, 1), 0, 1), 1)
		text.Text = words
	end
end
local setHealth = hudBar(28, 22, Color3.fromRGB(214, 54, 60))
local setChakra = hudBar(56, 20, Color3.fromRGB(60, 150, 255))
local setXP = hudBar(82, 15, Color3.fromRGB(226, 160, 40))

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
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local health, maxHealth = humanoid and humanoid.Health or 0, humanoid and humanoid.MaxHealth or 100
	setHealth(health, maxHealth, ("HEALTH %d / %d"):format(math.ceil(health), maxHealth))
	local maxChakra = player:GetAttribute("MaxChakra") or 100
	local chakra = character and character:GetAttribute("Chakra") or 0
	setChakra(chakra, maxChakra, ("CHAKRA %d / %d"):format(math.floor(chakra), maxChakra))
	local level, xp, needed = player:GetAttribute("Level") or 1, player:GetAttribute("XP") or 0, player:GetAttribute("XPNeeded") or 1
	setXP(xp, needed, ("LEVEL %d  ·  %d / %d XP"):format(level, xp, needed))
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
	local clan = player:GetAttribute("Clan")
	if clan then
		hudInfo.Text ..= "  ·  " .. clan
	end
end
player:GetAttributeChangedSignal("Special"):Connect(refreshHud)
player:GetAttributeChangedSignal("Faction"):Connect(refreshHud)
player:GetAttributeChangedSignal("Clan"):Connect(refreshHud)

---------------------------------------------------------------------
-- SCREENS
---------------------------------------------------------------------
local function showScreen(screen)
	slotsScreen.Visible = screen == slotsScreen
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

local renderSlots, openCreator, playSlot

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
			local finished = slot.Finished == true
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
				Text = finished and ("Level %d  ·  %s clan"):format(slot.Level or 1, slot.Clan or "No") or "Not finished yet",
				TextColor3 = GREY,
				Size = UDim2.fromScale(0.8, 0.05),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.61),
				Parent = card,
			})

			local select = button(finished and "PLAY" or "CONTINUE", finished and UIKit.GREEN or ORANGE, {
				Size = UDim2.fromScale(0.8, 0.12),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.7),
				Parent = card,
			})
			select.Activated:Connect(function()
				if finished then
					playSlot(index)
				else
					openCreator(index)
				end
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
				if applyReply(call("DeleteSlot", index)) then
					CreatorUI.Forget(index)
				end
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
				openCreator(index)
			end)
		end
	end
end

local function enterGame()
	gui.Enabled = false
	blur.Enabled = false
	hud.Enabled = true
	refreshHud()
end

function playSlot(index)
	if state.Busy then
		return
	end
	state.Busy = true
	local reply = call("Play", index)
	state.Busy = false
	if applyReply(reply) then
		enterGame()
		toast("Welcome to the " .. reply.Place, ORANGE)
	end
end

function openCreator(index)
	background.Visible = false
	blur.Enabled = false
	CreatorUI.Open(index, {
		-- Sends a request and remembers the new slots. Gives back the reply, or nil if it failed.
		Call = function(action, ...)
			local reply = call(action, ...)
			return applyReply(reply) and reply or nil
		end,
		Toast = toast,
		GetSlot = function(slotIndex)
			return state.Slots[tostring(slotIndex)]
		end,
		Exit = function()
			background.Visible = true
			blur.Enabled = true
			renderSlots()
		end,
		Play = function(reply)
			background.Visible = true
			enterGame()
			toast("Welcome to the " .. reply.Place, ORANGE)
		end,
	})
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

showScreen(nil)
print("[KAGE] Menu ready")
