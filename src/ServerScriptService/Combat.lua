-- Combat (ModuleScript, ServerScriptService)
-- Who can hurt who, damage, blocking, stuns and knockback. Used by players, enemies and jutsu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage:WaitForChild("CombatConfig"))

local Combat = {}

local remotes = ReplicatedStorage:WaitForChild("KageRemotes")
local remote = Instance.new("RemoteEvent") -- players send actions, the server sends effects back
remote.Name = "Combat"
remote.Parent = remotes
Combat.Remote = remote

Combat.Enemies = {} -- [model] = { Info = enemy from CombatConfig, Damagers = { [Player] = damage } }

local EFFECT_RANGE = 250 -- players further away than this don't get the effect

---------------------------------------------------------------------
-- STATE (stunned, blocking, ...)
---------------------------------------------------------------------
local states = {} -- [character] = state

function Combat.State(character)
	local state = states[character]
	if not state then
		state = {
			StunUntil = 0,
			DodgeUntil = 0,
			SafeUntil = 0,
			SlowUntil = 0,
			LastHurt = 0,
			Guard = CombatConfig.Block.Guard,
			Blocking = false,
			Charging = false,
			Cooldowns = {},
		}
		states[character] = state
		character.AncestryChanged:Connect(function(_, parent)
			if not parent then
				states[character] = nil
			end
		end)
	end
	return state
end

function Combat.IsStunned(character)
	return os.clock() < Combat.State(character).StunUntil
end

-- Root part and humanoid of a living character, or nil
function Combat.Alive(character)
	if not character or not character.Parent then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil
end

---------------------------------------------------------------------
-- EFFECTS (drawn by CombatClient)
---------------------------------------------------------------------
function Combat.Effect(position, kind, ...)
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < EFFECT_RANGE then
			remote:FireClient(player, kind, ...)
		end
	end
end

-- Makes every client play a move on this character
function Combat.Pose(character, name)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root then
		Combat.Effect(root.Position, "Pose", character, name)
	end
end

---------------------------------------------------------------------
-- FIGHTERS
---------------------------------------------------------------------
function Combat.Fighters()
	local list = {}
	for model in Combat.Enemies do
		table.insert(list, model)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

-- Level, damage multipliers and elements of a fighter
function Combat.Stats(character)
	local enemy = Combat.Enemies[character]
	if enemy then
		return { Team = "Enemy", Power = 1, Taijutsu = 1, Ninjutsu = 1, Natures = enemy.Info.Nature or "" }
	end
	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return nil
	end
	return {
		Player = player,
		Team = player:GetAttribute("Faction"),
		Power = CombatConfig.DamageMultiplier(player:GetAttribute("Level")),
		Taijutsu = player:GetAttribute("TaijutsuDamage") or 1,
		Ninjutsu = player:GetAttribute("NinjutsuDamage") or 1,
		Natures = player:GetAttribute("Natures") or "",
	}
end

function Combat.CanHurt(attacker, target)
	if attacker == target or not Combat.Alive(target) then
		return false
	end
	local a, b = Combat.Stats(attacker), Combat.Stats(target)
	if not a or not b or a.Team == nil or b.Team == nil or a.Team == b.Team then
		return false
	end
	if a.Player and b.Player and not CombatConfig.PlayersCanFight then
		return false
	end
	return true
end

-- Everyone the attacker can hurt within radius of a position
function Combat.InRadius(attacker, position, radius)
	local found = {}
	for _, target in Combat.Fighters() do
		local root = target:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude <= radius + root.Size.X / 2 and Combat.CanHurt(attacker, target) then
			table.insert(found, target)
		end
	end
	return found
end

---------------------------------------------------------------------
-- HITTING
---------------------------------------------------------------------
function Combat.Stun(target, seconds)
	local state = Combat.State(target)
	state.StunUntil = math.max(state.StunUntil, os.clock() + seconds)
	state.Charging = false
end

function Combat.Push(target, velocity)
	local root = target:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local player = Players:GetPlayerFromCharacter(target)
	if player then
		remote:FireClient(player, "Push", velocity) -- your own computer moves your character
	else
		root.AssemblyLinearVelocity = velocity
	end
end

-- hit: { Damage, Taijutsu = true (or it counts as ninjutsu), Nature, Stun, Knockback, From = position }
-- Returns "Hit", "Blocked", "Broken" or nil if nothing happened.
function Combat.Hit(attacker, target, hit)
	if not Combat.CanHurt(attacker, target) then
		return nil
	end
	local root, humanoid = Combat.Alive(target)
	local state = Combat.State(target)
	local now = os.clock()
	if now < state.DodgeUntil or now < state.SafeUntil then
		Combat.Effect(root.Position, "Text", root.Position, "DODGE", Color3.fromRGB(200, 220, 255))
		return nil
	end

	local attackerStats, targetStats = Combat.Stats(attacker), Combat.Stats(target)
	local damage = hit.Damage * attackerStats.Power * (hit.Taijutsu and attackerStats.Taijutsu or attackerStats.Ninjutsu)
	local strong = false
	local beats = hit.Nature and CombatConfig.StrongAgainst[hit.Nature]
	if beats and table.find(string.split(targetStats.Natures, ","), beats) then
		damage *= CombatConfig.StrongBonus
		strong = true
	end

	local from = hit.From or attacker:GetPivot().Position
	local away = (root.Position - from) * Vector3.new(1, 0, 1)
	away = away.Magnitude > 0.1 and away.Unit or root.CFrame.LookVector * -1

	local result = "Hit"
	local stun, knockback = hit.Stun or 0.3, hit.Knockback or 0
	if state.Blocking and root.CFrame.LookVector:Dot(-away) > 0.1 then
		state.Guard -= damage
		damage *= 1 - CombatConfig.Block.Reduction
		stun, knockback = 0, knockback * 0.25
		result = "Blocked"
		if state.Guard <= 0 then
			result = "Broken"
			state.Guard = CombatConfig.Block.Guard
			state.Blocking = false
			stun = CombatConfig.Block.BreakStun
			Combat.Pose(target, "Stop")
		end
	end

	damage = math.max(1, math.floor(damage + 0.5))
	local enemy = Combat.Enemies[target]
	if enemy and attackerStats.Player then
		enemy.Damagers[attackerStats.Player] = (enemy.Damagers[attackerStats.Player] or 0) + damage
		enemy.Target = enemy.Target or attacker
	end
	state.LastHurt = now
	if enemy and enemy.Info.Boss then
		stun, knockback = math.min(stun, 0.25), knockback * 0.2 -- bosses don't get stuck in a combo
	elseif enemy and enemy.Info.Dummy then
		knockback = 0
	end
	if stun > 0 then
		Combat.Stun(target, stun)
	end
	if knockback > 0 then
		Combat.Push(target, away * knockback + Vector3.new(0, knockback * 0.35, 0))
	end
	Combat.Effect(root.Position, "Hit", target, damage, result, strong, hit.Nature)
	humanoid.Health -= damage
	return result
end

return Combat
