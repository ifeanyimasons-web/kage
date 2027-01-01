-- CombatConfig (ModuleScript, ReplicatedStorage)
-- All the fighting numbers: punches, block, dash, jutsu, levels, enemies and missions.
-- Change a number here to rebalance the game.

local CombatConfig = {}

---------------------------------------------------------------------
-- YOUR ANIMATIONS
-- Paste an animation ID to use your own, e.g. Punch1 = "rbxassetid://123456" (must be R6).
-- Leave "" and the game moves the arms and legs by itself.
---------------------------------------------------------------------
CombatConfig.Animations = {
	Punch1 = "",
	Punch2 = "",
	Punch3 = "",
	Punch4 = "", -- the last hit of the combo (a kick)
	Block = "",
	Dash = "",
	Charge = "",
	Cast = "",
	Windup = "", -- enemies, right before they hit
}

CombatConfig.Sounds = {
	Swing = "rbxasset://sounds/swordslash.wav",
	Hit = "",
	Blocked = "",
	Cast = "",
	LevelUp = "",
}

---------------------------------------------------------------------
-- MOVING
---------------------------------------------------------------------
CombatConfig.WalkSpeed = 18
CombatConfig.RunSpeed = 30 -- you start running by yourself after moving for RunDelay seconds
CombatConfig.RunDelay = 1
CombatConfig.BlockSpeed = 7
CombatConfig.AttackSpeed = 10 -- right after a punch

CombatConfig.Dash = {
	Speed = 75,
	Time = 0.2,
	Cooldown = 1.3,
	DodgeTime = 0.35, -- nothing can hit you for this long
}

---------------------------------------------------------------------
-- TAIJUTSU
---------------------------------------------------------------------
CombatConfig.Punch = {
	Damage = { 6, 6, 7, 12 }, -- each hit of the combo
	Delay = 0.34, -- between hits
	FinishDelay = 0.85, -- after the last hit
	ComboReset = 1.2, -- wait longer than this and the combo starts over
	Range = 7.5,
	Stun = 0.5,
	Knockback = 55, -- last hit only
	ChakraBack = 3, -- chakra you get for every punch that lands
}

CombatConfig.Block = {
	Reduction = 0.8, -- blocks 80% of the damage from the front
	Guard = 50, -- damage a block can take before it breaks
	GuardRegen = 12, -- per second
	BreakStun = 1.4,
}

CombatConfig.ChargeMultiplier = 6 -- chakra comes back this many times faster while you charge

---------------------------------------------------------------------
-- HEALTH
---------------------------------------------------------------------
CombatConfig.BaseHealth = 100
CombatConfig.HealthRegen = 0.02 -- part of your max health per second
CombatConfig.RegenDelay = 6 -- seconds without getting hit before you heal
CombatConfig.SpawnProtection = 5
CombatConfig.PlayersCanFight = true -- Shinobi and Akatsuki can hurt each other (never their own side)

---------------------------------------------------------------------
-- LEVELS
---------------------------------------------------------------------
CombatConfig.MaxLevel = 50
CombatConfig.HealthPerLevel = 8
CombatConfig.ChakraPerLevel = 4
CombatConfig.DamagePerLevel = 0.04 -- +4% damage

-- XP needed to go from this level to the next one
function CombatConfig.XPNeeded(level)
	return math.floor(40 * level ^ 1.4)
end

function CombatConfig.MaxHealth(level)
	return CombatConfig.BaseHealth + CombatConfig.HealthPerLevel * ((level or 1) - 1)
end

function CombatConfig.DamageMultiplier(level)
	return 1 + CombatConfig.DamagePerLevel * ((level or 1) - 1)
end

---------------------------------------------------------------------
-- JUTSU
-- Every element gives 2: one at the start and one at level 5.
-- Kind: Projectile, Nova (all around you), Strike (from the sky), Line (along the ground), Wall, Heal
---------------------------------------------------------------------
CombatConfig.Jutsu = {
	{
		Name = "Great Fireball",
		Nature = "Fire",
		Level = 1,
		Kind = "Projectile",
		Text = "A huge ball of fire that explodes.",
		Chakra = 25,
		Cooldown = 5,
		Damage = 24,
		Speed = 75,
		Size = 5,
		Blast = 9,
		Knockback = 35,
	},
	{
		Name = "Ember Volley",
		Nature = "Fire",
		Level = 5,
		Kind = "Projectile",
		Text = "Five small flames in a row.",
		Chakra = 32,
		Cooldown = 8,
		Damage = 9,
		Speed = 100,
		Size = 2,
		Count = 5,
	},
	{
		Name = "Wind Slash",
		Nature = "Wind",
		Level = 1,
		Kind = "Projectile",
		Text = "A fast blade of air that cuts through everyone in its way.",
		Chakra = 20,
		Cooldown = 4,
		Damage = 18,
		Speed = 130,
		Size = 4,
		Pierce = true,
	},
	{
		Name = "Gale Burst",
		Nature = "Wind",
		Level = 5,
		Kind = "Nova",
		Text = "Blows everyone around you away.",
		Chakra = 30,
		Cooldown = 9,
		Damage = 20,
		Radius = 17,
		Knockback = 85,
	},
	{
		Name = "Lightning Strike",
		Nature = "Lightning",
		Level = 1,
		Kind = "Strike",
		Text = "Lightning hits the spot you aim at and stuns.",
		Chakra = 25,
		Cooldown = 5,
		Damage = 22,
		Radius = 8,
		Range = 70,
		Delay = 0.4,
		Stun = 0.9,
	},
	{
		Name = "Thunder Field",
		Nature = "Lightning",
		Level = 5,
		Kind = "Nova",
		Text = "Shocks everyone around you for a long time.",
		Chakra = 35,
		Cooldown = 11,
		Damage = 18,
		Radius = 15,
		Stun = 1.8,
	},
	{
		Name = "Rock Spikes",
		Nature = "Earth",
		Level = 1,
		Kind = "Line",
		Text = "Spikes shoot out of the ground in front of you.",
		Chakra = 24,
		Cooldown = 5,
		Damage = 22,
		Length = 36,
		Width = 7,
		Stun = 0.6,
	},
	{
		Name = "Mud Wall",
		Nature = "Earth",
		Level = 5,
		Kind = "Wall",
		Text = "A wall that stops jutsu and enemies.",
		Chakra = 25,
		Cooldown = 12,
		Duration = 7,
	},
	{
		Name = "Water Bullet",
		Nature = "Water",
		Level = 1,
		Kind = "Projectile",
		Text = "A heavy shot of water that pushes enemies far back.",
		Chakra = 20,
		Cooldown = 4,
		Damage = 19,
		Speed = 95,
		Size = 3.5,
		Knockback = 70,
	},
	{
		Name = "Healing Mist",
		Nature = "Water",
		Level = 5,
		Kind = "Heal",
		Text = "Heals you and your side around you.",
		Chakra = 45,
		Cooldown = 16,
		Heal = 0.35, -- part of max health
		Radius = 16,
	},
}

-- Each element beats one other: +25% damage against someone who uses it
CombatConfig.StrongAgainst = {
	Fire = "Wind",
	Wind = "Lightning",
	Lightning = "Earth",
	Earth = "Water",
	Water = "Fire",
}
CombatConfig.StrongBonus = 1.25

function CombatConfig.GetJutsu(name)
	for _, jutsu in CombatConfig.Jutsu do
		if jutsu.Name == name then
			return jutsu
		end
	end
	return nil
end

-- The jutsu of a player's elements ("Fire,Water"), first ones first. Same order as the number keys.
function CombatConfig.JutsuFor(natures)
	local owned = {}
	for _, nature in string.split(natures or "", ",") do
		owned[nature] = true
	end
	local list = {}
	for _, jutsu in CombatConfig.Jutsu do
		if owned[jutsu.Nature] then
			table.insert(list, jutsu)
		end
	end
	local place = {}
	for i, jutsu in list do
		place[jutsu] = i
	end
	table.sort(list, function(a, b)
		if a.Level ~= b.Level then
			return a.Level < b.Level
		end
		return place[a] < place[b]
	end)
	return list
end

---------------------------------------------------------------------
-- ENEMIES
-- On your map: put a part named EnemySpawn where one should stand, and give it a text attribute
-- called Enemy with a name from this list, e.g. Bandit.
-- With no EnemySpawn parts anywhere, each side gets the camp below around its spawn.
---------------------------------------------------------------------
local BANDIT = {
	Gender = "Male",
	Skin = "Tan",
	Hair = "Buzz Cut",
	HairColor = "Brown",
	Eyes = "Fierce",
	EyeColor = "Brown",
	Nose = "Hook",
	Mouth = "Frown",
	Outfit = "Ninja Academy",
	Mark = "None",
}
local function looks(changes)
	local look = table.clone(BANDIT)
	for k, v in changes do
		look[k] = v
	end
	return look
end

CombatConfig.Enemies = {
	{
		Name = "Training Dummy",
		Level = 1,
		Health = 45,
		XP = 5,
		Dummy = true, -- never moves or fights
		Respawn = 5,
		Look = looks({ Hair = "Bald", Eyes = "Calm", Mouth = "Neutral", Skin = "Light" }),
	},
	{
		Name = "Bandit",
		Level = 2,
		Health = 60,
		Damage = 7,
		Speed = 15,
		XP = 15,
		Respawn = 12,
		Look = looks({}),
	},
	{
		Name = "Village Guard",
		Level = 2,
		Health = 60,
		Damage = 7,
		Speed = 15,
		XP = 15,
		Respawn = 12,
		Look = looks({ Hair = "Obito", HairColor = "Black", Mouth = "Serious" }),
	},
	{
		Name = "Rogue Ninja",
		Level = 5,
		Health = 140,
		Damage = 11,
		Speed = 19,
		XP = 45,
		Respawn = 20,
		Nature = "Fire",
		Jutsu = "Great Fireball",
		JutsuDamage = 16,
		JutsuCooldown = 7,
		Look = looks({ Hair = "Spiky", HairColor = "Black", Outfit = "Rogue", Skin = "Light" }),
	},
	{
		Name = "Leaf Ninja",
		Level = 5,
		Health = 140,
		Damage = 11,
		Speed = 19,
		XP = 45,
		Respawn = 20,
		Nature = "Water",
		Jutsu = "Water Bullet",
		JutsuDamage = 14,
		JutsuCooldown = 6,
		Look = looks({ Hair = "Spiky", HairColor = "Brown", Outfit = "Naruto", Skin = "Warm" }),
	},
	{
		Name = "Rogue Captain",
		Level = 12,
		Health = 650,
		Damage = 18,
		Speed = 20,
		XP = 260,
		Respawn = 60,
		Boss = true,
		Size = 1.35,
		Nature = "Lightning",
		Jutsu = "Lightning Strike",
		JutsuDamage = 24,
		JutsuCooldown = 5,
		Look = looks({ Hair = "Madara", HairColor = "Black", EyeColor = "Red", Outfit = "Rogue", Skin = "Light" }),
	},
	{
		Name = "Leaf Captain",
		Level = 12,
		Health = 650,
		Damage = 18,
		Speed = 20,
		XP = 260,
		Respawn = 60,
		Boss = true,
		Size = 1.35,
		Nature = "Wind",
		Jutsu = "Wind Slash",
		JutsuDamage = 20,
		JutsuCooldown = 4,
		Look = looks({ Hair = "Tobirama", HairColor = "White", Outfit = "Naruto", Skin = "Light" }),
	},
}

-- { enemy, x, z } from the side's spawn. Players look towards -Z when they spawn.
local function camp(weak, strong, boss)
	return {
		{ "Training Dummy", -22, -14 },
		{ "Training Dummy", -28, -2 },
		{ "Training Dummy", -22, 10 },
		{ weak, 36, -44 },
		{ weak, 66, -36 },
		{ weak, 46, -8 },
		{ weak, 70, 14 },
		{ strong, -62, 34 },
		{ strong, -34, 60 },
		{ boss, 34, 62 },
	}
end
CombatConfig.Camps = {
	Shinobi = camp("Bandit", "Rogue Ninja", "Rogue Captain"),
	Akatsuki = camp("Village Guard", "Leaf Ninja", "Leaf Captain"),
}

function CombatConfig.GetEnemy(name)
	for _, enemy in CombatConfig.Enemies do
		if enemy.Name == name then
			return enemy
		end
	end
	return nil
end

---------------------------------------------------------------------
-- MISSIONS (one at a time, in this order. After the last one it goes back to RepeatFrom)
---------------------------------------------------------------------
CombatConfig.Missions = {
	Shinobi = {
		{ Enemy = "Training Dummy", Count = 3, XP = 30, Text = "Break training dummies" },
		{ Enemy = "Bandit", Count = 4, XP = 80, Text = "Chase off the bandits" },
		{ Enemy = "Rogue Ninja", Count = 3, XP = 200, Text = "Stop the rogue ninja" },
		{ Enemy = "Rogue Captain", Count = 1, XP = 450, Text = "Defeat their captain" },
	},
	Akatsuki = {
		{ Enemy = "Training Dummy", Count = 3, XP = 30, Text = "Break training dummies" },
		{ Enemy = "Village Guard", Count = 4, XP = 80, Text = "Get past the village guards" },
		{ Enemy = "Leaf Ninja", Count = 3, XP = 200, Text = "Hunt the leaf ninja" },
		{ Enemy = "Leaf Captain", Count = 1, XP = 450, Text = "Defeat their captain" },
	},
}
CombatConfig.RepeatFrom = 2

function CombatConfig.GetMission(faction, number)
	local list = CombatConfig.Missions[faction] or CombatConfig.Missions.Shinobi
	number = math.max(number or 1, 1)
	if number > #list then
		local loop = #list - CombatConfig.RepeatFrom + 1
		number = CombatConfig.RepeatFrom + (number - #list - 1) % loop
	end
	return list[number]
end

return CombatConfig
