local _, ns = ...

local WritsData = {}
ns.WritsData = WritsData

-- Starter Craftsman's Writs catalog for WoW: Forever
-- Factions:
--   "ACA" = Azeroth Commerce Authority (Alliance)
--   "DSL" = Durotar Supply and Logistics (Horde)
--   "BOTH" = Neutral/shared craftables
-- Plus runtime auto-capture of any Forever Craftsman's Writ accepted at a quest giver (saved in AstralEdgeDB.customWrits).
WritsData.STARTER = {
    {
        id = "writ_dense_sharpening",
        name = "Writ: Dense Sharpening Stones",
        tier = "Artisan",
        faction = "BOTH",
        rep = 150,
        reqItemID = 12404,
        reqQty = 20,
        craftMats = { { id = 12365, qty = 20 } }, -- Dense Stone
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_thorium_widget",
        name = "Writ: Thorium Widgets",
        tier = "Artisan",
        faction = "BOTH",
        rep = 200,
        reqItemID = 15994,
        reqQty = 6,
        craftMats = { { id = 12359, qty = 18 }, { id = 14047, qty = 6 } }, -- Thorium Bar + Runecloth
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_heavy_runecloth_bandage",
        name = "Writ: Heavy Runecloth Bandages",
        tier = "Artisan",
        faction = "BOTH",
        rep = 125,
        reqItemID = 14530,
        reqQty = 20,
        craftMats = { { id = 14047, qty = 40 } }, -- Runecloth
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_major_healing",
        name = "Writ: Major Healing Potions",
        tier = "Artisan",
        faction = "BOTH",
        rep = 200,
        reqItemID = 13446,
        reqQty = 5,
        craftMats = { { id = 13467, qty = 10 }, { id = 13465, qty = 5 } }, -- Icecap + Silversage
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_goblin_sapper",
        name = "Writ: Goblin Sapper Charges",
        tier = "Artisan",
        faction = "BOTH",
        rep = 250,
        reqItemID = 10646,
        reqQty = 5,
        craftMats = { { id = 4338, qty = 5 }, { id = 10560, qty = 5 }, { id = 10505, qty = 15 } },
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_brilliant_mana_oil",
        name = "Writ: Brilliant Mana Oil",
        tier = "Artisan",
        faction = "BOTH",
        rep = 250,
        reqItemID = 20748,
        reqQty = 3,
        craftMats = { { id = 14344, qty = 6 }, { id = 8831, qty = 9 } },
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_rugged_armor_kit",
        name = "Writ: Rugged Armor Kits",
        tier = "Expert",
        faction = "BOTH",
        rep = 125,
        reqItemID = 15564,
        reqQty = 8,
        craftMats = { { id = 8170, qty = 40 } }, -- Rugged Leather
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_mageweave_bag",
        name = "Writ: Mageweave Bags",
        tier = "Expert",
        faction = "BOTH",
        rep = 120,
        reqItemID = 10050,
        reqQty = 4,
        craftMats = { { id = 4338, qty = 64 } }, -- Mageweave Cloth
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_iron_grenade",
        name = "Writ: Iron Grenades",
        tier = "Expert",
        faction = "BOTH",
        rep = 110,
        reqItemID = 4390,
        reqQty = 10,
        craftMats = { { id = 3575, qty = 5 }, { id = 4377, qty = 5 }, { id = 4306, qty = 5 } },
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_bronze_tube",
        name = "Writ: Bronze Tubes",
        tier = "Journeyman",
        faction = "BOTH",
        rep = 75,
        reqItemID = 4371,
        reqQty = 6,
        craftMats = { { id = 2841, qty = 12 } }, -- Bronze Bar
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_frost_oil",
        name = "Writ: Frost Oil",
        tier = "Expert",
        faction = "BOTH",
        rep = 140,
        reqItemID = 3829,
        reqQty = 4,
        craftMats = { { id = 3819, qty = 16 }, { id = 3821, qty = 8 } }, -- Wintersbite + Goldthorn
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
    {
        id = "writ_mithril_spurs",
        name = "Writ: Mithril Spurs",
        tier = "Expert",
        faction = "BOTH",
        rep = 135,
        reqItemID = 7969,
        reqQty = 4,
        craftMats = { { id = 3860, qty = 16 }, { id = 7912, qty = 12 } }, -- Mithril Bar + Solid Stone
        npc = "Supply Quartermaster",
        zone = "Capital / Hub",
    },
}

-- Embedded WoW: Forever Craftsman's Writs (150 writs exported via `/ae exportwrits`).
-- Compact schema: { q = questID, w = writItemID, r = reqItemID, n = reqQty, rep = rep, t = tier, npc = npcName, s = shortName }
WritsData.BUILTIN_WRITS = {
    { q = 94004, w = 264011, r = 3391, n = 1, rep = 175, t = "Expert", npc = "Sos'mol", s = "Elixir of Ogre's Strength" },
    { q = 94212, w = 264012, r = 3383, n = 1, rep = 175, t = "Expert", npc = "Muggol Breezebeard", s = "Elixir of Wisdom" },
    { q = 94213, w = 264013, r = 3385, n = 1, rep = 175, t = "Expert", npc = "Ash'alari", s = "Lesser Mana Potion" },
    { q = 94214, w = 264014, r = 6048, n = 1, rep = 175, t = "Expert", npc = "Kzixx", s = "Shadow Protection Potion" },
    { q = 94215, w = 264015, r = 5634, n = 1, rep = 175, t = "Expert", npc = "Webbed Mudsnout Gnoll", s = "Free Action Potion" },
    { q = 94216, w = 264016, r = 3390, n = 1, rep = 175, t = "Expert", npc = "Ziz Fizziks", s = "Elixir of Lesser Agility" },
    { q = 94217, w = 264017, r = 3388, n = 1, rep = 175, t = "Expert", npc = "Short John Mithril", s = "Lesser Troll's Blood Elixir" },
    { q = 94218, w = 264018, r = 8951, n = 1, rep = 175, t = "Expert", npc = "Rizzle Brassbolts", s = "Elixir of Defense" },
    { q = 94219, w = 264019, r = 5996, n = 1, rep = 175, t = "Expert", npc = "Kixxle", s = "Draught of Water Breathing" },
    { q = 94220, w = 264020, r = 5540, n = 1, rep = 175, t = "Expert", npc = "Alan Sneeks", s = "Pearl-Handled Dagger" },
    { q = 94221, w = 264021, r = 11128, n = 1, rep = 175, t = "Expert", npc = "Muggol Breezebeard", s = "Golden Rod" },
    { q = 94222, w = 264022, r = 5541, n = 1, rep = 175, t = "Expert", npc = "Cowardly Peon", s = "Iridescent Hammer" },
    { q = 94223, w = 264023, r = 15869, n = 1, rep = 175, t = "Expert", npc = "Supply Quartermaster", s = "Silver Skeleton Key" },
    { q = 94224, w = 264024, r = 3491, n = 1, rep = 175, t = "Expert", npc = "Gorgrash", s = "Heavy Bronze Mace" },
    { q = 94225, w = 264025, r = 2865, n = 1, rep = 175, t = "Expert", npc = "Ziz Fizziks", s = "Rough Bronze Leggings" },
    { q = 94226, w = 264026, r = 3485, n = 1, rep = 175, t = "Expert", npc = "\"Sea Wolf\" MacKinley", s = "Green Iron Gauntlets" },
    { q = 94227, w = 264027, r = 3848, n = 1, rep = 175, t = "Expert", npc = "\"Plucky\" Johnson", s = "Big Bronze Knife" },
    { q = 94228, w = 264028, r = 3484, n = 1, rep = 175, t = "Expert", npc = "Kixxle", s = "Green Iron Boots" },
    { q = 94229, w = 264029, r = 5507, n = 1, rep = 175, t = "Expert", npc = "Alan Sneeks", s = "Ornate Spyglass" },
    { q = 94230, w = 264030, r = 4384, n = 1, rep = 175, t = "Expert", npc = "Alyce", s = "Explosive Sheep" },
    { q = 94231, w = 264031, r = 4383, n = 1, rep = 175, t = "Expert", npc = "Grembly", s = "Moonsight Rifle" },
    { q = 94232, w = 264032, r = 4381, n = 1, rep = 175, t = "Expert", npc = "Kzixx", s = "Minor Recombobulator" },
    { q = 94233, w = 264033, r = 6712, n = 1, rep = 175, t = "Expert", npc = "Gorgrash", s = "Practice Lock" },
    { q = 94234, w = 264034, r = 4373, n = 1, rep = 175, t = "Expert", npc = "Ziz Fizziks", s = "Shadow Goggles" },
    { q = 94235, w = 264035, r = 7506, n = 1, rep = 175, t = "Expert", npc = "Scooty", s = "Gnomish Universal Remote" },
    { q = 94236, w = 264036, r = 4380, n = 1, rep = 175, t = "Expert", npc = "Razzeric", s = "Big Bronze Bomb" },
    { q = 94237, w = 264037, r = 8069, n = 1, rep = 175, t = "Expert", npc = "Kixxle", s = "Crafted Solid Shot" },
    { q = 94238, w = 264038, r = 18662, n = 1, rep = 175, t = "Expert", npc = "Sos'mol", s = "Heavy Leather Ball" },
    { q = 94239, w = 264039, r = 5958, n = 1, rep = 175, t = "Expert", npc = "Alyce", s = "Fine Leather Pants" },
    { q = 94240, w = 264040, r = 7349, n = 1, rep = 175, t = "Expert", npc = "Murache", s = "Herbalist's Gloves" },
    { q = 94241, w = 264041, r = 2317, n = 1, rep = 175, t = "Expert", npc = "Kzixx", s = "Dark Leather Tunic" },
    { q = 94242, w = 264042, r = 7358, n = 1, rep = 175, t = "Expert", npc = "Kris Legace", s = "Pilferer's Gloves" },
    { q = 94243, w = 264043, r = 7371, n = 1, rep = 175, t = "Expert", npc = "Ziz Fizziks", s = "Heavy Quiver" },
    { q = 94244, w = 264044, r = 4252, n = 1, rep = 175, t = "Expert", npc = "Narkk", s = "Dark Leather Shoulders" },
    { q = 94245, w = 264045, r = 4254, n = 1, rep = 175, t = "Expert", npc = "Goblin Pit Boss", s = "Barbaric Gloves" },
    { q = 94246, w = 264046, r = 7284, n = 1, rep = 175, t = "Expert", npc = "Kixxle", s = "Red Whelp Gloves" },
    { q = 94247, w = 264047, r = 5766, n = 1, rep = 175, t = "Expert", npc = "Alan Sneeks", s = "Lesser Wizard's Robe" },
    { q = 94248, w = 264048, r = 6263, n = 1, rep = 175, t = "Expert", npc = "Alyce", s = "Blue Overalls" },
    { q = 94249, w = 264049, r = 7048, n = 1, rep = 175, t = "Expert", npc = "Cowardly Peon", s = "Azure Silk Hood" },
    { q = 94250, w = 264050, r = 4245, n = 1, rep = 175, t = "Expert", npc = "Kzixx", s = "Small Silk Pack" },
    { q = 94251, w = 264051, r = 4317, n = 1, rep = 175, t = "Expert", npc = "Bath'rah the Windwatcher", s = "Phoenix Pants" },
    { q = 94252, w = 264052, r = 4313, n = 1, rep = 175, t = "Expert", npc = "Ziz Fizziks", s = "Red Woolen Boots" },
    { q = 94253, w = 264053, r = 10048, n = 1, rep = 175, t = "Expert", npc = "Hekshi", s = "Colorful Kilt" },
    { q = 94254, w = 264054, r = 6264, n = 1, rep = 175, t = "Expert", npc = "Magus Tirth", s = "Greater Adept's Robe" },
    { q = 94255, w = 264055, r = 4321, n = 1, rep = 175, t = "Expert", npc = "Kixxle", s = "Spider Silk Slippers" },
    { q = 94256, w = 264056, r = 6050, n = 1, rep = 225, t = "Artisan", npc = "Lotwil Veriatus", s = "Frost Protection Potion" },
    { q = 94257, w = 264057, r = 3823, n = 1, rep = 225, t = "Artisan", npc = "Centaur Pariah", s = "Lesser Invisibility Potion" },
    { q = 94258, w = 264058, r = 4623, n = 1, rep = 225, t = "Artisan", npc = "Mudcrush Durtfeet", s = "Lesser Stoneshield Potion" },
    { q = 94259, w = 264059, r = 6052, n = 1, rep = 225, t = "Artisan", npc = "Greta Mosshoof", s = "Nature Protection Potion" },
    { q = 94260, w = 264060, r = 10592, n = 1, rep = 225, t = "Artisan", npc = "Scout Raroul", s = "Catseye Draught" },
    { q = 94261, w = 264061, r = 5633, n = 1, rep = 225, t = "Artisan", npc = "Dendrite Starblaze", s = "Great Rage Potion" },
    { q = 94262, w = 264062, r = 3827, n = 1, rep = 225, t = "Artisan", npc = "Spek", s = "Mana Potion" },
    { q = 94263, w = 264063, r = 6049, n = 1, rep = 225, t = "Artisan", npc = "Durganon", s = "Fire Protection Potion" },
    { q = 94264, w = 264064, r = 3824, n = 1, rep = 225, t = "Artisan", npc = "Mukomonji", s = "Shadow Oil" },
    { q = 94265, w = 264065, r = 9061, n = 1, rep = 225, t = "Artisan", npc = "Alchemist Pestlezugg", s = "Goblin Rocket Fuel" },
    { q = 94266, w = 264066, r = 8949, n = 1, rep = 225, t = "Artisan", npc = "Juo", s = "Elixir of Agility" },
    { q = 94267, w = 264067, r = 9144, n = 1, rep = 225, t = "Artisan", npc = "Spark Nilminer", s = "Wildvine Potion" },
    { q = 94268, w = 264068, r = 7922, n = 1, rep = 225, t = "Artisan", npc = "Furious Shadowforge Digger", s = "Steel Plate Helm" },
    { q = 94269, w = 264069, r = 9060, n = 1, rep = 225, t = "Artisan", npc = "Bibbly F'utzbuckle", s = "Inlaid Mithril Cylinder" },
    { q = 94270, w = 264070, r = 6041, n = 1, rep = 225, t = "Artisan", npc = "Ugbert", s = "Steel Weapon Chain" },
    { q = 94271, w = 264071, r = 7928, n = 1, rep = 225, t = "Artisan", npc = "Taronn Redfeather", s = "Ornate Mithril Shoulders" },
    { q = 94272, w = 264072, r = 7942, n = 1, rep = 225, t = "Artisan", npc = "Scout Raroul", s = "Blue Glittering Axe" },
    { q = 94273, w = 264073, r = 3853, n = 1, rep = 225, t = "Artisan", npc = "Meliri", s = "Moonsteel Broadsword" },
    { q = 94274, w = 264074, r = 3837, n = 1, rep = 225, t = "Artisan", npc = "Spek", s = "Golden Scale Coif" },
    { q = 94275, w = 264075, r = 7964, n = 1, rep = 225, t = "Artisan", npc = "Master Smith Burninate", s = "Solid Sharpening Stone" },
    { q = 94276, w = 264076, r = 7943, n = 1, rep = 225, t = "Artisan", npc = "Mukomonji", s = "Wicked Mithril Blade" },
    { q = 94277, w = 264077, r = 11144, n = 1, rep = 225, t = "Artisan", npc = "Spigot Operator Luglunket", s = "Truesilver Rod" },
    { q = 94278, w = 264078, r = 9366, n = 1, rep = 225, t = "Artisan", npc = "Gilveradin Sunchaser", s = "Golden Scale Gauntlets" },
    { q = 94279, w = 264079, r = 7941, n = 1, rep = 225, t = "Artisan", npc = "Torwa Pathfinder", s = "Heavy Mithril Axe" },
    { q = 94280, w = 264080, r = 4396, n = 1, rep = 225, t = "Artisan", npc = "Garyanne Fleezlebop", s = "Mechanical Dragonling" },
    { q = 94281, w = 264081, r = 4392, n = 1, rep = 225, t = "Artisan", npc = "Bibbly F'utzbuckle", s = "Advanced Target Dummy" },
    { q = 94282, w = 264082, r = 4393, n = 1, rep = 225, t = "Artisan", npc = "The Ravenous", s = "Craftsman's Monocle" },
    { q = 94283, w = 264083, r = 4395, n = 1, rep = 225, t = "Artisan", npc = "Jessir Moonbow", s = "Goblin Land Mine" },
    { q = 94284, w = 264084, r = 10501, n = 1, rep = 225, t = "Artisan", npc = "Scout Raroul", s = "Catseye Ultra Goggles" },
    { q = 94285, w = 264085, r = 10560, n = 1, rep = 225, t = "Artisan", npc = "Narianna", s = "Unstable Trigger" },
    { q = 94286, w = 264086, r = 4852, n = 1, rep = 225, t = "Artisan", npc = "Spek", s = "Flash Bomb" },
    { q = 94287, w = 264087, r = 10500, n = 1, rep = 225, t = "Artisan", npc = "Durganon", s = "Fire Goggles" },
    { q = 94288, w = 264088, r = 10514, n = 1, rep = 225, t = "Artisan", npc = "Bullets Bigblast", s = "Mithril Frag Bomb" },
    { q = 94289, w = 264089, r = 10498, n = 1, rep = 225, t = "Artisan", npc = "Jhordy Lapforge", s = "Gyromatic Micro-Adjuster" },
    { q = 94290, w = 264090, r = 11590, n = 1, rep = 225, t = "Artisan", npc = "Rhapsody Shindigger", s = "Mechanical Repair Kit" },
    { q = 94291, w = 264091, r = 16005, n = 1, rep = 225, t = "Artisan", npc = "Gibbert", s = "Dark Iron Bomb" },
    { q = 94292, w = 264092, r = 8174, n = 1, rep = 225, t = "Artisan", npc = "Garek", s = "Comfortable Leather Hat" },
    { q = 94293, w = 264093, r = 5965, n = 1, rep = 225, t = "Artisan", npc = "Azore Aldamort", s = "Guardian Cloak" },
    { q = 94294, w = 264094, r = 7378, n = 1, rep = 225, t = "Artisan", npc = "The Ravenous", s = "Dusky Bracers" },
    { q = 94295, w = 264095, r = 8214, n = 1, rep = 225, t = "Artisan", npc = "Ivy Leafrunner", s = "Wild Leather Helmet" },
    { q = 94296, w = 264096, r = 8210, n = 1, rep = 225, t = "Artisan", npc = "Scout Raroul", s = "Wild Leather Shoulders" },
    { q = 94297, w = 264097, r = 8217, n = 1, rep = 225, t = "Artisan", npc = "Narianna", s = "Quickdraw Quiver" },
    { q = 94298, w = 264098, r = 7391, n = 1, rep = 225, t = "Artisan", npc = "Spek", s = "Swift Boots" },
    { q = 94299, w = 264099, r = 8192, n = 1, rep = 225, t = "Artisan", npc = "Evonice Sootsmoker", s = "Nightscape Shoulders" },
    { q = 94300, w = 264100, r = 8201, n = 1, rep = 225, t = "Artisan", npc = "Mukomonji", s = "Big Voodoo Mask" },
    { q = 94301, w = 264101, r = 8200, n = 1, rep = 225, t = "Artisan", npc = "Yeh'kinya", s = "Big Voodoo Robe" },
    { q = 94302, w = 264102, r = 8189, n = 1, rep = 225, t = "Artisan", npc = "Juo", s = "Turtle Scale Breastplate" },
    { q = 94303, w = 264103, r = 8218, n = 1, rep = 225, t = "Artisan", npc = "Nergal", s = "Thick Leather Ammo Pouch" },
    { q = 94304, w = 264104, r = 10050, n = 1, rep = 225, t = "Artisan", npc = "Rigglefuzz", s = "Mageweave Bag" },
    { q = 94305, w = 264105, r = 10023, n = 1, rep = 225, t = "Artisan", npc = "Willow", s = "Shadoweave Gloves" },
    { q = 94306, w = 264106, r = 7063, n = 1, rep = 225, t = "Artisan", npc = "Tabetha", s = "Crimson Silk Robe" },
    { q = 94307, w = 264107, r = 10004, n = 1, rep = 225, t = "Artisan", npc = "Eridan Bluewind", s = "Shadoweave Robe" },
    { q = 94308, w = 264108, r = 22246, n = 1, rep = 225, t = "Artisan", npc = "Impsy", s = "Enchanted Mageweave Pouch" },
    { q = 94309, w = 264109, r = 4329, n = 1, rep = 225, t = "Artisan", npc = "Mylentha Riverbend", s = "Star Belt" },
    { q = 94310, w = 264110, r = 9998, n = 1, rep = 225, t = "Artisan", npc = "Spek", s = "Black Mageweave Vest" },
    { q = 94311, w = 264111, r = 10009, n = 1, rep = 225, t = "Artisan", npc = "Lookout Captain Lolo Longstriker", s = "Red Mageweave Pants" },
    { q = 94312, w = 264112, r = 10052, n = 1, rep = 225, t = "Artisan", npc = "Bullets Bigblast", s = "Orange Martial Shirt" },
    { q = 94313, w = 264113, r = 10008, n = 1, rep = 225, t = "Artisan", npc = "Vizzklick", s = "White Bandit Mask" },
    { q = 94314, w = 264114, r = 10042, n = 1, rep = 225, t = "Artisan", npc = "Atal'ai Exile", s = "Cindercloth Robe" },
    { q = 94315, w = 264115, r = 7061, n = 1, rep = 225, t = "Artisan", npc = "Petra Grossen", s = "Earthen Silk Belt" },
    { q = 94316, w = 264116, r = 9224, n = 1, rep = 300, t = "Artisan", npc = "Archmage Xylem", s = "Potion of Demonslaying" },
    { q = 94317, w = 264117, r = 12190, n = 1, rep = 300, t = "Artisan", npc = "Kum'isha the Collector", s = "Dreamless Sleep Potion" },
    { q = 94318, w = 264118, r = 13457, n = 1, rep = 300, t = "Artisan", npc = "Gorzeeki Wildeyes", s = "Greater Fire Protection Potion" },
    { q = 94319, w = 264119, r = 9233, n = 1, rep = 300, t = "Artisan", npc = "Hastings", s = "Draught of Detect Demon" },
    { q = 94320, w = 264120, r = 9088, n = 1, rep = 300, t = "Artisan", npc = "Adon", s = "Gift of Arthas" },
    { q = 94321, w = 264121, r = 13513, n = 1, rep = 300, t = "Artisan", npc = "Earthcaller Franzahl", s = "Flask of Chromatic Resistance" },
    { q = 94322, w = 264122, r = 3387, n = 1, rep = 300, t = "Artisan", npc = "Jarund Stoutstrider", s = "Limited Invulnerability Potion" },
    { q = 94323, w = 264123, r = 18253, n = 1, rep = 300, t = "Artisan", npc = "Kirala Fairgrass", s = "Major Rejuvenation Potion" },
    { q = 94324, w = 264124, r = 246948, n = 1, rep = 300, t = "Artisan", npc = "Bor'dorc", s = "Distilled Firewater" },
    { q = 94325, w = 264125, r = 12417, n = 1, rep = 300, t = "Artisan", npc = "Rayan Dawnrisen", s = "Radiant Circlet" },
    { q = 94326, w = 264126, r = 12416, n = 1, rep = 300, t = "Artisan", npc = "Kum'isha the Collector", s = "Radiant Belt" },
    { q = 94327, w = 264127, r = 7929, n = 1, rep = 300, t = "Artisan", npc = "Ugkragg", s = "Orcish War Leggings" },
    { q = 94328, w = 264128, r = 7969, n = 1, rep = 300, t = "Artisan", npc = "Calliard", s = "Mithril Spurs" },
    { q = 94329, w = 264129, r = 12422, n = 1, rep = 300, t = "Artisan", npc = "Injured Soldier", s = "Imperial Plate Chest" },
    { q = 94330, w = 264130, r = 20549, n = 1, rep = 300, t = "Artisan", npc = "Supply Quartermaster", s = "Darkrune Gauntlets" },
    { q = 94331, w = 264131, r = 12775, n = 1, rep = 300, t = "Artisan", npc = "Cenarion Hold Berserker", s = "Huge Thorium Battleaxe" },
    { q = 94332, w = 264132, r = 15872, n = 1, rep = 300, t = "Artisan", npc = "Suspicious Adventurer", s = "Arcanite Skeleton Key" },
    { q = 94333, w = 264133, r = 7947, n = 1, rep = 300, t = "Artisan", npc = "Xizzer Fizzbolt", s = "Ebon Shiv" },
    { q = 94334, w = 264134, r = 16023, n = 1, rep = 300, t = "Artisan", npc = "Rayan Dawnrisen", s = "Masterwork Target Dummy" },
    { q = 94335, w = 264135, r = 10504, n = 1, rep = 300, t = "Artisan", npc = "Kum'isha the Collector", s = "Green Lens" },
    { q = 94336, w = 264136, r = 15996, n = 1, rep = 300, t = "Artisan", npc = "Ugkragg", s = "Lifelike Mechanical Toad" },
    { q = 94337, w = 264137, r = 18645, n = 1, rep = 300, t = "Artisan", npc = "Hastings", s = "Gnomish Alarm-O-Bot" },
    { q = 94338, w = 264138, r = 18587, n = 1, rep = 300, t = "Artisan", npc = "Caretaker Alen", s = "Goblin Jumper Cables XL" },
    { q = 94339, w = 264139, r = 18232, n = 1, rep = 300, t = "Artisan", npc = "Kaylaena Springwhisper", s = "Field Repair Bot 74A" },
    { q = 94340, w = 264140, r = 18631, n = 1, rep = 300, t = "Artisan", npc = "Khur Hornstriker", s = "Truesilver Transformer" },
    { q = 94341, w = 264141, r = 10548, n = 1, rep = 300, t = "Artisan", npc = "Suspicious Adventurer", s = "Sniper Scope" },
    { q = 94342, w = 264142, r = 21277, n = 1, rep = 300, t = "Artisan", npc = "Umi Rumplesnicker", s = "Tranquil Mechanical Yeti" },
    { q = 94343, w = 264143, r = 15087, n = 1, rep = 300, t = "Artisan", npc = "Supply Quartermaster", s = "Wicked Leather Pants" },
    { q = 94344, w = 264144, r = 18258, n = 1, rep = 300, t = "Artisan", npc = "Kum'isha the Collector", s = "Gordok Ogre Suit" },
    { q = 94345, w = 264145, r = 15053, n = 1, rep = 300, t = "Artisan", npc = "Supply Quartermaster", s = "Volcanic Breastplate" },
    { q = 94346, w = 264146, r = 15094, n = 1, rep = 300, t = "Artisan", npc = "Hastings", s = "Runic Leather Headband" },
    { q = 94347, w = 264147, r = 15084, n = 1, rep = 300, t = "Artisan", npc = "Quartermaster Miranda Breechlock", s = "Wicked Leather Bracers" },
    { q = 94348, w = 264148, r = 15075, n = 1, rep = 300, t = "Artisan", npc = "Earthcaller Franzahl", s = "Chimeric Vest" },
    { q = 94349, w = 264149, r = 15080, n = 1, rep = 300, t = "Artisan", npc = "Zannok Hidepiercer", s = "Heavy Scorpid Helm" },
    { q = 94350, w = 264150, r = 15092, n = 1, rep = 300, t = "Artisan", npc = "Fallen Adventurer", s = "Runic Leather Bracers" },
    { q = 94351, w = 264151, r = 15071, n = 1, rep = 300, t = "Artisan", npc = "Blixxrak", s = "Frostsaber Boots" },
    { q = 94352, w = 264152, r = 14130, n = 1, rep = 300, t = "Artisan", npc = "Joy Ar'nareth", s = "Wizardweave Turban" },
    { q = 94353, w = 264153, r = 14046, n = 1, rep = 300, t = "Artisan", npc = "Kum'isha the Collector", s = "Runecloth Bag" },
    { q = 94354, w = 264154, r = 13864, n = 1, rep = 300, t = "Artisan", npc = "Gorzeeki Wildeyes", s = "Runecloth Boots" },
    { q = 94355, w = 264155, r = 10036, n = 1, rep = 300, t = "Artisan", npc = "Hastings", s = "Tuxedo Jacket" },
    { q = 94356, w = 264156, r = 14108, n = 1, rep = 300, t = "Artisan", npc = "Egan", s = "Felcloth Boots" },
    { q = 94357, w = 264157, r = 22251, n = 1, rep = 300, t = "Artisan", npc = "Supply Quartermaster", s = "Cenarion Herb Bag" },
    { q = 94358, w = 264158, r = 10025, n = 1, rep = 300, t = "Artisan", npc = "Hermit Ortell", s = "Shadoweave Mask" },
    { q = 94359, w = 264159, r = 14141, n = 1, rep = 300, t = "Artisan", npc = "Supply Quartermaster", s = "Ghostweave Vest" },
    { q = 94360, w = 264160, r = 21340, n = 1, rep = 300, t = "Artisan", npc = "Zelizax", s = "Soul Pouch" },
}

-- Darkmoon Faire turn-ins (20 repeatable tier quests + 4 epic card decks)
WritsData.DARKMOON = {
    -- Yebb Neblegear (Beast Drops)
    { id = "dmf_paw",     category = "DMF", dmfGroup = "Beast", name = "DMF: Small Furry Paws",     shortName = "Small Furry Paw",     tier = "Tier 1", faction = "BOTH", rep = 100, tickets = 1,  reqItemID = 5134,  reqQty = 5,  npc = "Yebb Neblegear", zone = "Darkmoon Faire" },
    { id = "dmf_pelt",    category = "DMF", dmfGroup = "Beast", name = "DMF: Torn Bear Pelts",      shortName = "Torn Bear Pelt",      tier = "Tier 2", faction = "BOTH", rep = 100, tickets = 4,  reqItemID = 11407, reqQty = 5,  npc = "Yebb Neblegear", zone = "Darkmoon Faire" },
    { id = "dmf_tail",    category = "DMF", dmfGroup = "Beast", name = "DMF: Soft Bushy Tails",     shortName = "Soft Bushy Tail",     tier = "Tier 3", faction = "BOTH", rep = 100, tickets = 8,  reqItemID = 4582,  reqQty = 5,  npc = "Yebb Neblegear", zone = "Darkmoon Faire" },
    { id = "dmf_plume",   category = "DMF", dmfGroup = "Beast", name = "DMF: Vibrant Plumes",       shortName = "Vibrant Plume",       tier = "Tier 4", faction = "BOTH", rep = 100, tickets = 12, reqItemID = 5117,  reqQty = 5,  npc = "Yebb Neblegear", zone = "Darkmoon Faire" },
    { id = "dmf_eye",     category = "DMF", dmfGroup = "Beast", name = "DMF: Evil Bat Eyes",        shortName = "Evil Bat Eye",        tier = "Tier 5", faction = "BOTH", rep = 100, tickets = 20, reqItemID = 11404, reqQty = 10, npc = "Yebb Neblegear", zone = "Darkmoon Faire" },
    { id = "dmf_blood",   category = "DMF", dmfGroup = "Beast", name = "DMF: Glowing Scorpid Blood",shortName = "Glowing Scorpid Blood",tier = "Tier 5",faction = "BOTH", rep = 100, tickets = 20, reqItemID = 19933, reqQty = 10, npc = "Yebb Neblegear", zone = "Darkmoon Faire" },
    -- Chronos (Leatherworking)
    { id = "dmf_boots",   category = "DMF", dmfGroup = "Craft", name = "DMF: Embossed Leather Boots",shortName = "Embossed Leather Boots",tier = "Tier 1",faction = "BOTH", rep = 100, tickets = 1, reqItemID = 2309,  reqQty = 3,  npc = "Chronos",        zone = "Darkmoon Faire" },
    { id = "dmf_armor",   category = "DMF", dmfGroup = "Craft", name = "DMF: Toughened Leather Armor",shortName = "Toughened Leather Armor",tier = "Tier 2",faction = "BOTH", rep = 100, tickets = 4, reqItemID = 2314,  reqQty = 3,  npc = "Chronos",        zone = "Darkmoon Faire" },
    { id = "dmf_harness", category = "DMF", dmfGroup = "Craft", name = "DMF: Barbaric Harness",     shortName = "Barbaric Harness",    tier = "Tier 3", faction = "BOTH", rep = 100, tickets = 8,  reqItemID = 5739,  reqQty = 1,  npc = "Chronos",        zone = "Darkmoon Faire" },
    { id = "dmf_leggings",category = "DMF", dmfGroup = "Craft", name = "DMF: Turtle Scale Leggings",shortName = "Turtle Scale Leggings",tier = "Tier 4",faction = "BOTH", rep = 100, tickets = 12, reqItemID = 8185,  reqQty = 1,  npc = "Chronos",        zone = "Darkmoon Faire" },
    { id = "dmf_kit",     category = "DMF", dmfGroup = "Craft", name = "DMF: Rugged Armor Kits",    shortName = "Rugged Armor Kit",    tier = "Tier 5", faction = "BOTH", rep = 100, tickets = 20, reqItemID = 15564, reqQty = 8,  craftMats = { { id = 8170, qty = 40 } }, npc = "Chronos", zone = "Darkmoon Faire" },
    -- Kerri Hicks (Blacksmithing)
    { id = "dmf_cweight", category = "DMF", dmfGroup = "Craft", name = "DMF: Coarse Weightstones",  shortName = "Coarse Weightstone",  tier = "Tier 1", faction = "BOTH", rep = 100, tickets = 1,  reqItemID = 3240,  reqQty = 10, craftMats = { { id = 2835, qty = 10 }, { id = 2589, qty = 10 } }, npc = "Kerri Hicks", zone = "Darkmoon Faire" },
    { id = "dmf_hgrind",  category = "DMF", dmfGroup = "Craft", name = "DMF: Heavy Grinding Stones",shortName = "Heavy Grinding Stone",tier = "Tier 2", faction = "BOTH", rep = 100, tickets = 4,  reqItemID = 3486,  reqQty = 7,  craftMats = { { id = 2838, qty = 21 } }, npc = "Kerri Hicks", zone = "Darkmoon Faire" },
    { id = "dmf_bracers", category = "DMF", dmfGroup = "Craft", name = "DMF: Green Iron Bracers",   shortName = "Green Iron Bracers",  tier = "Tier 3", faction = "BOTH", rep = 100, tickets = 8,  reqItemID = 3835,  reqQty = 3,  npc = "Kerri Hicks",    zone = "Darkmoon Faire" },
    { id = "dmf_mace",    category = "DMF", dmfGroup = "Craft", name = "DMF: Big Black Mace",       shortName = "Big Black Mace",      tier = "Tier 4", faction = "BOTH", rep = 100, tickets = 12, reqItemID = 7945,  reqQty = 1,  npc = "Kerri Hicks",    zone = "Darkmoon Faire" },
    { id = "dmf_dgrind",  category = "DMF", dmfGroup = "Craft", name = "DMF: Dense Grinding Stones",shortName = "Dense Grinding Stone",tier = "Tier 5", faction = "BOTH", rep = 100, tickets = 20, reqItemID = 12644, reqQty = 8,  craftMats = { { id = 12365, qty = 32 } }, npc = "Kerri Hicks", zone = "Darkmoon Faire" },
    -- Rinling (Engineering)
    { id = "dmf_mod",     category = "DMF", dmfGroup = "Craft", name = "DMF: Copper Modulators",    shortName = "Copper Modulator",    tier = "Tier 1", faction = "BOTH", rep = 100, tickets = 1,  reqItemID = 4363,  reqQty = 5,  craftMats = { { id = 2840, qty = 10 }, { id = 2589, qty = 10 } }, npc = "Rinling", zone = "Darkmoon Faire" },
    { id = "dmf_gizmo",   category = "DMF", dmfGroup = "Craft", name = "DMF: Whirring Bronze Gizmos",shortName = "Whirring Bronze Gizmo",tier = "Tier 2",faction = "BOTH", rep = 100, tickets = 4,  reqItemID = 4375,  reqQty = 7,  craftMats = { { id = 2841, qty = 14 }, { id = 2592, qty = 7 } }, npc = "Rinling", zone = "Darkmoon Faire" },
    { id = "dmf_firework",category = "DMF", dmfGroup = "Craft", name = "DMF: Green Fireworks",      shortName = "Green Firework",      tier = "Tier 3", faction = "BOTH", rep = 100, tickets = 8,  reqItemID = 9313,  reqQty = 36, npc = "Rinling",        zone = "Darkmoon Faire" },
    { id = "dmf_repkit",  category = "DMF", dmfGroup = "Craft", name = "DMF: Mechanical Repair Kits",shortName = "Mechanical Repair Kit",tier = "Tier 4",faction = "BOTH", rep = 100, tickets = 12, reqItemID = 17716, reqQty = 6,  npc = "Rinling",        zone = "Darkmoon Faire" },
    { id = "dmf_widget",  category = "DMF", dmfGroup = "Craft", name = "DMF: Thorium Widgets",      shortName = "Thorium Widget",      tier = "Tier 5", faction = "BOTH", rep = 100, tickets = 20, reqItemID = 15994, reqQty = 6,  craftMats = { { id = 12359, qty = 18 }, { id = 14047, qty = 6 } }, npc = "Rinling", zone = "Darkmoon Faire" },
    -- Professor Thaddeus Paleo (Card Decks: Friendly -> Exalted, 350 rep)
    { id = "dmf_deck_beasts",    category = "DMF", dmfGroup = "Decks", name = "DMF Deck: Beasts",     shortName = "Beasts Deck",     tier = "Deck", faction = "BOTH", rep = 350, tickets = 0, reqItemID = 19228, reqQty = 1, npc = "Professor Thaddeus Paleo", zone = "Darkmoon Faire" },
    { id = "dmf_deck_warlords",  category = "DMF", dmfGroup = "Decks", name = "DMF Deck: Warlords",   shortName = "Warlords Deck",   tier = "Deck", faction = "BOTH", rep = 350, tickets = 0, reqItemID = 19257, reqQty = 1, npc = "Professor Thaddeus Paleo", zone = "Darkmoon Faire" },
    { id = "dmf_deck_elementals",category = "DMF", dmfGroup = "Decks", name = "DMF Deck: Elementals", shortName = "Elementals Deck", tier = "Deck", faction = "BOTH", rep = 350, tickets = 0, reqItemID = 19267, reqQty = 1, npc = "Professor Thaddeus Paleo", zone = "Darkmoon Faire" },
    { id = "dmf_deck_portals",   category = "DMF", dmfGroup = "Decks", name = "DMF Deck: Portals",    shortName = "Portals Deck",    tier = "Deck", faction = "BOTH", rep = 350, tickets = 0, reqItemID = 19277, reqQty = 1, npc = "Professor Thaddeus Paleo", zone = "Darkmoon Faire" },
}

-- Stranglethorn Fishing Extravaganza (Sundays 14:00-16:00 ST) prep & event items
WritsData.FISHING = {
    -- Lures
    { id = "fish_aqua_attractor", category = "FISHING", name = "Aquadynamic Fish Attractor", shortName = "Aquadynamic Attractor", tier = "Lures", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6533, reqQty = 3, craftMats = { { id = 2841, qty = 2 }, { id = 4364, qty = 1 }, { id = 6530, qty = 1 } }, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+100 Fishing (5m) — #1 Sunday tournament lure (1 Eng craft = x3)" },
    { id = "fish_bright_baubles", category = "FISHING", name = "Bright Baubles",             shortName = "Bright Baubles",        tier = "Lures", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6532, reqQty = 5, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+75 Fishing (10m) — Fishing vendor / AH lure" },
    { id = "fish_nightcrawlers",  category = "FISHING", name = "Nightcrawlers",              shortName = "Nightcrawlers",         tier = "Lures", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6530, reqQty = 10, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+50 Fishing (10m) — also crafting mat for Aquadynamic Attractor" },
    { id = "fish_lens",           category = "FISHING", name = "Aquadynamic Fish Lens",      shortName = "Aquadynamic Fish Lens", tier = "Lures", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6811, reqQty = 5, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+50 Fishing (10m)" },
    -- Mobility & Pool Contest Prep
    { id = "fish_water_walk",     category = "FISHING", name = "Elixir of Water Walking",    shortName = "Water Walking Elixir",  tier = "Mobility", faction = "BOTH", noRep = true, rep = 1, reqItemID = 8827, reqQty = 5, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "Walk on water between coastal Tastyfish pools" },
    { id = "fish_swiftness",      category = "FISHING", name = "Swiftness Potion",           shortName = "Swiftness Potion",      tier = "Mobility", faction = "BOTH", noRep = true, rep = 1, reqItemID = 2459, reqQty = 5, craftMats = { { id = 2452, qty = 5 }, { id = 2450, qty = 5 }, { id = 3371, qty = 5 } }, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+50% run speed along STV coastline" },
    { id = "fish_swim_speed",     category = "FISHING", name = "Swim Speed Potion",          shortName = "Swim Speed Potion",     tier = "Mobility", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6372, reqQty = 5, craftMats = { { id = 2452, qty = 5 }, { id = 6370, qty = 5 }, { id = 3371, qty = 5 } }, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+100% swim speed across STV bays & reefs" },
    { id = "fish_free_action",    category = "FISHING", name = "Free Action Potion",         shortName = "Free Action Potion",    tier = "Mobility", faction = "BOTH", noRep = true, rep = 1, reqItemID = 5634, reqQty = 3, craftMats = { { id = 6370, qty = 6 }, { id = 3820, qty = 3 }, { id = 3372, qty = 3 } }, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "Stun/root immunity for contested PvP pools" },
    { id = "fish_invis",          category = "FISHING", name = "Invisibility Potion",        shortName = "Invisibility Potion",   tier = "Mobility", faction = "BOTH", noRep = true, rep = 1, reqItemID = 9172, reqQty = 2, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "Escape STV ganks on turn-in run to Booty Bay" },
    { id = "fish_light_feather",  category = "FISHING", name = "Light Feather",              shortName = "Light Feather",         tier = "Mobility", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17056, reqQty = 10, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "Slow Fall / Levitate for cliff shortcuts" },
    -- Poles, Line & Event Fish
    { id = "fish_big_iron",       category = "FISHING", name = "Big Iron Fishing Pole",      shortName = "Big Iron Fishing Pole", tier = "Gear", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6367, reqQty = 1, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+20 Fishing BoE pole — surges ahead of Sundays" },
    { id = "fish_darkwood",       category = "FISHING", name = "Darkwood Fishing Pole",      shortName = "Darkwood Fishing Pole", tier = "Gear", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6366, reqQty = 1, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+15 Fishing BoE pole" },
    { id = "fish_eternium_line",  category = "FISHING", name = "High Test Eternium Line",   shortName = "Eternium Fishing Line", tier = "Gear", faction = "BOTH", noRep = true, rep = 1, reqItemID = 19971, reqQty = 1, npc = "Jang (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+5 Fishing rod enchant (rare Keefer/Quay/Brownell turn-in)" },
    { id = "fish_lucky_hat",      category = "FISHING", name = "Lucky Fishing Hat",          shortName = "Lucky Fishing Hat",     tier = "Gear", faction = "BOTH", noRep = true, rep = 1, reqItemID = 19972, reqQty = 1, npc = "Jang (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "+5 Fishing (Keefer's Angelfish reward)" },
    { id = "fish_tastyfish",      category = "FISHING", name = "Speckled Tastyfish",         shortName = "Speckled Tastyfish",    tier = "Event", faction = "BOTH", noRep = true, rep = 1, reqItemID = 19807, reqQty = 40, npc = "Riggle Bassbait (Booty Bay)", zone = "Stranglethorn • Sun 14:00-16:00", note = "Catch 40 during tournament for Master Angler prize" },
}

-- Feast of Winter Veil (Christmas) quests, recipes, crafts & holiday pets
WritsData.WINTER = {
    -- Quest Turn-ins & Staples
    { id = "wv_small_egg",        category = "WINTER", name = "Small Egg",                      shortName = "Small Egg",               tier = "Quests", faction = "BOTH", noRep = true, rep = 1, reqItemID = 6889, reqQty = 5, npc = "Greatfather Winter", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "#1 Winter Veil staple — needed for Gingerbread Cookies & Egg Nog" },
    { id = "wv_gingerbread",      category = "WINTER", name = "Gingerbread Cookie",             shortName = "Gingerbread Cookie",      tier = "Quests", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17197, reqQty = 5, craftMats = { { id = 6889, qty = 5 }, { id = 17194, qty = 5 } }, npc = "Greatfather Winter", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "5x needed for 'Treats for Greatfather Winter' quest" },
    { id = "wv_ice_cold_milk",    category = "WINTER", name = "Ice Cold Milk",                  shortName = "Ice Cold Milk",           tier = "Quests", faction = "BOTH", noRep = true, rep = 1, reqItemID = 1179, reqQty = 5, npc = "Innkeeper / Vendor", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "1x for Greatfather Winter + ingredient for Egg Nog" },
    { id = "wv_egg_nog",          category = "WINTER", name = "Egg Nog",                        shortName = "Egg Nog",                 tier = "Quests", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17198, reqQty = 5, craftMats = { { id = 6889, qty = 5 }, { id = 1179, qty = 5 }, { id = 17196, qty = 5 }, { id = 17194, qty = 5 } }, npc = "Smokywood Pastures", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Holiday drink — crafted from Small Egg + Milk + Spirits + Spices" },
    { id = "wv_holiday_spices",   category = "WINTER", name = "Holiday Spices",                 shortName = "Holiday Spices",          tier = "Quests", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17194, reqQty = 5, npc = "Smokywood Pastures", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Smokywood vendor reagent for Gingerbread Cookie & Egg Nog" },
    { id = "wv_holiday_spirits",  category = "WINTER", name = "Holiday Spirits",                shortName = "Holiday Spirits",         tier = "Quests", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17196, reqQty = 5, npc = "Smokywood Pastures", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Smokywood vendor reagent for Egg Nog" },
    { id = "wv_snowball",         category = "WINTER", name = "Snowball",                       shortName = "Snowball",                tier = "Quests", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17202, reqQty = 20, npc = "Smokywood Pastures", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Seasonal vendor & Alterac Valley snow piles" },
    -- Holiday Recipes & Formulas
    { id = "wv_rec_gingerbread",  category = "WINTER", name = "Recipe: Gingerbread Cookie",     shortName = "Rec: Gingerbread Cookie", tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17200, reqQty = 1, npc = "Smokywood Pastures", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Vendor recipe flip — buyers pay AH markup year-round" },
    { id = "wv_rec_eggnog",       category = "WINTER", name = "Recipe: Egg Nog",                shortName = "Rec: Egg Nog",            tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17201, reqQty = 1, npc = "Smokywood Pastures", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Vendor recipe flip — buyers pay AH markup year-round" },
    { id = "wv_rec_frost_power",  category = "WINTER", name = "Recipe: Elixir of Frost Power",  shortName = "Rec: Frost Power",        tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17709, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Rare tree present BoE recipe (+15 Frost Power elixir)" },
    { id = "wv_rec_winters_might",category = "WINTER", name = "Formula: Winter's Might",        shortName = "Form: Winter's Might",    tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17725, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Rare tree present BoE formula (+7 Frost Spell Power enchant)" },
    { id = "wv_rec_edge_winter",  category = "WINTER", name = "Plans: Edge of Winter",          shortName = "Plans: Edge of Winter",   tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17705, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Tree present BoE Blacksmithing plan" },
    { id = "wv_rec_gloves_gf",    category = "WINTER", name = "Pattern: Gloves of Greatfather", shortName = "Pat: Greatfather Gloves", tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17722, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Tree present BoE Leatherworking pattern" },
    { id = "wv_rec_green_shirt",  category = "WINTER", name = "Pattern: Green Holiday Shirt",   shortName = "Pat: Green Holiday Shirt",tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17724, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Tree present BoE Tailoring pattern" },
    { id = "wv_rec_snowmaster",   category = "WINTER", name = "Schematic: Snowmaster 9000",     shortName = "Schem: Snowmaster 9000",  tier = "Recipes", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17716, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Tree present BoE Engineering schematic" },
    -- Holiday Crafts
    { id = "wv_elixir_frost",     category = "WINTER", name = "Elixir of Frost Power",          shortName = "Elixir of Frost Power",   tier = "Crafts", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17708, reqQty = 5, craftMats = { { id = 3819, qty = 10 }, { id = 3358, qty = 5 }, { id = 8925, qty = 5 } }, npc = "Alchemy Craft", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "+15 Frost Spell Damage (30m) — frost mage raid consumable" },
    { id = "wv_edge_of_winter",   category = "WINTER", name = "Edge of Winter",                 shortName = "Edge of Winter",          tier = "Crafts", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17704, reqQty = 1, npc = "Blacksmithing Craft", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Winter Veil crafted BoE 1H Axe" },
    { id = "wv_gloves_greatf",    category = "WINTER", name = "Gloves of the Greatfather",      shortName = "Gloves of Greatfather",   tier = "Crafts", faction = "BOTH", noRep = true, rep = 1, reqItemID = 17721, reqQty = 1, npc = "Leatherworking Craft", zone = "Ironforge / Orgrimmar • Dec 15 - Jan 2", note = "Winter Veil crafted BoE Leather Gloves (+10 Herbalism/Skinning)" },
    -- Companion Pets (Tree Presents BoE)
    { id = "wv_pet_green_helper", category = "WINTER", name = "Green Helper Box",               shortName = "Green Helper Box",        tier = "Pets", faction = "BOTH", noRep = true, rep = 1, reqItemID = 21301, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Father Winter's Helper pet — appreciates well after Winter Veil" },
    { id = "wv_pet_red_helper",   category = "WINTER", name = "Red Helper Box",                 shortName = "Red Helper Box",          tier = "Pets", faction = "BOTH", noRep = true, rep = 1, reqItemID = 21305, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Winter's Little Helper pet — appreciates well after Winter Veil" },
    { id = "wv_pet_reindeer",     category = "WINTER", name = "Jingling Bell",                  shortName = "Jingling Bell",           tier = "Pets", faction = "BOTH", noRep = true, rep = 1, reqItemID = 21308, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Winter Reindeer pet — appreciates well after Winter Veil" },
    { id = "wv_pet_snowman",      category = "WINTER", name = "Snowman Kit",                    shortName = "Snowman Kit",             tier = "Pets", faction = "BOTH", noRep = true, rep = 1, reqItemID = 21309, reqQty = 1, npc = "Winter Veil Gift", zone = "Tree Presents • Dec 25 - Jan 2", note = "Tiny Snowman pet — appreciates well after Winter Veil" },
}

local cachedQuestieWrits = nil
local questieScanned = false

local function parseWritRepAndTier(repReward)
    local rep = nil
    if type(repReward) == "table" then
        for _, pair in pairs(repReward) do
            if type(pair) == "table" and tonumber(pair[2]) then
                rep = tonumber(pair[2])
                break
            end
        end
    end
    local hasExplicitRep = (rep ~= nil and rep > 0)
    rep = rep or 75
    local tier = "Journeyman"
    if rep >= 180 then
        tier = "Artisan"
    elseif rep >= 110 then
        tier = "Expert"
    end
    return rep, tier, hasExplicitRep
end

local function parseCrateTierFromName(name)
    local low = string.lower(name or "")
    if string.find(low, "artisan", 1, true) then
        return "Artisan"
    elseif string.find(low, "expert", 1, true) then
        return "Expert"
    elseif string.find(low, "journeyman", 1, true) then
        return "Journeyman"
    elseif string.find(low, "apprentice", 1, true) then
        return "Apprentice"
    end
    return "Crate"
end

local function estimateCrateIsCrafted(name, itemID, savedRec)
    if savedRec and savedRec.quality then
        return savedRec.quality >= 2
    end
    if itemID and ns.Compat and ns.Compat.GetItemInfo then
        local _, _, qual = ns.Compat.GetItemInfo(itemID)
        if qual and qual >= 1 then
            return qual >= 2
        end
    end
    local low = string.lower(name or "")
    local craftedKeywords = {
        "ingot", "fabric", "part", "potion", "elixir", "bandage", "armor",
        "weapon", "tool", "gear", "concoction", "munition", "provision",
        "kit", "crafted", "smith", "tailor", "alchem", "engineer", "leatherwork",
    }
    for i = 1, #craftedKeywords do
        if string.find(low, craftedKeywords[i], 1, true) then
            return true
        end
    end
    return false
end

local function getCrateFavor(tier, isCrafted, savedRec)
    if savedRec and savedRec.favor and savedRec.favor > 0 then
        return savedRec.favor
    end
    local base = 10
    if tier == "Apprentice" then
        base = 5
    elseif tier == "Journeyman" then
        base = 10
    elseif tier == "Expert" then
        base = 15
    elseif tier == "Artisan" then
        base = 20
    end
    return isCrafted and (base * 2) or base
end

local function cleanCrateShortName(name)
    if type(name) ~= "string" then
        return "Waylaid Crate"
    end
    local s = string.gsub(name, "^Waylaid%s+Crate:%s*", "")
    s = string.gsub(s, "^Waylaid%s+Supplies:%s*", "")
    return s
end

WritsData.STATIC_CRATE_BUNDLES = {
    -- Herbs (White Raw — 5 / 10 / 15 / 20 Favor)
    ["apprentice herbs"] = {
        tier = "Apprentice", isCrafted = false, favor = 5,
        bundles = {
            { itemID = 2447, name = "Peacebloom", qty = 20 },
            { itemID = 765,  name = "Silverleaf", qty = 20 },
            { itemID = 2449, name = "Earthroot",  qty = 10 },
            { itemID = 785,  name = "Mageroyal",  qty = 10 },
            { itemID = 2450, name = "Briarthorn", qty = 10 },
        },
    },
    ["journeyman herbs"] = {
        tier = "Journeyman", isCrafted = false, favor = 10,
        bundles = {
            { itemID = 3820, name = "Stranglekelp",    qty = 10 },
            { itemID = 2453, name = "Bruiseweed",      qty = 10 },
            { itemID = 3355, name = "Wild Steelbloom", qty = 10 },
            { itemID = 3369, name = "Grave Moss",      qty = 10 },
            { itemID = 3356, name = "Kingsblood",      qty = 10 },
        },
    },
    ["earthly expert herbs"] = {
        tier = "Expert", isCrafted = false, favor = 15,
        bundles = {
            { itemID = 3357, name = "Liferoot",          qty = 20 },
            { itemID = 3818, name = "Fadeleaf",          qty = 10 },
            { itemID = 3821, name = "Goldthorn",         qty = 10 },
            { itemID = 3358, name = "Khadgar's Whisker", qty = 10 },
        },
    },
    ["flowering expert herbs"] = {
        tier = "Expert", isCrafted = false, favor = 15,
        bundles = {
            { itemID = 3819, name = "Wintersbite",  qty = 10 },
            { itemID = 4625, name = "Firebloom",    qty = 10 },
            { itemID = 8831, name = "Purple Lotus", qty = 20 },
            { itemID = 8836, name = "Arthas' Tears", qty = 10 },
        },
    },
    ["earthly artisan herbs"] = {
        tier = "Artisan", isCrafted = false, favor = 20,
        bundles = {
            { itemID = 13462, name = "Golden Sansam",  qty = 10 },
            { itemID = 8838,  name = "Sungrass",       qty = 20 },
            { itemID = 8839,  name = "Blindweed",      qty = 10 },
            { itemID = 8845,  name = "Ghost Mushroom", qty = 10 },
            { itemID = 13464, name = "Gromsblood",     qty = 10 },
        },
    },
    ["flowering artisan herbs"] = {
        tier = "Artisan", isCrafted = false, favor = 20,
        bundles = {
            { itemID = 13463, name = "Dreamfoil",           qty = 20 },
            { itemID = 13465, name = "Mountain Silversage", qty = 20 },
            { itemID = 13466, name = "Plaguebloom",         qty = 20 },
            { itemID = 13467, name = "Icecap",              qty = 20 },
        },
    },

    -- Ore (White Raw — 5 / 10 / 15 / 20 Favor)
    ["apprentice ore"] = {
        tier = "Apprentice", isCrafted = false, favor = 5,
        bundles = {
            { itemID = 2770, name = "Copper Ore", qty = 20 },
            { itemID = 2771, name = "Tin Ore",    qty = 20 },
        },
    },
    ["journeyman ore"] = {
        tier = "Journeyman", isCrafted = false, favor = 10,
        bundles = {
            { itemID = 2775, name = "Silver Ore", qty = 10 },
            { itemID = 2772, name = "Iron Ore",   qty = 20 },
        },
    },
    ["expert ore"] = {
        tier = "Expert", isCrafted = false, favor = 15,
        bundles = {
            { itemID = 2776, name = "Gold Ore",    qty = 10 },
            { itemID = 3858, name = "Mithril Ore", qty = 20 },
        },
    },
    ["artisan ore"] = {
        tier = "Artisan", isCrafted = false, favor = 20,
        bundles = {
            { itemID = 7911,  name = "Truesilver Ore", qty = 10 },
            { itemID = 10620, name = "Thorium Ore",    qty = 20 },
            { itemID = 11370, name = "Dark Iron Ore",  qty = 20 },
        },
    },

    -- Textiles (White Raw — 5 / 10 / 15 / 20 Favor)
    ["apprentice textiles"] = {
        tier = "Apprentice", isCrafted = false, favor = 5,
        bundles = {
            { itemID = 2589, name = "Linen Cloth",   qty = 40 },
            { itemID = 2318, name = "Light Leather", qty = 20 },
        },
    },
    ["journeyman textiles"] = {
        tier = "Journeyman", isCrafted = false, favor = 10,
        bundles = {
            { itemID = 2592, name = "Wool Cloth",     qty = 20 },
            { itemID = 4306, name = "Silk Cloth",     qty = 40 },
            { itemID = 2319, name = "Medium Leather", qty = 20 },
        },
    },
    ["expert textiles"] = {
        tier = "Expert", isCrafted = false, favor = 15,
        bundles = {
            { itemID = 4338, name = "Mageweave Cloth", qty = 40 },
            { itemID = 4234, name = "Heavy Leather",   qty = 20 },
        },
    },
    ["artisan textiles"] = {
        tier = "Artisan", isCrafted = false, favor = 20,
        bundles = {
            { itemID = 14047, name = "Runecloth",      qty = 40 },
            { itemID = 4304,  name = "Thick Leather",  qty = 20 },
            { itemID = 8170,  name = "Rugged Leather", qty = 20 },
        },
    },

    -- Curiosities (White Raw — 5 / 10 / 15 / 20 Favor)
    ["apprentice curiosities"] = {
        tier = "Apprentice", isCrafted = false, favor = 5,
        bundles = {
            { itemID = 10940, name = "Strange Dust",           qty = 20 },
            { itemID = 10939, name = "Greater Magic Essence",  qty = 4 },
            { itemID = 10978, name = "Small Glimmering Shard", qty = 6 },
            { itemID = 11084, name = "Large Glimmering Shard", qty = 2 },
        },
    },
    ["journeyman curiosities"] = {
        tier = "Journeyman", isCrafted = false, favor = 10,
        bundles = {
            { itemID = 11083, name = "Soul Dust",              qty = 20 },
            { itemID = 11082, name = "Greater Astral Essence", qty = 4 },
            { itemID = 11138, name = "Small Glowing Shard",    qty = 6 },
            { itemID = 11139, name = "Large Glowing Shard",    qty = 2 },
        },
    },
    ["expert curiosities"] = {
        tier = "Expert", isCrafted = false, favor = 15,
        bundles = {
            { itemID = 11137, name = "Vision Dust",            qty = 20 },
            { itemID = 11135, name = "Greater Mystic Essence", qty = 4 },
            { itemID = 11177, name = "Small Radiant Shard",    qty = 6 },
            { itemID = 11178, name = "Large Radiant Shard",    qty = 2 },
        },
    },
    ["artisan curiosities"] = {
        tier = "Artisan", isCrafted = false, favor = 20,
        bundles = {
            { itemID = 11176, name = "Dream Dust",             qty = 20 },
            { itemID = 11175, name = "Greater Nether Essence", qty = 4 },
            { itemID = 14343, name = "Small Brilliant Shard",  qty = 6 },
            { itemID = 14344, name = "Large Brilliant Shard",  qty = 2 },
        },
    },

    -- Ingots (Green Crafted 2x — 10 / 20 / 30 / 40 Favor)
    ["apprentice ingots"] = {
        tier = "Apprentice", isCrafted = true, favor = 10,
        bundles = {
            { itemID = 2840, name = "Copper Bar", qty = 20 },
            { itemID = 3576, name = "Tin Bar",    qty = 20 },
            { itemID = 2841, name = "Bronze Bar", qty = 10 },
        },
    },
    ["journeyman ingots"] = {
        tier = "Journeyman", isCrafted = true, favor = 20,
        bundles = {
            { itemID = 2842, name = "Silver Bar", qty = 10 },
            { itemID = 3575, name = "Iron Bar",   qty = 20 },
        },
    },
    ["expert ingots"] = {
        tier = "Expert", isCrafted = true, favor = 30,
        bundles = {
            { itemID = 3860, name = "Mithril Bar", qty = 20 },
            { itemID = 3859, name = "Steel Bar",   qty = 15 },
            { itemID = 3577, name = "Gold Bar",    qty = 10 },
        },
    },
    ["artisan ingots"] = {
        tier = "Artisan", isCrafted = true, favor = 40,
        bundles = {
            { itemID = 11371, name = "Dark Iron Bar",  qty = 2 },
            { itemID = 6037,  name = "Truesilver Bar", qty = 10 },
            { itemID = 12359, name = "Thorium Bar",    qty = 20 },
        },
    },

    -- Fabrics (Green Crafted 2x — 10 / 20 / 30 / 40 Favor)
    ["apprentice fabrics"] = {
        tier = "Apprentice", isCrafted = true, favor = 10,
        bundles = {
            { itemID = 2996, name = "Bolt of Linen Cloth", qty = 20 },
            { itemID = 4231, name = "Cured Light Hide",    qty = 2 },
        },
    },
    ["journeyman fabrics"] = {
        tier = "Journeyman", isCrafted = true, favor = 20,
        bundles = {
            { itemID = 2997, name = "Bolt of Woolen Cloth", qty = 6 },
            { itemID = 4305, name = "Bolt of Silk Cloth",   qty = 10 },
            { itemID = 4233, name = "Cured Medium Hide",    qty = 2 },
        },
    },
    ["expert fabrics"] = {
        tier = "Expert", isCrafted = true, favor = 30,
        bundles = {
            { itemID = 4339, name = "Bolt of Mageweave", qty = 8 },
            { itemID = 4236, name = "Cured Heavy Hide",  qty = 2 },
        },
    },
    ["artisan fabrics"] = {
        tier = "Artisan", isCrafted = true, favor = 40,
        bundles = {
            { itemID = 14048, name = "Bolt of Runecloth", qty = 8 },
            { itemID = 8172,  name = "Cured Thick Hide",  qty = 2 },
        },
    },

    -- Parts (Green Crafted 2x — 10 / 20 / 30 / 40 Favor)
    ["apprentice parts"] = {
        tier = "Apprentice", isCrafted = true, favor = 10,
        bundles = {
            { itemID = 4359, name = "Handful of Copper Bolts", qty = 16 },
            { itemID = 4361, name = "Copper Tube",             qty = 16 },
            { itemID = 4363, name = "Copper Modulator",        qty = 4 },
        },
    },
    ["journeyman parts"] = {
        tier = "Journeyman", isCrafted = true, favor = 20,
        bundles = {
            { itemID = 4371,  name = "Bronze Tube",           qty = 8 },
            { itemID = 4375,  name = "Whirring Bronze Gizmo", qty = 7 },
            { itemID = 4382,  name = "Bronze Framework",      qty = 4 },
            { itemID = 10558, name = "Gold Power Core",       qty = 45 },
        },
    },
    ["expert parts"] = {
        tier = "Expert", isCrafted = true, favor = 30,
        bundles = {
            { itemID = 4387,  name = "Iron Strut",       qty = 8 },
            { itemID = 10559, name = "Mithril Tube",     qty = 5 },
            { itemID = 10560, name = "Unstable Trigger", qty = 12 },
            { itemID = 10561, name = "Mithril Casing",   qty = 5 },
        },
    },
    ["artisan parts"] = {
        tier = "Artisan", isCrafted = true, favor = 40,
        bundles = {
            { itemID = 15994, name = "Thorium Widget",         qty = 5 },
            { itemID = 18631, name = "Truesilver Transformer", qty = 5 },
            { itemID = 16000, name = "Thorium Tube",           qty = 2 },
        },
    },
}

function WritsData.GetStaticCrateByName(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    local key = string.lower(string.gsub(cleanCrateShortName(name), "^%s*(.-)%s*$", "%1"))
    return WritsData.STATIC_CRATE_BUNDLES[key]
end

local CRATE_PARSER_VER = 2

local function stripWoWCodesSimple(s)
    if type(s) ~= "string" then
        return ""
    end
    s = string.gsub(s, "|T.-|t", "")
    s = string.gsub(s, "|A.-|a", "")
    s = string.gsub(s, "|c%x%x%x%x%x%x%x%x", "")
    s = string.gsub(s, "|r", "")
    return string.gsub(s, "^%s*(.-)%s*$", "%1")
end

local function normalizeCrateLine(s)
    local out = stripWoWCodesSimple(s)
    if out == "" then
        return ""
    end
    -- Normalize UTF-8 multiplication sign (×) and bullet (•) outside Lua 5.1 [...] sets
    out = string.gsub(out, "\195\151", "x")
    out = string.gsub(out, "\226\128\162", " ")
    out = string.gsub(out, "^[-*%s]+", "")
    return string.gsub(out, "%s+$", "")
end

local function isIgnoredCrateLine(namePart)
    local low = string.lower(namePart or "")
    if low == "" or #low < 3 then
        return true
    end
    local skipWords = {
        "requires level", "merchant's favor", "merchants favor", "sell price",
        "auction", "binds ", "soulbound", "item level", "right click", "right-click",
        "waylaid", "sealed", "slot bag", "unique", "other ah", "inventory",
        "shopping list", "shift:", "ctrl+", "following list",
    }
    for i = 1, #skipWords do
        if string.find(low, skipWords[i], 1, true) then
            return true
        end
    end
    return false
end

local function parseCrateBundleChunk(chunk, seenBundle, parsedBundles)
    local sub = normalizeCrateLine(chunk)
    if sub == "" or isIgnoredCrateLine(sub) then
        return
    end
    local qtyStr, matStr = string.match(sub, "^(%d+)%s*[xX]%s*(.+)$")
    if not qtyStr then
        qtyStr, matStr = string.match(sub, "^(%d+)%s+(.+)$")
    end
    if not qtyStr then
        matStr, qtyStr = string.match(sub, "^(.-)%s*[xX]%s*(%d+)%s*$")
    end
    if not qtyStr then
        matStr, qtyStr = string.match(sub, "^(.-)%s*%((%d+)%)%s*$")
    end
    local qty = tonumber(qtyStr)
    if qty and qty >= 1 and qty <= 500 and matStr then
        matStr = string.gsub(matStr, "[,.;:]+%s*$", "")
        matStr = normalizeCrateLine(matStr)
        local lowMat = string.lower(matStr)
        if #lowMat >= 3 and not isIgnoredCrateLine(lowMat) and not seenBundle[lowMat] and #parsedBundles < 12 then
            seenBundle[lowMat] = true
            local mid = (ns.Compat and ns.Compat.ResolveItemIDByName and ns.Compat.ResolveItemIDByName(matStr)) or nil
            if not mid and ns.VendorItems and ns.VendorItems.GetVendorInfo then
                local vi = ns.VendorItems.GetVendorInfo(lowMat)
                if vi and vi.id then mid = vi.id end
            end
            parsedBundles[#parsedBundles + 1] = {
                itemID = mid,
                name = matStr,
                qty = math.floor(qty),
            }
        end
    end
end

local writScanState = {
    attempts = {},
    retryScheduled = false,
    pendingIDs = {},
    lastScanAt = 0,
    lastMarketVer = -1,
    cachedBuiltin = nil,
    builtinScrollIDs = nil,
    cachedMergedWrits = nil,
    cachedCrates = nil,
    evalCacheKey = nil,
    evalCacheResults = nil,
    evalCacheGen = 0,
}

local invalidateScrollCacheFn = nil

local function invalidateWritsEvalCache(clearCrates, clearMerged)
    writScanState.evalCacheGen = (writScanState.evalCacheGen or 0) + 1
    writScanState.evalCacheKey = nil
    writScanState.evalCacheResults = nil
    if clearCrates then
        writScanState.cachedCrates = nil
    end
    if clearMerged then
        writScanState.cachedMergedWrits = nil
        if invalidateScrollCacheFn then
            invalidateScrollCacheFn()
        end
    end
end

function WritsData.LearnCrateFromTooltip(itemID, itemName, quality, lines, silent)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 or type(itemName) ~= "string" or itemName == "" then
        return nil
    end
    local lowName = string.lower(itemName)
    if not string.find(lowName, "waylaid", 1, true) or string.find(lowName, "sealed", 1, true) then
        return nil
    end

    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    if not root then
        return nil
    end
    root.waylaidCrates = root.waylaidCrates or {}
    local existing = root.waylaidCrates[itemID]
    local tier = parseCrateTierFromName(itemName)
    local qual = (type(quality) == "number" and quality >= 1) and quality or (existing and existing.quality) or nil
    local parsedFavor = nil
    local parsedBundles = {}
    local seenBundle = {}

    if type(lines) == "table" then
        for i = 2, #lines do
            local rawLine = lines[i]
            if type(rawLine) == "string" and rawLine ~= "" then
                for subRaw in string.gmatch(rawLine, "[^\r\n]+") do
                    local sub = normalizeCrateLine(subRaw)
                    if sub ~= "" then
                        local lowSub = string.lower(sub)
                        local favMatch = string.match(lowSub, "(%d+)%s+merchant'?s?%s+favor")
                        if favMatch and tonumber(favMatch) and tonumber(favMatch) > 0 then
                            parsedFavor = tonumber(favMatch)
                        elseif string.find(lowSub, "^use:")
                            or string.find(lowSub, "following list", 1, true)
                            or string.find(lowSub, "fill the crate", 1, true)
                            or string.find(lowSub, "fill this crate", 1, true)
                        then
                            local afterColon = string.match(sub, ":%s*(.+)$")
                            if afterColon and afterColon ~= "" then
                                local lowAfter = string.lower(afterColon)
                                if not string.find(lowAfter, "following list", 1, true)
                                    and not string.find(lowAfter, "fill the crate", 1, true)
                                    and not string.find(lowAfter, "fill this crate", 1, true)
                                then
                                    local prepped = string.gsub(afterColon, "%s+[Oo][Rr]%s+", ",")
                                    for chunk in string.gmatch(prepped, "[^,;]+") do
                                        parseCrateBundleChunk(chunk, seenBundle, parsedBundles)
                                    end
                                end
                            end
                        else
                            parseCrateBundleChunk(sub, seenBundle, parsedBundles)
                        end
                    end
                end
            end
        end
    end

    local prevSig = existing and existing._sig or nil
    local staticRec = WritsData.GetStaticCrateByName(itemName)
    local isCrafted = (qual and qual >= 2) or (staticRec and staticRec.isCrafted) or estimateCrateIsCrafted(itemName, itemID, existing)
    local finalFavor = parsedFavor or (existing and existing.favor) or (staticRec and staticRec.favor) or getCrateFavor(tier, isCrafted, nil)
    local finalBundles = (#parsedBundles > 0) and parsedBundles
        or ((existing and existing.bundles and #existing.bundles > 0) and existing.bundles)
        or (staticRec and staticRec.bundles)
        or nil

    local bundleParts = {}
    if finalBundles then
        for i = 1, #finalBundles do
            bundleParts[#bundleParts + 1] = tostring(finalBundles[i].name) .. ":" .. tostring(finalBundles[i].qty)
        end
    end
    local newSig = string.format("%s|%s|%d|%s", tostring(tier), tostring(qual or 0), finalFavor or 0, table.concat(bundleParts, ","))

    local rec = existing or {}
    rec.id = itemID
    rec.name = itemName
    rec.tier = tier
    rec.quality = qual
    rec.isCrafted = isCrafted
    rec.favor = finalFavor
    rec.bundles = finalBundles
    rec.parserVer = CRATE_PARSER_VER
    rec.updatedAt = ns.GetNow and ns.GetNow() or time()
    rec._sig = newSig
    root.waylaidCrates[itemID] = rec
    if prevSig ~= newSig then
        invalidateWritsEvalCache(true, false)
    end

    if not silent and prevSig ~= newSig and ns.Emit then
        ns.Emit("WRITS_UPDATED")
    end
    return rec
end

local crateScanAttempts = {}
local crateScanRetryScheduled = false
local pendingCrateLoadIDs = {}
local crateScanTooltip = nil

local function getCrateScanTooltip()
    if crateScanTooltip then
        return crateScanTooltip
    end
    if not CreateFrame then
        return nil
    end
    local ok, tip = pcall(CreateFrame, "GameTooltip", "AstralEdgeCrateScanTooltip", nil, "GameTooltipTemplate")
    if not ok or not tip then
        tip = CreateFrame("GameTooltip", "AstralEdgeCrateScanTooltip", nil)
    end
    if tip then
        tip._aeIsPreview = true
        crateScanTooltip = tip
    end
    return crateScanTooltip
end

local function readItemTooltipLines(itemID)
    local lines = {}
    if C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local ok, data = pcall(C_TooltipInfo.GetItemByID, itemID)
        if ok and data and type(data.lines) == "table" then
            for li = 1, #data.lines do
                local l = data.lines[li]
                if l and type(l.leftText) == "string" and l.leftText ~= "" then
                    lines[#lines + 1] = l.leftText
                end
            end
        end
    end
    if #lines >= 2 then
        return lines
    end
    local tip = getCrateScanTooltip()
    if tip and tip.SetOwner and tip.ClearLines then
        tip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
        tip:ClearLines()
        if tip.SetItemByID then
            pcall(tip.SetItemByID, tip, itemID)
        end
        if ((tip.NumLines and tip:NumLines()) or 0) < 2 and tip.SetHyperlink then
            tip:ClearLines()
            pcall(tip.SetHyperlink, tip, "item:" .. tostring(itemID))
        end
        local n = (tip.NumLines and tip:NumLines()) or 0
        if n > 0 and _G then
            lines = {}
            for li = 1, n do
                local fs = _G["AstralEdgeCrateScanTooltipTextLeft" .. li]
                local txt = fs and fs.GetText and fs:GetText()
                if type(txt) == "string" and txt ~= "" then
                    lines[#lines + 1] = txt
                end
            end
        end
    end
    return lines
end

function WritsData.ScanCrateTooltips(crates)
    if type(crates) ~= "table" then
        return 0
    end
    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    local learnedMap = (root and root.waylaidCrates) or {}
    local learnedCount = 0
    local needRetry = false

    for i = 1, #crates do
        local w = crates[i]
        local cid = w and w.writItemID
        if cid and cid > 0 then
            local saved = learnedMap[cid]
            local alreadyParsed = (type(w.bundles) == "table" and #w.bundles > 0)
                or (saved
                    and saved.parserVer == CRATE_PARSER_VER
                    and type(saved.bundles) == "table"
                    and #saved.bundles > 0)
            if alreadyParsed then
                pendingCrateLoadIDs[cid] = nil
            elseif (crateScanAttempts[cid] or 0) < 5 then
                crateScanAttempts[cid] = (crateScanAttempts[cid] or 0) + 1
                local lines = readItemTooltipLines(cid)
                if #lines >= 2 then
                    local qual = (ns.Compat and ns.Compat.GetItemInfo and select(3, ns.Compat.GetItemInfo(cid))) or nil
                    local rec = WritsData.LearnCrateFromTooltip(cid, w.name or lines[1], qual, lines, true)
                    if rec and type(rec.bundles) == "table" and #rec.bundles > 0 then
                        pendingCrateLoadIDs[cid] = nil
                        w.bundles = rec.bundles
                        w.favor = rec.favor
                        w.isCrafted = rec.isCrafted
                        learnedCount = learnedCount + 1
                    end
                else
                    pendingCrateLoadIDs[cid] = true
                    if C_Item and C_Item.RequestLoadItemDataByID then
                        pcall(C_Item.RequestLoadItemDataByID, cid)
                    elseif ns.Compat and ns.Compat.GetItemInfo then
                        pcall(ns.Compat.GetItemInfo, cid)
                    end
                    needRetry = true
                end
            end
        end
    end

    if needRetry and not crateScanRetryScheduled and C_Timer and C_Timer.After then
        crateScanRetryScheduled = true
        C_Timer.After(0.75, function()
            crateScanRetryScheduled = false
            local refreshed = WritsData.GetCategoryItems("CRATES")
            local n = WritsData.ScanCrateTooltips(refreshed)
            if n > 0 and ns.Emit then
                ns.Emit("WRITS_UPDATED")
            end
        end)
    end

    return learnedCount
end

local function scanQuestieEventsOnce()
    if questieScanned then
        return
    end
    if not QuestieLoader or not QuestieLoader.ImportModule then
        return
    end
    local okQ, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
    if not okQ or not qdb or not qdb.QuestPointers or not qdb.QueryQuestSingle then
        return
    end

    local foundWrits = {}
    local seenCount = 0
    for qid in pairs(qdb.QuestPointers) do
        seenCount = seenCount + 1
        if type(qid) == "number" and qid >= 60000 then
            local okN, qName = pcall(qdb.QueryQuestSingle, qid, "name")
            if okN and type(qName) == "string" and string.find(qName, "Craftsman's Writ:", 1, true) == 1 then
                local shortName = string.gsub(qName, "^Craftsman's Writ:%s*", "")
                local okS, startedBy = pcall(qdb.QueryQuestSingle, qid, "startedBy")
                local writItemID = (okS and type(startedBy) == "table" and type(startedBy[3]) == "table") and startedBy[3][1] or nil

                local reqItemID = nil
                local okO, objectives = pcall(qdb.QueryQuestSingle, qid, "objectives")
                if okO and type(objectives) == "table" and type(objectives[3]) == "table" then
                    for _, itemObj in pairs(objectives[3]) do
                        if type(itemObj) == "table" and itemObj[1] and itemObj[1] ~= writItemID then
                            reqItemID = itemObj[1]
                            break
                        end
                    end
                end
                if (not reqItemID or reqItemID <= 0) and shortName ~= "" then
                    if qdb.QueryItemSingle and ns.Compat and ns.Compat.ResolveItemIDByName then
                        reqItemID = ns.Compat.ResolveItemIDByName(shortName)
                    end
                end

                local okR, repReward = pcall(qdb.QueryQuestSingle, qid, "reputationReward")
                local rep, tier = parseWritRepAndTier(okR and repReward or nil)

                local npcName = "Supply Quartermaster"
                local okF, finishedBy = pcall(qdb.QueryQuestSingle, qid, "finishedBy")
                if okF and type(finishedBy) == "table" and type(finishedBy[1]) == "table" and finishedBy[1][1] and qdb.QueryNPCSingle then
                    local okNN, qNpc = pcall(qdb.QueryNPCSingle, finishedBy[1][1], "name")
                    if okNN and type(qNpc) == "string" and qNpc ~= "" then
                        npcName = qNpc
                    end
                end

                if reqItemID and reqItemID > 0 then
                    foundWrits[#foundWrits + 1] = {
                        id = "qdb_" .. tostring(qid),
                        questID = qid,
                        name = qName,
                        shortName = shortName,
                        tier = tier,
                        faction = "BOTH",
                        rep = rep,
                        writItemID = writItemID,
                        reqItemID = reqItemID,
                        reqQty = 1,
                        npc = npcName,
                        zone = "Forever Writ",
                        fromQuestieDB = true,
                    }
                end
            end
        end
    end

    if seenCount > 0 then
        questieScanned = true
    end
    if #foundWrits > 0 then
        cachedQuestieWrits = foundWrits
        if writScanState then
            writScanState.cachedMergedWrits = nil
        end
    end
end

local function expandBuiltinWrits()
    if writScanState.cachedBuiltin then
        return writScanState.cachedBuiltin
    end
    local out = {}
    local builtinScrolls = {}
    local src = WritsData.BUILTIN_WRITS
    if type(src) == "table" then
        for i = 1, #src do
            local row = src[i]
            if type(row) == "table" and row.r and row.r > 0 then
                if row.w and row.w > 0 then
                    builtinScrolls[row.w] = true
                end
                local sName = row.s or row.shortName or ""
                out[#out + 1] = {
                    id = (row.q and ("bi_" .. tostring(row.q))) or ("bi_w_" .. tostring(row.w or i)),
                    questID = row.q,
                    writItemID = row.w,
                    reqItemID = row.r,
                    reqQty = row.n or row.reqQty or 1,
                    rep = row.rep or 75,
                    tier = row.t or row.tier or "Journeyman",
                    faction = "BOTH",
                    npc = row.npc or "Supply Quartermaster",
                    zone = "Forever Writ",
                    name = (sName ~= "") and ("Craftsman's Writ: " .. sName) or (row.name or "Craftsman's Writ"),
                    shortName = (sName ~= "") and sName or row.name,
                    fromBuiltin = true,
                }
            end
        end
    end
    writScanState.builtinScrollIDs = builtinScrolls
    writScanState.cachedBuiltin = out
    return out
end

local function resolveWritReqItemID(shortName)
    if type(shortName) ~= "string" then
        return nil
    end
    local clean = string.match(shortName, "^%s*(.-)%s*$") or ""
    if clean == "" then
        return nil
    end
    if ns.Compat and ns.Compat.ResolveItemIDByName then
        local id = ns.Compat.ResolveItemIDByName(clean)
        if id and id > 0 then
            return id
        end
        if #clean > 3 and string.lower(string.sub(clean, -1)) == "s" then
            local singular = string.sub(clean, 1, -2)
            local sid = ns.Compat.ResolveItemIDByName(singular)
            if sid and sid > 0 then
                return sid
            end
        end
    end

    local lowClean = string.lower(clean)
    local lowSingular = (#lowClean > 3 and string.sub(lowClean, -1) == "s") and string.sub(lowClean, 1, -2) or nil
    local function matchesName(candidate)
        if type(candidate) ~= "string" or candidate == "" then
            return false
        end
        local lc = string.lower(candidate)
        return lc == lowClean or (lowSingular ~= nil and lc == lowSingular)
    end

    if ns.ProfessionsData then
        if ns.ProfessionsData.GOLD_RECIPES then
            for _, list in pairs(ns.ProfessionsData.GOLD_RECIPES) do
                for i = 1, #list do
                    local r = list[i]
                    if r.outputID and r.outputID > 0 then
                        local outNm = ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(r.outputID)
                        if matchesName(r.recipe) or matchesName(outNm) then
                            return r.outputID
                        end
                    end
                end
            end
        end
        if ns.ProfessionsData.BRACKETS then
            for _, list in pairs(ns.ProfessionsData.BRACKETS) do
                for i = 1, #list do
                    local b = list[i]
                    if b.outputID and b.outputID > 0 then
                        local outNm = ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(b.outputID)
                        if matchesName(b.recipe) or matchesName(outNm) then
                            return b.outputID
                        end
                    end
                    if b.alt and b.alt.outputID and b.alt.outputID > 0 then
                        local altNm = ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(b.alt.outputID)
                        if matchesName(b.alt.recipe) or matchesName(altNm) then
                            return b.alt.outputID
                        end
                    end
                end
            end
        end
    end

    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    if root and type(root.learnedRecipes) == "table" then
        for _, lr in pairs(root.learnedRecipes) do
            if type(lr) == "table" and lr.outputID and lr.outputID > 0 then
                if matchesName(lr.outputName) or matchesName(lr.recipe) then
                    return lr.outputID
                end
            end
        end
    end

    return nil
end

local function estimateWritTierAndRep(reqItemID, lines)
    local explicitTier = nil
    local explicitRep = nil
    if type(lines) == "table" then
        for i = 1, #lines do
            local line = string.lower(string.gsub(tostring(lines[i] or ""), "|c%x%x%x%x%x%x%x%x", ""))
            local rNum = string.match(line, "(%d+)%s+reputation")
            if rNum and not explicitRep then
                explicitRep = tonumber(rNum)
            end
            if not explicitTier then
                if string.find(line, "artisan", 1, true) then
                    explicitTier = "Artisan"
                elseif string.find(line, "expert", 1, true) then
                    explicitTier = "Expert"
                elseif string.find(line, "journeyman", 1, true) then
                    explicitTier = "Journeyman"
                end
            end
        end
    end

    if reqItemID and reqItemID > 0 and (not explicitTier or not explicitRep) then
        local reqSkill = nil
        if ns.VendorItems and ns.VendorItems.FindCraftSource then
            local cs = ns.VendorItems.FindCraftSource(reqItemID)
            if cs and cs.reqSkill and cs.reqSkill > 0 then
                reqSkill = cs.reqSkill
            end
        end
        local itemLevel = nil
        if ns.Compat and ns.Compat.GetItemInfo then
            local _, _, _, iLvl = ns.Compat.GetItemInfo(reqItemID)
            if type(iLvl) == "number" and iLvl > 0 then
                itemLevel = iLvl
            end
        end

        if not explicitTier then
            if (reqSkill and reqSkill >= 225) or (itemLevel and itemLevel >= 45) then
                explicitTier = "Artisan"
            elseif (reqSkill and reqSkill >= 150) or (itemLevel and itemLevel >= 28) then
                explicitTier = "Expert"
            else
                explicitTier = "Journeyman"
            end
        end
    end

    explicitTier = explicitTier or "Journeyman"
    if not explicitRep then
        if explicitTier == "Artisan" then
            explicitRep = 200
        elseif explicitTier == "Expert" then
            explicitRep = 125
        else
            explicitRep = 75
        end
    end
    return explicitTier, explicitRep
end

local function loadQuestieForeverWrits()
    scanQuestieEventsOnce()
    return (cachedQuestieWrits and #cachedQuestieWrits > 0) and cachedQuestieWrits or nil
end

function WritsData.ScanAHWrits(force)
    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    if not root then
        return 0
    end
    root.learnedWrits = root.learnedWrits or {}

    if not writScanState.builtinScrollIDs then
        expandBuiltinWrits()
    end
    local builtinScrolls = writScanState.builtinScrollIDs or {}
    local curMarketVer = (ns.DB and ns.DB.marketVersion) or 0
    if not force and writScanState.lastMarketVer == curMarketVer and not next(writScanState.pendingIDs) then
        return 0
    end

    local now = (ns.GetNow and ns.GetNow()) or time()
    local candidates = {}

    if type(root.itemNames) == "table" then
        for id, nm in pairs(root.itemNames) do
            if type(id) == "number" and id > 0 and not builtinScrolls[id] and type(nm) == "string" then
                if string.find(string.lower(nm), "^craftsman's writ:") then
                    candidates[id] = nm
                end
            end
        end
    end

    local mKey = (ns.DB and ns.DB.GetMarketKey and ns.DB.GetMarketKey()) or nil
    local mkTbl = mKey and root.markets and root.markets[mKey]
    if type(mkTbl) == "table" and ns.Compat and ns.Compat.GetItemName then
        for _, hTbl in pairs(mkTbl) do
            if type(hTbl) == "table" then
                for rawId in pairs(hTbl) do
                    local baseId = tonumber(rawId)
                    if not baseId and type(rawId) == "string" then
                        baseId = tonumber(string.match(rawId, "^(%d+)"))
                    end
                    if baseId and baseId > 0 and not builtinScrolls[baseId] and not candidates[baseId] then
                        local nm = ns.Compat.GetItemName(baseId)
                        if type(nm) == "string" and string.find(string.lower(nm), "^craftsman's writ:") then
                            candidates[baseId] = nm
                        end
                    end
                end
            end
        end
    end

    if type(root.chars) == "table" and ns.Compat and ns.Compat.GetItemName then
        for _, charRec in pairs(root.chars) do
            if type(charRec) == "table" then
                for _, bagTbl in ipairs({ charRec.bags, charRec.bank, charRec.mail }) do
                    if type(bagTbl) == "table" then
                        for id, q in pairs(bagTbl) do
                            if type(id) == "number" and id > 0 and q and q > 0 and not builtinScrolls[id] and not candidates[id] then
                                local nm = ns.Compat.GetItemName(id)
                                if type(nm) == "string" and string.find(string.lower(nm), "^craftsman's writ:") then
                                    candidates[id] = nm
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    local learnedCount = 0
    local tipBudget = 25
    local needRetry = false

    for writItemID, nm in pairs(candidates) do
        local existing = root.learnedWrits[writItemID]
        local alreadyComplete = existing
            and type(existing.reqItemID) == "number" and existing.reqItemID > 0
            and type(existing.shortName) == "string" and existing.shortName ~= ""
            and existing.tipChecked == true
        if force or not alreadyComplete then
            local shortName = string.match(nm, "^[Cc]raftsman's [Ww]rit:%s*(.-)%s*$") or ""
            local reqQty = (existing and existing.reqQty) or 1
            local reqItemID = (existing and existing.reqItemID and existing.reqItemID > 0) and existing.reqItemID or resolveWritReqItemID(shortName)
            local lines = nil

            if (not reqItemID or not existing or not existing.tipChecked or force) and tipBudget > 0 then
                tipBudget = tipBudget - 1
                lines = readItemTooltipLines(writItemID)
                if #lines >= 2 then
                    writScanState.pendingIDs[writItemID] = nil
                    for li = 1, #lines do
                        local clean = string.gsub(lines[li] or "", "|c%x%x%x%x%x%x%x%x", "")
                        clean = string.gsub(clean, "|r", "")
                        local low = string.lower(clean)
                        local qtyStr, itemStr = string.match(low, "requesting%s+(%d+)%s+([^,\r\n%.]+)")
                        if not qtyStr then
                            qtyStr, itemStr = string.match(low, "deliver%s+(%d+)%s+([^,\r\n%.]+)")
                        end
                        if qtyStr and itemStr then
                            local qn = tonumber(qtyStr)
                            if qn and qn > 0 then
                                reqQty = qn
                            end
                            local trimParsed = string.match(itemStr, "^%s*(.-)%s*$")
                            if (not reqItemID or reqItemID <= 0) and trimParsed and trimParsed ~= "" then
                                reqItemID = resolveWritReqItemID(trimParsed)
                                if shortName == "" then
                                    shortName = trimParsed
                                end
                            end
                            break
                        end
                    end
                elseif (writScanState.attempts[writItemID] or 0) < 4 then
                    writScanState.attempts[writItemID] = (writScanState.attempts[writItemID] or 0) + 1
                    writScanState.pendingIDs[writItemID] = true
                    if C_Item and C_Item.RequestLoadItemDataByID then
                        pcall(C_Item.RequestLoadItemDataByID, writItemID)
                    elseif ns.Compat and ns.Compat.GetItemInfo then
                        pcall(ns.Compat.GetItemInfo, writItemID)
                    end
                    needRetry = true
                else
                    writScanState.pendingIDs[writItemID] = nil
                end
            end

            if reqItemID and reqItemID > 0 and shortName ~= "" then
                local tier, rep = estimateWritTierAndRep(reqItemID, lines)
                local tipChecked = (lines ~= nil and #lines >= 2) or (existing and existing.tipChecked) or nil
                local changed = (not existing)
                    or existing.reqItemID ~= reqItemID
                    or existing.reqQty ~= reqQty
                    or existing.tier ~= tier
                    or existing.rep ~= rep
                    or existing.tipChecked ~= tipChecked
                root.learnedWrits[writItemID] = {
                    id = "ahwrit_" .. tostring(writItemID),
                    writItemID = writItemID,
                    reqItemID = reqItemID,
                    reqQty = reqQty or 1,
                    name = nm,
                    shortName = shortName,
                    tier = tier,
                    rep = rep,
                    faction = "BOTH",
                    npc = "Supply Quartermaster",
                    zone = "Forever Writ",
                    tipChecked = tipChecked,
                    updatedAt = now,
                }
                if changed then
                    learnedCount = learnedCount + 1
                end
            end
        end
    end

    writScanState.lastScanAt = now
    if not needRetry then
        writScanState.lastMarketVer = curMarketVer
    end
    if learnedCount > 0 then
        invalidateWritsEvalCache(false, true)
    end

    if needRetry and not writScanState.retryScheduled and C_Timer and C_Timer.After then
        writScanState.retryScheduled = true
        C_Timer.After(0.8, function()
            writScanState.retryScheduled = false
            local n = WritsData.ScanAHWrits()
            if n > 0 and ns.Emit then
                ns.Emit("WRITS_UPDATED")
            end
        end)
    end

    return learnedCount
end

function WritsData.GetCategorySourceInfo(category)
    category = category or "WRITS"
    if category == "DMF" then
        return #WritsData.DARKMOON, false
    elseif category == "FISHING" then
        return #WritsData.FISHING, false
    elseif category == "WINTER" then
        return #WritsData.WINTER, false
    elseif category == "CRATES" then
        local crates = WritsData.GetCategoryItems("CRATES")
        return #crates, false
    end
    local items = WritsData.GetCategoryItems("WRITS")
    local qList = loadQuestieForeverWrits()
    return #items, (qList ~= nil and #qList > 0)
end

function WritsData.GetCategoryItems(category)
    category = category or "WRITS"
    local merged = {}
    if category == "DMF" or category == "FISHING" or category == "WINTER" then
        local baseList = (category == "DMF" and WritsData.DARKMOON)
            or (category == "FISHING" and WritsData.FISHING)
            or WritsData.WINTER
        for i = 1, #baseList do
            merged[#merged + 1] = baseList[i]
        end
        local custom = ns.DB and ns.DB.GetCustomWrits and ns.DB.GetCustomWrits()
        if custom then
            for _, entry in pairs(custom) do
                if entry.category == category then
                    merged[#merged + 1] = entry
                end
            end
        end
        return merged
    elseif category == "CRATES" then
        if writScanState.cachedCrates then
            return writScanState.cachedCrates
        end
        local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
        local learnedMap = (root and root.waylaidCrates) or {}
        local isAlliance = (UnitFactionGroup and UnitFactionGroup("player") == "Alliance")
        local turnNpc = isAlliance and "Marcy Baker" or "Dokimi"
        local turnZone = isAlliance and "Redridge (11, 72)" or "The Barrens (42, 33)"
        local seenID = {}
        local seenName = {}

        local function addRealCrate(crateID, crateName, savedRec, extraZone)
            crateID = tonumber(crateID)
            if not crateID or crateID <= 0 or seenID[crateID] then
                return
            end
            local nm = crateName or (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(crateID))
            if type(nm) ~= "string" or nm == "" or string.find(nm, "^Item #") then
                return
            end
            local low = string.lower(nm)
            if not string.find(low, "waylaid", 1, true) or string.find(low, "sealed", 1, true) then
                return
            end
            seenID[crateID] = true
            seenName[low] = true
            local staticRec = WritsData.GetStaticCrateByName(nm)
            local tier = (savedRec and savedRec.tier) or (staticRec and staticRec.tier) or parseCrateTierFromName(nm)
            local isCrafted = (staticRec and staticRec.isCrafted ~= nil)
                and ((savedRec and savedRec.quality) and (savedRec.quality >= 2) or staticRec.isCrafted)
                or estimateCrateIsCrafted(nm, crateID, savedRec)
            local favor = (savedRec and savedRec.favor and savedRec.favor > 0 and savedRec.favor)
                or (staticRec and staticRec.favor)
                or getCrateFavor(tier, isCrafted, savedRec)
            local bundles = nil
            if savedRec and savedRec.parserVer == CRATE_PARSER_VER and type(savedRec.bundles) == "table" and #savedRec.bundles > 0 then
                bundles = savedRec.bundles
            elseif staticRec and type(staticRec.bundles) == "table" and #staticRec.bundles > 0 then
                bundles = staticRec.bundles
            elseif savedRec and type(savedRec.bundles) == "table" and #savedRec.bundles > 0 then
                bundles = savedRec.bundles
            end
            merged[#merged + 1] = {
                id = "wc_item_" .. tostring(crateID),
                category = "CRATES",
                name = nm,
                shortName = cleanCrateShortName(nm),
                tier = tier,
                faction = "BOTH",
                rep = 1,
                noRep = true,
                favor = favor,
                isCrafted = isCrafted,
                bundles = bundles,
                writItemID = crateID,
                reqItemID = crateID,
                reqQty = 1,
                npc = turnNpc,
                zone = extraZone or turnZone,
            }
        end

        for crateID, savedRec in pairs(learnedMap) do
            addRealCrate(crateID, savedRec and savedRec.name, savedRec)
        end

        if ns.DB and ns.DB.raw and ns.DB.raw.itemNames then
            for id, nm in pairs(ns.DB.raw.itemNames) do
                if type(nm) == "string" and not seenID[id] then
                    addRealCrate(id, nm, learnedMap[id])
                end
            end
        end

        if root and root.chars then
            for _, charRec in pairs(root.chars) do
                if type(charRec) == "table" then
                    for _, bagTbl in ipairs({ charRec.bags, charRec.bank, charRec.mail }) do
                        if type(bagTbl) == "table" then
                            for id, q in pairs(bagTbl) do
                                if q and q > 0 and not seenID[id] then
                                    local nm = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(id)) or nil
                                    addRealCrate(id, nm, learnedMap[id])
                                end
                            end
                        end
                    end
                end
            end
        end

        local custom = ns.DB and ns.DB.GetCustomWrits and ns.DB.GetCustomWrits()
        if custom then
            for _, entry in pairs(custom) do
                if entry.category == "CRATES" and entry.writItemID and not seenID[entry.writItemID] then
                    merged[#merged + 1] = entry
                    seenID[entry.writItemID] = true
                end
            end
        end

        writScanState.cachedCrates = merged
        return merged
    end

    if writScanState.cachedMergedWrits then
        return writScanState.cachedMergedWrits
    end

    local seenScroll = {}
    local seenQuest = {}
    local seenName = {}
    local function addUniqueWrit(w)
        if type(w) ~= "table" or not w.reqItemID or w.reqItemID <= 0 then
            return
        end
        if w.writItemID and w.writItemID > 0 and seenScroll[w.writItemID] then
            return
        end
        if w.questID and w.questID > 0 and seenQuest[w.questID] then
            return
        end
        local sName = w.shortName or string.gsub(w.name or "", "^[Cc]raftsman's [Ww]rit:%s*", "")
        local lowName = (type(sName) == "string" and sName ~= "") and string.lower(string.match(sName, "^%s*(.-)%s*$") or "") or nil
        if lowName and seenName[lowName] then
            return
        end
        merged[#merged + 1] = w
        if w.writItemID and w.writItemID > 0 then
            seenScroll[w.writItemID] = true
        end
        if w.questID and w.questID > 0 then
            seenQuest[w.questID] = true
        end
        if lowName then
            seenName[lowName] = true
        end
    end

    local qList = loadQuestieForeverWrits()
    if qList and #qList > 0 then
        for i = 1, #qList do
            addUniqueWrit(qList[i])
        end
    end

    local builtinList = expandBuiltinWrits()
    for i = 1, #builtinList do
        addUniqueWrit(builtinList[i])
    end

    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    if root and type(root.learnedWrits) == "table" then
        local learnedSorted = {}
        for _, entry in pairs(root.learnedWrits) do
            if type(entry) == "table" and entry.reqItemID and entry.reqItemID > 0 then
                learnedSorted[#learnedSorted + 1] = entry
            end
        end
        table.sort(learnedSorted, function(a, b)
            local an = string.lower(a.shortName or a.name or "")
            local bn = string.lower(b.shortName or b.name or "")
            if an ~= bn then
                return an < bn
            end
            return (a.writItemID or 0) < (b.writItemID or 0)
        end)
        for i = 1, #learnedSorted do
            addUniqueWrit(learnedSorted[i])
        end
    end

    local custom = ns.DB and ns.DB.GetCustomWrits and ns.DB.GetCustomWrits()
    if custom then
        for _, entry in pairs(custom) do
            if not entry.category or entry.category == "WRITS" then
                addUniqueWrit(entry)
            end
        end
    end

    if #merged == 0 then
        for i = 1, #WritsData.STARTER do
            merged[#merged + 1] = WritsData.STARTER[i]
        end
    end
    writScanState.cachedMergedWrits = merged
    return merged
end

local writByScrollIDCache = nil
invalidateScrollCacheFn = function()
    writByScrollIDCache = nil
end

local function escapeLuaStr(s)
    s = tostring(s or "")
    s = string.gsub(s, "\\", "\\\\")
    s = string.gsub(s, '"', '\\"')
    s = string.gsub(s, "\r", "")
    s = string.gsub(s, "\n", "\\n")
    return s
end

function WritsData.ExportQuestieWritsLua()
    if WritsData.ScanAHWrits then
        WritsData.ScanAHWrits()
    end
    local qList = loadQuestieForeverWrits()
    local sourceLabel = "QuestieDB"
    local rows = {}

    if qList and #qList > 0 then
        for i = 1, #qList do
            rows[#rows + 1] = qList[i]
        end
    else
        sourceLabel = "AH Scans"
        local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
        if root and type(root.learnedWrits) == "table" then
            for _, entry in pairs(root.learnedWrits) do
                if type(entry) == "table" and entry.reqItemID and entry.reqItemID > 0 then
                    rows[#rows + 1] = entry
                end
            end
        end
    end

    table.sort(rows, function(a, b)
        local aq = a.questID or 999999999
        local bq = b.questID or 999999999
        if aq ~= bq then
            return aq < bq
        end
        local aw = a.writItemID or 0
        local bw = b.writItemID or 0
        if aw ~= bw then
            return aw < bw
        end
        return (a.shortName or a.name or "") < (b.shortName or b.name or "")
    end)

    if #rows == 0 then
        return "", 0, sourceLabel
    end

    local out = {
        string.format("-- Exported from %s (%d Craftsman's Writs)", sourceLabel, #rows),
        "-- Paste into WritsData.BUILTIN_WRITS in AstralEdge/Data/WritsData.lua",
        "WritsData.BUILTIN_WRITS = {",
    }
    for i = 1, #rows do
        local e = rows[i]
        local sName = e.shortName or string.gsub(e.name or "", "^[Cc]raftsman's [Ww]rit:%s*", "")
        out[#out + 1] = string.format(
            '    { q = %s, w = %s, r = %d, n = %d, rep = %d, t = "%s", npc = "%s", s = "%s" },',
            e.questID and tostring(e.questID) or "nil",
            e.writItemID and tostring(e.writItemID) or "nil",
            tonumber(e.reqItemID) or 0,
            tonumber(e.reqQty) or 1,
            tonumber(e.rep) or 75,
            escapeLuaStr(e.tier or "Journeyman"),
            escapeLuaStr(e.npc or "Supply Quartermaster"),
            escapeLuaStr(sName)
        )
    end
    out[#out + 1] = "}"
    return table.concat(out, "\n"), #rows, sourceLabel
end

function WritsData.GetSourceInfo()
    return WritsData.GetCategorySourceInfo("WRITS")
end

function WritsData.GetAllWrits()
    return WritsData.GetCategoryItems("WRITS")
end

function WritsData.GetWritByScrollID(itemID)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 then
        return nil
    end
    if not writByScrollIDCache then
        writByScrollIDCache = {}
        local list = WritsData.GetCategoryItems("WRITS")
        if list then
            for i = 1, #list do
                local w = list[i]
                if w and w.writItemID and w.writItemID > 0 and w.reqItemID and w.reqItemID > 0 then
                    writByScrollIDCache[w.writItemID] = w
                end
            end
        end
    end
    return writByScrollIDCache[itemID]
end

function WritsData.GetLearnedCrateByID(itemID)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 then
        return nil
    end
    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    local saved = root and root.waylaidCrates and root.waylaidCrates[itemID] or nil
    if saved and type(saved.bundles) == "table" and #saved.bundles > 0 then
        return saved
    end
    local nm = (saved and saved.name) or (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(itemID)) or nil
    local staticRec = nm and WritsData.GetStaticCrateByName(nm) or nil
    if staticRec and type(staticRec.bundles) == "table" and #staticRec.bundles > 0 then
        return {
            id = itemID,
            name = nm,
            tier = staticRec.tier,
            isCrafted = staticRec.isCrafted,
            favor = staticRec.favor,
            bundles = staticRec.bundles,
        }
    end
    return saved
end

function WritsData.LearnWrit(entry)
    if not entry or not entry.reqItemID then
        return false
    end
    entry.reqQty = entry.reqQty or 1
    entry.rep = entry.rep or 75
    entry.tier = entry.tier or "Custom"
    entry.faction = entry.faction or "BOTH"
    entry.id = entry.id or ("custom_" .. tostring(entry.reqItemID) .. "_" .. tostring(entry.reqQty))
    if ns.DB and ns.DB.SaveCustomWrit then
        ns.DB.SaveCustomWrit(entry)
        invalidateWritsEvalCache(true, true)
        return true
    end
    return false
end

local sessionCompleted = {}

local function isWritCompletedToday(questID)
    if not questID then
        return false
    end
    if sessionCompleted[questID] then
        return true
    end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
        if ok and done == true then
            return true
        end
    elseif IsQuestFlaggedCompleted then
        local ok, done = pcall(IsQuestFlaggedCompleted, questID)
        if ok and done == true then
            return true
        end
    end
    return false
end

local function isWritOnQuest(questID)
    if not questID then
        return false
    end
    if C_QuestLog and C_QuestLog.IsOnQuest then
        local ok, onQ = pcall(C_QuestLog.IsOnQuest, questID)
        if ok and onQ == true then
            return true
        end
    end
    return false
end

local function evalCrateBundleOption(bundle, house)
    if not bundle then
        return nil
    end
    local bID = tonumber(bundle.itemID)
    if (not bID or bID <= 0) and bundle.name and bundle.name ~= "" then
        if ns.Compat and ns.Compat.ResolveItemIDByName then
            bID = ns.Compat.ResolveItemIDByName(bundle.name)
        end
        if not bID and ns.VendorItems and ns.VendorItems.GetVendorInfo then
            local vi = ns.VendorItems.GetVendorInfo(string.lower(bundle.name))
            if vi and vi.id then bID = vi.id end
        end
        if bID and bID > 0 then
            bundle.itemID = bID
        end
    end
    local qty = math.max(1, bundle.qty or 1)
    local bName = (bID and ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(bID)) or bundle.name or "Material"

    local bQuote, bHouse = nil, nil
    if bID and ns.DB then
        if ns.DB.GetBestQuote then
            bQuote, bHouse = ns.DB.GetBestQuote(bID, house)
        elseif ns.DB.GetQuote then
            bQuote = ns.DB.GetQuote(bID, house)
            bHouse = bQuote and house or nil
        end
    end
    local buyUnit = (bQuote and bQuote.p and bQuote.p > 0) and bQuote.p or nil
    local buyCost = buyUnit and (buyUnit * qty) or nil

    local craftSrc = (bID and ns.VendorItems and ns.VendorItems.FindCraftSource)
        and ns.VendorItems.FindCraftSource(bID, house) or nil
    local craftCost = (craftSrc and craftSrc.craftCost and craftSrc.craftCost > 0) and (craftSrc.craftCost * qty) or nil

    local vInfo = (bID and ns.VendorItems and ns.VendorItems.GetVendorInfo)
        and ns.VendorItems.GetVendorInfo(nil, bID) or nil
    local vendCost = (vInfo and vInfo.price and vInfo.price > 0) and (vInfo.price * qty) or nil

    local bestMethod = "N/A"
    local bestCost = nil
    local function consider(m, c)
        if c and c > 0 and (not bestCost or c < bestCost) then
            bestCost = c
            bestMethod = m
        end
    end
    consider("VEND", vendCost)
    consider("CRAFT", craftCost)
    consider("BUY", buyCost)

    local ownedQty = (bID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(bID) or 0
    local usedOwned = math.min(ownedQty, qty)
    local missingQty = math.max(0, qty - usedOwned)
    local unitBest = bestCost and (bestCost / qty) or nil
    local cashCost = (missingQty == 0) and 0 or (unitBest and math.floor(unitBest * missingQty) or nil)

    return {
        itemID = bID,
        name = bName,
        qty = qty,
        buyUnit = buyUnit,
        buyCost = buyCost,
        craftCost = craftCost,
        vendCost = vendCost,
        craftSrc = craftSrc,
        vInfo = vInfo,
        reqHouse = bHouse,
        bestMethod = bestMethod,
        bestCost = bestCost,
        cashCost = cashCost,
        marketCost = bestCost,
        ownedQty = ownedQty,
        usedOwned = usedOwned,
        missingQty = missingQty,
    }
end

local function evalSingleWrit(w, house, fee)
    if w.category == "CRATES" then
        local crateQuote, crateHouse = nil, nil
        if w.writItemID and ns.DB then
            if ns.DB.GetBestQuote then
                crateQuote, crateHouse = ns.DB.GetBestQuote(w.writItemID, house)
            elseif ns.DB.GetQuote then
                crateQuote = ns.DB.GetQuote(w.writItemID, house)
                crateHouse = crateQuote and house or nil
            end
        end
        local crateAhPrice = (crateQuote and crateQuote.p and crateQuote.p > 0) and crateQuote.p or nil
        local crateOwned = (w.writItemID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(w.writItemID) or 0
        local crateCashCost = (crateOwned > 0) and 0 or crateAhPrice
        local crateMarketCost = crateAhPrice
        local crateSellNet = (crateOwned > 0 and crateAhPrice and crateAhPrice > 0) and math.floor(crateAhPrice * (1 - fee)) or 0

        local crateBundles = {}
        if type(w.bundles) == "table" then
            for i = 1, #w.bundles do
                local evB = evalCrateBundleOption(w.bundles[i], house)
                if evB then
                    crateBundles[#crateBundles + 1] = evB
                end
            end
        end
        table.sort(crateBundles, function(a, b)
            if a.bestCost and b.bestCost then
                return a.bestCost < b.bestCost
            elseif a.bestCost then
                return true
            elseif b.bestCost then
                return false
            end
            return (a.name or "") < (b.name or "")
        end)

        local hasBundles = (#crateBundles > 0)
        local bestB = hasBundles and crateBundles[1] or nil
        local favor = math.max(1, w.favor or getCrateFavor(w.tier, w.isCrafted, nil))

        local fillMarket = bestB and bestB.marketCost or nil
        local fillCash = bestB and bestB.cashCost or nil
        local marketCost = nil
        local cashCost = nil
        if hasBundles then
            if crateMarketCost ~= nil and fillMarket ~= nil then
                marketCost = crateMarketCost + fillMarket
            elseif crateOwned > 0 and fillMarket ~= nil then
                marketCost = fillMarket
            end
            if crateCashCost ~= nil and fillCash ~= nil then
                cashCost = crateCashCost + fillCash
            end
        end

        local marketPerFavor = (marketCost and favor > 0) and math.floor(marketCost / favor) or nil
        local cashPerFavor = (cashCost and favor > 0) and math.floor(cashCost / favor) or nil
        local ownedSaved = (marketCost and cashCost and marketCost > cashCost) and (marketCost - cashCost) or 0
        local ready = hasBundles and (crateOwned > 0) and ((bestB.missingQty or 0) == 0)

        return {
            writ = w,
            itemID = (bestB and bestB.itemID) or w.writItemID,
            writItemID = w.writItemID,
            writAhPrice = crateAhPrice,
            writHouse = crateHouse,
            writOwned = crateOwned,
            writCashCost = crateCashCost,
            writMarketCost = crateMarketCost,
            writSellNet = crateSellNet,
            reqQty = bestB and bestB.qty or 1,
            reqHouse = (bestB and bestB.reqHouse) or crateHouse,
            rep = 0,
            noRep = true,
            favor = favor,
            isCrafted = (w.isCrafted == true),
            hasBundles = hasBundles,
            crateBundles = crateBundles,
            bestBundle = bestB,
            marketPerFavor = marketPerFavor,
            cashPerFavor = cashPerFavor,
            tickets = 0,
            buyUnit = bestB and bestB.buyUnit or crateAhPrice,
            buyCost = bestB and bestB.buyCost or crateAhPrice,
            craftCost = bestB and bestB.craftCost or nil,
            vendCost = bestB and bestB.vendCost or nil,
            craftSrc = bestB and bestB.craftSrc or nil,
            vInfo = bestB and bestB.vInfo or nil,
            bestMethod = (bestB and bestB.bestMethod) or (crateAhPrice and "BUY" or "N/A"),
            itemBestCost = bestB and bestB.bestCost or nil,
            itemCashCost = fillCash,
            itemMarketCost = fillMarket,
            usedOwned = bestB and bestB.usedOwned or 0,
            missingQty = bestB and bestB.missingQty or 1,
            cashCost = cashCost,
            marketCost = marketCost,
            ownedSaved = ownedSaved,
            sellProceeds = crateSellNet,
            ownedQty = (bestB and bestB.ownedQty) or crateOwned,
            completedToday = false,
            isOnQuest = false,
            ready = ready,
            house = house,
        }
    end

    local reqQty = w.reqQty or 1
    local writQuote, writHouse = nil, nil
    if w.writItemID and ns.DB then
        if ns.DB.GetBestQuote then
            writQuote, writHouse = ns.DB.GetBestQuote(w.writItemID, house)
        elseif ns.DB.GetQuote then
            writQuote = ns.DB.GetQuote(w.writItemID, house)
            writHouse = writQuote and house or nil
        end
    end
    local writAhPrice = (writQuote and writQuote.p and writQuote.p > 0) and writQuote.p or nil
    local writOwned = (w.writItemID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(w.writItemID) or 0

    local reqQuote, reqHouse = nil, nil
    if ns.DB then
        if ns.DB.GetBestQuote then
            reqQuote, reqHouse = ns.DB.GetBestQuote(w.reqItemID, house)
        elseif ns.DB.GetQuote then
            reqQuote = ns.DB.GetQuote(w.reqItemID, house)
            reqHouse = reqQuote and house or nil
        end
    end
    local buyUnit = (reqQuote and reqQuote.p and reqQuote.p > 0) and reqQuote.p or nil
    local buyCost = buyUnit and (buyUnit * reqQty) or nil

    local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource)
        and ns.VendorItems.FindCraftSource(w.reqItemID, house) or nil
    local craftCost = (craftSrc and craftSrc.craftCost and craftSrc.craftCost > 0) and (craftSrc.craftCost * reqQty) or nil
    if not craftCost and w.craftMats and #w.craftMats > 0 then
        local sum = 0
        local hasAllMats = true
        local matsDetail = {}
        for m = 1, #w.craftMats do
            local mat = w.craftMats[m]
            local mq = nil
            if ns.DB and ns.DB.GetBestQuote then
                mq = ns.DB.GetBestQuote(mat.id, house)
            elseif ns.DB and ns.DB.GetQuote then
                mq = ns.DB.GetQuote(mat.id, house)
            end
            local mv = (ns.VendorItems and ns.VendorItems.GetVendorInfo) and ns.VendorItems.GetVendorInfo(nil, mat.id) or nil
            local ahP = (mq and mq.p and mq.p > 0) and mq.p or nil
            local vP = (mv and mv.price and mv.price > 0) and mv.price or nil
            local unitP = (vP and (not ahP or vP <= ahP)) and vP or ahP
            local tag = (vP and unitP == vP) and (mv.limited and "V*" or "V") or (ahP and "AH" or "?")
            if unitP and unitP > 0 then
                sum = sum + (unitP * mat.qty)
            else
                hasAllMats = false
            end
            local mName = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(mat.id)) or ("Item #" .. tostring(mat.id))
            local mOwn = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(mat.id) or 0
            matsDetail[#matsDetail + 1] = {
                itemID = mat.id,
                name = mName,
                qty = mat.qty,
                unitPrice = unitP,
                lineCost = unitP and (unitP * mat.qty) or nil,
                srcTag = tag,
                owned = mOwn,
            }
        end
        if hasAllMats then
            craftCost = sum
        end
        if not craftSrc and #matsDetail > 0 then
            craftSrc = {
                prof = "Craft",
                reqSkill = 1,
                craftCost = craftCost and math.floor(craftCost / math.max(1, reqQty)) or nil,
                matsDetail = matsDetail,
                _preScaledForReq = true,
            }
        end
    end

    local vInfo = (ns.VendorItems and ns.VendorItems.GetVendorInfo)
        and ns.VendorItems.GetVendorInfo(nil, w.reqItemID) or nil
    local vendCost = (vInfo and vInfo.price and vInfo.price > 0) and (vInfo.price * reqQty) or nil

    local bestMethod = "N/A"
    local itemBestCost = nil
    local function consider(method, cost)
        if cost and cost > 0 and (not itemBestCost or cost < itemBestCost) then
            itemBestCost = cost
            bestMethod = method
        end
    end
    consider("VEND", vendCost)
    consider("CRAFT", craftCost)
    consider("BUY", buyCost)

    local ownedQty = ns.Inventory and ns.Inventory.GetTotalOwned(w.reqItemID) or 0
    local usedOwned = math.min(ownedQty, reqQty)
    local missingQty = math.max(0, reqQty - usedOwned)

    local writCashCost = nil
    if writOwned > 0 then
        writCashCost = 0
    elseif writAhPrice then
        writCashCost = writAhPrice
    elseif not w.writItemID then
        writCashCost = 0
    end
    local writMarketCost = (not w.writItemID) and 0 or writAhPrice

    local itemUnitBest = itemBestCost and (itemBestCost / math.max(1, reqQty)) or nil
    local itemCashCost = (missingQty == 0) and 0 or (itemUnitBest and math.floor(itemUnitBest * missingQty) or nil)
    local itemMarketCost = itemBestCost

    local rep = (not w.noRep) and math.max(1, w.rep or 75) or nil
    local cashCost = (writCashCost ~= nil and itemCashCost ~= nil) and (writCashCost + itemCashCost) or nil
    local marketCost = (writMarketCost ~= nil and itemMarketCost ~= nil) and (writMarketCost + itemMarketCost) or nil
    local cashPerRep = (rep and cashCost) and math.floor(cashCost / rep) or nil
    local marketPerRep = (rep and marketCost) and math.floor(marketCost / rep) or nil
    local tickets = w.tickets or 0
    local cashPerTicket = (tickets > 0 and cashCost) and math.floor(cashCost / tickets) or nil
    local marketPerTicket = (tickets > 0 and marketCost) and math.floor(marketCost / tickets) or nil
    local ownedSaved = (marketCost and cashCost and marketCost > cashCost) and (marketCost - cashCost) or 0

    local writSellNet = (writOwned > 0 and writAhPrice and writAhPrice > 0) and math.floor(writAhPrice * (1 - fee)) or 0
    local itemSellNet = (usedOwned > 0 and buyUnit and buyUnit > 0) and math.floor(buyUnit * usedOwned * (1 - fee)) or 0
    local sellProceeds = writSellNet + itemSellNet

    local completedToday = isWritCompletedToday(w.questID)
    local isOnQuest = isWritOnQuest(w.questID)

    return {
        writ = w,
        itemID = w.reqItemID,
        writItemID = w.writItemID,
        writAhPrice = writAhPrice,
        writHouse = writHouse,
        writOwned = writOwned,
        writCashCost = writCashCost,
        writMarketCost = writMarketCost,
        writSellNet = writSellNet,
        reqQty = reqQty,
        reqHouse = reqHouse,
        rep = rep or 0,
        noRep = (w.noRep == true),
        tickets = tickets,
        cashPerTicket = cashPerTicket,
        marketPerTicket = marketPerTicket,
        buyUnit = buyUnit,
        buyCost = buyCost,
        craftCost = craftCost,
        vendCost = vendCost,
        craftSrc = craftSrc,
        vInfo = vInfo,
        bestMethod = bestMethod,
        itemBestCost = itemBestCost,
        itemCashCost = itemCashCost,
        itemMarketCost = itemMarketCost,
        usedOwned = usedOwned,
        missingQty = missingQty,
        cashCost = cashCost,
        marketCost = marketCost,
        cashPerRep = cashPerRep,
        marketPerRep = marketPerRep,
        ownedSaved = ownedSaved,
        sellProceeds = sellProceeds,
        ownedQty = ownedQty,
        completedToday = completedToday,
        isOnQuest = isOnQuest,
        ready = (not completedToday) and (ownedQty >= reqQty) and (not w.writItemID or writOwned > 0),
        house = house,
    }
end

function WritsData.EvaluateEvents(category, tierOrFilter, house, searchText, costMode)
    category = category or "WRITS"
    house = house or (ns.HouseDetect and ns.HouseDetect.GetPreferredHouse()) or "A"
    costMode = (costMode == "NET") and "NET" or "MARKET"
    local feeHouse = (house == "BEST")
        and ((ns.HouseDetect and ns.HouseDetect.GetBestSellHouse and ns.HouseDetect.GetBestSellHouse())
            or (ns.HouseDetect and ns.HouseDetect.GetFactionHouse and ns.HouseDetect.GetFactionHouse())
            or (ns.HouseDetect and ns.HouseDetect.GetPreferredHouse and ns.HouseDetect.GetPreferredHouse())
            or "H")
        or house
    local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[feeHouse]) or 0.05
    local curMarketVer = (ns.DB and ns.DB.marketVersion) or 0
    local cfg = ns.DB and ns.DB.settings
    local dayKey = (category == "WRITS" and date and date("%Y-%m-%d")) or ""
    local evalCacheKey = string.format(
        "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s",
        category,
        tostring(tierOrFilter or "ALL"),
        tostring(house),
        tostring(feeHouse),
        tostring(searchText or ""),
        costMode,
        tostring(curMarketVer),
        tostring(writScanState.evalCacheGen or 0),
        tostring(cfg and cfg.includeOlderPrices == true),
        tostring(cfg and cfg.stalePriceMinutes or ""),
        tostring(cfg and cfg.singleHouseMode == true),
        tostring(cfg and cfg.preferFactionSell == true),
        dayKey
    )
    if writScanState.evalCacheKey == evalCacheKey and writScanState.evalCacheResults then
        return writScanState.evalCacheResults
    end
    local writs = WritsData.GetCategoryItems(category)
    if category == "CRATES" and WritsData.ScanCrateTooltips then
        WritsData.ScanCrateTooltips(writs)
    end
    local allEvals = {}
    local availBench = {}

    for i = 1, #writs do
        local ev = evalSingleWrit(writs[i], house, fee)
        allEvals[i] = ev
        if category == "WRITS" and (not ev.completedToday) and ev.marketPerRep and ev.itemMarketCost and ev.itemMarketCost > 0 and (not ev.writItemID or (ev.writAhPrice and ev.writAhPrice > 0)) then
            availBench[#availBench + 1] = {
                writ = ev.writ,
                marketCost = ev.marketCost,
                marketPerRep = ev.marketPerRep,
                rep = ev.rep,
            }
        end
    end

    if category == "WRITS" then
        table.sort(availBench, function(a, b)
            if a.marketPerRep ~= b.marketPerRep then
                return a.marketPerRep < b.marketPerRep
            end
            return (a.writ.name or "") < (b.writ.name or "")
        end)

        -- Assign distinct available 1x/day swap targets for expensive owned writs
        local swapCandidates = {}
        for i = 1, #allEvals do
            local ev = allEvals[i]
            if (not ev.completedToday) and ev.sellProceeds and ev.sellProceeds > 0 then
                swapCandidates[#swapCandidates + 1] = ev
            end
        end
        table.sort(swapCandidates, function(a, b)
            return (a.marketPerRep or 0) > (b.marketPerRep or 0)
        end)

        local usedBench = {}
        for i = 1, #swapCandidates do
            local ev = swapCandidates[i]
            local w = ev.writ
            local turnInOppCost = ev.sellProceeds + (ev.cashCost or 0)
            for b = 1, #availBench do
                local bench = availBench[b]
                if bench.writ.id ~= w.id and not usedBench[bench.writ.id] then
                    local swapBuyCost = math.floor(bench.marketPerRep * ev.rep)
                    local swapSavings = turnInOppCost - swapBuyCost
                    if swapSavings >= 2500 then
                        ev.shouldSellSwap = true
                        ev.swapSavings = swapSavings
                        ev.swapTarget = bench
                        ev.swapBuyCost = swapBuyCost
                        usedBench[bench.writ.id] = true
                    end
                    break
                end
            end
        end
    end

    local results = {}
    local qSearch = (type(searchText) == "string" and searchText ~= "") and string.lower(searchText) or nil
    local filter = tierOrFilter or "ALL"

    for i = 1, #allEvals do
        local ev = allEvals[i]
        local w = ev.writ
        local filterOk = true
        if filter == "ACA" or filter == "DSL" then
            filterOk = (w.faction == "BOTH") or (w.faction == filter)
        elseif filter == "OWNED" then
            filterOk = (ev.writOwned > 0) or (ev.ownedQty > 0)
        elseif filter == "Beast" or filter == "Craft" or filter == "Decks" then
            filterOk = (w.dmfGroup == filter)
        elseif filter ~= "ALL" then
            filterOk = (w.tier == filter)
        end

        if filterOk and qSearch then
            local haystack = string.lower((w.name or "") .. " " .. (w.shortName or "") .. " " .. (w.tier or "") .. " " .. (w.npc or ""))
            filterOk = string.find(haystack, qSearch, 1, true) ~= nil
        end

        if filterOk then
            ev.bestCost = (costMode == "MARKET") and ev.marketCost or ev.cashCost
            ev.copperPerRep = (costMode == "MARKET") and ev.marketPerRep or ev.cashPerRep
            ev.copperPerFavor = (costMode == "MARKET") and ev.marketPerFavor or ev.cashPerFavor
            ev.copperPerTicket = (costMode == "MARKET") and ev.marketPerTicket or ev.cashPerTicket
            ev.costMode = costMode
            results[#results + 1] = ev
        end
    end

    table.sort(results, function(a, b)
        if (a.completedToday == true) ~= (b.completedToday == true) then
            return not a.completedToday
        end
        if category == "CRATES" then
            if (a.hasBundles == true) ~= (b.hasBundles == true) then
                return a.hasBundles == true
            end
            if a.copperPerFavor and b.copperPerFavor then
                return a.copperPerFavor < b.copperPerFavor
            elseif a.copperPerFavor then
                return true
            elseif b.copperPerFavor then
                return false
            end
        end
        if category == "DMF" then
            if a.copperPerTicket and b.copperPerTicket then
                return a.copperPerTicket < b.copperPerTicket
            elseif a.copperPerTicket then
                return true
            elseif b.copperPerTicket then
                return false
            end
        end
        if a.copperPerRep and b.copperPerRep then
            return a.copperPerRep < b.copperPerRep
        elseif a.copperPerRep then
            return true
        elseif b.copperPerRep then
            return false
        end
        if a.bestCost and b.bestCost then
            return a.bestCost < b.bestCost
        elseif a.bestCost then
            return true
        elseif b.bestCost then
            return false
        end
        return (a.writ.name or "") < (b.writ.name or "")
    end)

    writScanState.evalCacheKey = evalCacheKey
    writScanState.evalCacheResults = results
    return results
end

WritsData.PREDICTED_CATEGORIES = {
    WINTER = true,
}

WritsData.CATEGORY_WARNINGS = {
    WINTER = "Prediction (Classic baseline) — Winter Veil quests, recipes & holiday items are not yet confirmed on WoW: Forever.",
}

function WritsData.IsPredictedCategory(cat)
    return cat ~= nil and WritsData.PREDICTED_CATEGORIES[cat] == true
end

function WritsData.GetCategoryWarning(cat)
    return cat and WritsData.CATEGORY_WARNINGS[cat] or nil
end

-- Evaluates all writs against live/synced AH prices, crafting costs, and vendor prices on `house` ("A", "H", "BW")
-- `costMode` = "NET" (subtracts owned scrolls/items) or "MARKET" (full market/opportunity cost)
function WritsData.EvaluateWrits(tierOrFilter, house, searchText, costMode)
    return WritsData.EvaluateEvents("WRITS", tierOrFilter, house, searchText, costMode)
end

-- Passive quest-detail & turn-in listener for Forever Craftsman's Writs
local writWatcher = CreateFrame("Frame")
writWatcher:RegisterEvent("QUEST_DETAIL")
pcall(writWatcher.RegisterEvent, writWatcher, "QUEST_TURNED_IN")
writWatcher:SetScript("OnEvent", function(_, event, questID)
    if event == "QUEST_TURNED_IN" then
        if questID then
            sessionCompleted[questID] = true
        end
        invalidateWritsEvalCache(false, false)
        if ns.Emit then
            ns.Emit("WRITS_UPDATED")
        end
        return
    end
    local title = GetTitleText and GetTitleText()
    if not title then
        return
    end
    local lower = string.lower(title)
    local isCrate = string.find(lower, "waylaid", 1, true) or string.find(lower, "crate", 1, true)
    local isDmf = string.find(lower, "darkmoon", 1, true)
    if not isCrate and not isDmf and not string.find(lower, "writ", 1, true) and not string.find(lower, "commerce", 1, true) and not string.find(lower, "supply", 1, true) then
        return
    end
    local numReq = GetNumQuestItems and GetNumQuestItems() or 0
    if numReq <= 0 then
        return
    end
    for idx = 1, numReq do
        local name, _, numItems = GetQuestItemInfo and GetQuestItemInfo("required", idx)
        local link = GetQuestItemLink and GetQuestItemLink("required", idx)
        local itemID = ns.Compat.GetItemIDFromLink(link)
        if itemID then
            ns.Compat.CacheItemName(itemID, name)
            local faction = (UnitFactionGroup("player") == "Horde") and "DSL" or "ACA"
            local cat = isCrate and "CRATES" or (isDmf and "DMF" or "WRITS")
            WritsData.LearnWrit({
                id = "learned_" .. cat .. "_" .. tostring(itemID) .. "_" .. tostring(numItems or 1),
                category = cat,
                name = title,
                tier = isCrate and parseCrateTierFromName(title) or "Forever",
                faction = (cat == "DMF") and "BOTH" or faction,
                rep = (cat == "DMF") and 250 or 150,
                reqItemID = itemID,
                reqQty = numItems or 1,
                npc = UnitName("npc") or "Quartermaster",
                zone = GetSubZoneText and GetSubZoneText() or "",
            })
        end
    end
end)

local crateLoadDebounce = false
local crateLoadEv = CreateFrame("Frame")
pcall(crateLoadEv.RegisterEvent, crateLoadEv, "ITEM_DATA_LOAD_RESULT")
crateLoadEv:SetScript("OnEvent", function(_, event, itemID, success)
    if event ~= "ITEM_DATA_LOAD_RESULT" or not itemID then
        return
    end
    local isCrate = pendingCrateLoadIDs[itemID] == true
    local isWrit = writScanState.pendingIDs[itemID] == true
    if not isCrate and not isWrit then
        return
    end
    pendingCrateLoadIDs[itemID] = nil
    writScanState.pendingIDs[itemID] = nil
    if success == false or crateLoadDebounce then
        return
    end
    crateLoadDebounce = true
    local function runDelayedLoad()
        crateLoadDebounce = false
        local n1 = WritsData.ScanCrateTooltips(WritsData.GetCategoryItems("CRATES"))
        local n2 = (WritsData.ScanAHWrits and WritsData.ScanAHWrits()) or 0
        if (n1 > 0 or n2 > 0) and ns.Emit then
            ns.Emit("WRITS_UPDATED")
        end
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.35, runDelayedLoad)
    else
        runDelayedLoad()
    end
end)

local lastMarketCrateScan = 0
local lastMarketCrateVer = -1
local marketCrateDebounce = false
if ns.On then
    local function scheduleWritsAndCrateScan(delaySec, forceScan)
        local now = ns.GetNow and ns.GetNow() or time()
        local curMarketVer = (ns.DB and ns.DB.marketVersion) or 0
        if marketCrateDebounce then
            return
        end
        if not forceScan and (now - lastMarketCrateScan) < 60 and curMarketVer == lastMarketCrateVer then
            return
        end
        marketCrateDebounce = true
        local function runBgScan()
            marketCrateDebounce = false
            lastMarketCrateScan = ns.GetNow and ns.GetNow() or time()
            lastMarketCrateVer = (ns.DB and ns.DB.marketVersion) or 0
            local n1 = WritsData.ScanCrateTooltips(WritsData.GetCategoryItems("CRATES"))
            local n2 = (WritsData.ScanAHWrits and WritsData.ScanAHWrits(false)) or 0
            if (n1 > 0 or n2 > 0) and ns.Emit then
                ns.Emit("WRITS_UPDATED")
            end
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(delaySec or 1.5, runBgScan)
        else
            runBgScan()
        end
    end
    ns.On("DB_READY", function()
        writScanState.lastMarketVer = -1
        invalidateWritsEvalCache(true, true)
        if WritsData.ScanAHWrits then
            WritsData.ScanAHWrits()
        end
    end)
    ns.On("INVENTORY_UPDATED", function()
        invalidateWritsEvalCache(false, false)
    end)
    ns.On("PROFESSIONS_UPDATED", function()
        invalidateWritsEvalCache(false, false)
    end)
    ns.On("WRITS_UPDATED", function()
        invalidateWritsEvalCache(true, false)
    end)
    ns.On("SCAN_COMPLETE", function()
        invalidateWritsEvalCache(true, false)
        scheduleWritsAndCrateScan(1.5, true)
    end)
    ns.On("MARKET_UPDATED", function(itemID)
        if type(itemID) == "number" and itemID > 0 then
            local nm = ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(itemID)
            if type(nm) ~= "string" or nm == "" then
                return
            end
            local low = string.lower(nm)
            local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
            if string.find(low, "^craftsman's writ:") then
                if not writScanState.builtinScrollIDs then
                    expandBuiltinWrits()
                end
                if writScanState.builtinScrollIDs and writScanState.builtinScrollIDs[itemID] then
                    return
                end
                local ex = root and root.learnedWrits and root.learnedWrits[itemID]
                if ex and type(ex.reqItemID) == "number" and ex.reqItemID > 0
                    and type(ex.shortName) == "string" and ex.shortName ~= ""
                    and ex.tipChecked == true
                then
                    return
                end
                scheduleWritsAndCrateScan(1.5, true)
                return
            elseif string.find(low, "waylaid", 1, true) and not string.find(low, "sealed", 1, true) then
                local saved = root and root.waylaidCrates and root.waylaidCrates[itemID]
                if saved and saved.parserVer == CRATE_PARSER_VER and type(saved.bundles) == "table" and #saved.bundles > 0 then
                    return
                end
                writScanState.cachedCrates = nil
                scheduleWritsAndCrateScan(1.5, true)
                return
            end
            return
        end
        local now = ns.GetNow and ns.GetNow() or time()
        local curMarketVer = (ns.DB and ns.DB.marketVersion) or 0
        if curMarketVer ~= lastMarketCrateVer and (now - lastMarketCrateScan) >= 60 then
            scheduleWritsAndCrateScan(1.5, false)
        end
    end)
end
