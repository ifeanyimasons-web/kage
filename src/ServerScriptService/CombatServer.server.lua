-- CombatServer (Script, ServerScriptService)
-- What players can do in a fight: punch, block, dash, charge chakra and use jutsu.
-- Players only ask for a move. Cooldowns, chakra and damage are all decided here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))
local KageConfig = require(ReplicatedStorage:WaitForChild("KageConfig"))
local Combat = require(ServerScriptService:WaitForChild("Combat"))
local Jutsu = require(ServerScriptService:WaitForChild("Jutsu"))

local PUNCH = CombatConfig.Punch
local LAG_ROOM = 0.06 -- cooldowns end a tiny bit early here, so lag doesn't eat your inputs

local function stopCharging(character, state)
	if state.Charging then
		state.Charging = false
		character:SetAttribute("Charging", nil)
		Combat.Pose(character, "Stop")
	end
end

local function stopBlocking(character, state)
	if state.Blocking then
		state.Blocking = false
		Combat.Pose(character, "Stop")
	end
end

---------------------------------------------------------------------
-- MOVES: function(player, character, root, state, ...)
---------------------------------------------------------------------
local moves = {}

-- look: which way the player faces. Their turn can arrive here a bit later than the punch.
function moves.Punch(_, character, root, state, look)
	local now = os.clock()
	if state.Blocking or now < (state.NextPunch or 0) then
		return
	end
	state.WantsBlock = false
	stopCharging(character, state)
	local combo = state.Combo or 0
	if now - (state.LastPunch or 0) > PUNCH.ComboReset then
		combo = 0
	end
	combo = combo % #PUNCH.Damage + 1
	local last = combo == #PUNCH.Damage
	state.Combo = combo
	state.LastPunch = now
	state.NextPunch = now + (last and PUNCH.FinishDelay or PUNCH.Delay) - LAG_ROOM
	state.SlowUntil = now + 0.35
	state.SafeUntil = 0 -- attacking ends your spawn protection
	Combat.Pose(character, "Punch" .. combo)

	if typeof(look) ~= "Vector3" or look ~= look or look.Magnitude < 0.5 then
		look = root.CFrame.LookVector
	end
	local landed = false
	local center = root.Position + look.Unit * PUNCH.Range * 0.45
	for _, target in Combat.InRadius(character, center, PUNCH.Range * 0.55) do
		local result = Combat.Hit(character, target, {
			Damage = PUNCH.Damage[combo],
			Taijutsu = true,
			Stun = PUNCH.Stun,
			Knockback = last and PUNCH.Knockback or 0,
		})
		landed = landed or result ~= nil
	end
	if landed then
		local player = Players:GetPlayerFromCharacter(character)
		local maxChakra = player and player:GetAttribute("MaxChakra") or 0
		local chakra = character:GetAttribute("Chakra") or 0
		character:SetAttribute("Chakra", math.min(maxChakra, chakra + PUNCH.ChakraBack))
	end
end

local function tryBlock(character, state)
	local now = os.clock()
	if state.Blocking or now < state.StunUntil or now < state.DodgeUntil or now < (state.NextBlock or 0) then
		return
	end
	stopCharging(character, state)
	state.Blocking = true
	state.NextBlock = now + 0.25
	Combat.Pose(character, "Block")
end

-- If you can't block right now (stunned), it starts as soon as you can while you keep holding F
function moves.Block(_, character, _, state, on)
	state.WantsBlock = on == true
	if on == true then
		tryBlock(character, state)
	else
		stopBlocking(character, state)
	end
end

function moves.Dash(_, character, _, state)
	local now = os.clock()
	if now < (state.NextDash or 0) then
		return
	end
	stopCharging(character, state)
	stopBlocking(character, state)
	state.NextDash = now + CombatConfig.Dash.Cooldown - LAG_ROOM
	state.DodgeUntil = now + CombatConfig.Dash.DodgeTime
	Combat.Pose(character, "Dash")
end

function moves.Charge(player, character, _, state, on)
	if on ~= true then
		stopCharging(character, state)
		return
	end
	if state.Charging or state.Blocking then
		return
	end
	if (character:GetAttribute("Chakra") or 0) >= (player:GetAttribute("MaxChakra") or 0) then
		return
	end
	state.Charging = true
	character:SetAttribute("Charging", true)
	Combat.Pose(character, "Charge")
end

function moves.Jutsu(player, character, root, state, name, aim)
	local jutsu = type(name) == "string" and CombatConfig.GetJutsu(name)
	if not jutsu or not table.find(string.split(player:GetAttribute("Natures") or "", ","), jutsu.Nature) then
		return
	end
	if (player:GetAttribute("Level") or 1) < jutsu.Level then
		return
	end
	-- aim == aim is false for broken numbers (NaN)
	if typeof(aim) ~= "Vector3" or aim ~= aim or (aim - root.Position).Magnitude > 5000 then
		return
	end
	local now = os.clock()
	if state.Blocking or now < (state.NextCast or 0) or now < (state.Cooldowns[name] or 0) then
		return
	end
	local chakra = character:GetAttribute("Chakra") or 0
	if chakra < jutsu.Chakra then
		return
	end
	stopCharging(character, state)
	character:SetAttribute("Chakra", chakra - jutsu.Chakra)
	state.Cooldowns[name] = now + jutsu.Cooldown - LAG_ROOM
	state.NextCast = now + 0.4
	state.SlowUntil = now + 0.4
	state.SafeUntil = 0
	Combat.Remote:FireClient(player, "Used", name) -- starts the cooldown on their screen
	Jutsu.Cast(character, jutsu, aim)
end

Combat.Remote.OnServerEvent:Connect(function(player, name, ...)
	local move = type(name) == "string" and moves[name]
	local character = player.Character
	local root = Combat.Alive(character)
	if not move or not root or not player:GetAttribute("Slot") then
		return
	end
	local state = Combat.State(character)
	if Combat.IsStunned(character) and name ~= "Block" and (...) ~= false then -- letting go of R always works
		return
	end
	move(player, character, root, state, ...)
end)

---------------------------------------------------------------------
-- SPAWNING
---------------------------------------------------------------------
local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		Combat.State(character).SafeUntil = os.clock() + CombatConfig.SpawnProtection
		-- Roblox's own healing script would heal you in the middle of a fight
		local health = character:WaitForChild("Health", 5)
		if health and health:IsA("Script") then
			health:Destroy()
		end
	end)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

---------------------------------------------------------------------
-- EVERY MOMENT: speed, healing, guard and charging
---------------------------------------------------------------------
local function update(player, character, dt)
	local root, humanoid = Combat.Alive(character)
	if not root then
		return
	end
	local state = Combat.State(character)
	local now = os.clock()
	if state.WantsBlock then
		tryBlock(character, state)
	end

	local flat = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	if flat.Magnitude > 5 then
		state.MovingSince = state.MovingSince or now
	else
		state.MovingSince = nil
	end
	local speed
	if now < state.StunUntil then
		speed = 2
	elseif state.Charging then
		speed = 0
	elseif state.Blocking then
		speed = CombatConfig.BlockSpeed
	elseif now < state.SlowUntil then
		speed = CombatConfig.AttackSpeed
	elseif state.MovingSince and now - state.MovingSince > CombatConfig.RunDelay then
		speed = CombatConfig.RunSpeed
	else
		speed = CombatConfig.WalkSpeed
	end
	if humanoid.WalkSpeed ~= speed then
		humanoid.WalkSpeed = speed
	end

	if now - state.LastHurt > CombatConfig.RegenDelay and humanoid.Health < humanoid.MaxHealth then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * CombatConfig.HealthRegen * dt)
	end
	if not state.Blocking then
		state.Guard = math.min(CombatConfig.Block.Guard, state.Guard + CombatConfig.Block.GuardRegen * dt)
	end

	if state.Charging then
		-- SlotServer already gives the normal recharge, this is the extra part
		local maxChakra = player:GetAttribute("MaxChakra") or 0
		local regen = player:GetAttribute("ChakraRegen") or KageConfig.BaseChakraRegen
		local chakra = math.min(
			maxChakra,
			(character:GetAttribute("Chakra") or 0) + regen * (CombatConfig.ChargeMultiplier - 1) * dt
		)
		character:SetAttribute("Chakra", chakra)
		if chakra >= maxChakra then
			stopCharging(character, state)
		end
	elseif character:GetAttribute("Charging") then
		-- A hit stopped it
		character:SetAttribute("Charging", nil)
		Combat.Pose(character, "Stop")
	end
end

while true do
	local dt = task.wait(0.1)
	for _, player in Players:GetPlayers() do
		if player.Character then
			update(player, player.Character, dt)
		end
	end
end
