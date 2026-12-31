# KAGE

A Naruto-inspired Roblox RPG. Code is synced into Studio with Rojo (`rojo serve`).

## What's in so far
- **Title screen** with the KAGE logo (settings in `KageConfig`).
- **3 free save slots.** Each slot is its own character, with 10 Special spins.
- **Character creator** with BACK / NEXT and a 3D preview of your ninja:
  Side, Special, Gender, Skin, Hair, Eyes, Nose, Mouth, Outfit, Marks, Clan, Element, then FINISH.
- You play as the ninja you built, not your Roblox avatar.
- Chakra bar in game, with recharge. A **MENU** button goes back to your slots.

| Rarity | Chance | Specials |
|---|---|---|
| Common | 50% | None |
| Uncommon | 25% | Chakra Student, Ninjutsu Student |
| Rare | 20% | Taijutsu Graduate, Genjutsu Student, Kekkei Genkai |
| Legendary | 4.5% | Overwhelming Chakra, Kekkei Tota, Taijutsu Master |
| Mythical | 0.5% | Rinnegan, Jinchuriki |

## Spawn places
Put a part with one of these names anywhere in Workspace:
- `HiddenLeafSpawn`: Shinobi spawn on it
- `AkatsukiSpawn`: Akatsuki spawn on it

Until then the game makes a plain platform for each side.

## Files
| File | What it does |
|---|---|
| `ReplicatedStorage/KageConfig.lua` | Game name, logo, slots, sides, spawn names, chakra, chakra natures |
| `ReplicatedStorage/SpecialConfig.lua` | Rarities, odds and every Special's effects |
| `ReplicatedStorage/CreatorConfig.lua` | Skin, hair and eye colors, outfits, marks, clans |
| `ReplicatedStorage/HairStyles.lua` | Every hairstyle |
| `ReplicatedStorage/FaceArt.lua` | Pixel art eyes, noses, mouths and marks |
| `ReplicatedStorage/CharacterBuilder.lua` | Builds the R6 ninja: body, face, hair, clothes |
| `ReplicatedStorage/PixelIcons.lua` | Pixel art for the Shinobi and Akatsuki cards |
| `ServerScriptService/PlayerData.lua` | Saving (DataStore `Kage_PlayerData_v1`) |
| `ServerScriptService/SlotServer.server.lua` | Slots, spins, checking the finished character, spawning, chakra |
| `StarterPlayerScripts/MainMenu.client.lua` | Title, slots and the in-game HUD |
| `StarterPlayerScripts/CreatorUI.lua` | The character creator screens |
| `StarterPlayerScripts/NinjaPreview.lua` | The 3D stage behind the creator |
| `StarterPlayerScripts/UIKit.lua` | Shared colors and UI helpers |

## Player attributes (for future systems)
While playing a slot the player has: `Slot`, `Faction`, `Special`, `SpecialRarity`, `Clan`, `ClanAbilities` (comma list), `Natures` (comma list),
`Intelligence`, `TaijutsuDamage`, `GenjutsuPower`, `SenjutsuPower`,
`MaxChakra`, `ChakraRegen`, `NinjutsuDamage`, `InnerGates`, `Genjutsu`, `SixPaths`, `Sealing`, `Revive`, `Jinchuriki`.
The character has `Chakra`.
