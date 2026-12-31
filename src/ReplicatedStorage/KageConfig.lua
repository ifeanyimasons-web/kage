-- KageConfig (ModuleScript, ReplicatedStorage)
-- Main settings for Kage: slots, spins, factions, chakra.

local KageConfig = {}

KageConfig.GameName = "KAGE"
KageConfig.TitleFont = Enum.Font.Bangers -- headings and big buttons

-- The logo on the title screen
KageConfig.LogoFont = Enum.Font.GrenzeGotisch -- sharp gothic letters
KageConfig.LogoKatakana = "カ　ゲ" -- "Kage" in katakana, under the name
-- Made your own logo picture? Upload it as a Decal and paste its ID here, e.g. "rbxassetid://123456".
-- It replaces the text logo.
KageConfig.LogoImage = ""
KageConfig.LogoSize = 0.8 -- how much of the screen width the logo can fill (0.8 = 80%)

---------------------------------------------------------------------
-- SLOTS
---------------------------------------------------------------------
KageConfig.FreeSlots = 3
-- A game pass that gives more slots. Make it on the Creator Dashboard and paste its ID here.
-- Leave it at 0 for no extra slots.
KageConfig.ExtraSlotsPassId = 0
KageConfig.ExtraSlots = 3 -- how many slots the pass adds

KageConfig.StartingSpins = 10 -- Special spins each new slot starts with
KageConfig.SpinCooldown = 1.5 -- seconds between spins

---------------------------------------------------------------------
-- FACTIONS (picked once per slot)
-- SpawnName: put a part with this name anywhere in Workspace and players of that side spawn on it.
-- Until you do, a plain platform is made at SpawnPosition so the game still works.
-- PixelIcon: which drawing from PixelIcons shows on the faction card.
-- Icon: your own picture instead. Upload it as a Decal and paste its ID here,
-- e.g. Icon = "rbxassetid://123456". Leave "" to use the PixelIcon.
---------------------------------------------------------------------
KageConfig.Factions = {
	{
		Name = "Shinobi",
		Description = "A ninja of the Hidden Villages. Protect your village and rise to become Kage.",
		Color = Color3.fromRGB(80, 170, 255),
		PlaceName = "Hidden Leaf",
		SpawnName = "HiddenLeafSpawn",
		SpawnPosition = Vector3.new(-2000, 100, 0),
		PixelIcon = "Shinobi",
		Icon = "",
	},
	{
		Name = "Akatsuki",
		Description = "A rogue ninja of the Akatsuki. Hunt the tailed beasts and bend the world to your will.",
		Color = Color3.fromRGB(220, 40, 50),
		PlaceName = "Akatsuki Hideout",
		SpawnName = "AkatsukiSpawn",
		SpawnPosition = Vector3.new(2000, 100, 0),
		PixelIcon = "Akatsuki",
		Icon = "",
	},
}

function KageConfig.GetFaction(name)
	for _, faction in KageConfig.Factions do
		if faction.Name == name then
			return faction
		end
	end
	return nil
end

---------------------------------------------------------------------
-- CHAKRA
---------------------------------------------------------------------
KageConfig.BaseChakra = 100
KageConfig.BaseChakraRegen = 4 -- per second
KageConfig.BaseNatures = 1 -- chakra natures everyone gets

KageConfig.ChakraNatures = {
	{ Name = "Fire", Color = Color3.fromRGB(255, 120, 40) },
	{ Name = "Wind", Color = Color3.fromRGB(150, 230, 170) },
	{ Name = "Lightning", Color = Color3.fromRGB(255, 230, 80) },
	{ Name = "Earth", Color = Color3.fromRGB(170, 120, 70) },
	{ Name = "Water", Color = Color3.fromRGB(70, 150, 255) },
}

function KageConfig.GetNature(name)
	for _, nature in KageConfig.ChakraNatures do
		if nature.Name == name then
			return nature
		end
	end
	return nil
end

return KageConfig
