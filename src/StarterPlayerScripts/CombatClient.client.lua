-- CombatClient (LocalScript, StarterPlayerScripts)
-- Controls and the fighting part of the screen.
--   Click: punch (hold to keep going)   F: block   Q: dash   R: hold to charge chakra   1-9, 0: jutsu
-- On phones there are buttons for everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))
local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local SimpleAnimate = require(ReplicatedStorage:WaitForChild("SimpleAnimate"))
local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Effects = require(script.Parent:WaitForChild("CombatEffects"))
local remote = ReplicatedStorage:WaitForChild("KageRemotes"):WaitForChild("Combat")

local make, corner, stroke, label = UIKit.make, UIKit.corner, UIKit.stroke, UIKit.label
local PUNCH = CombatConfig.Punch
local ON_PHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- Our own health bar replaces Roblox's
task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Health, false) then
			break
		end
		task.wait(0.5)
	end
end)

---------------------------------------------------------------------
-- ME
---------------------------------------------------------------------
local held = { Punch = false, Block = false, Charge = false }
local nextPunch, nextDash, combo, lastPunch = 0, 0, 0, 0
local cooldownEnds = {} -- [jutsu name] = os.clock()

-- My character, root and humanoid while I'm playing and alive
local function me()
	local character = player.Character
	if not character or not player:GetAttribute("Slot") then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return character, root, humanoid
	end
	return nil
end

-- The closest one to fight within range that the camera is looking at
local function nearestTarget(root, range)
	local look = Workspace.CurrentCamera.CFrame.LookVector
	local best, bestScore
	local function check(model)
		local targetRoot = model and model:FindFirstChild("HumanoidRootPart")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if not targetRoot or not humanoid or humanoid.Health <= 0 then
			return
		end
		local path = targetRoot.Position - root.Position
		local distance = path.Magnitude
		if distance > range or distance < 0.1 or path.Unit:Dot(look) < 0.1 then
			return
		end
		local score = distance * (1.6 - path.Unit:Dot(look))
		if not best or score < bestScore then
			best, bestScore = targetRoot, score
		end
	end
	local enemies = Workspace:FindFirstChild("KageEnemies")
	for _, model in enemies and enemies:GetChildren() or {} do
		check(model)
	end
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("Faction") ~= player:GetAttribute("Faction") then
			check(other.Character)
		end
	end
	return best
end

local function turnTo(root, position)
	local flat = Vector3.new(position.X, root.Position.Y, position.Z)
	if (flat - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, flat)
	end
end

-- Where a jutsu should go: the mouse, or the nearest enemy on phones and controllers
local function aimPosition(character, root)
	local camera = Workspace.CurrentCamera
	local kind = UserInputService:GetLastInputType()
	if kind == Enum.UserInputType.Touch or kind.Name:sub(1, 7) == "Gamepad" then
		local target = nearestTarget(root, 90)
		return target and target.Position or root.Position + camera.CFrame.LookVector * Vector3.new(60, 0, 60)
	end
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, Workspace:FindFirstChild("KageEffects") }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	return hit and hit.Position or ray.Origin + ray.Direction * 300
end

---------------------------------------------------------------------
-- MOVES
---------------------------------------------------------------------
local function punch()
	local character, root = me()
	local now = os.clock()
	if not character or now < nextPunch or held.Block then
		return
	end
	if now - lastPunch > PUNCH.ComboReset then
		combo = 0
	end
	combo = combo % #PUNCH.Damage + 1
	lastPunch = now
	nextPunch = now + (combo == #PUNCH.Damage and PUNCH.FinishDelay or PUNCH.Delay)
	local target = nearestTarget(root, PUNCH.Range + 4)
	if target then
		turnTo(root, target.Position)
	end
	remote:FireServer("Punch", root.CFrame.LookVector)
	Effects.Pose(character, "Punch" .. combo)
end

local function dash()
	local character, root, humanoid = me()
	local now = os.clock()
	if not character or now < nextDash or humanoid.WalkSpeed <= 2 then
		return
	end
	nextDash = now + CombatConfig.Dash.Cooldown
	remote:FireServer("Dash")
	Effects.Pose(character, "Dash")
	local direction = humanoid.MoveDirection.Magnitude > 0.1 and humanoid.MoveDirection.Unit or root.CFrame.LookVector
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.MaxForce = math.huge
	push.VectorVelocity = direction * CombatConfig.Dash.Speed
	push.Parent = attachment
	task.delay(CombatConfig.Dash.Time, function()
		attachment:Destroy()
		if root.Parent then
			root.AssemblyLinearVelocity *= Vector3.new(0.35, 1, 0.35)
		end
	end)
end

local function setHeld(name, on)
	if held[name] == on then
		return
	end
	if on and not me() then
		return
	end
	held[name] = on
	if name ~= "Punch" then
		remote:FireServer(name, on)
	end
end

local function useJutsu(jutsu)
	local character, root = me()
	if not jutsu or not character then
		return
	end
	if (player:GetAttribute("Level") or 1) < jutsu.Level then
		Effects.Text(root.Position, "LEVEL " .. jutsu.Level .. " NEEDED", UIKit.GREY)
		return
	end
	if os.clock() < (cooldownEnds[jutsu.Name] or 0) then
		return
	end
	if (character:GetAttribute("Chakra") or 0) < jutsu.Chakra then
		Effects.Text(root.Position, "NOT ENOUGH CHAKRA", Color3.fromRGB(90, 170, 255))
		return
	end
	local aim = aimPosition(character, root)
	turnTo(root, aim)
	remote:FireServer("Jutsu", jutsu.Name, aim)
end

---------------------------------------------------------------------
-- SCREEN
---------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "KageCombat",
	ResetOnSpawn = false,
	Enabled = false,
	DisplayOrder = 2,
	Parent = playerGui,
})

local CELL = ON_PHONE and 52 or 72
local bar = make("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.fromOffset(CELL * 5 + 24, CELL * 2 + 6),
	Parent = gui,
}, {
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(CELL, CELL),
		CellPadding = UDim2.fromOffset(6, 6),
		FillDirectionMaxCells = 5,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local cells = {} -- { Jutsu, Button, Shade, Time }

local function drawJutsu()
	for _, cell in cells do
		cell.Button:Destroy()
	end
	cells = {}
	local level = player:GetAttribute("Level") or 1
	for i, jutsu in CombatConfig.JutsuFor(player:GetAttribute("Natures")) do
		local nature = KageConfig.GetNature(jutsu.Nature)
		local open = level >= jutsu.Level
		local cell = make("TextButton", {
			Text = "",
			AutoButtonColor = open,
			BackgroundColor3 = nature.Color:Lerp(UIKit.PANEL, open and 0.55 or 0.9),
			BackgroundTransparency = 0.1,
			LayoutOrder = i,
			ClipsDescendants = true,
			Parent = bar,
		}, { corner(10), stroke(open and nature.Color or UIKit.BUTTON_GREY, 2) })
		label({
			Text = jutsu.Name,
			TextWrapped = true,
			TextColor3 = open and UIKit.WHITE or UIKit.GREY,
			Size = UDim2.fromScale(0.9, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.52),
			Parent = cell,
		})
		if not ON_PHONE and i <= 10 then
			label({
				Text = tostring(i % 10),
				TextColor3 = UIKit.WHITE,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.fromScale(0.3, 0.22),
				Position = UDim2.fromScale(0.08, 0.04),
				Parent = cell,
			})
		end
		label({
			Text = open and jutsu.Chakra .. " CP" or "Lv " .. jutsu.Level,
			TextColor3 = open and Color3.fromRGB(150, 205, 255) or UIKit.GREY,
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.fromScale(0.6, 0.19),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(0.93, 0.97),
			Parent = cell,
		})
		-- Dark cover that shrinks while it's on cooldown
		local shade = make("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromScale(1, 0),
			ZIndex = 3,
			Parent = cell,
		})
		local timeLeft = label({
			Text = "",
			Size = UDim2.fromScale(0.6, 0.45),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			ZIndex = 4,
			Parent = cell,
		})
		cell.Activated:Connect(function()
			useJutsu(jutsu)
		end)
		table.insert(cells, { Jutsu = jutsu, Button = cell, Shade = shade, Time = timeLeft })
	end
end
player:GetAttributeChangedSignal("Natures"):Connect(drawJutsu)
player:GetAttributeChangedSignal("Level"):Connect(drawJutsu)

-- Mission box under the MENU button
local mission = make("Frame", {
	BackgroundColor3 = UIKit.DARK,
	BackgroundTransparency = 0.3,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 106),
	Size = ON_PHONE and UDim2.fromOffset(180, 52) or UDim2.fromOffset(240, 66),
	Parent = gui,
}, { corner(8) })
label({
	Text = "MISSION",
	TextColor3 = UIKit.ORANGE,
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.fromScale(0.5, 0.24),
	Position = UDim2.fromScale(0.05, 0.08),
	Parent = mission,
})
local missionXP = label({
	Text = "",
	TextColor3 = Color3.fromRGB(255, 205, 90),
	TextXAlignment = Enum.TextXAlignment.Right,
	Size = UDim2.fromScale(0.4, 0.24),
	Position = UDim2.fromScale(0.55, 0.08),
	Parent = mission,
})
local missionText = label({
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	Size = UDim2.fromScale(0.9, 0.3),
	Position = UDim2.fromScale(0.05, 0.37),
	Parent = mission,
})
local missionBack = make("Frame", {
	BackgroundColor3 = UIKit.BUTTON_GREY,
	BorderSizePixel = 0,
	Size = UDim2.fromScale(0.9, 0.1),
	Position = UDim2.fromScale(0.05, 0.8),
	Parent = mission,
}, { corner(4) })
local missionFill = make("Frame", {
	BackgroundColor3 = UIKit.GREEN,
	BorderSizePixel = 0,
	Size = UDim2.fromScale(0, 1),
	Parent = missionBack,
}, { corner(4) })

local function drawMission()
	local text = player:GetAttribute("MissionText")
	mission.Visible = text ~= nil
	if text then
		local count, goal = player:GetAttribute("MissionCount") or 0, player:GetAttribute("MissionGoal") or 1
		missionText.Text = ("%s  %d/%d"):format(text, count, goal)
		missionXP.Text = ("+%d XP"):format(player:GetAttribute("MissionXP") or 0)
		missionFill.Size = UDim2.fromScale(math.clamp(count / goal, 0, 1), 1)
	end
end
for _, name in { "MissionText", "MissionCount", "MissionGoal", "MissionXP" } do
	player:GetAttributeChangedSignal(name):Connect(drawMission)
end

-- Shows the keys for a while the first time you play
local hint = not ON_PHONE
	and label({
		Text = "CLICK punch    F block    Q dash    hold R chakra    1 2 3 jutsu",
		TextStrokeTransparency = 0.4,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -CELL - 32),
		Size = UDim2.fromOffset(560, 20),
		Parent = gui,
	})

---------------------------------------------------------------------
-- PHONE BUTTONS (next to Roblox's jump button)
---------------------------------------------------------------------
local function phoneButton(text, color, x, y, size, pressed, released)
	local round = make("TextButton", {
		Text = text,
		Font = UIKit.UI_FONT,
		TextSize = 13,
		TextColor3 = UIKit.WHITE,
		BackgroundColor3 = color,
		BackgroundTransparency = 0.3,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, x, 1, y),
		Size = UDim2.fromOffset(size, size),
		Parent = gui,
	}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), stroke(UIKit.WHITE, 1.5) })
	round.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			pressed()
			if released then
				local ended
				ended = input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						ended:Disconnect()
						released()
					end
				end)
			end
		end
	end)
end
local function holdButton(name)
	return function()
		setHeld(name, true)
	end, function()
		setHeld(name, false)
	end
end
if ON_PHONE then
	phoneButton("PUNCH", UIKit.ORANGE, -150, -60, 70, holdButton("Punch"))
	phoneButton("DASH", UIKit.BUTTON_GREY, -150, -134, 56, dash)
	phoneButton("BLOCK", UIKit.BUTTON_GREY, -84, -150, 56, holdButton("Block"))
	phoneButton("CHAKRA", Color3.fromRGB(60, 150, 255), -24 - 14, -204, 56, holdButton("Charge"))
end

---------------------------------------------------------------------
-- KEYS
---------------------------------------------------------------------
local NUMBERS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Zero" }

UserInputService.InputBegan:Connect(function(input, used)
	if used then -- typing in chat or clicking a button
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		setHeld("Punch", true)
	elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL2 then
		setHeld("Block", true)
	elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonY then
		setHeld("Charge", true)
	elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
		dash()
	else
		local number = table.find(NUMBERS, input.KeyCode.Name)
		if number and cells[number] then
			useJutsu(cells[number].Jutsu)
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		setHeld("Punch", false)
	elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonL2 then
		setHeld("Block", false)
	elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonY then
		setHeld("Charge", false)
	end
end)

---------------------------------------------------------------------
-- FROM THE SERVER
---------------------------------------------------------------------
local fromServer = {}

function fromServer.Pose(character, name)
	-- My own punches and dashes already played when I pressed the button
	if character == player.Character and (name:sub(1, 5) == "Punch" or name == "Dash") then
		return
	end
	Effects.Pose(character, name)
end

function fromServer.Push(velocity)
	local _, root = me()
	if root then
		root.AssemblyLinearVelocity = velocity
	end
end

function fromServer.Used(name)
	local jutsu = CombatConfig.GetJutsu(name)
	if jutsu then
		cooldownEnds[name] = os.clock() + jutsu.Cooldown
	end
end

remote.OnClientEvent:Connect(function(kind, ...)
	local handler = fromServer[kind] or Effects[kind]
	if handler then
		handler(...)
	end
end)

---------------------------------------------------------------------
-- EVERY FRAME
---------------------------------------------------------------------
local playedFor = 0
RunService.RenderStepped:Connect(function(dt)
	local playing = player:GetAttribute("Slot") ~= nil
	gui.Enabled = playing
	if not playing then
		return
	end
	playedFor += dt
	if hint and playedFor > 25 then
		hint:Destroy()
		hint = nil
	end
	if held.Punch then
		punch()
	end
	if hint then -- right above the jutsu, which can be 1 or 2 rows
		hint.Position = UDim2.new(0.5, 0, 1, -20 - (CELL + 6) * math.ceil(#cells / 5))
	end
	local now = os.clock()
	local chakra = player.Character and player.Character:GetAttribute("Chakra") or 0
	for _, cell in cells do
		local left = (cooldownEnds[cell.Jutsu.Name] or 0) - now
		if left > 0 then
			cell.Shade.Size = UDim2.fromScale(1, math.clamp(left / cell.Jutsu.Cooldown, 0, 1))
			cell.Time.Text = left < 1 and ("%.1f"):format(left) or tostring(math.ceil(left))
		else
			cell.Shade.Size = UDim2.fromScale(1, 0)
			cell.Time.Text = ""
		end
		cell.Button.BackgroundTransparency = chakra >= cell.Jutsu.Chakra and 0.1 or 0.55
	end
end)

local function onCharacter(character)
	held.Punch, held.Block, held.Charge = false, false, false
	cooldownEnds = {}
	-- Roblox normally adds the Animate script. If it didn't, use our own walking animations.
	task.delay(3, function()
		if character.Parent and not character:FindFirstChild("Animate") then
			SimpleAnimate.Start(character)
		end
	end)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
drawJutsu()
drawMission()
print("[KAGE] Combat ready")
