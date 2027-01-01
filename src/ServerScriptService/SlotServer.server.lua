-- SlotServer (Script, ServerScriptService)
-- Save slots: make a slot (pick Shinobi or Akatsuki), spin its Special, finish the character
-- creator, play it, delete it.
-- Players don't spawn until they pick a slot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterPlayer = game:GetService("StarterPlayer")
local Workspace = game:GetService("Workspace")

local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))
local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local SpecialConfig = require(ReplicatedStorage:WaitForChild("SpecialConfig"))
local CreatorConfig = require(ReplicatedStorage:WaitForChild("CreatorConfig"))
local CharacterBuilder = require(ReplicatedStorage:WaitForChild("CharacterBuilder"))
local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))
local Progress = require(ServerScriptService:WaitForChild("Progress"))

Players.CharacterAutoLoads = false -- you spawn when you press PLAY on a slot

-- Everyone spawns as this plain R6 body instead of their Roblox avatar, then gets their own look
if not StarterPlayer:FindFirstChild("StarterCharacter") then
	CharacterBuilder.BuildRig("StarterCharacter").Parent = StarterPlayer
end

local remotes = ReplicatedStorage:WaitForChild("KageRemotes")
local request = Instance.new("RemoteFunction")
request.Name = "Request"
request.Parent = remotes

local ANNOUNCE = { Legendary = true, Mythical = true }

local activeSlot = {} -- [Player] = slot index (number) they're playing
local lastSpin = {} -- [Player] = os.clock()
local ownsExtraSlots = {} -- [Player] = true/false

local function fail(message)
	return { Ok = false, Message = message }
end

---------------------------------------------------------------------
-- SLOTS
---------------------------------------------------------------------
local function maxSlots(player)
	if ownsExtraSlots[player] then
		return KageConfig.FreeSlots + KageConfig.ExtraSlots
	end
	return KageConfig.FreeSlots
end

local function validIndex(player, index)
	return type(index) == "number" and index == math.floor(index) and index >= 1 and index <= maxSlots(player)
end

local function effectsOf(specialName)
	local special = SpecialConfig.GetSpecial(specialName)
	return special and special.Effects or {}
end

-- How many chakra natures this Special lets you pick
local function natureCount(specialName)
	return math.clamp(effectsOf(specialName).ChakraNatures or KageConfig.BaseNatures, 1, #KageConfig.ChakraNatures)
end

-- Checks the elements a player picked. Returns a clean list, or nil and what's wrong.
local function checkNatures(slot, picked)
	local wanted = natureCount(slot.Special)
	local clean = {}
	if type(picked) == "table" then
		for _, nature in KageConfig.ChakraNatures do
			if table.find(picked, nature.Name) then
				table.insert(clean, nature.Name)
			end
		end
	end
	if #clean ~= wanted then
		return nil, ("Pick %d element%s"):format(wanted, wanted == 1 and "" or "s")
	end
	return clean
end

local function rollSpecial()
	local total = 0
	for _, rarity in SpecialConfig.Rarities do
		total += rarity.Chance
	end
	local roll = math.random() * total
	local landed = SpecialConfig.Rarities[1]
	for _, rarity in SpecialConfig.Rarities do
		roll -= rarity.Chance
		if roll <= 0 then
			landed = rarity
			break
		end
	end
	local options = {}
	for _, special in SpecialConfig.Specials do
		if special.Rarity == landed.Name then
			table.insert(options, special)
		end
	end
	if #options == 0 then
		return SpecialConfig.Specials[1], landed
	end
	return options[math.random(#options)], landed
end

local function slotsReply(player)
	local data = PlayerData.Get(player)
	return {
		Ok = data ~= nil,
		Slots = data and data.Slots or {},
		MaxSlots = maxSlots(player),
		ActiveSlot = activeSlot[player],
	}
end

---------------------------------------------------------------------
-- PLAYING A SLOT
---------------------------------------------------------------------
-- Copies the slot's powers onto the player as attributes, so every other script can read them
local function applySlot(player, slot)
	local effects = effectsOf(slot.Special)
	local clan = CreatorConfig.GetClan(slot.Clan)
	local clanEffects = clan and clan.Effects or {}
	local special = SpecialConfig.GetSpecial(slot.Special)
	player:SetAttribute("Faction", slot.Faction)
	player:SetAttribute("Special", slot.Special)
	player:SetAttribute("SpecialRarity", special and special.Rarity or "Common")
	player:SetAttribute("Clan", slot.Clan)
	player:SetAttribute("ClanAbilities", table.concat(clanEffects.Abilities or {}, ","))
	player:SetAttribute("Natures", table.concat(slot.Natures or {}, ","))
	Progress.Start(player, slot)
	player:SetAttribute(
		"MaxChakra",
		KageConfig.BaseChakra + (effects.MaxChakra or 0) + (clanEffects.MaxChakra or 0) + Progress.BonusChakra(slot)
	)
	player:SetAttribute("ChakraRegen", KageConfig.BaseChakraRegen * (effects.ChakraRegen or 1))
	player:SetAttribute("Intelligence", clanEffects.Intelligence or 0)
	player:SetAttribute("NinjutsuDamage", (effects.NinjutsuDamage or 1) * (clanEffects.NinjutsuDamage or 1))
	player:SetAttribute("TaijutsuDamage", clanEffects.TaijutsuDamage or 1)
	player:SetAttribute("GenjutsuPower", clanEffects.GenjutsuPower or 1)
	player:SetAttribute("SenjutsuPower", clanEffects.SenjutsuPower or 1)
	player:SetAttribute("InnerGates", effects.InnerGates or 0)
	player:SetAttribute("Genjutsu", effects.Genjutsu or 0)
	player:SetAttribute("SixPaths", effects.SixPaths == true)
	player:SetAttribute("Sealing", math.max(effects.Sealing or 0, clanEffects.Sealing or 0))
	player:SetAttribute("Revive", effects.Revive == true)
	player:SetAttribute("Jinchuriki", effects.Jinchuriki == true)
end

local function clearSlot(player)
	for _, name in {
		"Faction",
		"Special",
		"SpecialRarity",
		"Clan",
		"ClanAbilities",
		"Natures",
		"MaxChakra",
		"ChakraRegen",
		"Intelligence",
		"NinjutsuDamage",
		"TaijutsuDamage",
		"GenjutsuPower",
		"SenjutsuPower",
		"InnerGates",
		"Genjutsu",
		"SixPaths",
		"Sealing",
		"Revive",
		"Jinchuriki",
	} do
		player:SetAttribute(name, nil)
	end
	for _, name in Progress.Attributes do
		player:SetAttribute(name, nil)
	end
	player:SetAttribute("Slot", nil)
end

local function leaveSlot(player)
	activeSlot[player] = nil
	clearSlot(player)
	if player.Character then
		player.Character:Destroy()
		player.Character = nil
	end
end

---------------------------------------------------------------------
-- SPAWNING
---------------------------------------------------------------------
-- A plain platform with a sign, used until the map has a part with the side's SpawnName
local function makePlaceholder(faction)
	local platform = Instance.new("Part")
	platform.Name = faction.SpawnName
	platform.Size = Vector3.new(160, 4, 160)
	platform.Position = faction.SpawnPosition
	platform.Anchored = true
	platform.Color = faction.Color:Lerp(Color3.fromRGB(70, 70, 76), 0.8)
	platform.Material = Enum.Material.Slate
	platform.TopSurface = Enum.SurfaceType.Smooth

	local sign = Instance.new("Part")
	sign.Name = "Sign"
	sign.Size = Vector3.new(28, 10, 1)
	sign.Position = faction.SpawnPosition + Vector3.new(0, 9, -30)
	sign.Anchored = true
	sign.Color = Color3.fromRGB(30, 28, 34)
	sign.Parent = platform
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.CanvasSize = Vector2.new(840, 300)
	gui.Parent = sign
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = faction.Color
	text.Font = Enum.Font.Bangers
	text.TextSize = 90
	text.Text = faction.PlaceName:upper()
	text.Parent = gui

	platform.Parent = Workspace
	warn(("[KAGE] No part named %s in Workspace, so I made a plain platform for the %s."):format(faction.SpawnName, faction.PlaceName))
	return platform
end

local function spawnPointFor(factionName)
	local faction = KageConfig.GetFaction(factionName) or KageConfig.Factions[1]
	local point = Workspace:FindFirstChild(faction.SpawnName, true)
	if point and not point:IsA("BasePart") then
		point = point:FindFirstChildWhichIsA("BasePart", true) -- a model or folder: use a part inside it
	end
	return point or makePlaceholder(faction)
end

local function spawnPlayer(player)
	local slot = PlayerData.GetSlot(player, activeSlot[player])
	if not slot then
		return
	end
	local point = spawnPointFor(slot.Faction)
	if Workspace.StreamingEnabled then
		pcall(function()
			player:RequestStreamAroundAsync(point.Position, 5)
		end)
	end
	player:LoadCharacter()
	local character = player.Character
	if character and activeSlot[player] then
		local spread = Vector3.new(math.random(-4, 4), point.Size.Y / 2 + 5, math.random(-4, 4))
		character:PivotTo(CFrame.new(point.Position + spread))
	end
end

local function onCharacterAdded(player, character)
	local maxChakra = player:GetAttribute("MaxChakra") or KageConfig.BaseChakra
	character:SetAttribute("Chakra", maxChakra)
	local slotIndex = activeSlot[player]
	local slot = slotIndex and PlayerData.GetSlot(player, slotIndex)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	humanoid.MaxHealth = CombatConfig.MaxHealth(slot and slot.Level)
	humanoid.Health = humanoid.MaxHealth
	if slot and slot.Look then
		CharacterBuilder.Dress(character, slot.Look)
		local clan = CreatorConfig.GetClan(slot.Clan)
		local size = clan and clan.Effects.Size or 1
		if size ~= 1 then
			character:ScaleTo(size)
		end
	end
	humanoid.Died:Connect(function()
		task.wait(5)
		-- Respawn only if they're still playing the same slot
		if player.Parent == Players and activeSlot[player] == slotIndex and player.Character == character then
			spawnPlayer(player)
		end
	end)
end

---------------------------------------------------------------------
-- REQUESTS
---------------------------------------------------------------------
local actions = {}

function actions.GetSlots(player)
	PlayerData.WaitFor(player)
	return slotsReply(player)
end

function actions.CreateSlot(player, index, factionName)
	if not PlayerData.Get(player) then
		return fail("Still loading, try again")
	end
	if not validIndex(player, index) then
		return fail("You don't have that slot")
	end
	if PlayerData.GetSlot(player, index) then
		return fail("That slot is already used")
	end
	if type(factionName) ~= "string" or not KageConfig.GetFaction(factionName) then
		return fail("Pick Shinobi or Akatsuki")
	end
	local slot = {
		Faction = factionName,
		Special = "None",
		Spins = KageConfig.StartingSpins,
		Natures = {},
		Finished = false,
		Created = os.time(),
	}
	PlayerData.SetSlot(player, index, slot)
	return slotsReply(player)
end

-- Going back in the creator to change sides
function actions.ChangeSide(player, index, factionName)
	local slot = validIndex(player, index) and PlayerData.GetSlot(player, index)
	if not slot or slot.Finished then
		return fail("You can't change sides on this slot")
	end
	if type(factionName) ~= "string" or not KageConfig.GetFaction(factionName) then
		return fail("Pick Shinobi or Akatsuki")
	end
	slot.Faction = factionName
	PlayerData.MarkDirty(player)
	return slotsReply(player)
end

function actions.Spin(player, index)
	if not validIndex(player, index) then
		return fail("You don't have that slot")
	end
	local slot = PlayerData.GetSlot(player, index)
	if not slot then
		return fail("Make this slot first")
	end
	if slot.Finished then
		return fail("This character is already finished")
	end
	local now = os.clock()
	if lastSpin[player] and now - lastSpin[player] < KageConfig.SpinCooldown then
		return fail("Slow down!")
	end
	if (slot.Spins or 0) <= 0 then
		return fail("No spins left on this slot")
	end
	lastSpin[player] = now

	local special, rarity = rollSpecial()
	slot.Spins -= 1
	slot.Special = special.Name
	PlayerData.MarkDirty(player)

	if ANNOUNCE[rarity.Name] then
		task.delay(3.5, function() -- after their spin animation ends
			PlayerData.NotifyAll(
				("%s rolled %s (%s)!"):format(player.DisplayName, special.Name, rarity.Name),
				rarity.Color
			)
		end)
	end
	local reply = slotsReply(player)
	reply.Special = special.Name
	reply.Rarity = rarity.Name
	return reply
end

function actions.DeleteSlot(player, index)
	if not validIndex(player, index) or not PlayerData.GetSlot(player, index) then
		return fail("Nothing to delete")
	end
	if activeSlot[player] == index then
		leaveSlot(player)
	end
	PlayerData.SetSlot(player, index, nil)
	PlayerData.SaveNow(player)
	local reply = slotsReply(player)
	reply.Message = "Slot " .. index .. " deleted"
	return reply
end

-- The last button of the creator: checks every pick, saves the character and spawns it
function actions.Finish(player, index, build)
	local slot = validIndex(player, index) and PlayerData.GetSlot(player, index)
	if not slot then
		return fail("Make this slot first")
	end
	if slot.Finished then
		return fail("This character is already finished")
	end
	if type(build) ~= "table" then
		return fail("Your character is missing")
	end
	local look, lookProblem = CharacterBuilder.CheckLook(build.Look)
	if not look then
		return fail(lookProblem)
	end
	if type(build.Clan) ~= "string" or not CreatorConfig.GetClan(build.Clan) then
		return fail("Pick a clan")
	end
	local natures, natureProblem = checkNatures(slot, build.Natures)
	if not natures then
		return fail(natureProblem)
	end
	slot.Look = look
	slot.Clan = build.Clan
	slot.Natures = natures
	slot.Finished = true
	PlayerData.MarkDirty(player)
	task.spawn(PlayerData.SaveNow, player)
	return actions.Play(player, index)
end

function actions.Play(player, index)
	if not validIndex(player, index) then
		return fail("You don't have that slot")
	end
	local slot = PlayerData.GetSlot(player, index)
	if not slot then
		return fail("Make this slot first")
	end
	if not slot.Finished then
		return fail("Finish this character first")
	end
	if activeSlot[player] then
		leaveSlot(player)
	end
	activeSlot[player] = index
	applySlot(player, slot)
	player:SetAttribute("Slot", index)
	spawnPlayer(player)
	local reply = slotsReply(player)
	reply.Place = (KageConfig.GetFaction(slot.Faction) or KageConfig.Factions[1]).PlaceName
	return reply
end

function actions.LeaveSlot(player)
	leaveSlot(player)
	return slotsReply(player)
end

request.OnServerInvoke = function(player, action, ...)
	local handler = type(action) == "string" and actions[action]
	if not handler then
		return fail("Unknown request")
	end
	local ok, result = pcall(handler, player, ...)
	if not ok then
		warn("[Slots] " .. tostring(action) .. " errored: " .. tostring(result))
		return fail("Something went wrong")
	end
	return result
end

---------------------------------------------------------------------
-- PLAYERS
---------------------------------------------------------------------
local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	-- In Studio a character can spawn before this script runs: remove it until they pick a slot
	if player.Character and not activeSlot[player] then
		player.Character:Destroy()
		player.Character = nil
	end
	if KageConfig.ExtraSlotsPassId ~= 0 then
		local ok, owns = pcall(
			MarketplaceService.UserOwnsGamePassAsync,
			MarketplaceService,
			player.UserId,
			KageConfig.ExtraSlotsPassId
		)
		ownsExtraSlots[player] = ok and owns or false
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	activeSlot[player] = nil
	lastSpin[player] = nil
	ownsExtraSlots[player] = nil
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased and passId == KageConfig.ExtraSlotsPassId and passId ~= 0 then
		ownsExtraSlots[player] = true
		PlayerData.Notify(player, "+" .. KageConfig.ExtraSlots .. " slots unlocked!", Color3.fromRGB(120, 255, 160))
	end
end)

-- Chakra recharges over time
task.spawn(function()
	while true do
		local dt = task.wait(0.1)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				local maxChakra = player:GetAttribute("MaxChakra") or 0
				local chakra = character:GetAttribute("Chakra") or 0
				if chakra < maxChakra then
					local regen = player:GetAttribute("ChakraRegen") or KageConfig.BaseChakraRegen
					character:SetAttribute("Chakra", math.min(maxChakra, chakra + regen * dt))
				end
			end
		end
	end
end)
