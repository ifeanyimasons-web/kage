-- CreatorConfig (ModuleScript, ReplicatedStorage)
-- Every choice in the character creator: skin, colors, clans, elements...
-- Hairstyles are drawn in HairStyles, faces in FaceArt, clothes in CharacterBuilder.

local CreatorConfig = {}

CreatorConfig.Genders = { "Male", "Female" }

CreatorConfig.SkinTones = {
	{ Name = "Light", Color = Color3.fromRGB(255, 219, 188) },
	{ Name = "Warm", Color = Color3.fromRGB(240, 192, 148) },
	{ Name = "Tan", Color = Color3.fromRGB(208, 154, 108) },
	{ Name = "Brown", Color = Color3.fromRGB(142, 92, 60) },
	{ Name = "Black", Color = Color3.fromRGB(84, 54, 40) },
}

CreatorConfig.HairColors = {
	{ Name = "Black", Color = Color3.fromRGB(34, 32, 42) },
	{ Name = "Dark Brown", Color = Color3.fromRGB(66, 44, 34) },
	{ Name = "Brown", Color = Color3.fromRGB(112, 72, 44) },
	{ Name = "Auburn", Color = Color3.fromRGB(140, 58, 38) },
	{ Name = "Red", Color = Color3.fromRGB(198, 44, 44) },
	{ Name = "Orange", Color = Color3.fromRGB(232, 116, 42) },
	{ Name = "Blond", Color = Color3.fromRGB(244, 200, 76) },
	{ Name = "Pale Blond", Color = Color3.fromRGB(238, 222, 160) },
	{ Name = "White", Color = Color3.fromRGB(236, 238, 244) },
	{ Name = "Silver", Color = Color3.fromRGB(166, 172, 186) },
	{ Name = "Pink", Color = Color3.fromRGB(242, 146, 176) },
	{ Name = "Purple", Color = Color3.fromRGB(120, 78, 176) },
	{ Name = "Navy", Color = Color3.fromRGB(44, 56, 104) },
	{ Name = "Blue", Color = Color3.fromRGB(66, 122, 214) },
	{ Name = "Teal", Color = Color3.fromRGB(44, 148, 144) },
	{ Name = "Green", Color = Color3.fromRGB(64, 128, 76) },
}

CreatorConfig.EyeColors = {
	{ Name = "Black", Color = Color3.fromRGB(44, 40, 50) },
	{ Name = "Brown", Color = Color3.fromRGB(122, 78, 46) },
	{ Name = "Hazel", Color = Color3.fromRGB(156, 122, 62) },
	{ Name = "Amber", Color = Color3.fromRGB(226, 156, 44) },
	{ Name = "Green", Color = Color3.fromRGB(72, 160, 92) },
	{ Name = "Teal", Color = Color3.fromRGB(70, 180, 172) },
	{ Name = "Blue", Color = Color3.fromRGB(62, 128, 226) },
	{ Name = "Sky", Color = Color3.fromRGB(130, 200, 246) },
	{ Name = "Grey", Color = Color3.fromRGB(140, 146, 158) },
	{ Name = "Purple", Color = Color3.fromRGB(144, 92, 206) },
	{ Name = "Pink", Color = Color3.fromRGB(234, 122, 164) },
	{ Name = "Red", Color = Color3.fromRGB(206, 44, 50) },
}

CreatorConfig.Outfits = {
	{ Name = "Ninja Academy", Description = "Simple training clothes from the academy." },
	{ Name = "Naruto", Description = "Orange and black jacket, orange pants and a headband." },
	{ Name = "Rogue", Description = "A long dark cloak with a high collar and red lining." },
}

CreatorConfig.Marks = {
	{ Name = "None", Description = "A clean face." },
	{ Name = "Whiskers", Description = "Three whisker lines on each cheek." },
}

---------------------------------------------------------------------
-- CLANS
-- Good / Bad: the short lines shown in the menu.
-- Effects: what the game's systems read.
--   MaxChakra      extra max chakra
--   Intelligence   extra intelligence
--   Size           body size (1.15 = 15% bigger)
--   Abilities      powers the clan unlocks (jutsu scripts check these)
---------------------------------------------------------------------
CreatorConfig.Clans = {
	{
		Name = "Aburame",
		Description = "Insects live inside your body and fight for you.",
		Good = { "Insect jutsu" },
		Bad = {},
		Effects = { Abilities = { "Insects" } },
	},
	{
		Name = "Akimichi",
		Description = "Bigger than everyone else. The more food you eat, the more chakra you get.",
		Good = { "Bigger body", "Food gives chakra" },
		Bad = {},
		Effects = { Size = 1.15, Abilities = { "FoodChakra" } },
	},
	{
		Name = "Uzumaki",
		Description = "Way more chakra than other clans and very powerful sealing jutsu, but other villages hate you.",
		Good = { "+80 chakra", "Powerful sealing" },
		Bad = { "Hated by other villages" },
		Effects = { MaxChakra = 80, Sealing = 2, Abilities = { "UzumakiSealing", "HatedByVillages" } },
	},
	{
		Name = "Hozuki",
		Description = "Turn parts of your body into water. Lightning can still hurt you in water form.",
		Good = { "Water body" },
		Bad = { "Weak to lightning in water form" },
		Effects = { Abilities = { "WaterBody" } },
	},
	{
		Name = "Nara",
		Description = "Use your shadow to control people.",
		Good = { "+70 intelligence", "Shadow control" },
		Bad = {},
		Effects = { Intelligence = 70, Abilities = { "ShadowControl" } },
	},
	{
		Name = "Yamanaka",
		Description = "Take over other people's minds.",
		Good = { "+35 intelligence", "Mind control" },
		Bad = {},
		Effects = { Intelligence = 35, Abilities = { "MindControl" } },
	},
	{
		Name = "Hyuga",
		Big3 = true,
		Description = "Unlocks the Byakugan, eyes that see everything around you.",
		Good = { "Byakugan" },
		Bad = {},
		Effects = { Abilities = { "Byakugan" } },
	},
	{
		Name = "Uchiha",
		Big3 = true,
		Description = "Unlocks the Sharingan. With Hashirama's cells it can become the Rinnegan.",
		Good = { "Sharingan", "Can unlock the Rinnegan" },
		Bad = {},
		Effects = { Abilities = { "Sharingan", "RinneganPath" } },
	},
	{
		Name = "Senju",
		Big3 = true,
		Description = "Way more chakra than other clans. Great at ninjutsu, taijutsu, genjutsu and senjutsu, and uses Wood Release.",
		Good = { "+80 chakra", "Great at every jutsu type", "Wood Release" },
		Bad = {},
		Effects = {
			MaxChakra = 80,
			NinjutsuDamage = 1.1,
			TaijutsuDamage = 1.1,
			GenjutsuPower = 1.1,
			SenjutsuPower = 1.1,
			Abilities = { "WoodRelease" },
		},
	},
}

---------------------------------------------------------------------
-- HELPERS
---------------------------------------------------------------------
function CreatorConfig.Find(list, name)
	for _, entry in list do
		if entry.Name == name then
			return entry
		end
	end
	return nil
end

function CreatorConfig.GetClan(name)
	return CreatorConfig.Find(CreatorConfig.Clans, name)
end

CreatorConfig.DefaultLook = {
	Gender = "Male",
	Skin = "Light",
	Hair = "Spiky",
	HairColor = "Black",
	Eyes = "Calm",
	EyeColor = "Brown",
	Nose = "Line",
	Mouth = "Neutral",
	Outfit = "Ninja Academy",
	Mark = "None",
}

return CreatorConfig
