-- Progress (ModuleScript, ServerScriptService)
-- XP, levels and missions. Everything is saved inside the slot: Level, XP, Mission, MissionCount.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))
local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))

local Progress = {}

local GOLD = Color3.fromRGB(255, 205, 90)

-- Attributes this script puts on the player (SlotServer clears them when you leave the slot)
Progress.Attributes = { "Level", "XP", "XPNeeded", "MissionText", "MissionCount", "MissionGoal", "MissionXP" }

local function currentSlot(player)
	local index = player:GetAttribute("Slot")
	return index and PlayerData.GetSlot(player, index) or nil
end

local function show(player, slot)
	local mission = CombatConfig.GetMission(slot.Faction, slot.Mission)
	player:SetAttribute("Level", slot.Level)
	player:SetAttribute("XP", slot.XP)
	player:SetAttribute("XPNeeded", CombatConfig.XPNeeded(slot.Level))
	player:SetAttribute("MissionText", mission.Text)
	player:SetAttribute("MissionCount", slot.MissionCount)
	player:SetAttribute("MissionGoal", mission.Count)
	player:SetAttribute("MissionXP", mission.XP)
end

-- Called when a slot is played. Slots from before levels existed start at level 1.
function Progress.Start(player, slot)
	slot.Level = math.clamp(slot.Level or 1, 1, CombatConfig.MaxLevel)
	slot.XP = slot.XP or 0
	slot.Mission = slot.Mission or 1
	slot.MissionCount = slot.MissionCount or 0
	show(player, slot)
end

function Progress.BonusChakra(slot)
	return CombatConfig.ChakraPerLevel * ((slot.Level or 1) - 1)
end

local function levelUp(player, slot, gained)
	player:SetAttribute("MaxChakra", (player:GetAttribute("MaxChakra") or 0) + CombatConfig.ChakraPerLevel * gained)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.MaxHealth = CombatConfig.MaxHealth(slot.Level)
		humanoid.Health = humanoid.MaxHealth
		character:SetAttribute("Chakra", player:GetAttribute("MaxChakra"))
	end
	PlayerData.Notify(player, "LEVEL UP! You're level " .. slot.Level, GOLD)
	for _, jutsu in CombatConfig.JutsuFor(player:GetAttribute("Natures")) do
		if jutsu.Level > slot.Level - gained and jutsu.Level <= slot.Level then
			PlayerData.Notify(player, "New jutsu: " .. jutsu.Name, GOLD)
		end
	end
end

function Progress.GiveXP(player, amount)
	local slot = currentSlot(player)
	if not slot or not slot.Level then
		return
	end
	if slot.Level >= CombatConfig.MaxLevel then
		return
	end
	slot.XP += amount
	local gained = 0
	while slot.Level < CombatConfig.MaxLevel and slot.XP >= CombatConfig.XPNeeded(slot.Level) do
		slot.XP -= CombatConfig.XPNeeded(slot.Level)
		slot.Level += 1
		gained += 1
	end
	if slot.Level >= CombatConfig.MaxLevel then
		slot.XP = 0
	end
	show(player, slot)
	PlayerData.MarkDirty(player)
	if gained > 0 then
		levelUp(player, slot, gained)
	end
end

-- An enemy this player helped to beat is down
function Progress.Defeated(player, enemy)
	local slot = currentSlot(player)
	if not slot or not slot.Level then
		return
	end
	local reward = enemy.XP
	local mission = CombatConfig.GetMission(slot.Faction, slot.Mission)
	if mission.Enemy == enemy.Name then
		slot.MissionCount += 1
		if slot.MissionCount >= mission.Count then
			slot.Mission += 1
			slot.MissionCount = 0
			reward += mission.XP
			PlayerData.Notify(player, ("Mission complete! +%d XP"):format(mission.XP), Color3.fromRGB(120, 255, 160))
		end
		PlayerData.MarkDirty(player)
		show(player, slot)
	end
	Progress.GiveXP(player, reward)
end

return Progress
