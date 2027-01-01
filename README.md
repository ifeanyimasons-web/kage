# KAGE

A Naruto-inspired Roblox RPG. Code is synced into Studio with Rojo (`rojo serve`).

## What's in so far
- **Title screen** with the KAGE logo (settings in `KageConfig`).
- **3 free save slots.** Each slot is its own character, with 10 Special spins.
- **Character creator** with BACK / NEXT and a 3D preview of your ninja:
  Side, Special, Gender, Skin, Hair, Eyes, Nose, Mouth, Outfit, Marks, Clan, Element, then FINISH.
- You play as the ninja you built, not your Roblox avatar.
- Health, chakra and XP bars in game. A **MENU** button goes back to your slots.
- **Fighting:** 4-hit punch combo, block, dash, chakra charging and 10 jutsu (2 per element, the second at level 5).
- **Enemies** with a name, level and health bar. They chase you and show a red "!" right before they attack.
- **Levels** up to 50 and **missions**, saved per slot.
- Shinobi and Akatsuki players can fight each other, never their own side.

## Controls
| Key | Move |
|---|---|
| Left click (hold) | Punch combo, the 4th hit sends them flying |
| F (hold) | Block from the front. Blocks break if you take too much |
| Q | Dash, nothing can hit you for a moment |
| R (hold) | Charge chakra (you can't move) |
| 1 to 9, 0 | Jutsu, aimed with the mouse |

You start running by yourself after moving for a second. Phones get buttons for everything.
Elements: Fire beats Wind, Wind beats Lightning, Lightning beats Earth, Earth beats Water, Water beats Fire (+25% damage).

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

## Enemy places
Put a part named `EnemySpawn` where an enemy should stand and give it a text (string) attribute called `Enemy`:
`Training Dummy`, `Bandit`, `Rogue Ninja`, `Rogue Captain` (for Shinobi) or `Village Guard`, `Leaf Ninja`, `Leaf Captain` (for Akatsuki).
With no `EnemySpawn` parts on the map, each side gets a small camp around its spawn. Once there is at least one, only your parts are used.

## Your own animations
Paste the IDs at the top of `CombatConfig.lua` (R6). Empty ones use the built-in moves.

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
| `ReplicatedStorage/CombatConfig.lua` | Every fighting number: moves, jutsu, levels, enemies, missions, animation and sound IDs |
| `ReplicatedStorage/SimpleAnimate.lua` | Walking animations for enemies |
| `ServerScriptService/Combat.lua` | Who can hurt who, damage, blocking, stuns |
| `ServerScriptService/Jutsu.lua` | What each kind of jutsu does |
| `ServerScriptService/Progress.lua` | XP, levels and missions |
| `ServerScriptService/CombatServer.server.lua` | The moves players can do, speed and healing |
| `ServerScriptService/EnemyServer.server.lua` | Makes the enemies and lets them fight |
| `StarterPlayerScripts/CombatClient.client.lua` | Controls, jutsu bar, mission box, phone buttons |
| `StarterPlayerScripts/CombatEffects.lua` | Moves, damage numbers and jutsu effects |
| `ServerScriptService/PlayerData.lua` | Saving (DataStore `Kage_PlayerData_v1`) |
| `ServerScriptService/SlotServer.server.lua` | Slots, spins, checking the finished character, spawning, chakra |
| `StarterPlayerScripts/MainMenu.client.lua` | Title, slots and the in-game HUD |
| `StarterPlayerScripts/CreatorUI.lua` | The character creator screens |
| `StarterPlayerScripts/NinjaPreview.lua` | The 3D stage behind the creator |
| `StarterPlayerScripts/UIKit.lua` | Shared colors and UI helpers |

## Player attributes (for future systems)
While playing a slot the player has: `Slot`, `Faction`, `Special`, `SpecialRarity`, `Clan`, `ClanAbilities` (comma list), `Natures` (comma list),
`Intelligence`, `TaijutsuDamage`, `GenjutsuPower`, `SenjutsuPower`,
`MaxChakra`, `ChakraRegen`, `NinjutsuDamage`, `InnerGates`, `Genjutsu`, `SixPaths`, `Sealing`, `Revive`, `Jinchuriki`,
`Level`, `XP`, `XPNeeded`, `MissionText`, `MissionCount`, `MissionGoal`, `MissionXP`.
The character has `Chakra`.

Only saved for now, they don't do anything in a fight yet: `ClanAbilities`, `Intelligence`, `GenjutsuPower`, `SenjutsuPower`, `InnerGates`, `Genjutsu`, `SixPaths`, `Sealing`, `Revive`, `Jinchuriki`.
