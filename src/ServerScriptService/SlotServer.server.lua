-- SlotServer (Script, ServerScriptService)
-- Save slots: make a slot (pick Shinobi or Akatsuki), spin its Special, play it, delete it.
-- Players don't spawn until they pick a slot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")

local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))
local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local SpecialConfig = require(ReplicatedStorage:WaitForChild("SpecialConfig"))

Players.CharacterAutoLoads = false -- you spawn when you press PLAY on a slot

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

-- Gives the slot the right number of chakra natures for its Special.
-- Natures you already have are kept; new ones are picked at random.
local function fixNatures(slot)
	local wanted = math.clamp(effectsOf(slot.Special).ChakraNatures or KageConfig.BaseNatures, 1, #KageConfig.ChakraNatures)
	local natures = {}
	for _, name in slot.Natures or {} do
		if #natures < wanted and KageConfig.GetNature(name) and not table.find(natures, name) then
			table.insert(natures, name)
		end
	end
	local pool = {}
	for _, nature in KageConfig.ChakraNatures do
		if not table.find(natures, nature.Name) then
			table.insert(pool, nature.Name)
		end
	end
	while #natures < wanted and #pool > 0 do
		table.insert(natures, table.remove(pool, math.random(#pool)))
	end
	slot.Natures = natures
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
	local special = SpecialConfig.GetSpecial(slot.Special)
	player:SetAttribute("Faction", slot.Faction)
	player:SetAttribute("Special", slot.Special)
	player:SetAttribute("SpecialRarity", special and special.Rarity or "Common")
	player:SetAttribute("Natures", table.concat(slot.Natures or {}, ","))
	player:SetAttribute("MaxChakra", KageConfig.BaseChakra + (effects.MaxChakra or 0))
	player:SetAttribute("ChakraRegen", KageConfig.BaseChakraRegen * (effects.ChakraRegen or 1))
	player:SetAttribute("NinjutsuDamage", effects.NinjutsuDamage or 1)
	player:SetAttribute("InnerGates", effects.InnerGates or 0)
	player:SetAttribute("Genjutsu", effects.Genjutsu or 0)
	player:SetAttribute("SixPaths", effects.SixPaths == true)
	player:SetAttribute("Sealing", effects.Sealing or 0)
	player:SetAttribute("Revive", effects.Revive == true)
	player:SetAttribute("Jinchuriki", effects.Jinchuriki == true)
end

local function clearSlot(player)
	for _, name in {
		"Faction",
		"Special",
		"SpecialRarity",
		"Natures",
		"MaxChakra",
		"ChakraRegen",
		"NinjutsuDamage",
		"InnerGates",
		"Genjutsu",
		"SixPaths",
		"Sealing",
		"Revive",
		"Jinchuriki",
	} do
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

local function onCharacterAdded(player, character)
	local maxChakra = player:GetAttribute("MaxChakra") or KageConfig.BaseChakra
	character:SetAttribute("Chakra", maxChakra)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local slotIndex = activeSlot[player]
	humanoid.Died:Connect(function()
		task.wait(5)
		-- Respawn only if they're still playing the same slot
		if player.Parent == Players and activeSlot[player] == slotIndex and player.Character == character then
			player:LoadCharacter()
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
		Created = os.time(),
	}
	fixNatures(slot)
	PlayerData.SetSlot(player, index, slot)
	local reply = slotsReply(player)
	reply.Message = "Slot " .. index .. " created: " .. factionName
	return reply
end

function actions.Spin(player, index)
	if not validIndex(player, index) then
		return fail("You don't have that slot")
	end
	local slot = PlayerData.GetSlot(player, index)
	if not slot then
		return fail("Make this slot first")
	end
	if activeSlot[player] == index then
		return fail("Leave the game to spin this slot")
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
	fixNatures(slot)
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

function actions.Play(player, index)
	if not validIndex(player, index) then
		return fail("You don't have that slot")
	end
	local slot = PlayerData.GetSlot(player, index)
	if not slot then
		return fail("Make this slot first")
	end
	if activeSlot[player] then
		leaveSlot(player)
	end
	activeSlot[player] = index
	applySlot(player, slot)
	player:SetAttribute("Slot", index)
	player:LoadCharacter()
	return { Ok = true }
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
