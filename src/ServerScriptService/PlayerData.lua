-- PlayerData (ModuleScript, ServerScriptService)
-- Saves each player's slots. Every slot is its own character:
--   { Faction = "Shinobi", Special = "None", Spins = 10, Natures = { "Fire" }, Created = time,
--     Clan = "Nara", Look = { Gender, Skin, Hair, ... }, Finished = true,
--     Level = 1, XP = 0, Mission = 1, MissionCount = 0 }
-- Finished is only true once the player went through the whole character creator.
-- Slots are saved under string keys "1", "2", "3"... (DataStores need that).

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = {}

local STORE_NAME = "Kage_PlayerData_v1"
local AUTOSAVE_INTERVAL = 60

local function defaultData()
	return {
		Slots = {}, -- ["1"] = slot
	}
end

---------------------------------------------------------------------
-- NOTIFICATIONS
---------------------------------------------------------------------
local remotes = ReplicatedStorage:FindFirstChild("KageRemotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "KageRemotes"
	remotes.Parent = ReplicatedStorage
end
local notifyRemote = remotes:FindFirstChild("Notify")
if not notifyRemote then
	notifyRemote = Instance.new("RemoteEvent")
	notifyRemote.Name = "Notify"
	notifyRemote.Parent = remotes
end

function PlayerData.Notify(player, text, color)
	notifyRemote:FireClient(player, text, color)
end

function PlayerData.NotifyAll(text, color)
	notifyRemote:FireAllClients(text, color)
end

---------------------------------------------------------------------
-- STORAGE
---------------------------------------------------------------------
local store
do
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE_NAME)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStore unavailable, progress will not save: " .. tostring(result))
	end
end

local profiles = {} -- [Player] = { Data, Loaded, Dirty }

local function key(player)
	return "Player_" .. player.UserId
end

local function load(player)
	local data, loaded = nil, false
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(store.GetAsync, store, key(player))
			if ok then
				data, loaded = result, true
				break
			end
			warn(("[PlayerData] Load attempt %d failed: %s"):format(attempt, tostring(result)))
			task.wait(1)
		end
	end
	local fresh = defaultData()
	data = type(data) == "table" and data or fresh
	for k, v in fresh do
		if data[k] == nil then
			data[k] = v
		end
	end
	-- Loaded = false means loading failed: never save, so a real save can't be wiped
	return { Data = data, Loaded = loaded, Dirty = false }
end

local function save(player)
	local profile = profiles[player]
	if not profile or not profile.Loaded or not profile.Dirty or not store then
		return
	end
	local ok, err = pcall(store.SetAsync, store, key(player), profile.Data, { player.UserId })
	if ok then
		profile.Dirty = false
	else
		warn("[PlayerData] Save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

---------------------------------------------------------------------
-- API
---------------------------------------------------------------------
function PlayerData.Get(player)
	local profile = profiles[player]
	return profile and profile.Data or nil
end

function PlayerData.WaitFor(player, timeout)
	local start = os.clock()
	while not profiles[player] and player.Parent == Players and os.clock() - start < (timeout or 15) do
		task.wait(0.1)
	end
	return PlayerData.Get(player)
end

-- Call after changing anything inside the data so it gets saved
function PlayerData.MarkDirty(player)
	local profile = profiles[player]
	if profile then
		profile.Dirty = true
	end
end

function PlayerData.GetSlot(player, index)
	local data = PlayerData.Get(player)
	return data and data.Slots[tostring(index)] or nil
end

function PlayerData.SetSlot(player, index, slot)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	data.Slots[tostring(index)] = slot
	PlayerData.MarkDirty(player)
end

function PlayerData.SaveNow(player)
	PlayerData.MarkDirty(player)
	save(player)
end

---------------------------------------------------------------------
-- PLAYERS
---------------------------------------------------------------------
local function onPlayerAdded(player)
	local profile = load(player)
	if player.Parent ~= Players then
		return
	end
	profiles[player] = profile
	if not profile.Loaded and store then
		PlayerData.Notify(player, "Couldn't load your save. Progress this session won't be saved.", Color3.fromRGB(255, 90, 90))
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	profiles[player] = nil
end)

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			save(player)
			pending -= 1
		end)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, player in Players:GetPlayers() do
			task.spawn(save, player)
		end
	end
end)

return PlayerData
