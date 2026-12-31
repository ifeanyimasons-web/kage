# KAGE

A Naruto-inspired Roblox RPG. Code is synced into Studio with Rojo (`rojo serve`).

## What's in so far
- **Title screen** with the KAGE logo (Bangers font, change it in `KageConfig.TitleFont`).
- **3 free save slots.** Each slot is its own character.
- **New slot:** pick **Shinobi** or **Akatsuki**, then spin your **Special** (every slot starts with *None* and 10 spins).
- **Specials** (`SpecialConfig.lua`):

| Rarity | Chance | Specials |
|---|---|---|
| Common | 45% | None |
| Uncommon | 30% | Chakra Student, Ninjutsu Student |
| Rare | 16% | Taijutsu Graduate, Genjutsu Student, Kekkei Genkai |
| Legendary | 8% | Overwhelming Chakra, Kekkei Tota, Taijutsu Master |
| Mythical | 1% | Rinnegan, Jinchuriki |

- Chakra bar in game, with recharge. A **MENU** button goes back to your slots.

## Files
| File | What it does |
|---|---|
| `ReplicatedStorage/KageConfig.lua` | Game name, font, slots, factions, chakra, chakra natures |
| `ReplicatedStorage/SpecialConfig.lua` | Rarities, odds and every Special's effects |
| `ReplicatedStorage/PixelIcons.lua` | Pixel art for the Shinobi and Akatsuki cards |
| `ServerScriptService/PlayerData.lua` | Saving (DataStore `Kage_PlayerData_v1`) |
| `ServerScriptService/SlotServer.server.lua` | Slots, faction pick, spins, spawning, chakra |
| `StarterPlayerScripts/MainMenu.client.lua` | Title, slot, faction and spin screens + HUD |

## Player attributes (for future systems)
While playing a slot the player has: `Slot`, `Faction`, `Special`, `SpecialRarity`, `Natures` (comma list),
`MaxChakra`, `ChakraRegen`, `NinjutsuDamage`, `InnerGates`, `Genjutsu`, `SixPaths`, `Sealing`, `Revive`, `Jinchuriki`.
The character has `Chakra`.
