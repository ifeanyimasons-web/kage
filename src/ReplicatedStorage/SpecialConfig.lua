-- SpecialConfig (ModuleScript, ReplicatedStorage)
-- The Specials you spin for on each slot. Every slot starts with "None".
--
-- Chance = percent for the rarity. One Special is picked at random inside the rarity you land.
--
-- Effects (used by the game's systems):
--   MaxChakra       extra max chakra (added)
--   ChakraRegen     chakra recovery speed (1.3 = 30% faster)
--   NinjutsuDamage  ninjutsu damage (1.15 = +15%)
--   InnerGates      how many of the 8 Inner Gates you can open
--   Genjutsu        genjutsu level you can use (1 = very low level)
--   ChakraNatures   how many chakra natures you can use (5 = all)
--   SixPaths        Six Paths powers
--   Sealing         sealing / unsealing level (2 = very advanced)
--   Revive          can bring the dead back to life
--   Jinchuriki      can have a tailed beast sealed inside you

local SpecialConfig = {}

SpecialConfig.Rarities = {
	{ Name = "Common", Chance = 50, Color = Color3.fromRGB(170, 170, 175) },
	{ Name = "Uncommon", Chance = 25, Color = Color3.fromRGB(90, 210, 110) },
	{ Name = "Rare", Chance = 20, Color = Color3.fromRGB(70, 150, 255) },
	{ Name = "Legendary", Chance = 4.5, Color = Color3.fromRGB(255, 190, 50) },
	{ Name = "Mythical", Chance = 0.5, Color = Color3.fromRGB(255, 50, 90) },
}

SpecialConfig.Specials = {
	-- COMMON
	{
		Name = "None",
		Rarity = "Common",
		Description = "No special. Spin to get one!",
		Effects = {},
	},

	-- UNCOMMON
	{
		Name = "Chakra Student",
		Rarity = "Uncommon",
		Description = "A bit more chakra, and your chakra recharges faster.",
		Effects = { MaxChakra = 25, ChakraRegen = 1.35 },
	},
	{
		Name = "Ninjutsu Student",
		Rarity = "Uncommon",
		Description = "Your ninjutsu does more damage.",
		Effects = { NinjutsuDamage = 1.15 },
	},

	-- RARE
	{
		Name = "Taijutsu Graduate",
		Rarity = "Rare",
		Description = "Unlocks the first 4 Inner Gates.",
		Effects = { InnerGates = 4 },
	},
	{
		Name = "Genjutsu Student",
		Rarity = "Rare",
		Description = "You can use very low level genjutsu.",
		Effects = { Genjutsu = 1 },
	},
	{
		Name = "Kekkei Genkai",
		Rarity = "Rare",
		Description = "You can use 2 chakra natures.",
		Effects = { ChakraNatures = 2 },
	},

	-- LEGENDARY
	{
		Name = "Overwhelming Chakra",
		Rarity = "Legendary",
		Description = "+70 chakra.",
		Effects = { MaxChakra = 70 },
	},
	{
		Name = "Kekkei Tota",
		Rarity = "Legendary",
		Description = "You can use 3 chakra natures.",
		Effects = { ChakraNatures = 3 },
	},
	{
		Name = "Taijutsu Master",
		Rarity = "Legendary",
		Description = "You can open all 8 Inner Gates.",
		Effects = { InnerGates = 8 },
	},

	-- MYTHICAL
	{
		Name = "Rinnegan",
		Rarity = "Mythical",
		Description = "All five chakra natures and the Six Paths. Very advanced sealing and unsealing. Can bring the dead back to life.",
		Effects = { ChakraNatures = 5, SixPaths = true, Sealing = 2, Revive = true },
	},
	{
		Name = "Jinchuriki",
		Rarity = "Mythical",
		Description = "A tailed beast can be sealed inside you, and you can unlock its powers.",
		Effects = { Jinchuriki = true },
	},
}

function SpecialConfig.GetRarity(name)
	for _, rarity in SpecialConfig.Rarities do
		if rarity.Name == name then
			return rarity
		end
	end
	return nil
end

function SpecialConfig.GetSpecial(name)
	for _, special in SpecialConfig.Specials do
		if special.Name == name then
			return special
		end
	end
	return nil
end

-- All the Specials of one rarity
function SpecialConfig.InRarity(rarityName)
	local list = {}
	for _, special in SpecialConfig.Specials do
		if special.Rarity == rarityName then
			table.insert(list, special)
		end
	end
	return list
end

-- The percent chance of one exact Special (its rarity's chance shared by everything in it)
function SpecialConfig.ChanceOf(special)
	local rarity = SpecialConfig.GetRarity(special.Rarity)
	local shared = #SpecialConfig.InRarity(special.Rarity)
	return rarity and shared > 0 and rarity.Chance / shared or 0
end

return SpecialConfig
