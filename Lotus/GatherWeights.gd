extends RefCounted
## Base weights from Cultivation.Sim.Data.materials.json in Ascension 0.14.19.
## Includes hidden and non-wild entries. A weight of zero is a valid value.

const GRADES := ["", "Yellow", "Mystic", "Earth", "Heaven", "Immortal", "Celestial", "Primordial"]

# The key is the material kind, then its tier, then MaterialDef.Name.
const WEIGHTS := {
    "Herb": {
        1: {
            "Blood Ginseng": 8.0, "Bloodvine Root": 8.0, "Calming Lotus": 2.0,
            "Qi Gathering Grass": 10.0, "Sea-Lamp Kelp": 9.0, "Snake Venom Flower": 6.0,
            "Wild Blade Grass": 5.0, "Wild Harmony Ginseng": 5.0, "Wild Mountain Root": 5.0,
            "Wild Snow Lotus": 5.0, "Wild Thunder Moss": 5.0, "Wind Chime Grass": 7.0,
        },
        2: {
            "Cloud Mist Mushroom": 5.0, "Fire Dragon Pod": 4.0,
            "Foundation Establishment Flower": 1.0, "Frost Soul Lotus": 4.0,
            "Heart-Calming Orchid": 4.0, "Purple Spirit Mushroom": 5.0, "Spirit Blade Grass": 3.0,
            "Spirit Evergreen Vine": 3.0, "Spirit Feather Grass": 3.0,
            "Spirit Harmony Ginseng": 3.0, "Thunderroot Vine": 4.0,
        },
        3: {
            "Dragon Blood Grass": 3.0, "Ghost Orchid": 3.0, "Golden Core Lotus": 0.5,
            "Hundred-Year Feather Grass": 1.5, "Hundred-Year Harmony Ginseng": 1.5,
            "Hundred-Year Mountain Root": 1.5, "Hundred-Year Snow Lotus": 1.5,
            "Hundred-Year Thunder Moss": 1.5, "Jade Bamboo Heart": 3.0, "Long Kelp Heart": 3.0,
            "Thousand-Year Ginseng": 0.5,
        },
        4: {
            "Dragon Blood Vine": 2.0, "Moon Shadow Lily": 1.5, "Nascent Heart Flower": 0.25,
            "Nine-Leaf Soul Grass": 0.25, "Purple Cloud Ginseng": 1.5,
            "Sun-Moon Longevity Grass": 1.0, "Thousand-Year Blade Grass": 0.8,
            "Thousand-Year Feather Grass": 0.8, "Thousand-Year Harmony Ginseng": 0.8,
            "Thousand-Year Tide Lotus": 0.8,
        },
        5: {
            "Blackwater Lotus": 0.5, "Heaven-Born Blade Grass": 0.35,
            "Heaven-Born Feather Grass": 0.35, "Heaven-Born Harmony Ginseng": 0.35,
            "Heaven-Born Snow Lotus": 0.35, "Heaven-Born Thunder Moss": 0.35,
            "Heaven-Born Tide Lotus": 0.35, "Heaven-Defying Lingzhi": 0.1, "Immortal Peach": 0.1,
            "Phoenix Tail Flower": 0.5,
        },
        6: {
            "Celestial Dew Lotus": 0.25, "Cloud-Born Blade Grass": 0.8,
            "Cloud-Born Flame Pod": 0.8, "Cloud-Born Harmony Ginseng": 0.8,
            "Cloud-Born Mountain Root": 0.8, "Cloud-Born Snow Lotus": 0.8,
            "Cloud-Born Thunder Moss": 0.8, "Immortal Vitality Vine": 1.5,
            "Star Soul Grass": 0.25,
        },
        7: {
            "Chaos Lotus Seed": 0.1, "Chaos-Born Blade Grass": 0.3,
            "Chaos-Born Feather Grass": 0.3, "Chaos-Born Harmony Ginseng": 0.3,
            "Chaos-Born Snow Lotus": 0.3, "Chaos-Born Thunder Moss": 0.3,
            "Chaos-Born Tide Lotus": 0.3, "Ninefold Sun Pod": 0.5, "Primordial Soul Flower": 0.1,
        },
    },
    "Ore": {
        1: {
            "Black Iron": 10.0, "Ember Iron": 8.0, "Raw Frost Steel": 5.0, "Raw Gale Silver": 5.0,
            "Raw Mountain Iron": 5.0, "Raw Pure Iron": 5.0, "Raw Thunder Bronze": 5.0,
            "Spirit Copper": 8.0, "Tide Iron": 8.0, "Verdant Iron": 8.0,
        },
        2: {
            "Cold Iron": 5.0, "Drowned Bronze": 6.0, "Glacial Steel": 5.0, "Moon Silver": 4.0,
            "Mountain Heart Stone": 5.0, "Red Flame Gold": 4.0, "Spirit Gengjin Gold": 3.0,
            "Spirit Pure Iron": 3.0, "Spirit Thunder Bronze": 3.0, "Spirit Verdant Ore": 3.0,
            "Wind Chime Silver": 5.0,
        },
        3: {
            "Deep-Vein Pure Iron": 1.5, "Deep-Vein Tide Iron": 1.5, "Deep-Vein Verdant Ore": 1.5,
            "Earth Marrow Jade": 2.0, "Flame Crystal": 3.0, "Frostmarrow Iron": 3.0,
            "Gale Steel": 2.0, "Salt-Eaten Keel Iron": 3.0, "Starfall Iron": 2.0,
            "Thunder Bronze": 3.0,
        },
        4: {
            "Abyssal Black Gold": 1.5, "Ancient Flame Copper": 0.8, "Ancient Frost Steel": 0.8,
            "Ancient Gale Silver": 0.8, "Ancient Mountain Iron": 0.8, "Ancient Pure Iron": 0.8,
            "Ancient Verdant Ore": 0.8, "Purple Thunder Crystal": 1.0, "Void Meteor Gold": 1.0,
        },
        5: {
            "Heaven-Fallen Flame Copper": 0.35, "Heaven-Fallen Frost Steel": 0.35,
            "Heaven-Fallen Gale Silver": 0.35, "Heaven-Fallen Mountain Iron": 0.35,
            "Heaven-Fallen Pure Iron": 0.35, "Heaven-Fallen Thunder Bronze": 0.35,
            "Heaven-Fallen Tide Iron": 0.35, "Heaven-Fallen Verdant Ore": 0.35,
            "Heavenly Meteor Iron": 0.5, "Primordial Chaos Iron": 0.4,
        },
        6: {
            "Abyssal Tide Iron": 1.5, "Celestial Iron": 1.5, "Cloud-Thunder Bronze": 1.5,
            "Everfrost Steel": 1.5, "Evergreen Adamant": 1.5, "Heaven-Shield Stone": 1.5,
            "Star Pure Iron": 0.8, "Sun-Flame Copper": 1.5, "Void Silver": 1.5,
        },
        7: {
            "Chaos Flame Copper": 0.3, "Chaos Frost Steel": 0.3, "Chaos Gale Silver": 0.3,
            "Chaos Pure Iron": 0.3, "Chaos Thunder Bronze": 0.3, "Chaos Tide Iron": 0.3,
            "Chaos Verdant Ore": 0.3, "Primordial Adamant": 0.4, "Star-Core Gold": 0.4,
            "Void Whale's Bone": 0.0,
        },
    },
    "Wood": {
        1: {
            "Cloud Bamboo Wood": 6.5, "Emberpine Wood": 6.5, "Frost Cypress Wood": 6.5,
            "Ironheart Wood": 6.5, "Plain Spirit Wood": 6.5, "Spirit Wood": 10.0,
            "Stoneroot Wood": 6.5, "Thunder Oak Wood": 6.5, "Tidewillow Wood": 6.5,
        },
        2: {
            "Bowstring Yew Wood": 3.0, "Chime Paulownia Wood": 3.0, "Ghost Willow Wood": 4.0,
            "Hundred-Year Cloud Bamboo Wood": 4.0, "Hundred-Year Emberpine Wood": 4.0,
            "Hundred-Year Frost Cypress Wood": 4.0, "Hundred-Year Ironheart Wood": 4.0,
            "Hundred-Year Plain Spirit Wood": 4.0, "Hundred-Year Stoneroot Wood": 4.0,
            "Hundred-Year Thunder Oak Wood": 4.0, "Iron Wood": 5.0,
            "Saber-Thorn Acacia Wood": 3.0, "Spear Ash Wood": 3.0, "Staffwood Rattan Wood": 3.0,
            "Venom Yew Wood": 3.0, "Whipcord Liana Wood": 3.0,
        },
        3: {
            "Bloodheart Banyan Wood": 2.0, "Deep-Root Cloud Bamboo Wood": 2.0,
            "Deep-Root Emberpine Wood": 2.0, "Deep-Root Frost Cypress Wood": 2.0,
            "Deep-Root Ironheart Wood": 2.0, "Deep-Root Plain Spirit Wood": 2.0,
            "Deep-Root Stoneroot Wood": 2.0, "Deep-Root Tidewillow Wood": 2.0,
            "Deep-Root Verdant Camphor Wood": 2.0, "Hammerbeam Oak Wood": 2.0,
            "Lightning-Split Peachwood": 3.0, "Moonshadow Pine Wood": 2.0,
            "Sword-Leaf Bamboo Wood": 2.0, "Thunderstruck Peach Wood": 2.0,
        },
        4: {
            "Devouring Fig Wood": 1.2, "Heartwood of Ages": 1.5, "Mirage Wisteria Wood": 1.2,
            "Phoenix Parasol Wood": 1.0, "Thousand-Year Cloud Bamboo Wood": 0.8,
            "Thousand-Year Frost Cypress Wood": 0.8, "Thousand-Year Ironheart Wood": 0.8,
            "Thousand-Year Plain Spirit Wood": 0.8, "Thousand-Year Stoneroot Wood": 0.8,
            "Thousand-Year Thunder Oak Wood": 0.8, "Thousand-Year Tidewillow Wood": 0.8,
        },
        5: {
            "Heaven-Rooted Cloud Bamboo Wood": 0.35, "Heaven-Rooted Emberpine Wood": 0.35,
            "Heaven-Rooted Frost Cypress Wood": 0.35, "Heaven-Rooted Ironheart Wood": 0.35,
            "Heaven-Rooted Plain Spirit Wood": 0.35, "Heaven-Rooted Stoneroot Wood": 0.35,
            "Heaven-Rooted Thunder Oak Wood": 0.35, "Heaven-Rooted Tidewillow Wood": 0.35,
            "Heaven-Rooted Verdant Camphor Wood": 0.35, "Karmic Bodhi Wood": 0.8,
            "Voidbark Elm Wood": 0.8,
        },
        6: {
            "Fusang Wood": 1.5, "Hourglass Cedar Wood": 0.5, "Immortal Cloud Bamboo Wood": 1.5,
            "Immortal Frost Cypress Wood": 1.5, "Immortal Ironheart Wood": 1.5,
            "Immortal Plain Spirit Wood": 1.5, "Immortal Stoneroot Wood": 1.5,
            "Immortal Thunder Oak Wood": 1.5, "Immortal Tidewillow Wood": 1.5,
            "Immortal Verdant Camphor Wood": 1.5,
        },
        7: {
            "Jianmu Heartwood": 0.1, "Primordial Cloud Bamboo Wood": 0.3,
            "Primordial Emberpine Wood": 0.3, "Primordial Frost Cypress Wood": 0.3,
            "Primordial Ironheart Wood": 0.3, "Primordial Plain Spirit Wood": 0.3,
            "Primordial Stoneroot Wood": 0.3, "Primordial Thunder Oak Wood": 0.3,
            "Primordial Tidewillow Wood": 0.3, "World Tree Branch": 0.4,
        },
    },
    "Jade": {
        1: {
            "Reef Pearl": 10.0, "Rough Flame Jade": 5.0, "Rough Frost Jade": 5.0,
            "Rough Gold Jade": 5.0, "Rough Green Jade": 5.0, "Rough Pure Jade": 5.0,
            "Rough Thunder Jade": 5.0, "Rough Water Jade": 5.0, "Rough Wind Jade": 5.0,
            "Spirit Jade": 10.0,
        },
        2: {
            "Array Flag Silk": 5.0, "Earthvein Jade": 5.0, "Spirit Frost Jade": 3.0,
            "Spirit Gold Jade": 3.0, "Spirit Green Jade": 3.0, "Spirit Pure Jade": 3.0,
            "Spirit Thunder Jade": 3.0, "Spirit Water Jade": 3.0, "Veil Jade": 5.0,
            "Warm Jade": 5.0,
        },
        3: {
            "Deep Flame Jade": 1.5, "Deep Frost Jade": 1.5, "Deep Pure Jade": 1.5,
            "Deep Thunder Jade": 1.5, "Deep Water Jade": 1.5, "Killing Intent Jade": 3.0,
            "Moon-Tide Pearl": 3.0, "Soul-Nourishing Jade": 2.0, "Spirit Gathering Jade": 3.0,
            "Void Crystal": 2.0,
        },
        4: {
            "Ancient Flame Jade": 0.8, "Ancient Frost Jade": 0.8, "Ancient Gold Jade": 0.8,
            "Ancient Green Jade": 0.8, "Ancient Pure Jade": 0.8, "Ancient Thunder Jade": 0.8,
            "Ancient Wind Jade": 0.8, "Ancient Yellow Jade": 0.8, "Pearl of Grief": 0.0,
            "Star Core Jade": 1.0, "Water Soul Jade": 1.5, "Whale-Road Amber": 1.0,
        },
        5: {
            "Abyss Pearl": 0.5, "Heaven Flame Jade": 0.35, "Heaven Frost Jade": 0.35,
            "Heaven Gold Jade": 0.35, "Heaven Green Jade": 0.35, "Heaven Pure Jade": 0.35,
            "Heaven Thunder Jade": 0.35, "Heaven Water Jade": 0.35, "Heaven Wind Jade": 0.35,
            "Heaven Yellow Jade": 0.35,
        },
        6: {
            "Immortal Jade": 1.5, "Star Flame Jade": 0.8, "Star Frost Jade": 0.8,
            "Star Gold Jade": 0.8, "Star Green Jade": 0.8, "Star Pure Jade": 0.8,
            "Star Thunder Jade": 0.8, "Star Water Jade": 0.8, "Star Wind Jade": 0.8,
        },
        7: {
            "Chaos Flame Jade": 0.3, "Chaos Frost Jade": 0.3, "Chaos Green Jade": 0.3,
            "Chaos Pure Jade": 0.3, "Chaos Thunder Jade": 0.3, "Chaos Water Jade": 0.3,
            "Chaos Wind Jade": 0.3, "Chaos Yellow Jade": 0.3, "Heaven-Dao Jade": 0.4,
        },
    },
}

## Accepts a plain name, GradedName or the full English Gather option.
static func lookup(kind: String, tier: int, title: String) -> float:
    if tier < 1 or tier >= GRADES.size():
        return -1.0
    var category := kind.strip_edges().get_slice(" (", 0).to_lower().capitalize()
    if not WEIGHTS.has(category):
        return -1.0
    var material := title.strip_edges().trim_prefix("Mostly ")
    material = material.trim_prefix("%s-grade " % GRADES[tier])
    return float(WEIGHTS[category][tier].get(material, -1.0))
