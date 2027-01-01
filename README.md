# Lotus UI Overhaul

**[Download Lotus v0.3.0](https://github.com/DmChekhov/AS-Lotus-UI-Overhaul/releases/download/v0.3.0/LotusUI-0.14.19-RU-EN.zip)** · [Installation](#installation) · [Controls](#controls) · [Русская версия](README.ru.md)

An unofficial interface mod for **Ascension Sandbox**. Browse your Storage Ring as a grid, right-click an equipment slot to see what fits, and check the next festival without leaving the town screen.

**Tested on Windows with Ascension Sandbox 0.14.19** in the modern UI at 1920 × 1080. Lotus supports English and Russian. Other languages, Classic UI and other game versions may behave differently.

**Language support** follows the game’s language setting. Russian controls work with either the built-in Russian translation or an external dictionary. The game supplies item names and descriptions. The mod contains no game translation files.

![Equipment overview with weapon and armour slots on the left and accessories on the right](docs/screenshots/equipment.png)

## Installation

1. Close the game and download [Lotus v0.3.0](https://github.com/DmChekhov/AS-Lotus-UI-Overhaul/releases/download/v0.3.0/LotusUI-0.14.19-RU-EN.zip). The same ZIP supports English and Russian.
2. Extract the ZIP into the folder containing `AscensionSandbox.exe`. **If you're updating Lotus, replace the files when prompted.** If another mod also uses `override.cfg`, see the instructions below first.
3. Start the game normally. Press **F5** and open **Storage Ring**. Look for **Grid** and **List** above your items.

```text
AscensionSandbox.exe
override.cfg
Lotus/
    Equipment.gd
    Inventory.gd
    Location.gd
    … supporting scripts
```

<details>
<summary><strong>Already using another mod or an existing override.cfg?</strong></summary>

Back up your existing `override.cfg`. Copy only the `Lotus` folder from the ZIP. Add the three Lotus lines to the existing `[autoload]` section. If the section is missing, add the entire block. Keep each entry only once.

```ini
[autoload]
LotusInventory="*res://Lotus/Inventory.gd"
LotusLocation="*res://Lotus/Location.gd"
LotusEquipment="*res://Lotus/Equipment.gd"
```

Two mods that rearrange the same screen may conflict. If a button disappears, try Lotus on its own.

</details>

## Controls

| Screen | What to try |
| --- | --- |
| **F5 · Storage Ring** | Hover to inspect an item. Right-click for actions beside the slot. Ctrl-click to mark items for bulk actions. |
| **F5 · Equipment** | Right-click any slot, choose an item and press **Equip**. **+N** counts compatible items. Use **List** for the original slot view. |
| **F3 · Here** | Scroll the actions while keeping tabs, map and residents in view. Right-click a resident to **Interact**. |
| **F3 · Market → Trade** | Click to select a lot. Right-click for options, including **Choose amount** for divisible stacks. **Trade** confirms the exchange. |
| **F3 · Here → Gather** | Toggle tiers **I–VII**. Sort by **Tier** or **Rarity** and click again to reverse the order. **All** restores hidden tiers. |

### New in v0.3.0

**F1 · Pin chronicle.** In **Settings → Interface & Display → The game screen**, enable the left column and choose the chronicle's latest lines. Open **F1** and click **Pin chronicle**. Recent events and the cultivation gauge stay on the left when you switch to **F9 · Relations** or another tab. Click **Unpin chronicle** to bring back the tab's filters. The pin lasts for the current session.

![Cultivation progress and recent events beside the Relations tab](docs/screenshots/chronicle-f9-en.png)

**F7 · Recipe board.** Open a material slot to compare ingredients by grade, element and quantity. Hover over an ingredient to preview the result, then click to choose it. Search and category filters work in both **Grid** and **List**.

| Ingredient grid | Result preview |
| --- | --- |
| [![Ingredient slots for a pill](docs/screenshots/ingredient-grid-en.png)](docs/screenshots/ingredient-grid-en.png) | [![Predicted effects of a pill with Thunderroot Vine](docs/screenshots/ingredient-preview-en.png)](docs/screenshots/ingredient-preview-en.png) |

### Towns and events

Common actions keep their places in card view. Hover over the dim **Festival** card to check the next regular celebration. When it starts, its name and the game's own action appear in that slot. Merchant and auction cards also show dates when the town supplies a schedule.

![Town actions with the festival tooltip, local map and residents](docs/screenshots/here-festival-off.png)

### Inventory and trading

With **Sort: kind** selected and an empty search box, expand or collapse several inventory categories at once. The inventory and market each have their own **Grid** and **List** switch.

| Storage Ring | Market |
| --- | --- |
| [![Inventory grid with an item's action menu](docs/screenshots/inventory.png)](docs/screenshots/inventory.png) | [![Market grid with lot prices and a selection menu](docs/screenshots/market.png)](docs/screenshots/market.png) |

### Gathering

Each resource has its own filters. For example, hide tier I and II ore while keeping all herbs visible. The counter shows visible matches out of all matches. Preferences are stored in `user://lotus_gather.cfg`.

**Filters only change the list of targets.** You can still find other materials while gathering. A lower base weight means a rarer find under otherwise equal conditions. Terrain and bonuses affect the actual odds. Unknown weights appear as **?** and sort last.

![Independent herb, ore, wood and jade filters in a single search](docs/screenshots/gather-search.png)

## Updating and removing Lotus

- **Update** by closing the game and extracting the ZIP into the game folder. Replace the files when prompted. If you share `override.cfg` with other mods, keep your merged file.
- **Remove** the `Lotus` folder and its three entries from `override.cfg`. If Lotus was the only reason for that file, you can remove it or restore your backup.

Lotus uses the game's own actions and leaves the original executable, libraries and game rules intact. The game is required. Screenshots show Ascension Sandbox with Lotus installed. The material names and base weights in [GatherWeights.gd](Lotus/GatherWeights.gd) come from the game's 0.14.19 material data.

[Report a problem](https://github.com/DmChekhov/AS-Lotus-UI-Overhaul/issues) with your game version, UI language, resolution, scale and steps to reproduce it. A screenshot helps.
