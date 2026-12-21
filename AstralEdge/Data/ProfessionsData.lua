local _, ns = ...

local ProfessionsData = {}
ns.ProfessionsData = ProfessionsData

ProfessionsData.NAMES = {
    "Alchemy",
    "Blacksmithing",
    "Enchanting",
    "Engineering",
    "Leatherworking",
    "Tailoring",
    "Cooking",
    "First Aid",
}

local PROF_SKILL_LINE = {
    Alchemy = 171,
    Blacksmithing = 164,
    Cooking = 185,
    Enchanting = 333,
    Engineering = 202,
    ["First Aid"] = 129,
    Leatherworking = 165,
    Tailoring = 197,
}

-- Each bracket supports `vendorSell`, `recipeSrc` (TRAINER | VENDOR | AH), primary `mats`, plus optional `alt` recipe so the solver minimizes NET cost (Mats + Unlearned Recipes - Resale)!
ProfessionsData.BRACKETS = {
    Alchemy = {
        -- WoW: Forever moved standard Healing Potions to First Aid; Alchemy uses Elixirs, Mana Potions, and Oils
        { startSkill = 1,   endSkill = 40,  recipe = "Elixir of Minor Defense",   outputID = 5997,  crafts = 42, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 765, qty = 42 }, { id = 2447, qty = 42 }, { id = 3371, qty = 42 } },
          alt = { recipe = "Elixir of Lion's Strength",   outputID = 2454,  crafts = 42, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 2449, qty = 42 }, { id = 765, qty = 42 }, { id = 3371, qty = 42 } } } },
        { startSkill = 40,  endSkill = 60,  recipe = "Minor Mana Potion",         outputID = 2455,  crafts = 22, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 785, qty = 22 }, { id = 2447, qty = 22 }, { id = 3371, qty = 22 } },
          alt = { recipe = "Elixir of Minor Fortitude",   outputID = 2458,  crafts = 22, reqSkill = 50, vendorSell = 15, recipeSrc = { type = "TRAINER", cost = 250 }, mats = { { id = 2449, qty = 44 }, { id = 2447, qty = 22 }, { id = 3371, qty = 22 } } } },
        { startSkill = 60,  endSkill = 90,  recipe = "Elixir of Minor Fortitude", outputID = 2458,  crafts = 32, vendorSell = 15,  recipeSrc = { type = "TRAINER", cost = 250 },  mats = { { id = 2449, qty = 64 }, { id = 2447, qty = 32 }, { id = 3371, qty = 32 } },
          alt = { recipe = "Swiftness Potion",            outputID = 2459,  crafts = 32, vendorSell = 15,  recipeSrc = { type = "AH", recipeID = 2555, cost = 15000 }, mats = { { id = 2452, qty = 32 }, { id = 2450, qty = 32 }, { id = 3371, qty = 32 } } } },
        { startSkill = 90,  endSkill = 115, recipe = "Elixir of Wisdom",          outputID = 3383,  crafts = 28, vendorSell = 50,  recipeSrc = { type = "TRAINER", cost = 1000 }, mats = { { id = 785, qty = 28 }, { id = 2450, qty = 56 }, { id = 3371, qty = 28 } },
          alt = { recipe = "Blackmouth Oil",              outputID = 6370,  crafts = 28, vendorSell = 8,   recipeSrc = { type = "TRAINER", cost = 800 },  mats = { { id = 6358, qty = 56 }, { id = 3371, qty = 28 } } } },
        { startSkill = 115, endSkill = 140, recipe = "Lesser Mana Potion",        outputID = 3385,  crafts = 28, vendorSell = 25,  recipeSrc = { type = "TRAINER", cost = 2000 }, mats = { { id = 785, qty = 28 }, { id = 3820, qty = 28 }, { id = 3371, qty = 28 } },
          alt = { recipe = "Fire Oil",                    outputID = 6371,  crafts = 28, yield = 2, vendorSell = 12, recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 6359, qty = 56 }, { id = 3371, qty = 28 } } } },
        { startSkill = 140, endSkill = 165, recipe = "Elixir of Defense",         outputID = 3389,  crafts = 28, vendorSell = 125, recipeSrc = { type = "TRAINER", cost = 3000 }, mats = { { id = 3355, qty = 28 }, { id = 3820, qty = 28 }, { id = 3372, qty = 28 } },
          alt = { recipe = "Free Action Potion",          outputID = 5634,  crafts = 28, reqSkill = 150, vendorSell = 100, recipeSrc = { type = "VENDOR", recipeID = 5642, cost = 1800, vendor = "Wetlands / Dustwallow" }, mats = { { id = 6370, qty = 56 }, { id = 3820, qty = 28 }, { id = 3372, qty = 28 } } } },
        { startSkill = 165, endSkill = 185, recipe = "Mana Potion",               outputID = 3827,  crafts = 22, vendorSell = 120, recipeSrc = { type = "TRAINER", cost = 4500 }, mats = { { id = 3820, qty = 22 }, { id = 3356, qty = 22 }, { id = 3372, qty = 22 } },
          alt = { recipe = "Elixir of Fortitude",         outputID = 3825,  crafts = 22, reqSkill = 175, vendorSell = 250, recipeSrc = { type = "VENDOR", recipeID = 3832, cost = 2500, vendor = "Vendor / AH" }, mats = { { id = 3355, qty = 22 }, { id = 3821, qty = 22 }, { id = 3372, qty = 22 } } } },
        { startSkill = 185, endSkill = 205, recipe = "Elixir of Agility",         outputID = 8949,  crafts = 22, vendorSell = 200, recipeSrc = { type = "TRAINER", cost = 6000 }, mats = { { id = 3820, qty = 22 }, { id = 3821, qty = 22 }, { id = 3372, qty = 22 } },
          alt = { recipe = "Nature Protection Potion",    outputID = 6052,  crafts = 22, reqSkill = 190, vendorSell = 150, recipeSrc = { type = "VENDOR", recipeID = 6056, cost = 2000, vendor = "Alchemist Vendor" }, mats = { { id = 3357, qty = 22 }, { id = 3820, qty = 22 }, { id = 3372, qty = 22 } } } },
        { startSkill = 205, endSkill = 225, recipe = "Elixir of Greater Defense", outputID = 8951,  crafts = 22, vendorSell = 350, recipeSrc = { type = "TRAINER", cost = 8000 }, mats = { { id = 3355, qty = 22 }, { id = 3821, qty = 22 }, { id = 3372, qty = 22 } },
          alt = { recipe = "Frost Oil",                   outputID = 3829,  crafts = 22, reqSkill = 200, yield = 2, vendorSell = 250, recipeSrc = { type = "VENDOR", recipeID = 14634, cost = 2500, vendor = "Alterac / Duskwood" }, mats = { { id = 3358, qty = 88 }, { id = 3819, qty = 44 }, { id = 3372, qty = 22 } } } },
        { startSkill = 225, endSkill = 245, recipe = "Greater Mana Potion",       outputID = 6149,  crafts = 22, vendorSell = 200, recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 3358, qty = 22 }, { id = 3821, qty = 22 }, { id = 3372, qty = 22 } },
          alt = { recipe = "Elixir of Detect Undead",     outputID = 9154,  crafts = 22, reqSkill = 230, vendorSell = 250, recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 8836, qty = 22 }, { id = 8925, qty = 22 } } } },
        { startSkill = 245, endSkill = 265, recipe = "Elixir of Greater Agility", outputID = 9187,  crafts = 22, vendorSell = 250, recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 8838, qty = 22 }, { id = 3821, qty = 22 }, { id = 8925, qty = 22 } },
          alt = { recipe = "Elixir of Greater Intellect", outputID = 9179,  crafts = 22, vendorSell = 250, recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 8839, qty = 22 }, { id = 3358, qty = 22 }, { id = 8925, qty = 22 } } } },
        { startSkill = 265, endSkill = 285, recipe = "Superior Mana Potion",      outputID = 13443, crafts = 22, vendorSell = 300, recipeSrc = { type = "VENDOR", recipeID = 13493, cost = 20000, vendor = "Alchemist Pestlezugg (Gadgetzan)" }, mats = { { id = 8838, qty = 44 }, { id = 8839, qty = 44 }, { id = 8925, qty = 22 } },
          alt = { recipe = "Elixir of Shadow Power",      outputID = 9264,  crafts = 22, vendorSell = 300, recipeSrc = { type = "VENDOR", recipeID = 9301, cost = 10000, vendor = "Undercity / Darnassus" }, mats = { { id = 8845, qty = 66 }, { id = 8925, qty = 22 } } } },
        { startSkill = 285, endSkill = 300, recipe = "Greater Arcane Elixir",     outputID = 13454, crafts = 18, vendorSell = 400, recipeSrc = { type = "TRAINER", cost = 20000 }, mats = { { id = 13463, qty = 54 }, { id = 13465, qty = 18 }, { id = 8925, qty = 18 } },
          alt = { recipe = "Major Mana Potion",           outputID = 13444, crafts = 18, reqSkill = 295, vendorSell = 600, recipeSrc = { type = "VENDOR", recipeID = 13495, cost = 40000, vendor = "Magnus Frostwake (WPL) / AH" }, mats = { { id = 13463, qty = 54 }, { id = 13467, qty = 36 }, { id = 8925, qty = 18 } } } },
    },
    Blacksmithing = {
        { startSkill = 1,   endSkill = 30,  recipe = "Rough Sharpening Stone",    outputID = 2862,  crafts = 32, vendorSell = 5,    recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 2835, qty = 32 } } },
        { startSkill = 30,  endSkill = 55,  recipe = "Rough Grinding Stone",      outputID = 3470,  crafts = 28, vendorSell = 8,    recipeSrc = { type = "TRAINER", cost = 150 },  mats = { { id = 2835, qty = 56 } } },
        { startSkill = 55,  endSkill = 75,  recipe = "Copper Chain Belt",         outputID = 2853,  crafts = 22, vendorSell = 50,   recipeSrc = { type = "TRAINER", cost = 300 },  mats = { { id = 2840, qty = 44 } },
          alt = { recipe = "Coarse Sharpening Stone",     outputID = 2863,  crafts = 22, reqSkill = 65,  vendorSell = 20,  recipeSrc = { type = "TRAINER", cost = 500 },  mats = { { id = 2836, qty = 22 } } } },
        { startSkill = 75,  endSkill = 95,  recipe = "Coarse Grinding Stone",     outputID = 3478,  crafts = 22, vendorSell = 35,   recipeSrc = { type = "TRAINER", cost = 600 },  mats = { { id = 2836, qty = 44 } },
          alt = { recipe = "Runed Copper Belt",           outputID = 3472,  crafts = 22, vendorSell = 80,   recipeSrc = { type = "TRAINER", cost = 600 },  mats = { { id = 2840, qty = 176 }, { id = 3470, qty = 44 } } } },
        { startSkill = 95,  endSkill = 115, recipe = "Runed Copper Bracers",      outputID = 2854,  crafts = 22, vendorSell = 90,   recipeSrc = { type = "TRAINER", cost = 1000 }, mats = { { id = 2840, qty = 220 }, { id = 3470, qty = 66 } },
          alt = { recipe = "Silver Skeleton Key",         outputID = 15869, crafts = 22, reqSkill = 100, vendorSell = 75,  recipeSrc = { type = "TRAINER", cost = 1000 }, mats = { { id = 2842, qty = 22 }, { id = 3470, qty = 22 } } } },
        { startSkill = 115, endSkill = 135, recipe = "Rough Bronze Leggings",     outputID = 2865,  crafts = 22, vendorSell = 110,  recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 2841, qty = 132 } },
          alt = { recipe = "Heavy Sharpening Stone",      outputID = 2871,  crafts = 22, reqSkill = 125, vendorSell = 40,  recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 2838, qty = 22 } } } },
        { startSkill = 135, endSkill = 150, recipe = "Heavy Grinding Stone",      outputID = 3486,  crafts = 18, vendorSell = 60,   recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 2838, qty = 54 } },
          alt = { recipe = "Patterned Bronze Bracers",    outputID = 2868,  crafts = 18, vendorSell = 160,  recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 2841, qty = 90 }, { id = 3478, qty = 36 } } } },
        { startSkill = 150, endSkill = 165, recipe = "Golden Skeleton Key",       outputID = 15870, crafts = 18, vendorSell = 150,  recipeSrc = { type = "TRAINER", cost = 3500 }, mats = { { id = 3577, qty = 18 }, { id = 3486, qty = 18 } },
          alt = { recipe = "Green Iron Leggings",         outputID = 3842,  crafts = 18, reqSkill = 155, vendorSell = 420, recipeSrc = { type = "TRAINER", cost = 4000 }, mats = { { id = 3575, qty = 144 }, { id = 3486, qty = 18 }, { id = 2605, qty = 18 } } } },
        { startSkill = 165, endSkill = 185, recipe = "Green Iron Bracers",        outputID = 3835,  crafts = 22, vendorSell = 320,  recipeSrc = { type = "TRAINER", cost = 5000 }, mats = { { id = 3575, qty = 132 }, { id = 2605, qty = 22 } } },
        { startSkill = 185, endSkill = 205, recipe = "Golden Scale Bracers",      outputID = 6040,  crafts = 22, vendorSell = 500,  recipeSrc = { type = "TRAINER", cost = 6000 }, mats = { { id = 3859, qty = 110 }, { id = 3486, qty = 44 } },
          alt = { recipe = "Steel Plate Helm",            outputID = 7922,  crafts = 22, reqSkill = 200, vendorSell = 900, recipeSrc = { type = "TRAINER", cost = 6500 }, mats = { { id = 3859, qty = 308 }, { id = 7966, qty = 22 } } } },
        { startSkill = 205, endSkill = 225, recipe = "Solid Grinding Stone",      outputID = 7966,  crafts = 22, vendorSell = 125,  recipeSrc = { type = "TRAINER", cost = 8000 }, mats = { { id = 7912, qty = 88 } },
          alt = { recipe = "Solid Sharpening Stone",      outputID = 7964,  crafts = 22, vendorSell = 80,   recipeSrc = { type = "TRAINER", cost = 8000 }, mats = { { id = 7912, qty = 22 } } } },
        { startSkill = 225, endSkill = 240, recipe = "Heavy Mithril Gauntlets",   outputID = 7919,  crafts = 18, vendorSell = 850,  recipeSrc = { type = "TRAINER", cost = 9000 }, mats = { { id = 3860, qty = 108 }, { id = 4338, qty = 72 } },
          alt = { recipe = "Heavy Mithril Shoulder",      outputID = 7918,  crafts = 18, vendorSell = 950,  recipeSrc = { type = "TRAINER", cost = 9000 }, mats = { { id = 3860, qty = 144 }, { id = 4234, qty = 108 } } } },
        { startSkill = 240, endSkill = 260, recipe = "Mithril Spurs",             outputID = 7969,  crafts = 22, vendorSell = 1200, recipeSrc = { type = "AH", recipeID = 7983, cost = 50000, vendor = "Plans (AH)" }, mats = { { id = 3860, qty = 88 }, { id = 7966, qty = 66 } },
          alt = { recipe = "Heavy Mithril Boots",         outputID = 7933,  crafts = 22, vendorSell = 1400, recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 3860, qty = 308 }, { id = 4304, qty = 88 } } } },
        { startSkill = 260, endSkill = 280, recipe = "Dense Sharpening Stone",    outputID = 12404, crafts = 22, vendorSell = 200,  recipeSrc = { type = "TRAINER", cost = 12000 }, mats = { { id = 12365, qty = 22 } },
          alt = { recipe = "Thorium Bracers",             outputID = 12408, crafts = 22, vendorSell = 2200, recipeSrc = { type = "VENDOR", recipeID = 12682, cost = 15000, vendor = "Plans (AH / Vendor)" }, mats = { { id = 12359, qty = 264 }, { id = 11184, qty = 88 } } } },
        { startSkill = 280, endSkill = 300, recipe = "Imperial Plate Bracers",    outputID = 12425, crafts = 22, vendorSell = 3500, recipeSrc = { type = "VENDOR", recipeID = 12699, cost = 20000, vendor = "Gadgetzan / Quest" }, mats = { { id = 12359, qty = 440 }, { id = 7910, qty = 22 } },
          alt = { recipe = "Thorium Boots",               outputID = 12419, crafts = 22, vendorSell = 3000, recipeSrc = { type = "AH", recipeID = 12691, cost = 30000, vendor = "Plans (AH)" }, mats = { { id = 12359, qty = 308 }, { id = 7077, qty = 88 } } } },
    },
    Enchanting = {
        { startSkill = 1,   endSkill = 30,  recipe = "Enchant Bracer: Minor Health",    outputID = nil,   crafts = 32, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 10940, qty = 32 } } },
        { startSkill = 30,  endSkill = 55,  recipe = "Enchant Bracer: Minor Deflect",   outputID = nil,   crafts = 28, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 10938, qty = 28 }, { id = 10940, qty = 28 } },
          alt = { recipe = "Lesser Magic Wand",              outputID = 11287, crafts = 28, reqSkill = 10, maxSkill = 55, vendorSell = 200, recipeSrc = { type = "TRAINER", cost = 100 }, mats = { { id = 4470, qty = 28 }, { id = 10938, qty = 28 } } } },
        { startSkill = 55,  endSkill = 75,  recipe = "Enchant Bracer: Minor Stamina",   outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 500 },  mats = { { id = 10940, qty = 66 } } },
        { startSkill = 75,  endSkill = 100, recipe = "Greater Magic Wand",              outputID = 11288, crafts = 28, maxSkill = 115, vendorSell = 450, recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 4470, qty = 28 }, { id = 10938, qty = 56 } },
          alt = { recipe = "Enchant Bracer: Minor Stamina",  outputID = nil,   crafts = 28, reqSkill = 55, maxSkill = 100, vendorSell = 0, recipeSrc = { type = "TRAINER", cost = 500 }, mats = { { id = 10940, qty = 84 } } } },
        { startSkill = 100, endSkill = 120, recipe = "Greater Magic Wand",              outputID = 11288, crafts = 22, maxSkill = 115, vendorSell = 450, recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 4470, qty = 22 }, { id = 10938, qty = 44 } },
          alt = { recipe = "Enchant Cloak: Minor Agility",   outputID = nil,   crafts = 22, reqSkill = 110, vendorSell = 0, recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 10998, qty = 22 } } } },
        { startSkill = 120, endSkill = 135, recipe = "Enchant Shield: Minor Stamina",   outputID = nil,   crafts = 18, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 2000 }, mats = { { id = 10998, qty = 18 }, { id = 10940, qty = 36 } } },
        { startSkill = 135, endSkill = 155, recipe = "Enchant Bracer: Lesser Stamina",  outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 3000 }, mats = { { id = 11083, qty = 44 } } },
        { startSkill = 155, endSkill = 175, recipe = "Enchant Bracer: Lesser Strength", outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 4000 }, mats = { { id = 11083, qty = 22 } },
          alt = { recipe = "Enchant Shield: Lesser Stamina", outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 4000 }, mats = { { id = 11134, qty = 22 }, { id = 11083, qty = 22 } } } },
        { startSkill = 175, endSkill = 195, recipe = "Enchant Bracer: Spirit",          outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 6000 }, mats = { { id = 11134, qty = 22 } },
          alt = { recipe = "Enchant Chest: Greater Health",  outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 5500 }, mats = { { id = 11083, qty = 44 } } } },
        { startSkill = 195, endSkill = 215, recipe = "Enchant Cloak: Defense",          outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 7000 }, mats = { { id = 11083, qty = 22 }, { id = 11138, qty = 22 } },
          alt = { recipe = "Enchant Bracer: Strength",       outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 7000 }, mats = { { id = 11137, qty = 22 } } } },
        { startSkill = 215, endSkill = 235, recipe = "Enchant Cloak: Greater Defense",  outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 9000 }, mats = { { id = 11137, qty = 22 } },
          alt = { recipe = "Enchant Boots: Stamina",         outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 9000 }, mats = { { id = 11137, qty = 44 } } } },
        { startSkill = 235, endSkill = 250, recipe = "Enchant Chest: Superior Health",  outputID = nil,   crafts = 18, vendorSell = 0,   recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 11137, qty = 54 } },
          alt = { recipe = "Enchant Bracer: Greater Intellect", outputID = nil, crafts = 18, vendorSell = 0,  recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 16202, qty = 36 } } } },
        { startSkill = 250, endSkill = 265, recipe = "Lesser Mana Oil",                 outputID = 20747, crafts = 18, vendorSell = 250, recipeSrc = { type = "VENDOR", recipeID = 20753, cost = 10000, vendor = "Enchanting Supply Vendor" }, mats = { { id = 11176, qty = 18 }, { id = 8831, qty = 18 }, { id = 8925, qty = 18 } },
          alt = { recipe = "Enchant Bracer: Greater Strength", outputID = nil, crafts = 18, vendorSell = 0,  recipeSrc = { type = "TRAINER", cost = 12000 }, mats = { { id = 11174, qty = 36 }, { id = 11176, qty = 18 } } } },
        { startSkill = 265, endSkill = 285, recipe = "Enchant Shield: Greater Stamina", outputID = nil,   crafts = 22, vendorSell = 0,   recipeSrc = { type = "VENDOR", recipeID = 16217, cost = 25000, vendor = "Vendor / AH" }, mats = { { id = 11176, qty = 132 } },
          alt = { recipe = "Enchant Bracer: Greater Stamina", outputID = nil,  crafts = 22, vendorSell = 0,   recipeSrc = { type = "AH", recipeID = 16217, cost = 35000, vendor = "Formula (AH)" }, mats = { { id = 11176, qty = 66 } } } },
        { startSkill = 285, endSkill = 300, recipe = "Enchant Cloak: Superior Defense", outputID = nil,   crafts = 18, vendorSell = 0,   recipeSrc = { type = "VENDOR", recipeID = 16224, cost = 20000, vendor = "Lorelae Wintersong (Moonglade)" }, mats = { { id = 16204, qty = 144 } },
          alt = { recipe = "Enchant Chest: Major Health",    outputID = nil,   crafts = 18, vendorSell = 0,   recipeSrc = { type = "VENDOR", recipeID = 16221, cost = 16000, vendor = "Qia (Winterspring)" }, mats = { { id = 16204, qty = 108 }, { id = 14343, qty = 18 } } } },
    },
    Engineering = {
        { startSkill = 1,   endSkill = 35,  recipe = "Rough Blasting Powder",   outputID = 4357,  crafts = 38, vendorSell = 4,    recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 2835, qty = 38 } } },
        { startSkill = 35,  endSkill = 55,  recipe = "Handful of Copper Bolts", outputID = 4359,  crafts = 22, vendorSell = 10,   recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 2840, qty = 22 } },
          alt = { recipe = "Rough Copper Bomb",        outputID = 4360,  crafts = 22, vendorSell = 15,   recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 2840, qty = 22 }, { id = 4359, qty = 22 }, { id = 4357, qty = 44 }, { id = 2589, qty = 22 } } } },
        { startSkill = 55,  endSkill = 75,  recipe = "Rough Copper Bomb",       outputID = 4360,  crafts = 22, vendorSell = 15,   recipeSrc = { type = "TRAINER", cost = 300 },  mats = { { id = 2840, qty = 22 }, { id = 4359, qty = 22 }, { id = 4357, qty = 44 }, { id = 2589, qty = 22 } },
          alt = { recipe = "Copper Tube",              outputID = 4361,  crafts = 22, vendorSell = 30,   recipeSrc = { type = "TRAINER", cost = 400 },  mats = { { id = 2840, qty = 44 }, { id = 2880, qty = 22 } } } },
        { startSkill = 75,  endSkill = 95,  recipe = "Coarse Blasting Powder",  outputID = 4364,  crafts = 22, vendorSell = 12,   recipeSrc = { type = "TRAINER", cost = 500 },  mats = { { id = 2836, qty = 22 } },
          alt = { recipe = "Silver Contact",           outputID = 4404,  crafts = 22, reqSkill = 90, vendorSell = 50,  recipeSrc = { type = "TRAINER", cost = 600 },  mats = { { id = 2842, qty = 22 } } } },
        { startSkill = 95,  endSkill = 115, recipe = "Coarse Dynamite",         outputID = 4365,  crafts = 22, vendorSell = 15,   recipeSrc = { type = "TRAINER", cost = 1000 }, mats = { { id = 4364, qty = 66 }, { id = 2589, qty = 22 } },
          alt = { recipe = "Bronze Tube",              outputID = 4371,  crafts = 22, reqSkill = 105, vendorSell = 100, recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 2841, qty = 44 }, { id = 2880, qty = 22 } } } },
        { startSkill = 115, endSkill = 135, recipe = "Heavy Blasting Powder",   outputID = 4377,  crafts = 22, vendorSell = 20,   recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 2838, qty = 22 } },
          alt = { recipe = "Whirring Bronze Gizmo",    outputID = 4375,  crafts = 22, vendorSell = 80,   recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 2841, qty = 44 }, { id = 2592, qty = 22 } } } },
        { startSkill = 135, endSkill = 155, recipe = "Heavy Dynamite",          outputID = 4378,  crafts = 22, vendorSell = 25,   recipeSrc = { type = "TRAINER", cost = 3000 }, mats = { { id = 4377, qty = 44 }, { id = 2592, qty = 22 } },
          alt = { recipe = "Bronze Framework",         outputID = 4382,  crafts = 22, vendorSell = 180,  recipeSrc = { type = "TRAINER", cost = 4000 }, mats = { { id = 2841, qty = 44 }, { id = 2319, qty = 22 }, { id = 2592, qty = 22 } } } },
        { startSkill = 155, endSkill = 175, recipe = "Explosive Sheep",         outputID = 4384,  crafts = 22, vendorSell = 250,  recipeSrc = { type = "TRAINER", cost = 4500 }, mats = { { id = 4377, qty = 44 }, { id = 4375, qty = 22 }, { id = 4382, qty = 22 }, { id = 2592, qty = 44 } },
          alt = { recipe = "Gold Power Core",          outputID = 10558, crafts = 22, vendorSell = 200,  recipeSrc = { type = "TRAINER", cost = 4500 }, mats = { { id = 3577, qty = 22 } } } },
        { startSkill = 175, endSkill = 195, recipe = "Solid Blasting Powder",   outputID = 10505, crafts = 22, vendorSell = 50,   recipeSrc = { type = "TRAINER", cost = 6000 }, mats = { { id = 7912, qty = 44 } },
          alt = { recipe = "Iron Strut",               outputID = 4387,  crafts = 22, vendorSell = 150,  recipeSrc = { type = "TRAINER", cost = 5500 }, mats = { { id = 3575, qty = 44 } } } },
        { startSkill = 195, endSkill = 215, recipe = "Mithril Tube",            outputID = 10559, crafts = 22, vendorSell = 350,  recipeSrc = { type = "TRAINER", cost = 8000 }, mats = { { id = 3860, qty = 66 } },
          alt = { recipe = "Unstable Trigger",         outputID = 10560, crafts = 22, reqSkill = 200, vendorSell = 250, recipeSrc = { type = "TRAINER", cost = 8000 }, mats = { { id = 3860, qty = 22 }, { id = 4338, qty = 22 }, { id = 10505, qty = 22 } } } },
        { startSkill = 215, endSkill = 235, recipe = "Mithril Casing",          outputID = 10561, crafts = 22, vendorSell = 450,  recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 3860, qty = 66 } },
          alt = { recipe = "Hi-Impact Mithril Slugs",  outputID = 10512, crafts = 22, vendorSell = 50,   recipeSrc = { type = "TRAINER", cost = 9000 }, mats = { { id = 3860, qty = 22 }, { id = 10505, qty = 22 } } } },
        { startSkill = 235, endSkill = 255, recipe = "Hi-Explosive Bomb",       outputID = 10562, crafts = 22, vendorSell = 500,  recipeSrc = { type = "TRAINER", cost = 11000 }, mats = { { id = 10561, qty = 44 }, { id = 10560, qty = 22 }, { id = 10505, qty = 44 } },
          alt = { recipe = "Dense Blasting Powder",    outputID = 15992, crafts = 22, reqSkill = 250, vendorSell = 80,  recipeSrc = { type = "TRAINER", cost = 12000 }, mats = { { id = 12365, qty = 44 } } } },
        { startSkill = 255, endSkill = 280, recipe = "Dense Dynamite",          outputID = 18641, crafts = 28, yield = 2, vendorSell = 120, recipeSrc = { type = "VENDOR", recipeID = 18650, cost = 12000, vendor = "Qia (Winterspring)" }, mats = { { id = 15992, qty = 56 }, { id = 14047, qty = 84 } },
          alt = { recipe = "Thorium Widget",           outputID = 15994, crafts = 28, reqSkill = 260, vendorSell = 650, recipeSrc = { type = "TRAINER", cost = 15000 }, mats = { { id = 12359, qty = 84 }, { id = 14047, qty = 28 } } } },
        { startSkill = 280, endSkill = 300, recipe = "Thorium Tube",            outputID = 16000, crafts = 22, vendorSell = 1200, recipeSrc = { type = "VENDOR", recipeID = 16044, cost = 16000, vendor = "Qia (Winterspring)" }, mats = { { id = 12359, qty = 132 } },
          alt = { recipe = "Thorium Shells",           outputID = 15997, crafts = 22, vendorSell = 100,  recipeSrc = { type = "AH", recipeID = 16051, cost = 30000, vendor = "Schematic (AH)" }, mats = { { id = 12359, qty = 44 }, { id = 15992, qty = 22 } } } },
    },
    Leatherworking = {
        { startSkill = 1,   endSkill = 35,  recipe = "Light Armor Kit",           outputID = 2304,  crafts = 38, vendorSell = 15,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 2318, qty = 38 } } },
        { startSkill = 35,  endSkill = 55,  recipe = "Handstitched Leather Cloak",outputID = 7277,  crafts = 22, vendorSell = 35,   recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 2318, qty = 44 }, { id = 2320, qty = 66 } },
          alt = { recipe = "Cured Light Hide",          outputID = 4231,  crafts = 22, vendorSell = 25,   recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 783, qty = 22 }, { id = 4289, qty = 22 } } } },
        { startSkill = 55,  endSkill = 80,  recipe = "Embossed Leather Gloves",   outputID = 4239,  crafts = 28, vendorSell = 90,   recipeSrc = { type = "TRAINER", cost = 500 },  mats = { { id = 2318, qty = 84 }, { id = 2320, qty = 56 } } },
        { startSkill = 80,  endSkill = 100, recipe = "Fine Leather Belt",         outputID = 4246,  crafts = 22, vendorSell = 150,  recipeSrc = { type = "TRAINER", cost = 800 },  mats = { { id = 2318, qty = 132 }, { id = 2320, qty = 44 } },
          alt = { recipe = "Embossed Leather Boots",    outputID = 2309,  crafts = 22, vendorSell = 200,  recipeSrc = { type = "TRAINER", cost = 800 },  mats = { { id = 2318, qty = 176 }, { id = 2320, qty = 110 } } } },
        { startSkill = 100, endSkill = 125, recipe = "Cured Medium Hide",         outputID = 4233,  crafts = 28, vendorSell = 75,   recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 4232, qty = 28 }, { id = 4289, qty = 28 } },
          alt = { recipe = "Medium Armor Kit",          outputID = 2313,  crafts = 28, vendorSell = 60,   recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 2319, qty = 112 }, { id = 2320, qty = 28 } } } },
        { startSkill = 125, endSkill = 145, recipe = "Dark Leather Boots",        outputID = 2315,  crafts = 22, vendorSell = 260,  recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 2319, qty = 88 }, { id = 2321, qty = 44 }, { id = 4340, qty = 22 } },
          alt = { recipe = "Dark Leather Belt",         outputID = 4249,  crafts = 22, vendorSell = 320,  recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 4246, qty = 22 }, { id = 4233, qty = 22 }, { id = 2321, qty = 44 }, { id = 4340, qty = 22 } } } },
        { startSkill = 145, endSkill = 165, recipe = "Heavy Armor Kit",           outputID = 4265,  crafts = 22, vendorSell = 150,  recipeSrc = { type = "TRAINER", cost = 3500 }, mats = { { id = 4234, qty = 110 }, { id = 2321, qty = 22 } },
          alt = { recipe = "Cured Heavy Hide",          outputID = 4236,  crafts = 22, vendorSell = 200,  recipeSrc = { type = "TRAINER", cost = 3500 }, mats = { { id = 4235, qty = 22 }, { id = 4289, qty = 66 } } } },
        { startSkill = 165, endSkill = 185, recipe = "Hillman's Shoulders",       outputID = 4251,  crafts = 22, vendorSell = 500,  recipeSrc = { type = "TRAINER", cost = 4500 }, mats = { { id = 4234, qty = 88 }, { id = 4236, qty = 22 }, { id = 2321, qty = 44 } },
          alt = { recipe = "Barbaric Shoulders",        outputID = 5964,  crafts = 22, vendorSell = 700,  recipeSrc = { type = "TRAINER", cost = 5000 }, mats = { { id = 4234, qty = 176 }, { id = 4236, qty = 22 }, { id = 2321, qty = 44 } } } },
        { startSkill = 185, endSkill = 205, recipe = "Guardian Gloves",           outputID = 5966,  crafts = 22, vendorSell = 750,  recipeSrc = { type = "TRAINER", cost = 6000 }, mats = { { id = 4234, qty = 88 }, { id = 4236, qty = 22 }, { id = 4291, qty = 22 } },
          alt = { recipe = "Thick Armor Kit",           outputID = 8173,  crafts = 22, vendorSell = 350,  recipeSrc = { type = "TRAINER", cost = 7000 }, mats = { { id = 4304, qty = 110 }, { id = 4291, qty = 22 } } } },
        { startSkill = 205, endSkill = 225, recipe = "Nightscape Headband",       outputID = 8176,  crafts = 22, vendorSell = 1800, recipeSrc = { type = "TRAINER", cost = 8500 }, mats = { { id = 4304, qty = 110 }, { id = 4291, qty = 44 } },
          alt = { recipe = "Nightscape Tunic",          outputID = 8175,  crafts = 22, vendorSell = 2100, recipeSrc = { type = "TRAINER", cost = 8500 }, mats = { { id = 4304, qty = 154 }, { id = 4291, qty = 44 } } } },
        { startSkill = 225, endSkill = 245, recipe = "Nightscape Pants",          outputID = 8193,  crafts = 22, vendorSell = 2800, recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 4304, qty = 308 }, { id = 4291, qty = 88 } },
          alt = { recipe = "Nightscape Boots",          outputID = 8197,  crafts = 22, vendorSell = 3000, recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 4304, qty = 352 }, { id = 8343, qty = 44 } } } },
        { startSkill = 245, endSkill = 265, recipe = "Rugged Armor Kit",          outputID = 15564, crafts = 22, vendorSell = 500,  recipeSrc = { type = "TRAINER", cost = 12000 }, mats = { { id = 8170, qty = 110 } },
          alt = { recipe = "Wicked Leather Gauntlets",  outputID = 15083, crafts = 22, vendorSell = 2200, recipeSrc = { type = "VENDOR", recipeID = 15724, cost = 16000, vendor = "Leonard Porter / Qia" }, mats = { { id = 8170, qty = 176 }, { id = 2325, qty = 22 }, { id = 14341, qty = 22 } } } },
        { startSkill = 265, endSkill = 285, recipe = "Wicked Leather Bracers",    outputID = 15084, crafts = 22, vendorSell = 2500, recipeSrc = { type = "VENDOR", recipeID = 15724, cost = 20000, vendor = "Leonard Porter / Qia" }, mats = { { id = 8170, qty = 176 }, { id = 14341, qty = 22 }, { id = 2325, qty = 22 } },
          alt = { recipe = "Runic Leather Gauntlets",   outputID = 15091, crafts = 22, vendorSell = 3000, recipeSrc = { type = "VENDOR", recipeID = 15730, cost = 20000, vendor = "Qia (Winterspring)" }, mats = { { id = 8170, qty = 220 }, { id = 14047, qty = 132 }, { id = 14341, qty = 22 } } } },
        { startSkill = 285, endSkill = 300, recipe = "Wicked Leather Headband",   outputID = 15086, crafts = 18, vendorSell = 3200, recipeSrc = { type = "VENDOR", recipeID = 15740, cost = 20000, vendor = "Qia (Winterspring)" }, mats = { { id = 8170, qty = 216 }, { id = 2325, qty = 18 }, { id = 14341, qty = 18 } },
          alt = { recipe = "Runic Leather Bracers",     outputID = 15092, crafts = 18, vendorSell = 3400, recipeSrc = { type = "VENDOR", recipeID = 15745, cost = 20000, vendor = "Qia (Winterspring)" }, mats = { { id = 8170, qty = 108 }, { id = 14047, qty = 108 }, { id = 7971, qty = 18 }, { id = 14341, qty = 18 } } } },
    },
    Tailoring = {
        { startSkill = 1,   endSkill = 50,  recipe = "Bolt of Linen Cloth",           outputID = 2996,  crafts = 50, vendorSell = 40,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 2589, qty = 100 } } },
        { startSkill = 50,  endSkill = 75,  recipe = "Heavy Linen Gloves",            outputID = 4307,  crafts = 28, vendorSell = 75,   recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 2996, qty = 56 }, { id = 2320, qty = 28 } },
          alt = { recipe = "Linen Bag",                    outputID = 4238,  crafts = 28, vendorSell = 150,  recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 2996, qty = 84 }, { id = 2320, qty = 84 } } } },
        { startSkill = 75,  endSkill = 105, recipe = "Bolt of Woolen Cloth",          outputID = 2997,  crafts = 35, vendorSell = 100,  recipeSrc = { type = "TRAINER", cost = 500 },  mats = { { id = 2592, qty = 105 } } },
        { startSkill = 105, endSkill = 125, recipe = "Woolen Bag",                     outputID = 4240,  crafts = 22, vendorSell = 250, recipeSrc = { type = "TRAINER", cost = 1000 }, mats = { { id = 2997, qty = 66 }, { id = 2321, qty = 22 } },
          alt = { recipe = "Double-stitched Woolen Shoulders", outputID = 4314, crafts = 22, reqSkill = 110, vendorSell = 250, recipeSrc = { type = "TRAINER", cost = 1000 }, mats = { { id = 2997, qty = 66 }, { id = 2321, qty = 44 } } } },
        { startSkill = 125, endSkill = 145, recipe = "Bolt of Silk Cloth",            outputID = 4305,  crafts = 22, vendorSell = 200,  recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 4306, qty = 88 } } },
        { startSkill = 145, endSkill = 160, recipe = "Azure Silk Hood",               outputID = 7048,  crafts = 16, vendorSell = 450,  recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 4305, qty = 32 }, { id = 6260, qty = 32 }, { id = 2321, qty = 16 } },
          alt = { recipe = "Small Silk Pack",              outputID = 4245,  crafts = 16, reqSkill = 150, vendorSell = 500, recipeSrc = { type = "TRAINER", cost = 2500 }, mats = { { id = 4305, qty = 48 }, { id = 4234, qty = 32 }, { id = 2321, qty = 48 } } } },
        { startSkill = 160, endSkill = 175, recipe = "Silk Headband",                 outputID = 7050,  crafts = 16, vendorSell = 650,  recipeSrc = { type = "TRAINER", cost = 3000 }, mats = { { id = 4305, qty = 48 }, { id = 2321, qty = 32 } },
          alt = { recipe = "Formal White Shirt",           outputID = 4334,  crafts = 16, reqSkill = 170, vendorSell = 400, recipeSrc = { type = "TRAINER", cost = 3000 }, mats = { { id = 4305, qty = 48 }, { id = 2324, qty = 32 }, { id = 2321, qty = 16 } } } },
        { startSkill = 175, endSkill = 185, recipe = "Bolt of Mageweave",             outputID = 4339,  crafts = 12, vendorSell = 350,  recipeSrc = { type = "TRAINER", cost = 3500 }, mats = { { id = 4338, qty = 60 } } },
        { startSkill = 185, endSkill = 205, recipe = "Crimson Silk Vest",             outputID = 7058,  crafts = 22, vendorSell = 1200, recipeSrc = { type = "TRAINER", cost = 4000 }, mats = { { id = 4305, qty = 88 }, { id = 2604, qty = 44 }, { id = 2321, qty = 44 } },
          alt = { recipe = "Crimson Silk Pantaloons",      outputID = 7062,  crafts = 22, reqSkill = 195, vendorSell = 1400, recipeSrc = { type = "TRAINER", cost = 4500 }, mats = { { id = 4305, qty = 88 }, { id = 2604, qty = 44 }, { id = 4291, qty = 44 } } } },
        { startSkill = 205, endSkill = 220, recipe = "Crimson Silk Pantaloons",       outputID = 7062,  crafts = 16, vendorSell = 1400, recipeSrc = { type = "TRAINER", cost = 4500 }, mats = { { id = 4305, qty = 64 }, { id = 2604, qty = 32 }, { id = 4291, qty = 32 } },
          alt = { recipe = "Orange Mageweave Shirt",       outputID = 10056, crafts = 16, reqSkill = 215, vendorSell = 500, recipeSrc = { type = "TRAINER", cost = 4500 }, mats = { { id = 4339, qty = 16 }, { id = 6261, qty = 16 }, { id = 8343, qty = 16 } } } },
        { startSkill = 220, endSkill = 235, recipe = "Black Mageweave Gloves",        outputID = 10003, crafts = 16, vendorSell = 1800, recipeSrc = { type = "TRAINER", cost = 5000 }, mats = { { id = 4339, qty = 32 }, { id = 8343, qty = 32 } },
          alt = { recipe = "Black Mageweave Leggings",     outputID = 9999,  crafts = 16, vendorSell = 2200, recipeSrc = { type = "TRAINER", cost = 5000 }, mats = { { id = 4339, qty = 32 }, { id = 4291, qty = 48 } } } },
        { startSkill = 235, endSkill = 250, recipe = "Black Mageweave Headband",      outputID = 10024, crafts = 16, vendorSell = 2400, recipeSrc = { type = "TRAINER", cost = 6000 }, mats = { { id = 4339, qty = 48 }, { id = 8343, qty = 32 } },
          alt = { recipe = "Mageweave Bag",                outputID = 10050, crafts = 16, vendorSell = 2500, recipeSrc = { type = "TRAINER", cost = 6000 }, mats = { { id = 4339, qty = 64 }, { id = 4291, qty = 32 } } } },
        { startSkill = 250, endSkill = 260, recipe = "Bolt of Runecloth",             outputID = 14048, crafts = 12, vendorSell = 500,  recipeSrc = { type = "TRAINER", cost = 10000 }, mats = { { id = 14047, qty = 60 } } },
        { startSkill = 260, endSkill = 280, recipe = "Runecloth Belt",                outputID = 13856, crafts = 22, vendorSell = 4200, recipeSrc = { type = "VENDOR", recipeID = 14468, cost = 12000, vendor = "Qia (Winterspring)" }, mats = { { id = 14048, qty = 66 }, { id = 14341, qty = 22 } },
          alt = { recipe = "Runecloth Bag",                outputID = 14046, crafts = 22, vendorSell = 5000, recipeSrc = { type = "VENDOR", recipeID = 14468, cost = 12000, vendor = "Qia (Winterspring)" }, mats = { { id = 14048, qty = 110 }, { id = 8170, qty = 44 }, { id = 14341, qty = 22 } } } },
        { startSkill = 280, endSkill = 300, recipe = "Runecloth Gloves",              outputID = 13863, crafts = 22, vendorSell = 4800, recipeSrc = { type = "VENDOR", recipeID = 14472, cost = 16000, vendor = "Qia (Winterspring)" }, mats = { { id = 14048, qty = 88 }, { id = 8170, qty = 88 }, { id = 14341, qty = 22 } },
          alt = { recipe = "Runecloth Headband",           outputID = 13866, crafts = 22, reqSkill = 295, vendorSell = 5200, recipeSrc = { type = "VENDOR", recipeID = 14481, cost = 16000, vendor = "Qia (Winterspring)" }, mats = { { id = 14048, qty = 88 }, { id = 14227, qty = 44 }, { id = 14341, qty = 22 } } } },
    },
    Cooking = {
        { startSkill = 1,   endSkill = 40,  recipe = "Herb Baked Egg",          outputID = 6888,  crafts = 42, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 6889, qty = 42 }, { id = 2678, qty = 42 } },
          alt = { recipe = "Charred Wolf Meat",       outputID = 2679,  crafts = 42, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 2672, qty = 42 } } } },
        { startSkill = 40,  endSkill = 75,  recipe = "Smoked Bear Meat",        outputID = 6890,  crafts = 38, vendorSell = 10,  recipeSrc = { type = "VENDOR", recipeID = 6892, cost = 250, vendor = "Cooking Vendor" }, mats = { { id = 3173, qty = 38 } },
          alt = { recipe = "Boiled Clams",            outputID = 5525,  crafts = 38, vendorSell = 10,  recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 5503, qty = 38 }, { id = 159, qty = 38 } } } },
        { startSkill = 75,  endSkill = 110, recipe = "Smoked Sagefish",         outputID = 21072, crafts = 38, vendorSell = 25,  recipeSrc = { type = "VENDOR", recipeID = 21099, cost = 5000, vendor = "Cooking Supply Vendor" }, mats = { { id = 21071, qty = 38 }, { id = 2678, qty = 38 } },
          alt = { recipe = "Coyote Steak",            outputID = 2684,  crafts = 38, vendorSell = 15,  recipeSrc = { type = "TRAINER", cost = 500 },  mats = { { id = 2673, qty = 38 } } } },
        { startSkill = 110, endSkill = 145, recipe = "Lean Wolf Steak",         outputID = 12209, crafts = 38, vendorSell = 35,  recipeSrc = { type = "VENDOR", recipeID = 12227, cost = 3500, vendor = "Arathi / Duskwood" }, mats = { { id = 1015, qty = 38 }, { id = 2678, qty = 38 } },
          alt = { recipe = "Goblin Deviled Clams",    outputID = 5527,  crafts = 38, vendorSell = 35,  recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 5504, qty = 38 }, { id = 2692, qty = 38 } } } },
        { startSkill = 145, endSkill = 175, recipe = "Curiously Tasty Omelet",  outputID = 3665,  crafts = 32, vendorSell = 50,  recipeSrc = { type = "VENDOR", recipeID = 3682, cost = 4000, vendor = "Arathi / STV" }, mats = { { id = 3685, qty = 32 }, { id = 2692, qty = 32 } },
          alt = { recipe = "Hot Lion Chops",          outputID = 3727,  crafts = 32, vendorSell = 50,  recipeSrc = { type = "VENDOR", recipeID = 3735, cost = 4000, vendor = "Hillsbrad / Arathi" }, mats = { { id = 3731, qty = 32 }, { id = 2692, qty = 32 } } } },
        { startSkill = 175, endSkill = 205, recipe = "Roast Raptor",            outputID = 12210, crafts = 32, vendorSell = 50,  recipeSrc = { type = "VENDOR", recipeID = 12228, cost = 5000, vendor = "Arathi / Dustwallow" }, mats = { { id = 12184, qty = 32 }, { id = 2692, qty = 32 } },
          alt = { recipe = "Soothing Turtle Bisque",  outputID = 3729,  crafts = 32, vendorSell = 80,  recipeSrc = { type = "VENDOR", recipeID = 3737, cost = 4000, vendor = "Hillsbrad Quest/Vendor" }, mats = { { id = 3712, qty = 32 }, { id = 3713, qty = 32 } } } },
        { startSkill = 205, endSkill = 225, recipe = "Sagefish Delight",        outputID = 21217, crafts = 22, vendorSell = 60,  recipeSrc = { type = "VENDOR", recipeID = 21219, cost = 12000, vendor = "Cooking Vendor" }, mats = { { id = 21153, qty = 22 }, { id = 2692, qty = 22 } },
          alt = { recipe = "Carrion Surprise",        outputID = 12213, crafts = 22, vendorSell = 60,  recipeSrc = { type = "VENDOR", recipeID = 12229, cost = 5000, vendor = "Swamp of Sorrows / Badlands" }, mats = { { id = 12037, qty = 22 }, { id = 2692, qty = 22 } } } },
        { startSkill = 225, endSkill = 255, recipe = "Tender Wolf Steak",       outputID = 18045, crafts = 32, vendorSell = 75,  recipeSrc = { type = "VENDOR", recipeID = 18046, cost = 12000, vendor = "Feralas / Tanaris" }, mats = { { id = 12208, qty = 32 }, { id = 3713, qty = 32 } },
          alt = { recipe = "Monster Omelet",          outputID = 12218, crafts = 32, vendorSell = 75,  recipeSrc = { type = "VENDOR", recipeID = 16111, cost = 12000, vendor = "Feralas / Tanaris" }, mats = { { id = 12207, qty = 32 }, { id = 3713, qty = 64 } } } },
        { startSkill = 255, endSkill = 285, recipe = "Nightfin Soup",           outputID = 13931, crafts = 32, vendorSell = 90,  recipeSrc = { type = "VENDOR", recipeID = 13942, cost = 16000, vendor = "Gadgetzan" }, mats = { { id = 13759, qty = 32 }, { id = 159, qty = 32 } },
          alt = { recipe = "Grilled Squid",           outputID = 13928, crafts = 32, vendorSell = 90,  recipeSrc = { type = "VENDOR", recipeID = 13940, cost = 16000, vendor = "Gadgetzan" }, mats = { { id = 13755, qty = 32 }, { id = 3713, qty = 32 } } } },
        { startSkill = 285, endSkill = 300, recipe = "Smoked Desert Dumplings", outputID = 20452, crafts = 18, vendorSell = 100, recipeSrc = { type = "TRAINER", cost = 0 }, mats = { { id = 20424, qty = 18 }, { id = 3713, qty = 18 } } },
    },
    ["First Aid"] = {
        -- WoW: Forever First Aid crafts both Bandages and Healing Potions (herbs + spices + vials)
        { startSkill = 1,   endSkill = 40,  recipe = "Linen Bandage",           outputID = 1251,  crafts = 42, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 2589, qty = 42 } },
          alt = { recipe = "Minor Healing Potion",    outputID = 118,   crafts = 42, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 3371, qty = 42 }, { id = 2678, qty = 42 }, { id = 2447, qty = 42 } } } },
        { startSkill = 40,  endSkill = 80,  recipe = "Heavy Linen Bandage",     outputID = 2581,  crafts = 42, vendorSell = 10,  recipeSrc = { type = "TRAINER", cost = 200 },  mats = { { id = 2589, qty = 84 } },
          alt = { recipe = "Minor Healing Potion",    outputID = 118,   crafts = 42, vendorSell = 5,   recipeSrc = { type = "TRAINER", cost = 100 },  mats = { { id = 3371, qty = 42 }, { id = 2678, qty = 42 }, { id = 2447, qty = 42 } } } },
        { startSkill = 80,  endSkill = 115, recipe = "Wool Bandage",            outputID = 3530,  crafts = 38, vendorSell = 14,  recipeSrc = { type = "TRAINER", cost = 500 },  mats = { { id = 2592, qty = 38 } },
          alt = { recipe = "Lesser Healing Potion",   outputID = 858,   crafts = 38, vendorSell = 25,  recipeSrc = { type = "TRAINER", cost = 300 },  mats = { { id = 3371, qty = 38 }, { id = 2678, qty = 76 }, { id = 2450, qty = 38 } } } },
        { startSkill = 115, endSkill = 150, recipe = "Heavy Wool Bandage",      outputID = 3531,  crafts = 38, vendorSell = 28,  recipeSrc = { type = "TRAINER", cost = 1000 }, mats = { { id = 2592, qty = 76 } },
          alt = { recipe = "Healing Potion",          outputID = 929,   crafts = 38, vendorSell = 150, recipeSrc = { type = "TRAINER", cost = 800 },  mats = { { id = 3372, qty = 38 }, { id = 2692, qty = 38 }, { id = 2453, qty = 38 } } } },
        { startSkill = 150, endSkill = 180, recipe = "Silk Bandage",            outputID = 6450,  crafts = 32, vendorSell = 20,  recipeSrc = { type = "TRAINER", cost = 2000 }, mats = { { id = 4306, qty = 32 } },
          alt = { recipe = "Healing Potion",          outputID = 929,   crafts = 32, vendorSell = 150, recipeSrc = { type = "TRAINER", cost = 800 },  mats = { { id = 3372, qty = 32 }, { id = 2692, qty = 32 }, { id = 2453, qty = 32 } } } },
        { startSkill = 180, endSkill = 210, recipe = "Heavy Silk Bandage",      outputID = 6451,  crafts = 32, vendorSell = 40,  recipeSrc = { type = "VENDOR", recipeID = 16112, cost = 2200, vendor = "Arathi / Dustwallow" }, mats = { { id = 4306, qty = 64 } },
          alt = { recipe = "Greater Healing Potion",  outputID = 1710,  crafts = 32, vendorSell = 125, recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 3372, qty = 32 }, { id = 2692, qty = 96 }, { id = 3357, qty = 32 } } } },
        { startSkill = 210, endSkill = 240, recipe = "Mageweave Bandage",       outputID = 8544,  crafts = 32, vendorSell = 50,  recipeSrc = { type = "VENDOR", recipeID = 16113, cost = 5000, vendor = "Arathi / Dustwallow" }, mats = { { id = 4338, qty = 32 } },
          alt = { recipe = "Greater Healing Potion",  outputID = 1710,  crafts = 32, vendorSell = 125, recipeSrc = { type = "TRAINER", cost = 1500 }, mats = { { id = 3372, qty = 32 }, { id = 2692, qty = 96 }, { id = 3357, qty = 32 } } } },
        { startSkill = 240, endSkill = 260, recipe = "Heavy Mageweave Bandage", outputID = 8545,  crafts = 22, vendorSell = 100, recipeSrc = { type = "TRAINER", cost = 0 },    mats = { { id = 4338, qty = 44 } },
          alt = { recipe = "Superior Healing Potion", outputID = 3928,  crafts = 22, vendorSell = 250, recipeSrc = { type = "TRAINER", cost = 3000 }, mats = { { id = 8838, qty = 22 }, { id = 3713, qty = 22 }, { id = 8925, qty = 22 } } } },
        { startSkill = 260, endSkill = 290, recipe = "Runecloth Bandage",       outputID = 14529, crafts = 32, vendorSell = 50,  recipeSrc = { type = "TRAINER", cost = 0 },    mats = { { id = 14047, qty = 32 } },
          alt = { recipe = "Major Healing Potion",    outputID = 13446, crafts = 32, reqSkill = 275, vendorSell = 500, recipeSrc = { type = "TRAINER", cost = 5000 }, mats = { { id = 8925, qty = 32 }, { id = 3713, qty = 96 }, { id = 13464, qty = 32 } } } },
        { startSkill = 290, endSkill = 300, recipe = "Heavy Runecloth Bandage", outputID = 14530, crafts = 12, vendorSell = 100, recipeSrc = { type = "TRAINER", cost = 0 },    mats = { { id = 14047, qty = 24 } },
          alt = { recipe = "Major Healing Potion",    outputID = 13446, crafts = 12, vendorSell = 500, recipeSrc = { type = "TRAINER", cost = 5000 }, mats = { { id = 8925, qty = 12 }, { id = 3713, qty = 36 }, { id = 13464, qty = 12 } } } },
    },
}

-- Profitable AH craft catalog per profession (ranked by Profit x Market Activity in Gold Farm mode)
ProfessionsData.GOLD_RECIPES = {
    Alchemy = {
        { reqSkill = 90,  maxSkill = 130, recipe = "Elixir of Wisdom", outputID = 3383, yield = 1, mats = { { id = 785, qty = 1 }, { id = 2450, qty = 2 }, { id = 3371, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 1000 } },
        { reqSkill = 60,  maxSkill = 105, recipe = "Swiftness Potion", outputID = 2459, yield = 1, mats = { { id = 2452, qty = 1 }, { id = 2450, qty = 1 }, { id = 3371, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 2555, cost = 15000 } },
        { reqSkill = 130, maxSkill = 155, recipe = "Fire Oil", outputID = 6371, yield = 2, mats = { { id = 6359, qty = 2 }, { id = 3371, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 2500 } },
        { reqSkill = 150, maxSkill = 190, recipe = "Free Action Potion", outputID = 5634, yield = 1, mats = { { id = 6370, qty = 2 }, { id = 3820, qty = 1 }, { id = 3372, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 5642, cost = 1800, vendor = "Wetlands / Dustwallow" } },
        { reqSkill = 175, maxSkill = 215, recipe = "Elixir of Fortitude", outputID = 3825, yield = 1, mats = { { id = 3355, qty = 1 }, { id = 3821, qty = 1 }, { id = 3372, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 3832, cost = 2500, vendor = "Vendor / AH" } },
        { reqSkill = 185, maxSkill = 225, recipe = "Elixir of Agility", outputID = 8949, yield = 1, mats = { { id = 3820, qty = 1 }, { id = 3821, qty = 1 }, { id = 3372, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 6000 } },
        { reqSkill = 195, maxSkill = 235, recipe = "Elixir of Greater Defense", outputID = 8951, yield = 1, mats = { { id = 3355, qty = 1 }, { id = 3821, qty = 1 }, { id = 3372, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 8000 } },
        { reqSkill = 200, maxSkill = 230, recipe = "Frost Oil", outputID = 3829, yield = 2, mats = { { id = 3358, qty = 4 }, { id = 3819, qty = 2 }, { id = 3372, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 14634, cost = 2500, vendor = "Alterac / Duskwood" } },
        { reqSkill = 140, maxSkill = 180, recipe = "Elixir of Firepower", outputID = 6373, yield = 1, mats = { { id = 6371, qty = 2 }, { id = 3356, qty = 1 }, { id = 3372, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 7000 } },
        { reqSkill = 240, maxSkill = 280, recipe = "Elixir of Greater Agility", outputID = 9187, yield = 1, mats = { { id = 8838, qty = 1 }, { id = 3821, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 10000 } },
        { reqSkill = 250, maxSkill = 285, recipe = "Elixir of Shadow Power", outputID = 9264, yield = 1, mats = { { id = 8845, qty = 3 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 9301, cost = 10000, vendor = "Undercity / Darnassus" } },
        { reqSkill = 260, maxSkill = 295, recipe = "Superior Mana Potion", outputID = 13443, yield = 1, mats = { { id = 8838, qty = 2 }, { id = 8839, qty = 2 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 13493, cost = 20000, vendor = "Gadgetzan" } },
        { reqSkill = 280, maxSkill = 300, recipe = "Elixir of the Mongoose", outputID = 13452, yield = 1, mats = { { id = 13465, qty = 2 }, { id = 13466, qty = 2 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 13496, cost = 150000 } },
        { reqSkill = 285, maxSkill = 300, recipe = "Greater Arcane Elixir", outputID = 13454, yield = 1, mats = { { id = 13463, qty = 3 }, { id = 13465, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 20000 } },
        { reqSkill = 290, maxSkill = 300, recipe = "Greater Fire Protection Potion", outputID = 13457, yield = 1, mats = { { id = 7068, qty = 1 }, { id = 13463, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 13499, cost = 200000 } },
        { reqSkill = 290, maxSkill = 300, recipe = "Greater Nature Protection Potion", outputID = 13458, yield = 1, mats = { { id = 7067, qty = 1 }, { id = 13463, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 13500, cost = 180000 } },
        { reqSkill = 290, maxSkill = 300, recipe = "Greater Shadow Protection Potion", outputID = 13459, yield = 1, mats = { { id = 3824, qty = 1 }, { id = 13463, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 13501, cost = 180000 } },
        { reqSkill = 295, maxSkill = 300, recipe = "Major Mana Potion", outputID = 13444, yield = 1, mats = { { id = 13463, qty = 3 }, { id = 13467, qty = 2 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 13495, cost = 40000, vendor = "WPL / AH" } },
        { reqSkill = 300, maxSkill = 300, recipe = "Flask of the Titans", outputID = 13510, yield = 1, mats = { { id = 8846, qty = 30 }, { id = 13423, qty = 10 }, { id = 13468, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 13518, cost = 500000 } },
        { reqSkill = 300, maxSkill = 300, recipe = "Flask of Supreme Power", outputID = 13512, yield = 1, mats = { { id = 13463, qty = 30 }, { id = 13465, qty = 10 }, { id = 13468, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 13520, cost = 500000 } },
        { reqSkill = 300, maxSkill = 300, recipe = "Flask of Distilled Wisdom", outputID = 13511, yield = 1, mats = { { id = 13463, qty = 30 }, { id = 13467, qty = 10 }, { id = 13468, qty = 1 }, { id = 8925, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 13519, cost = 350000 } },
    },
    Blacksmithing = {
        { reqSkill = 65,  maxSkill = 85,  recipe = "Coarse Sharpening Stone", outputID = 2863, yield = 1, mats = { { id = 2836, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 500 } },
        { reqSkill = 125, maxSkill = 140, recipe = "Heavy Grinding Stone", outputID = 3486, yield = 1, mats = { { id = 2838, qty = 3 } }, recipeSrc = { type = "TRAINER", cost = 2500 } },
        { reqSkill = 200, maxSkill = 215, recipe = "Solid Grinding Stone", outputID = 7966, yield = 1, mats = { { id = 7912, qty = 4 } }, recipeSrc = { type = "TRAINER", cost = 8000 } },
        { reqSkill = 235, maxSkill = 265, recipe = "Mithril Spurs", outputID = 7969, yield = 1, mats = { { id = 3860, qty = 4 }, { id = 7966, qty = 3 } }, recipeSrc = { type = "AH", recipeID = 7983, cost = 50000 } },
        { reqSkill = 250, maxSkill = 275, recipe = "Dense Sharpening Stone", outputID = 12404, yield = 1, mats = { { id = 12365, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 10000 } },
        { reqSkill = 250, maxSkill = 275, recipe = "Dense Weightstone", outputID = 12643, yield = 1, mats = { { id = 12365, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 10000 } },
        { reqSkill = 300, maxSkill = 300, recipe = "Elemental Sharpening Stone", outputID = 18262, yield = 1, mats = { { id = 7067, qty = 2 }, { id = 12365, qty = 3 } }, recipeSrc = { type = "AH", recipeID = 18264, cost = 800000 } },
    },
    Enchanting = {
        { reqSkill = 10,  maxSkill = 55,  recipe = "Lesser Magic Wand", outputID = 11287, yield = 1, mats = { { id = 4470, qty = 1 }, { id = 10938, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 100 } },
        { reqSkill = 70,  maxSkill = 115, recipe = "Greater Magic Wand", outputID = 11288, yield = 1, mats = { { id = 4470, qty = 1 }, { id = 10938, qty = 2 } }, recipeSrc = { type = "TRAINER", cost = 1500 } },
        { reqSkill = 300, maxSkill = 300, recipe = "Brilliant Wizard Oil", outputID = 20749, yield = 1, mats = { { id = 14344, qty = 2 }, { id = 4625, qty = 3 }, { id = 18256, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 20758, cost = 40000, vendor = "Rin'wosho (ZG Rep)" } },
        { reqSkill = 300, maxSkill = 300, recipe = "Brilliant Mana Oil", outputID = 20748, yield = 1, mats = { { id = 14344, qty = 2 }, { id = 8831, qty = 3 }, { id = 18256, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 20757, cost = 40000, vendor = "Rin'wosho (ZG Rep)" } },
    },
    Engineering = {
        { reqSkill = 105, maxSkill = 135, recipe = "Bronze Tube", outputID = 4371, yield = 1, mats = { { id = 2841, qty = 2 }, { id = 2880, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 1500 } },
        { reqSkill = 175, maxSkill = 195, recipe = "Solid Blasting Powder", outputID = 10505, yield = 1, mats = { { id = 7912, qty = 2 } }, recipeSrc = { type = "TRAINER", cost = 6000 } },
        { reqSkill = 175, maxSkill = 205, recipe = "Iron Grenade", outputID = 4390, yield = 3, mats = { { id = 3575, qty = 1 }, { id = 4377, qty = 1 }, { id = 4306, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 6000 } },
        { reqSkill = 205, maxSkill = 235, recipe = "Goblin Sapper Charge", outputID = 10646, yield = 1, mats = { { id = 4338, qty = 1 }, { id = 10505, qty = 3 }, { id = 10560, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 8000 } },
        { reqSkill = 215, maxSkill = 245, recipe = "Mithril Casing", outputID = 10561, yield = 1, mats = { { id = 3860, qty = 3 } }, recipeSrc = { type = "TRAINER", cost = 8000 } },
        { reqSkill = 250, maxSkill = 280, recipe = "Dense Dynamite", outputID = 18641, yield = 2, mats = { { id = 15992, qty = 2 }, { id = 14047, qty = 3 } }, recipeSrc = { type = "VENDOR", recipeID = 18650, cost = 12000, vendor = "Qia (Winterspring)" } },
        { reqSkill = 260, maxSkill = 290, recipe = "Thorium Widget", outputID = 15994, yield = 1, mats = { { id = 12359, qty = 3 }, { id = 14047, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 15000 } },
    },
    Leatherworking = {
        { reqSkill = 150, maxSkill = 170, recipe = "Heavy Armor Kit", outputID = 4265, yield = 1, mats = { { id = 4234, qty = 5 }, { id = 2321, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 3500 } },
        { reqSkill = 200, maxSkill = 220, recipe = "Thick Armor Kit", outputID = 8173, yield = 1, mats = { { id = 4304, qty = 5 }, { id = 4291, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 7000 } },
        { reqSkill = 250, maxSkill = 270, recipe = "Rugged Armor Kit", outputID = 15564, yield = 1, mats = { { id = 8170, qty = 5 } }, recipeSrc = { type = "TRAINER", cost = 12000 } },
        { reqSkill = 250, maxSkill = 290, recipe = "Cured Rugged Hide", outputID = 15407, yield = 1, cooldown = "3d", mats = { { id = 8171, qty = 1 }, { id = 15409, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 15741, cost = 15000, vendor = "Qia / Leonard Porter" } },
    },
    Tailoring = {
        { reqSkill = 1,   maxSkill = 45,  recipe = "Bolt of Linen Cloth", outputID = 2996, yield = 1, mats = { { id = 2589, qty = 2 } }, recipeSrc = { type = "TRAINER", cost = 100 } },
        { reqSkill = 75,  maxSkill = 100, recipe = "Bolt of Woolen Cloth", outputID = 2997, yield = 1, mats = { { id = 2592, qty = 3 } }, recipeSrc = { type = "TRAINER", cost = 500 } },
        { reqSkill = 125, maxSkill = 140, recipe = "Bolt of Silk Cloth", outputID = 4305, yield = 1, mats = { { id = 4306, qty = 4 } }, recipeSrc = { type = "TRAINER", cost = 1500 } },
        { reqSkill = 175, maxSkill = 185, recipe = "Bolt of Mageweave", outputID = 4339, yield = 1, mats = { { id = 4338, qty = 5 } }, recipeSrc = { type = "TRAINER", cost = 3500 } },
        { reqSkill = 225, maxSkill = 260, recipe = "Mageweave Bag", outputID = 10050, yield = 1, mats = { { id = 4339, qty = 4 }, { id = 4291, qty = 2 } }, recipeSrc = { type = "TRAINER", cost = 5000 } },
        { reqSkill = 250, maxSkill = 260, recipe = "Bolt of Runecloth", outputID = 14048, yield = 1, mats = { { id = 14047, qty = 5 } }, recipeSrc = { type = "TRAINER", cost = 10000 } },
        { reqSkill = 260, maxSkill = 295, recipe = "Runecloth Bag", outputID = 14046, yield = 1, mats = { { id = 14048, qty = 5 }, { id = 8170, qty = 2 }, { id = 14341, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 14468, cost = 12000, vendor = "Qia (Winterspring)" } },
        { reqSkill = 250, maxSkill = 290, recipe = "Mooncloth", outputID = 14342, yield = 1, cooldown = "4d", mats = { { id = 14256, qty = 2 } }, recipeSrc = { type = "VENDOR", recipeID = 14483, cost = 20000, vendor = "Qia (Winterspring)" } },
    },
    Cooking = {
        { reqSkill = 85,  maxSkill = 130, recipe = "Smoked Sagefish", outputID = 21072, yield = 1, mats = { { id = 21071, qty = 1 }, { id = 2678, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 21099, cost = 5000, vendor = "Cooking Vendor" } },
        { reqSkill = 85,  maxSkill = 130, recipe = "Savory Deviate Delight", outputID = 6657, yield = 1, mats = { { id = 6522, qty = 1 }, { id = 2678, qty = 1 } }, recipeSrc = { type = "AH", recipeID = 6661, cost = 50000 } },
        { reqSkill = 175, maxSkill = 225, recipe = "Sagefish Delight", outputID = 21217, yield = 1, mats = { { id = 21153, qty = 1 }, { id = 2692, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 21219, cost = 12000, vendor = "Cooking Vendor" } },
        { reqSkill = 175, maxSkill = 225, recipe = "Soothing Turtle Bisque", outputID = 3729, yield = 1, mats = { { id = 3712, qty = 1 }, { id = 3713, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 3737, cost = 4000, vendor = "Hillsbrad Quest/Vendor" } },
        { reqSkill = 240, maxSkill = 285, recipe = "Grilled Squid", outputID = 13928, yield = 1, mats = { { id = 13755, qty = 1 }, { id = 3713, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 13940, cost = 16000, vendor = "Gadgetzan" } },
        { reqSkill = 250, maxSkill = 295, recipe = "Nightfin Soup", outputID = 13931, yield = 1, mats = { { id = 13759, qty = 1 }, { id = 159, qty = 1 } }, recipeSrc = { type = "VENDOR", recipeID = 13942, cost = 16000, vendor = "Gadgetzan" } },
        { reqSkill = 285, maxSkill = 300, recipe = "Smoked Desert Dumplings", outputID = 20452, yield = 1, mats = { { id = 20424, qty = 1 }, { id = 3713, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 0 } },
    },
    ["First Aid"] = {
        { reqSkill = 135, maxSkill = 175, recipe = "Healing Potion", outputID = 929, yield = 1, mats = { { id = 3372, qty = 1 }, { id = 2692, qty = 1 }, { id = 2453, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 800 } },
        { reqSkill = 180, maxSkill = 205, recipe = "Heavy Silk Bandage", outputID = 6451, yield = 1, mats = { { id = 4306, qty = 2 } }, recipeSrc = { type = "VENDOR", recipeID = 16112, cost = 2200, vendor = "Arathi / Dustwallow" } },
        { reqSkill = 155, maxSkill = 230, recipe = "Greater Healing Potion", outputID = 1710, yield = 1, mats = { { id = 3372, qty = 1 }, { id = 2692, qty = 3 }, { id = 3357, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 1500 } },
        { reqSkill = 240, maxSkill = 260, recipe = "Heavy Mageweave Bandage", outputID = 8545, yield = 1, mats = { { id = 4338, qty = 2 } }, recipeSrc = { type = "TRAINER", cost = 0 } },
        { reqSkill = 275, maxSkill = 300, recipe = "Major Healing Potion", outputID = 13446, yield = 1, mats = { { id = 8925, qty = 1 }, { id = 3713, qty = 3 }, { id = 13464, qty = 1 } }, recipeSrc = { type = "TRAINER", cost = 5000 } },
        { reqSkill = 290, maxSkill = 300, recipe = "Heavy Runecloth Bandage", outputID = 14530, yield = 1, mats = { { id = 14047, qty = 2 } }, recipeSrc = { type = "TRAINER", cost = 0 } },
    },
}

local canonicalProfByLower = {}
for i = 1, #ProfessionsData.NAMES do
    canonicalProfByLower[string.lower(ProfessionsData.NAMES[i])] = ProfessionsData.NAMES[i]
end

local function resolveCanonicalProf(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    local low = string.lower(name)
    if canonicalProfByLower[low] then
        return canonicalProfByLower[low]
    end
    for i = 1, #ProfessionsData.NAMES do
        local p = ProfessionsData.NAMES[i]
        if string.find(low, string.lower(p), 1, true) then
            return p
        end
    end
    return nil
end

local REL_DIFF_MAP = {
    [0] = "optimal",
    [1] = "medium",
    [2] = "easy",
    [3] = "trivial",
}
if Enum and Enum.TradeskillRelativeDifficulty then
    local t = Enum.TradeskillRelativeDifficulty
    if type(t.Optimal) == "number" then REL_DIFF_MAP[t.Optimal] = "optimal" end
    if type(t.Medium) == "number" then REL_DIFF_MAP[t.Medium] = "medium" end
    if type(t.Easy) == "number" then REL_DIFF_MAP[t.Easy] = "easy" end
    if type(t.Trivial) == "number" then REL_DIFF_MAP[t.Trivial] = "trivial" end
end

local DIFF_STR_MAP = {
    optimal = "optimal",
    medium = "medium",
    easy = "easy",
    trivial = "trivial",
    grey = "trivial",
    gray = "trivial",
    none = "trivial",
}

local function parseSingleDifficulty(val)
    if val == nil then
        return nil
    end
    if type(val) == "number" then
        return REL_DIFF_MAP[val]
    end
    if type(val) == "string" then
        local low = string.lower(val)
        if DIFF_STR_MAP[low] ~= nil then
            return DIFF_STR_MAP[low]
        end
        local num = tonumber(low)
        if num ~= nil then
            return REL_DIFF_MAP[num]
        end
    end
    return nil
end

local function normalizeDifficulty(rawDiff, relDiff, numSkillUps, learned)
    if learned == true and type(numSkillUps) == "number" and numSkillUps <= 0 then
        return "trivial"
    end
    local d = parseSingleDifficulty(relDiff)
    if d then
        return d
    end
    return parseSingleDifficulty(rawDiff)
end

ProfessionsData.NormalizeDifficulty = normalizeDifficulty

local curatedByName = {}
local outputIDByRecipeID = {}
local outputIDByOutputName = {}
for profName, list in pairs(ProfessionsData.BRACKETS) do
    curatedByName[profName] = curatedByName[profName] or {}
    for i = 1, #list do
        local b = list[i]
        if b.recipe then
            local low = string.lower(b.recipe)
            local existing = curatedByName[profName][low]
            curatedByName[profName][low] = {
                reqSkill = existing and math.min(existing.reqSkill or 999, b.startSkill or 1) or (b.startSkill or 1),
                maxSkill = b.maxSkill or (existing and existing.maxSkill) or nil,
                recipeSrc = b.recipeSrc or (existing and existing.recipeSrc) or nil,
                cooldown = b.cooldown or (existing and existing.cooldown) or nil,
            }
            if b.outputID and b.outputID > 0 then
                outputIDByOutputName[low] = b.outputID
                if b.recipeSrc and b.recipeSrc.recipeID then
                    outputIDByRecipeID[b.recipeSrc.recipeID] = b.outputID
                end
            end
        end
        if b.alt and b.alt.recipe then
            local low = string.lower(b.alt.recipe)
            local rSkill = b.alt.reqSkill or b.startSkill or 1
            local existing = curatedByName[profName][low]
            curatedByName[profName][low] = {
                reqSkill = existing and math.min(existing.reqSkill or 999, rSkill) or rSkill,
                maxSkill = b.alt.maxSkill or (existing and existing.maxSkill) or nil,
                recipeSrc = b.alt.recipeSrc or (existing and existing.recipeSrc) or nil,
                cooldown = b.alt.cooldown or (existing and existing.cooldown) or nil,
            }
            if b.alt.outputID and b.alt.outputID > 0 then
                outputIDByOutputName[low] = b.alt.outputID
                if b.alt.recipeSrc and b.alt.recipeSrc.recipeID then
                    outputIDByRecipeID[b.alt.recipeSrc.recipeID] = b.alt.outputID
                end
            end
        end
    end
end
for profName, list in pairs(ProfessionsData.GOLD_RECIPES) do
    curatedByName[profName] = curatedByName[profName] or {}
    for i = 1, #list do
        local g = list[i]
        if g.recipe then
            local low = string.lower(g.recipe)
            local existing = curatedByName[profName][low]
            curatedByName[profName][low] = {
                reqSkill = existing and math.min(existing.reqSkill or 999, g.reqSkill or 1) or (g.reqSkill or 1),
                maxSkill = g.maxSkill or (existing and existing.maxSkill) or nil,
                recipeSrc = g.recipeSrc or (existing and existing.recipeSrc) or nil,
                cooldown = g.cooldown or (existing and existing.cooldown) or nil,
            }
            if g.outputID and g.outputID > 0 then
                outputIDByOutputName[low] = g.outputID
                if g.recipeSrc and g.recipeSrc.recipeID then
                    outputIDByRecipeID[g.recipeSrc.recipeID] = g.outputID
                end
            end
        end
    end
end

local COOLDOWN_EXACT = {
    ["mooncloth"] = true,
    ["cured rugged hide"] = true,
    ["refined deeprock salt"] = true,
    ["snowmaster 9000"] = true,
}

local function isCooldownRecipe(name, rec)
    if rec and (rec.cooldown or rec.hasCooldown) then
        return true
    end
    if type(name) ~= "string" or name == "" then
        return false
    end
    local low = string.lower(name)
    if COOLDOWN_EXACT[low] or string.find(low, "^transmute:") ~= nil then
        return true
    end
    return false
end

ProfessionsData.IsCooldownRecipe = isCooldownRecipe

ProfessionsData.SPECIALIZATIONS = {
    Engineering = { "Gnomish", "Goblin" },
    Blacksmithing = { "Armorsmith", "Weaponsmith" },
    Leatherworking = { "Dragonscale", "Elemental", "Tribal" },
}

local PROF_SCROLL_PREFIX = {
    Alchemy = "Recipe: ",
    Blacksmithing = "Plans: ",
    Cooking = "Recipe: ",
    Enchanting = "Formula: ",
    Engineering = "Schematic: ",
    ["First Aid"] = "Manual: ",
    Leatherworking = "Pattern: ",
    Tailoring = "Pattern: ",
}

ProfessionsData.RECIPE_SPEC = {
    -- Gnomish Engineering
    ["gnomish goggles"] = "Gnomish",
    ["inlaid mithril cylinder"] = "Gnomish",
    ["gnomish shrink ray"] = "Gnomish",
    ["gnomish net-o-matic projector"] = "Gnomish",
    ["gnomish harm prevention belt"] = "Gnomish",
    ["gnomish rocket boots"] = "Gnomish",
    ["gnomish battle chicken"] = "Gnomish",
    ["gnomish mind control cap"] = "Gnomish",
    ["gnomish death ray"] = "Gnomish",
    ["gnomish alarm-o-bot"] = "Gnomish",
    ["world enlarger"] = "Gnomish",
    ["ultrasafe transporter: gadgetzan"] = "Gnomish",
    ["lil' smoky"] = "Gnomish",
    ["gnomish poultryizer"] = "Gnomish",
    -- Goblin Engineering
    ["goblin construction helmet"] = "Goblin",
    ["goblin mining helmet"] = "Goblin",
    ["goblin mortar"] = "Goblin",
    ["goblin sapper charge"] = "Goblin",
    ["goblin bomb dispenser"] = "Goblin",
    ["goblin dragon gun"] = "Goblin",
    ["goblin rocket helmet"] = "Goblin",
    ["the big one"] = "Goblin",
    ["goblin jumper cables xl"] = "Goblin",
    ["dimensional ripper - everlook"] = "Goblin",
    ["pet bombling"] = "Goblin",
    -- Armorsmithing (Blacksmithing)
    ["truesilver breastplate"] = "Armorsmith",
    ["truesilver gauntlets"] = "Armorsmith",
    ["whitesoul helm"] = "Armorsmith",
    ["helm of the great chief"] = "Armorsmith",
    ["lionheart helm"] = "Armorsmith",
    ["stronghold gauntlets"] = "Armorsmith",
    ["enchanted thorium breastplate"] = "Armorsmith",
    ["enchanted thorium helm"] = "Armorsmith",
    ["enchanted thorium leggings"] = "Armorsmith",
    ["fiery chain girdle"] = "Armorsmith",
    ["fiery chain shoulders"] = "Armorsmith",
    ["dark iron plate"] = "Armorsmith",
    ["invulnerable mail"] = "Armorsmith",
    ["titanic leggings"] = "Armorsmith",
    ["wildthorn mail"] = "Armorsmith",
    ["storm gauntlets"] = "Armorsmith",
    -- Weaponsmithing (Blacksmithing)
    ["phantom blade"] = "Weaponsmith",
    ["blight"] = "Weaponsmith",
    ["truesilver champion"] = "Weaponsmith",
    ["the shatterer"] = "Weaponsmith",
    ["dark iron pulverizer"] = "Weaponsmith",
    ["dark iron sunderer"] = "Weaponsmith",
    ["heartseeker"] = "Weaponsmith",
    ["arcanite reaper"] = "Weaponsmith",
    ["arcanite champion"] = "Weaponsmith",
    ["annihilator"] = "Weaponsmith",
    ["masterwork stormhammer"] = "Weaponsmith",
    ["frostguard"] = "Weaponsmith",
    ["corruption"] = "Weaponsmith",
    ["nightfall"] = "Weaponsmith",
    ["ebon hand"] = "Weaponsmith",
    ["blackguard"] = "Weaponsmith",
    ["persuader"] = "Weaponsmith",
    ["sageblade"] = "Weaponsmith",
    ["sulfuron hammer"] = "Weaponsmith",
    ["serenity"] = "Weaponsmith",
    ["hammer of the titans"] = "Weaponsmith",
    -- Dragonscale Leatherworking
    ["green dragonscale breastplate"] = "Dragonscale",
    ["green dragonscale leggings"] = "Dragonscale",
    ["green dragonscale gauntlets"] = "Dragonscale",
    ["blue dragonscale breastplate"] = "Dragonscale",
    ["blue dragonscale shoulders"] = "Dragonscale",
    ["blue dragonscale leggings"] = "Dragonscale",
    ["black dragonscale breastplate"] = "Dragonscale",
    ["black dragonscale shoulders"] = "Dragonscale",
    ["black dragonscale leggings"] = "Dragonscale",
    ["black dragonscale boots"] = "Dragonscale",
    ["red dragonscale breastplate"] = "Dragonscale",
    ["chromatic gauntlets"] = "Dragonscale",
    ["dreamscale breastplate"] = "Dragonscale",
    -- Elemental Leatherworking
    ["helm of fire"] = "Elemental",
    ["gauntlets of the sea"] = "Elemental",
    ["volcanic breastplate"] = "Elemental",
    ["volcanic leggings"] = "Elemental",
    ["volcanic shoulders"] = "Elemental",
    ["living shoulders"] = "Elemental",
    ["living leggings"] = "Elemental",
    ["living breastplate"] = "Elemental",
    ["stormshroud armor"] = "Elemental",
    ["stormshroud pants"] = "Elemental",
    ["stormshroud shoulders"] = "Elemental",
    ["stormshroud gloves"] = "Elemental",
    ["molten helm"] = "Elemental",
    ["shifting cloak"] = "Elemental",
    -- Tribal Leatherworking
    ["wolfshead helm"] = "Tribal",
    ["feathered breastplate"] = "Tribal",
    ["devilsaur gauntlets"] = "Tribal",
    ["devilsaur leggings"] = "Tribal",
    ["ironfeather breastplate"] = "Tribal",
    ["ironfeather shoulders"] = "Tribal",
    ["warbear harness"] = "Tribal",
    ["warbear woolies"] = "Tribal",
    ["hide of the wild"] = "Tribal",
    ["corehound belt"] = "Tribal",
}

function ProfessionsData.GetProfessionSpecs(profName)
    local canonical = resolveCanonicalProf(profName) or profName
    return canonical and ProfessionsData.SPECIALIZATIONS[canonical] or nil
end

function ProfessionsData.DetectRecipeSpec(profName, recipeName, sourceText, reqText)
    local canonical = resolveCanonicalProf(profName) or profName
    local validSpecs = canonical and ProfessionsData.SPECIALIZATIONS[canonical] or nil
    if type(recipeName) == "string" and recipeName ~= "" then
        local exact = ProfessionsData.RECIPE_SPEC[string.lower(recipeName)]
        if exact then
            return exact
        end
    end
    if not validSpecs then
        return nil
    end
    local validSet = {}
    for i = 1, #validSpecs do
        validSet[validSpecs[i]] = true
    end
    for _, txt in ipairs({ reqText, sourceText }) do
        if type(txt) == "string" and txt ~= "" then
            local low = string.lower(txt)
            if validSet["Gnomish"] and string.find(low, "gnomish", 1, true) then
                return "Gnomish"
            elseif validSet["Goblin"] and string.find(low, "goblin", 1, true) then
                return "Goblin"
            elseif validSet["Armorsmith"] and string.find(low, "armorsmith", 1, true) then
                return "Armorsmith"
            elseif validSet["Weaponsmith"] and (string.find(low, "weaponsmith", 1, true)
                or string.find(low, "swordsmith", 1, true)
                or string.find(low, "axesmith", 1, true)
                or string.find(low, "hammersmith", 1, true))
            then
                return "Weaponsmith"
            elseif validSet["Dragonscale"] and string.find(low, "dragonscale", 1, true) then
                return "Dragonscale"
            elseif validSet["Elemental"] and string.find(low, "elemental", 1, true) then
                return "Elemental"
            elseif validSet["Tribal"] and string.find(low, "tribal", 1, true) then
                return "Tribal"
            end
        end
    end
    return nil
end

local function extractRecipeRequirementsInfo(rid, profName, sourceText)
    local profLow = profName and string.lower(profName) or nil
    local reqSkill = nil
    local reqText = nil
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeRequirements and rid then
        local ok, reqs = pcall(C_TradeSkillUI.GetRecipeRequirements, rid)
        if ok and type(reqs) == "table" and #reqs > 0 then
            local parts = {}
            for i = 1, #reqs do
                local r = reqs[i]
                local txt = r and r.name and tostring(r.name) or nil
                if txt and txt ~= "" then
                    parts[#parts + 1] = txt
                    if not reqSkill then
                        local num = string.match(txt, "%((%d+)%)") or string.match(txt, "(%d+)")
                        local val = num and tonumber(num) or nil
                        if val and val >= 1 and val <= 300 then
                            local tLow = string.lower(txt)
                            if not profLow or string.find(tLow, profLow, 1, true) or string.find(tLow, "skill", 1, true) then
                                reqSkill = val
                            end
                        end
                    end
                end
            end
            if #parts > 0 then
                reqText = table.concat(parts, " ")
            end
        end
    end
    if not reqSkill and type(sourceText) == "string" and sourceText ~= "" and profLow then
        local lowSrc = string.lower(sourceText)
        local num = string.match(lowSrc, profLow .. "%s*%((%d+)%)")
        local val = num and tonumber(num) or nil
        if val and val >= 1 and val <= 300 then
            reqSkill = val
        end
    end
    return reqSkill, reqText
end

local function getLiveStore()
    return (ns.DB and ns.DB.raw) or AstralEdgeDB
end

local function getRecipeDB(profName, create)
    local store = getLiveStore()
    if not store then
        return nil
    end
    if not store.recipeDB then
        if not create then return nil end
        store.recipeDB = {}
    end
    if profName then
        if not store.recipeDB[profName] then
            if not create then return nil end
            store.recipeDB[profName] = {}
        end
        return store.recipeDB[profName]
    end
    return store.recipeDB
end

local function getTrainerDB(profName, create)
    local store = getLiveStore()
    if not store then
        return nil
    end
    if not store.trainerSkills then
        if not create then return nil end
        store.trainerSkills = {}
    end
    if profName then
        if not store.trainerSkills[profName] then
            if not create then return nil end
            store.trainerSkills[profName] = {}
        end
        return store.trainerSkills[profName]
    end
    return store.trainerSkills
end

function ProfessionsData.GetCapturedRecipeCount(profName)
    local rdb = getRecipeDB(profName, false)
    if not rdb then
        return 0
    end
    local n = 0
    for _ in pairs(rdb) do
        n = n + 1
    end
    return n
end

local function estimateReqSkill(curSkill, difficulty)
    if not curSkill or curSkill <= 0 or not difficulty then
        return nil
    end
    if difficulty == "optimal" then
        return curSkill
    elseif difficulty == "medium" then
        return math.max(1, curSkill - 15)
    elseif difficulty == "easy" then
        return math.max(1, curSkill - 35)
    elseif difficulty == "trivial" then
        return math.max(1, curSkill - 60)
    end
    return nil
end

local function updateRecipeTracking(rec, diff, curSkill)
    if not rec or not curSkill or curSkill <= 0 then
        return
    end
    if diff == "trivial" then
        rec.trivialAt = math.min(rec.trivialAt or 999, curSkill)
    elseif diff == "easy" then
        rec.easyAt = math.min(rec.easyAt or 999, curSkill)
    elseif diff == "optimal" then
        if rec.trivialAt and rec.trivialAt <= curSkill then
            rec.trivialAt = nil
        end
        if rec.easyAt and rec.easyAt <= curSkill then
            rec.easyAt = nil
        end
    end
end

local function resolveMiningName(rawName)
    if type(rawName) ~= "string" or rawName == "" then
        return nil
    end
    local c = resolveCanonicalProf(rawName)
    if c then
        return c
    end
    local low = string.lower(rawName)
    if string.find(low, "mining", 1, true) or string.find(low, "smelting", 1, true) then
        return "Mining"
    end
    return nil
end

local function getRecipeCanonicalProf(rid)
    if not rid or not C_TradeSkillUI then
        return nil
    end
    if C_TradeSkillUI.GetProfessionInfoByRecipeID then
        local ok, pInfo = pcall(C_TradeSkillUI.GetProfessionInfoByRecipeID, rid)
        if ok and pInfo and pInfo.professionName then
            local c = resolveMiningName(pInfo.professionName)
            if c then
                return c
            end
        end
    end
    if C_TradeSkillUI.GetTradeSkillLineForRecipe then
        local ok, _, skillLineName = pcall(C_TradeSkillUI.GetTradeSkillLineForRecipe, rid)
        if ok and skillLineName then
            local c = resolveMiningName(skillLineName)
            if c then
                return c
            end
        end
    end
    return nil
end

local function inferRecipeProfByName(recipeName)
    if type(recipeName) ~= "string" or recipeName == "" then
        return nil
    end
    local low = string.lower(recipeName)
    if string.find(low, "^transmute:") then
        return "Alchemy"
    elseif string.find(low, "^smelt ") then
        return "Mining"
    end
    return nil
end

local function isNonItemRecipeName(name)
    if type(name) ~= "string" or name == "" then
        return true
    end
    local low = string.lower(name)
    return string.find(low, "^transmute:") ~= nil
        or string.find(low, "^smelt ") ~= nil
        or string.find(low, "^enchant ") ~= nil
end

local recipeDBSanitized = false

function ProfessionsData.SanitizeRecipeDB(force)
    local rdbRoot = getRecipeDB(nil, false)
    if not rdbRoot or (recipeDBSanitized and not force) then
        return 0
    end
    recipeDBSanitized = true
    local rawItemNames = ns.DB and ns.DB.raw and ns.DB.raw.itemNames
    if type(rawItemNames) == "table" then
        for id, nm in pairs(rawItemNames) do
            if isNonItemRecipeName(nm) then
                rawItemNames[id] = nil
            end
        end
    end
    local learnedScrolls = ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes
    local scrollByProfOut = {}
    local scrollByProfName = {}
    if type(learnedScrolls) == "table" then
        for _, lr in pairs(learnedScrolls) do
            if type(lr) == "table" and lr.prof and lr.reqSkill and lr.reqSkill > 0 then
                scrollByProfOut[lr.prof] = scrollByProfOut[lr.prof] or {}
                scrollByProfName[lr.prof] = scrollByProfName[lr.prof] or {}
                if lr.outputID and lr.outputID > 0 and not scrollByProfOut[lr.prof][lr.outputID] then
                    scrollByProfOut[lr.prof][lr.outputID] = lr.reqSkill
                end
                if lr.outputName and lr.outputName ~= "" then
                    local oLow = string.lower(lr.outputName)
                    if not scrollByProfName[lr.prof][oLow] then
                        scrollByProfName[lr.prof][oLow] = lr.reqSkill
                    end
                end
            end
        end
    end

    local cleaned = 0
    local removed = 0
    for profName, tbl in pairs(rdbRoot) do
        if type(tbl) == "table" then
            local tdb = getTrainerDB(profName, false)
            local cMap = curatedByName[profName]
            local sOut = scrollByProfOut[profName]
            local sName = scrollByProfName[profName]
            for rid, rec in pairs(tbl) do
                local realProf = getRecipeCanonicalProf(rid) or (type(rec) == "table" and inferRecipeProfByName(rec.recipe)) or nil
                if realProf and realProf ~= profName then
                    tbl[rid] = nil
                    removed = removed + 1
                elseif type(rec) == "table" then
                    local normDiff = normalizeDifficulty(rec.difficulty, rec.relativeDifficulty, rec.numSkillUps, rec.learned)
                    if normDiff ~= rec.difficulty then
                        rec.difficulty = normDiff
                        cleaned = cleaned + 1
                    end
                    updateRecipeTracking(rec, normDiff, rec.seenAtSkill)

                    local low = rec.recipe and string.lower(rec.recipe) or nil
                    local cur = (low and cMap) and cMap[low] or nil
                    local tr = (low and tdb) and tdb[low] or nil
                    local scReq = (rec.outputID and sOut and sOut[rec.outputID]) or (low and sName and sName[low]) or nil
                    if cur then
                        if cur.reqSkill and cur.reqSkill > 0 and rec.reqSkill ~= cur.reqSkill then
                            rec.reqSkill = cur.reqSkill
                            cleaned = cleaned + 1
                        end
                        rec.reqVerified = true
                        rec.reqEstimated = nil
                        if cur.cooldown then
                            rec.hasCooldown = true
                            rec.cooldown = cur.cooldown
                        end
                    elseif tr and tr.reqSkill and tr.reqSkill > 0 then
                        if rec.reqSkill ~= tr.reqSkill then
                            rec.reqSkill = tr.reqSkill
                            cleaned = cleaned + 1
                        end
                        rec.trainerCost = tr.cost
                        rec.reqVerified = true
                        rec.reqEstimated = nil
                    elseif scReq and scReq > 0 then
                        if rec.reqSkill ~= scReq then
                            rec.reqSkill = scReq
                            cleaned = cleaned + 1
                        end
                        rec.reqVerified = true
                        rec.reqEstimated = nil
                    elseif rec.reqVerified ~= true then
                        if rec.learned ~= true then
                            if rec.reqSkill ~= nil then
                                rec.reqSkill = nil
                                cleaned = cleaned + 1
                            end
                        else
                            rec.reqEstimated = true
                            if normDiff == nil or normDiff == "trivial" or normDiff == "easy" then
                                if rec.reqSkill ~= nil then
                                    rec.reqSkill = nil
                                    cleaned = cleaned + 1
                                end
                            elseif rec.seenAtSkill and rec.seenAtSkill > 0 then
                                local est = estimateReqSkill(rec.seenAtSkill, normDiff)
                                if est ~= rec.reqSkill then
                                    rec.reqSkill = est
                                    cleaned = cleaned + 1
                                end
                            end
                        end
                    end
                    if isCooldownRecipe(rec.recipe, rec) and not rec.hasCooldown then
                        rec.hasCooldown = true
                    end
                end
            end
        end
    end
    if (cleaned > 0 or removed > 0) and ns.VendorItems and ns.VendorItems.InvalidateCraftIndex then
        ns.VendorItems.InvalidateCraftIndex()
    end
    return cleaned + removed
end

if ns.On then
    ns.On("DB_READY", function()
        ProfessionsData.SanitizeRecipeDB(true)
    end)
end

function ProfessionsData.ScanTrainerRecipes()
    if not GetNumTrainerServices or not GetTrainerServiceInfo then
        return 0
    end
    local trainerDB = getTrainerDB(nil, true)
    local rdbRoot = getRecipeDB(nil, true)
    if not trainerDB then
        return 0
    end
    local n = GetNumTrainerServices() or 0
    local npcName = (UnitName and UnitName("npc")) or "Trainer"
    local trMapId = (C_Map and C_Map.GetBestMapForUnit) and C_Map.GetBestMapForUnit("player") or nil
    local trZone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or nil
    local trX, trY = nil, nil
    if trMapId and C_Map and C_Map.GetPlayerMapPosition then
        local okPos, pos = pcall(C_Map.GetPlayerMapPosition, trMapId, "player")
        if okPos and pos and pos.GetXY then
            local okXY, px, py = pcall(pos.GetXY, pos)
            if okXY and px and py and px > 0 and py > 0 then
                trX = math.floor(px * 1000 + 0.5) / 10
                trY = math.floor(py * 1000 + 0.5) / 10
            end
        end
    end
    local added = 0
    for i = 1, n do
        local sName = GetTrainerServiceInfo(i)
        local skillName, skillLevel = GetTrainerServiceSkillReq and GetTrainerServiceSkillReq(i)
        local canonical = skillName and canonicalProfByLower[string.lower(skillName)]
        if sName and canonical and skillLevel and skillLevel > 0 then
            local moneyCost = (GetTrainerServiceCost and GetTrainerServiceCost(i)) or 0
            local low = string.lower(sName)
            trainerDB[canonical] = trainerDB[canonical] or {}
            trainerDB[canonical][low] = {
                reqSkill = skillLevel,
                cost = moneyCost,
                npc = npcName,
                uiMapId = trMapId,
                zoneName = trZone,
                x = trX,
                y = trY,
            }
            if rdbRoot and rdbRoot[canonical] then
                for _, rec in pairs(rdbRoot[canonical]) do
                    if rec and rec.recipe and string.lower(rec.recipe) == low then
                        rec.reqSkill = skillLevel
                        rec.trainerCost = moneyCost
                    end
                end
            end
            added = added + 1
        end
    end
    if added > 0 then
        ns.Emit("PROFESSIONS_UPDATED")
    end
    return added
end

local function recordLegacyDifficulty(rdbByName, low, rawDiff, curSkill)
    local rec = rdbByName and rdbByName[low] or nil
    if not rec then
        return false
    end
    local diff = normalizeDifficulty(rawDiff, nil, nil, true)
    local changed = (rec.difficulty ~= diff)
    if diff then
        rec.difficulty = diff
    end
    if curSkill and curSkill > 0 then
        rec.seenAtSkill = curSkill
        local prevT, prevE = rec.trivialAt, rec.easyAt
        updateRecipeTracking(rec, diff, curSkill)
        if rec.trivialAt ~= prevT or rec.easyAt ~= prevE then
            changed = true
        end
    end
    return changed
end

local sessionScannedProfs = {}
local pendingAutoCloseProf = nil
local pendingAutoCloseScheduled = false
local autoCloseToken = 0
local keepBgUntil = 0

function ProfessionsData.GetProfessionSkillLineID(profName)
    local canonical = resolveCanonicalProf(profName) or profName
    if not canonical then
        return nil
    end
    local target = string.lower(canonical)
    if GetProfessions and GetProfessionInfo then
        local profSlots = { GetProfessions() }
        for i = 1, 6 do
            local idx = profSlots[i]
            if idx then
                local name, _, _, _, _, _, skillLine = GetProfessionInfo(idx)
                if name and string.lower(name) == target and skillLine and skillLine > 0 then
                    return skillLine
                end
            end
        end
    end
    return PROF_SKILL_LINE[canonical]
end

function ProfessionsData.IsSessionScanned(profName)
    local canonical = resolveCanonicalProf(profName) or profName
    return canonical ~= nil and sessionScannedProfs[canonical] ~= nil
end

function ProfessionsData.GetScannedRecipeCount(profName)
    local canonical = resolveCanonicalProf(profName) or profName
    local rdb = canonical and getRecipeDB(canonical, false) or nil
    if not rdb then
        return 0
    end
    local count = 0
    for _ in pairs(rdb) do
        count = count + 1
    end
    return count
end

local function keepAstralEdgeOnTop()
    if AstralEdgeFrame and AstralEdgeFrame.IsShown and AstralEdgeFrame:IsShown() and AstralEdgeFrame.Raise then
        pcall(AstralEdgeFrame.Raise, AstralEdgeFrame)
    end
end

local function closeTradeSkillWindow()
    if C_TradeSkillUI and C_TradeSkillUI.CloseTradeSkill then
        pcall(C_TradeSkillUI.CloseTradeSkill)
    elseif CloseTradeSkill then
        pcall(CloseTradeSkill)
    end
end

local function isAnyProfessionWindowOpen()
    return (ProfessionsFrame and ProfessionsFrame.IsShown and ProfessionsFrame:IsShown())
        or (TradeSkillFrame and TradeSkillFrame.IsShown and TradeSkillFrame:IsShown())
        or false
end

local function isProfessionWindowOpenFor(canonical)
    if not isAnyProfessionWindowOpen() then
        return false
    end
    if C_TradeSkillUI then
        if C_TradeSkillUI.GetBaseProfessionInfo then
            local ok, pInfo = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
            if ok and pInfo and pInfo.professionName then
                local openProf = resolveCanonicalProf(pInfo.professionName)
                if openProf and openProf == canonical then
                    return true
                end
            end
        end
        if C_TradeSkillUI.GetChildProfessionInfo then
            local ok, pInfo = pcall(C_TradeSkillUI.GetChildProfessionInfo)
            if ok and pInfo and pInfo.professionName then
                local openProf = resolveCanonicalProf(pInfo.professionName)
                if openProf and openProf == canonical then
                    return true
                end
            end
        end
    end
    return false
end

ProfessionsData.IsProfessionWindowOpenFor = isProfessionWindowOpenFor

function ProfessionsData.GetProfessionSpellName(profName)
    local canonical = resolveCanonicalProf(profName) or profName
    if not canonical then
        return nil
    end
    local target = string.lower(canonical)
    if GetProfessions and GetProfessionInfo then
        local profSlots = { GetProfessions() }
        for i = 1, 6 do
            local idx = profSlots[i]
            if idx then
                local name, _, _, _, _, spelloffset = GetProfessionInfo(idx)
                if name and string.lower(name) == target and spelloffset then
                    local slotIdx = spelloffset + 1
                    local spName = nil
                    if C_SpellBook and C_SpellBook.GetSpellBookItemName then
                        local ok, s = pcall(C_SpellBook.GetSpellBookItemName, slotIdx, (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0)
                        if ok and type(s) == "string" and s ~= "" then
                            spName = s
                        end
                    elseif GetSpellBookItemName then
                        local ok, s = pcall(GetSpellBookItemName, slotIdx, BOOKTYPE_SPELL or "spell")
                        if ok and type(s) == "string" and s ~= "" then
                            spName = s
                        end
                    end
                    if spName then
                        return spName
                    end
                end
            end
        end
    end
    return canonical
end

function ProfessionsData.MarkKeepBgWindow()
    if GetTime then
        keepBgUntil = (GetTime() or 0) + 2.0
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.05, keepAstralEdgeOnTop)
        C_Timer.After(0.20, keepAstralEdgeOnTop)
    end
end

function ProfessionsData.OpenProfessionWindow(profName, autoClose, allowAtAH, keepInBg)
    local canonical = resolveCanonicalProf(profName) or profName
    if not canonical then
        return false, "unknown"
    end
    local skill = ProfessionsData.GetCurrentCharSkill(canonical)
    if not skill or skill <= 0 then
        return false, "not_learned"
    end
    if InCombatLockdown and InCombatLockdown() then
        return false, "combat"
    end
    if not (C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill) then
        return false, "unsupported"
    end
    local skillLineID = ProfessionsData.GetProfessionSkillLineID(canonical)
    if not skillLineID then
        return false, "no_skill_line"
    end

    local keepBehind = (autoClose == true) or (keepInBg == true)
    if not autoClose and isProfessionWindowOpenFor(canonical) then
        if keepBehind then
            keepAstralEdgeOnTop(true)
        end
        if not sessionScannedProfs[canonical] then
            ProfessionsData.ScanKnownRecipes()
        end
        return true, "already_open"
    end

    local function performOpen()
        autoCloseToken = autoCloseToken + 1
        local tok = autoCloseToken
        if autoClose then
            pendingAutoCloseProf = canonical
            pendingAutoCloseScheduled = false
            if C_Timer and C_Timer.After then
                C_Timer.After(1.2, function()
                    if pendingAutoCloseProf == canonical and autoCloseToken == tok then
                        pendingAutoCloseProf = nil
                        pendingAutoCloseScheduled = false
                        ProfessionsData.ScanKnownRecipes()
                        closeTradeSkillWindow()
                        keepAstralEdgeOnTop(false)
                    end
                end)
            end
        else
            pendingAutoCloseProf = nil
            pendingAutoCloseScheduled = false
        end

        if keepBehind and GetTime then
            keepBgUntil = (GetTime() or 0) + 2.0
        end
        local ok, opened = pcall(C_TradeSkillUI.OpenTradeSkill, skillLineID)
        if (not ok or opened == false) and PROF_SKILL_LINE[canonical] and PROF_SKILL_LINE[canonical] ~= skillLineID then
            ok, opened = pcall(C_TradeSkillUI.OpenTradeSkill, PROF_SKILL_LINE[canonical])
        end
        if not ok or opened == false then
            pendingAutoCloseProf = nil
            pendingAutoCloseScheduled = false
            return false, "failed"
        end
        if keepBehind then
            keepAstralEdgeOnTop()
            if C_Timer and C_Timer.After then
                C_Timer.After(0.05, function()
                    keepAstralEdgeOnTop()
                end)
                C_Timer.After(0.20, function()
                    keepAstralEdgeOnTop()
                end)
            end
        end
        ProfessionsData.ScanKnownRecipes()
        return true, "opened"
    end

    if isAnyProfessionWindowOpen() and not isProfessionWindowOpenFor(canonical) then
        if keepBehind and GetTime then
            keepBgUntil = (GetTime() or 0) + 2.0
        end
        closeTradeSkillWindow()
    end

    return performOpen()
end

function ProfessionsData.MaybeAutoScanProfession(profName)
    local canonical = resolveCanonicalProf(profName) or profName
    if not canonical then
        return false, "unknown"
    end
    return ProfessionsData.OpenProfessionWindow(canonical, false, true, true)
end

function ProfessionsData.ScanKnownRecipes()
    local char = ns.DB and ns.DB.GetCharRecord and ns.DB.GetCharRecord()
    if not char then
        return 0
    end
    char.knownRecipes = char.knownRecipes or {}
    local added = 0
    local captured = 0

    local activeProf = nil
    local infoSkill = nil
    if C_TradeSkillUI then
        if C_TradeSkillUI.GetChildProfessionInfo then
            local ok, pInfo = pcall(C_TradeSkillUI.GetChildProfessionInfo)
            if ok and pInfo and pInfo.professionName then
                activeProf = resolveCanonicalProf(pInfo.professionName)
                if pInfo.skillLevel and pInfo.skillLevel > 0 then
                    infoSkill = pInfo.skillLevel
                end
            end
        end
        if not activeProf and C_TradeSkillUI.GetBaseProfessionInfo then
            local ok, pInfo = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
            if ok and pInfo and pInfo.professionName then
                activeProf = resolveCanonicalProf(pInfo.professionName)
                if not infoSkill and pInfo.skillLevel and pInfo.skillLevel > 0 then
                    infoSkill = pInfo.skillLevel
                end
            end
        end
    end

    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeInfo then
        if C_TradeSkillUI.IsTradeSkillReady and not C_TradeSkillUI.IsTradeSkillReady() then
            return 0
        end
        local isLinked = (C_TradeSkillUI.IsTradeSkillLinked and C_TradeSkillUI.IsTradeSkillLinked())
            or (C_TradeSkillUI.IsTradeSkillGuild and C_TradeSkillUI.IsTradeSkillGuild())
            or false
        local ids = C_TradeSkillUI.GetAllRecipeIDs() or {}
        local wasFirstSessionScan = (activeProf ~= nil and not isLinked and #ids > 0 and sessionScannedProfs[activeProf] == nil)
        if activeProf and not isLinked and #ids > 0 then
            sessionScannedProfs[activeProf] = #ids
            if pendingAutoCloseProf == activeProf and not pendingAutoCloseScheduled then
                pendingAutoCloseScheduled = true
                local tok = autoCloseToken
                local closeProf = activeProf
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.25, function()
                        if pendingAutoCloseProf == closeProf and autoCloseToken == tok then
                            pendingAutoCloseProf = nil
                            pendingAutoCloseScheduled = false
                            ProfessionsData.ScanKnownRecipes()
                            closeTradeSkillWindow()
                            keepAstralEdgeOnTop(false)
                        end
                    end)
                end
            end
        end
        local rdb = activeProf and getRecipeDB(activeProf, true) or nil
        local tdb = activeProf and getTrainerDB(activeProf, false) or nil
        local learnedScrolls = ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes
        local scrollOutReq = {}
        local scrollNameReq = {}
        if type(learnedScrolls) == "table" and activeProf then
            for _, lr in pairs(learnedScrolls) do
                if type(lr) == "table" and lr.prof == activeProf and lr.reqSkill and lr.reqSkill > 0 then
                    if lr.outputID and lr.outputID > 0 and not scrollOutReq[lr.outputID] then
                        scrollOutReq[lr.outputID] = lr.reqSkill
                    end
                    if lr.outputName and lr.outputName ~= "" then
                        scrollNameReq[string.lower(lr.outputName)] = lr.reqSkill
                    end
                end
            end
        end
        local charProfSkill = activeProf and ProfessionsData.GetCurrentCharSkill(activeProf) or nil
        local curSkill = (charProfSkill and charProfSkill > 0 and charProfSkill) or infoSkill or 1

        for i = 1, #ids do
            local rid = ids[i]
            local info = C_TradeSkillUI.GetRecipeInfo(rid)
            if info and info.name then
                local low = string.lower(info.name)
                local recProf = getRecipeCanonicalProf(rid) or inferRecipeProfByName(info.name)
                local sameProf = (not recProf or not activeProf or recProf == activeProf)
                if info.learned and not isLinked and sameProf and not char.knownRecipes[low] then
                    char.knownRecipes[low] = true
                    added = added + 1
                end
                if rdb and not isLinked and sameProf and C_TradeSkillUI.GetRecipeSchematic then
                    local okS, schem = pcall(C_TradeSkillUI.GetRecipeSchematic, rid, false)
                    if okS and schem then
                        local mats = {}
                        if schem.reagentSlotSchematics then
                            for s = 1, #schem.reagentSlotSchematics do
                                local slot = schem.reagentSlotSchematics[s]
                                if slot and slot.required ~= false and slot.reagents and slot.reagents[1] and slot.reagents[1].itemID then
                                    mats[#mats + 1] = {
                                        id = slot.reagents[1].itemID,
                                        qty = math.max(1, slot.quantityRequired or 1),
                                    }
                                end
                            end
                        end
                        if #mats > 0 then
                            local tr = tdb and tdb[low] or nil
                            local curated = activeProf and curatedByName[activeProf] and curatedByName[activeProf][low] or nil
                            local outID = schem.outputItemID
                            if (not outID or outID <= 0) and C_TradeSkillUI.GetRecipeItemLink and ns.Compat and ns.Compat.GetItemIDFromLink then
                                local okL, recLink = pcall(C_TradeSkillUI.GetRecipeItemLink, rid)
                                if okL and recLink then
                                    outID = ns.Compat.GetItemIDFromLink(recLink)
                                end
                            end
                            local sourceText = nil
                            if C_TradeSkillUI.GetRecipeSourceText then
                                local okSrc, rawSrc = pcall(C_TradeSkillUI.GetRecipeSourceText, rid)
                                if okSrc and type(rawSrc) == "string" and rawSrc ~= "" then
                                    local cleanSrc = string.gsub(rawSrc, "|c%x%x%x%x%x%x%x%x", "")
                                    cleanSrc = string.gsub(cleanSrc, "|r", "")
                                    cleanSrc = string.gsub(cleanSrc, "^%s*(.-)%s*$", "%1")
                                    if cleanSrc ~= "" then
                                        sourceText = cleanSrc
                                    end
                                end
                            end
                            local reqFromReqs, reqText = extractRecipeRequirementsInfo(rid, activeProf, sourceText)
                            local rawLvl = tonumber(info.skillLevel)
                            local learnedLvl = tonumber(info.learnedSkillLevel)
                            local reqLvl = tonumber(info.requiredSkillLevel)
                            local minLvl = tonumber(info.minSkillLevel)
                            local reqSkill = (rawLvl and rawLvl > 0 and rawLvl)
                                or (learnedLvl and learnedLvl > 0 and learnedLvl)
                                or (reqLvl and reqLvl > 0 and reqLvl)
                                or (minLvl and minLvl > 0 and minLvl)
                                or (tr and tr.reqSkill and tr.reqSkill > 0 and tr.reqSkill)
                                or (curated and curated.reqSkill and curated.reqSkill > 0 and curated.reqSkill)
                                or (outID and scrollOutReq[outID])
                                or scrollNameReq[low]
                                or reqFromReqs
                            local reqVerified = (reqSkill ~= nil and reqSkill > 0)
                            local diff = normalizeDifficulty(info.difficulty, info.relativeDifficulty, info.numSkillUps, info.learned)
                            local reqEstimated = nil
                            if not reqSkill and info.learned == true then
                                reqSkill = estimateReqSkill(curSkill, diff)
                                if reqSkill then
                                    reqEstimated = true
                                end
                            end
                            local hasCD = isCooldownRecipe(info.name, curated)
                            if not hasCD and C_TradeSkillUI.GetRecipeCooldown then
                                local okCD, cd, _, _, _, isDayCD = pcall(C_TradeSkillUI.GetRecipeCooldown, rid)
                                if okCD and ((cd and cd > 0) or isDayCD == true) then
                                    hasCD = true
                                end
                            end
                            if outID and outID > 0 and ns.Compat and ns.Compat.CacheItemName and info.name then
                                local realOutName = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(outID)) or nil
                                if realOutName and realOutName ~= "" then
                                    ns.Compat.CacheItemName(outID, realOutName)
                                elseif not isNonItemRecipeName(info.name) then
                                    ns.Compat.CacheItemName(outID, info.name)
                                end
                            end
                            local recSpec = ProfessionsData.DetectRecipeSpec(activeProf, info.name, sourceText, reqText)
                            local prev = rdb[rid]
                            local trivialAt = prev and prev.trivialAt or nil
                            local easyAt = prev and prev.easyAt or nil
                            local tracker = { trivialAt = trivialAt, easyAt = easyAt }
                            updateRecipeTracking(tracker, diff, curSkill)
                            trivialAt = tracker.trivialAt
                            easyAt = tracker.easyAt

                            if not prev
                                or prev.difficulty ~= diff
                                or prev.trivialAt ~= trivialAt
                                or (outID and outID > 0 and prev.outputID ~= outID)
                                or (not prev.mats or #prev.mats ~= #mats)
                                or (sourceText and prev.sourceText ~= sourceText)
                                or (recSpec and prev.spec ~= recSpec)
                            then
                                captured = captured + 1
                            end
                            rdb[rid] = {
                                id = rid,
                                recipe = info.name,
                                outputID = (outID and outID > 0) and outID or (prev and prev.outputID) or nil,
                                yield = (schem.quantityMin and schem.quantityMin > 0) and schem.quantityMin or 1,
                                mats = mats,
                                reqSkill = reqSkill,
                                reqVerified = reqVerified or nil,
                                reqEstimated = reqEstimated,
                                spec = recSpec or (prev and prev.spec) or nil,
                                sourceText = sourceText or (prev and prev.sourceText) or nil,
                                hasCooldown = hasCD and true or nil,
                                cooldown = (curated and curated.cooldown) or (hasCD and "CD" or nil),
                                trainerCost = (tr and tr.cost) or (prev and prev.trainerCost) or nil,
                                difficulty = diff,
                                relativeDifficulty = info.relativeDifficulty,
                                numSkillUps = info.numSkillUps,
                                trivialAt = trivialAt,
                                easyAt = easyAt,
                                seenAtSkill = curSkill,
                                learned = (info.learned == true),
                            }
                        end
                    end
                end
            end
        end
    elseif GetNumTradeSkills and GetTradeSkillInfo then
        local profName = GetTradeSkillLine and resolveCanonicalProf(GetTradeSkillLine()) or nil
        local rdb = profName and getRecipeDB(profName, false) or nil
        local curSkill = profName and (ProfessionsData.GetCurrentCharSkill(profName) or 0) or 0
        local byName = nil
        if rdb then
            byName = {}
            for _, rec in pairs(rdb) do
                if rec and rec.recipe then
                    byName[string.lower(rec.recipe)] = rec
                end
            end
        end
        local n = GetNumTradeSkills() or 0
        if profName and n > 0 then
            sessionScannedProfs[profName] = n
        end
        for i = 1, n do
            local name, skillType = GetTradeSkillInfo(i)
            if name and skillType ~= "header" and skillType ~= "subheader" then
                local low = string.lower(name)
                if not char.knownRecipes[low] then
                    char.knownRecipes[low] = true
                    added = added + 1
                end
                if recordLegacyDifficulty(byName, low, skillType, curSkill) then
                    captured = captured + 1
                end
            end
        end
    end

    if GetNumCrafts and GetCraftInfo then
        local profName = GetCraftDisplaySkillLine and resolveCanonicalProf(GetCraftDisplaySkillLine()) or nil
        local rdb = profName and getRecipeDB(profName, false) or nil
        local curSkill = profName and (ProfessionsData.GetCurrentCharSkill(profName) or 0) or 0
        local byName = nil
        if rdb then
            byName = {}
            for _, rec in pairs(rdb) do
                if rec and rec.recipe then
                    byName[string.lower(rec.recipe)] = rec
                end
            end
        end
        local n = GetNumCrafts() or 0
        if profName and n > 0 then
            sessionScannedProfs[profName] = n
        end
        for i = 1, n do
            local name, craftSubSpell, craftType = GetCraftInfo(i)
            if name and craftType ~= "header" then
                local low = string.lower(name)
                if not char.knownRecipes[low] then
                    char.knownRecipes[low] = true
                    added = added + 1
                end
                if recordLegacyDifficulty(byName, low, craftType, curSkill) then
                    captured = captured + 1
                end
            end
        end
    end

    if added > 0 or captured > 0 or wasFirstSessionScan then
        ns.Emit("PROFESSIONS_UPDATED")
    end
    return added + captured
end

function ProfessionsData.IsRecipeKnown(recipeName)
    if not recipeName or recipeName == "" then
        return false
    end
    local char = ns.DB and ns.DB.GetCharRecord and ns.DB.GetCharRecord()
    local known = char and char.knownRecipes
    if not known then
        return false
    end
    return known[string.lower(recipeName)] == true
end

function ProfessionsData.GetRecipeOutputID(recipeItemID, outputName)
    if recipeItemID and outputIDByRecipeID[recipeItemID] then
        return outputIDByRecipeID[recipeItemID]
    end
    if type(outputName) == "string" and outputName ~= "" then
        local low = string.lower(outputName)
        if outputIDByOutputName[low] then
            return outputIDByOutputName[low]
        end
        local learned = AstralEdgeDB and AstralEdgeDB.learnedRecipes
        if learned then
            for _, list in pairs(learned) do
                if type(list) == "table" then
                    for _, rec in ipairs(list) do
                        if rec and rec.outputID and rec.outputID > 0 and rec.recipe and string.lower(rec.recipe) == low then
                            return rec.outputID
                        end
                    end
                end
            end
        end
    end
    return nil
end

function ProfessionsData.SaveCurrentCharSkills()
    if not ns.DB or not ns.DB.GetCharRecord then
        return
    end
    local char = ns.DB.GetCharRecord()
    local profs = {}
    local nameMap = {}
    for i = 1, #ProfessionsData.NAMES do
        local p = ProfessionsData.NAMES[i]
        nameMap[string.lower(p)] = p
    end
    nameMap["mining"] = "Mining"

    if GetProfessions and GetProfessionInfo then
        local profSlots = { GetProfessions() }
        for i = 1, 6 do
            local idx = profSlots[i]
            if idx then
                local name, _, rank = GetProfessionInfo(idx)
                if name and rank and rank > 0 then
                    local canonical = nameMap[string.lower(name)]
                    if canonical then
                        profs[canonical] = rank
                    end
                end
            end
        end
    end

    if GetNumSkillLines and GetSkillLineInfo then
        local num = GetNumSkillLines() or 0
        for i = 1, num do
            local name, isHeader, _, rank = GetSkillLineInfo(i)
            if name and not isHeader then
                local canonical = nameMap[string.lower(name)]
                if canonical and rank and rank > 0 and not profs[canonical] then
                    profs[canonical] = rank
                end
            end
        end
    end

    char.profs = profs
    char.marketKey = ns.DB.GetMarketKey and ns.DB.GetMarketKey() or char.marketKey
end

function ProfessionsData.GetCurrentCharSkill(profName)
    if not profName then
        return nil
    end
    local target = string.lower(profName)
    if GetProfessions and GetProfessionInfo then
        local profSlots = { GetProfessions() }
        for i = 1, 6 do
            local idx = profSlots[i]
            if idx then
                local name, _, rank = GetProfessionInfo(idx)
                if name and string.lower(name) == target and rank then
                    return rank
                end
            end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        local num = GetNumSkillLines() or 0
        for i = 1, num do
            local name, isHeader, _, rank = GetSkillLineInfo(i)
            if name and not isHeader and string.lower(name) == target then
                return rank
            end
        end
    end
    return nil
end

function ProfessionsData.GetCurrentCharSkillCap(profName)
    if not profName then
        return nil
    end
    local target = string.lower(profName)
    if GetProfessions and GetProfessionInfo then
        local profSlots = { GetProfessions() }
        for i = 1, 6 do
            local idx = profSlots[i]
            if idx then
                local name, _, _, maxRank = GetProfessionInfo(idx)
                if name and string.lower(name) == target and maxRank and maxRank > 0 then
                    return maxRank
                end
            end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        local num = GetNumSkillLines() or 0
        for i = 1, num do
            local name, isHeader, _, _, _, _, maxRank = GetSkillLineInfo(i)
            if name and not isHeader and string.lower(name) == target and maxRank and maxRank > 0 then
                return maxRank
            end
        end
    end
    return nil
end

function ProfessionsData.GetAccountProfCrafter(profName, reqSkill)
    if not profName or profName == "" then
        return nil
    end
    reqSkill = math.max(1, math.floor(ns.SafeNumber(reqSkill, 1)))
    local selfKey = ns.GetCharKey and ns.GetCharKey() or ""
    local selfDisp = (ns.GetCharDisplayName and ns.GetCharDisplayName(selfKey)) or selfKey
    local playerFaction = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local curMarket = (ns.DB and ns.DB.GetMarketKey and ns.DB.GetMarketKey()) or "default"

    local bestReady = nil
    local bestUnready = nil

    local function consider(dispName, rank, isSelf)
        if not rank or rank <= 0 then
            return
        end
        local cand = {
            char = dispName,
            rank = rank,
            reqSkill = reqSkill,
            ready = (rank >= reqSkill),
            gap = math.max(0, reqSkill - rank),
            isSelf = isSelf,
        }
        if cand.ready then
            if not bestReady or (isSelf and not bestReady.isSelf) or (isSelf == bestReady.isSelf and rank > bestReady.rank) then
                bestReady = cand
            end
        else
            if not bestUnready or rank > bestUnready.rank or (rank == bestUnready.rank and isSelf and not bestUnready.isSelf) then
                bestUnready = cand
            end
        end
    end

    local liveRank = ProfessionsData.GetCurrentCharSkill(profName)
    if liveRank and liveRank > 0 then
        consider(selfDisp, liveRank, true)
    end

    if ns.DB and ns.DB.raw and ns.DB.raw.chars then
        for charKey, char in pairs(ns.DB.raw.chars) do
            local mOk = (not char.marketKey or char.marketKey == "" or char.marketKey == curMarket)
            local fOk = (not char.faction or char.faction == playerFaction)
            local rank = char.profs and char.profs[profName]
            if mOk and fOk and rank and rank > 0 then
                local disp = (ns.GetCharDisplayName and ns.GetCharDisplayName(charKey)) or charKey
                consider(disp, rank, (charKey == selfKey or disp == selfDisp))
            end
        end
    end

    return bestReady or bestUnready
end

local function shortCharName(charKey)
    if not charKey then
        return ""
    end
    if ns.GetCharDisplayName then
        return ns.GetCharDisplayName(charKey)
    end
    return string.match(charKey, "^([^%-]+)") or charKey
end

local function formatLocTag(b)
    local parts = {}
    if (b.bags or 0) > 0 then parts[#parts + 1] = "bag" end
    if (b.bank or 0) > 0 then parts[#parts + 1] = "bank" end
    if (b.mail or 0) > 0 then parts[#parts + 1] = "mail" end
    if (b.ah or 0) > 0 then parts[#parts + 1] = "ah" end
    return table.concat(parts, "+")
end

local function resolveMatPrice(itemID, itemName, house, forBulk)
    local quote = ns.DB and ns.DB.GetQuote(itemID, house) or nil
    local ahPrice = (quote and quote.p and quote.p > 0) and quote.p or nil
    if ahPrice and quote.m and quote.m >= 500 and ahPrice < math.floor(quote.m * 0.05) then
        ahPrice = quote.m
    end
    if forBulk and ahPrice then
        local vSell = (itemID and ns.Compat and ns.Compat.GetItemInfo) and select(11, ns.Compat.GetItemInfo(itemID)) or 0
        if (vSell and vSell > 0 and ahPrice < vSell) or (quote.m and quote.m > 0 and ahPrice < math.floor(quote.m * 0.65)) then
            ahPrice = math.max((quote.m and quote.m > 0) and quote.m or ahPrice, vSell or 0)
        end
    end
    local now = ns.GetNow()
    local maxAge = (ns.DB and ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
    local useOlder = not (ns.DB and ns.DB.settings and ns.DB.settings.useOlderPrices == false)
    local ahFresh = ahPrice ~= nil and quote.t ~= nil and ((now - quote.t) <= maxAge)
    local ahUsable = ahPrice ~= nil and (useOlder or ahFresh)

    local nameLow = itemName and string.lower(itemName) or nil
    local vendor = ns.VendorItems and ns.VendorItems.GetVendorInfo(nameLow, itemID) or nil

    if vendor and not vendor.limited and vendor.price and vendor.price > 0 then
        if ahUsable and ahPrice < vendor.price then
            return ahPrice, ahFresh and "AH" or "AH*"
        end
        return vendor.price, "V"
    elseif ahPrice then
        return ahPrice, ahFresh and "AH" or "AH*"
    elseif vendor and vendor.price and vendor.price > 0 then
        return vendor.price, vendor.limited and "V*" or "V"
    end
    return nil, "?"
end

local function initMatPool(remainingPool, itemID)
    local pool = remainingPool[itemID]
    if pool then
        return pool
    end
    local selfKey = ns.GetCharKey()
    local playerFaction = UnitFactionGroup and UnitFactionGroup("player") or "Alliance"
    local selfAvail = 0
    local sameAlts = {}
    local oppAlts = {}

    if ns.Inventory and ns.Inventory.GetItemHoldings then
        local selfDisplay = shortCharName(selfKey)
        local _, breakdown = ns.Inventory.GetItemHoldings(itemID)
        for i = 1, #breakdown do
            local b = breakdown[i]
            if b.char == selfKey or shortCharName(b.char) == selfDisplay then
                selfAvail = selfAvail + b.total
            elseif (b.faction or playerFaction) == playerFaction then
                sameAlts[#sameAlts + 1] = {
                    char = b.char,
                    shortName = shortCharName(b.char),
                    avail = b.total,
                    loc = formatLocTag(b),
                }
            else
                oppAlts[#oppAlts + 1] = {
                    char = b.char,
                    shortName = shortCharName(b.char),
                    faction = b.faction or "?",
                    avail = b.total,
                }
            end
        end
    end

    pool = {
        selfAvail = selfAvail,
        sameAlts = sameAlts,
        oppAlts = oppAlts,
    }
    remainingPool[itemID] = pool
    return pool
end

local function clonePool(srcPool)
    local copy = {}
    for itemID, p in pairs(srcPool) do
        local same = {}
        for i = 1, #p.sameAlts do
            local a = p.sameAlts[i]
            same[i] = { char = a.char, shortName = a.shortName, avail = a.avail, loc = a.loc }
        end
        copy[itemID] = {
            selfAvail = p.selfAvail,
            sameAlts = same,
            oppAlts = p.oppAlts,
        }
    end
    return copy
end

local function priceMatList(mats, house, remainingPool)
    local totalGross = 0
    local totalMissingCost = 0
    local savedSelf = 0
    local savedAlts = 0
    local missingKnown = true
    local details = {}

    for i = 1, #mats do
        local m = mats[i]
        local itemName = ns.Compat.GetItemName(m.id)
        local unitPrice, source = resolveMatPrice(m.id, itemName, house, true)
        local pool = initMatPool(remainingPool, m.id)

        local rem = m.qty
        local usedSelf = math.min(pool.selfAvail, rem)
        pool.selfAvail = pool.selfAvail - usedSelf
        rem = rem - usedSelf

        local usedAlts = 0
        local altPulls = {}
        if rem > 0 then
            for a = 1, #pool.sameAlts do
                if rem <= 0 then
                    break
                end
                local alt = pool.sameAlts[a]
                if alt.avail > 0 then
                    local take = math.min(alt.avail, rem)
                    alt.avail = alt.avail - take
                    rem = rem - take
                    usedAlts = usedAlts + take
                    altPulls[#altPulls + 1] = {
                        char = alt.char,
                        shortName = alt.shortName,
                        qty = take,
                        loc = alt.loc,
                    }
                end
            end
        end

        local toBuy = rem
        if unitPrice and unitPrice > 0 then
            totalGross = totalGross + unitPrice * m.qty
            totalMissingCost = totalMissingCost + unitPrice * toBuy
            savedSelf = savedSelf + unitPrice * usedSelf
            savedAlts = savedAlts + unitPrice * usedAlts
        elseif toBuy > 0 then
            missingKnown = false
        end

        local oppQty = 0
        for o = 1, #pool.oppAlts do
            oppQty = oppQty + (pool.oppAlts[o].avail or 0)
        end

        details[#details + 1] = {
            itemID = m.id,
            name = itemName,
            qty = m.qty,
            usedSelf = usedSelf,
            usedAlts = usedAlts,
            altPulls = altPulls,
            oppQty = oppQty,
            oppAlts = pool.oppAlts,
            toBuy = toBuy,
            unitPrice = unitPrice,
            source = source,
            lineCost = unitPrice and (unitPrice * toBuy) or nil,
        }
    end

    return totalGross, totalMissingCost, savedSelf, savedAlts, missingKnown, details
end

local questieScrollByLower = nil
local questieScrollBuilt = false

local function getQuestieScrollID(lowScrollName)
    if type(lowScrollName) ~= "string" or lowScrollName == "" then
        return nil
    end
    if not questieScrollBuilt then
        questieScrollBuilt = true
        if QuestieLoader and QuestieLoader.ImportModule then
            local ok, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
            if ok and qdb and qdb.ItemPointers and qdb.QueryItemSingle then
                questieScrollByLower = {}
                for itemID in pairs(qdb.ItemPointers) do
                    local okN, nm = pcall(qdb.QueryItemSingle, itemID, "name")
                    if okN and type(nm) == "string" then
                        local low = string.lower(nm)
                        if string.find(low, "^schematic:")
                            or string.find(low, "^plans:")
                            or string.find(low, "^pattern:")
                            or string.find(low, "^recipe:")
                            or string.find(low, "^formula:")
                            or string.find(low, "^manual:")
                        then
                            if not questieScrollByLower[low] then
                                questieScrollByLower[low] = itemID
                            end
                        end
                    end
                end
            end
        end
    end
    return questieScrollByLower and questieScrollByLower[lowScrollName] or nil
end

local TRAINER_CONTINENT = {
    [1417] = 0, [1418] = 0, [1424] = 0, [1425] = 0, [1427] = 0, [1434] = 0, [1435] = 0, [1453] = 0, [1455] = 0, [1458] = 0,
    [1444] = 1, [1445] = 1, [1446] = 1, [1447] = 1, [1454] = 1, [1456] = 1, [1457] = 1,
}

ProfessionsData.TRAINERS = {
    Alchemy = {
        { npcName = "Kylanna Windwhisper", uiMapId = 1444, zoneName = "Feralas",          x = 32.6, y = 43.8, faction = "A",    maxSkill = 300 },
        { npcName = "Rogvar",              uiMapId = 1435, zoneName = "Swamp of Sorrows", x = 48.4, y = 55.6, faction = "H",    maxSkill = 300 },
        { npcName = "Yelmak",              uiMapId = 1454, zoneName = "Orgrimmar",        x = 56.6, y = 33.2, faction = "H",    maxSkill = 225 },
        { npcName = "Doctor Herbert Halsey", uiMapId = 1458, zoneName = "Undercity",      x = 47.6, y = 73.0, faction = "H",    maxSkill = 225 },
        { npcName = "Bena Winterhoof",     uiMapId = 1456, zoneName = "Thunder Bluff",    x = 46.8, y = 33.6, faction = "H",    maxSkill = 225 },
        { npcName = "Lilyssia Nightbreeze",uiMapId = 1453, zoneName = "Stormwind City",   x = 46.6, y = 79.2, faction = "A",    maxSkill = 225 },
        { npcName = "Tally Berryfizz",     uiMapId = 1455, zoneName = "Ironforge",        x = 66.6, y = 55.2, faction = "A",    maxSkill = 225 },
        { npcName = "Ainethil",            uiMapId = 1457, zoneName = "Darnassus",        x = 55.0, y = 23.8, faction = "A",    maxSkill = 225 },
    },
    Blacksmithing = {
        { npcName = "Grumnus Steelshaper", uiMapId = 1455, zoneName = "Ironforge",        x = 50.2, y = 42.8, faction = "A",    maxSkill = 300, spec = "Armorsmith" },
        { npcName = "Okothos Ironrager",   uiMapId = 1454, zoneName = "Orgrimmar",        x = 79.8, y = 23.8, faction = "H",    maxSkill = 300, spec = "Armorsmith" },
        { npcName = "Ironus Coldsteel",    uiMapId = 1455, zoneName = "Ironforge",        x = 50.5, y = 43.3, faction = "A",    maxSkill = 300, spec = "Weaponsmith" },
        { npcName = "Borgosh Corebender",  uiMapId = 1454, zoneName = "Orgrimmar",        x = 79.6, y = 23.6, faction = "H",    maxSkill = 300, spec = "Weaponsmith" },
        { npcName = "Brikk Keencraft",     uiMapId = 1434, zoneName = "Booty Bay",        x = 29.0, y = 75.4, faction = "BOTH", maxSkill = 300 },
        { npcName = "Saru Steelfury",      uiMapId = 1454, zoneName = "Orgrimmar",        x = 81.8, y = 23.2, faction = "H",    maxSkill = 225 },
        { npcName = "James Van Brunt",     uiMapId = 1458, zoneName = "Undercity",        x = 61.2, y = 29.8, faction = "H",    maxSkill = 225 },
        { npcName = "Karn Stonehoof",      uiMapId = 1456, zoneName = "Thunder Bluff",    x = 39.4, y = 55.2, faction = "H",    maxSkill = 225 },
        { npcName = "Therum Deepforge",    uiMapId = 1453, zoneName = "Stormwind City",   x = 56.2, y = 17.2, faction = "A",    maxSkill = 225 },
        { npcName = "Bengus Deepforge",    uiMapId = 1455, zoneName = "Ironforge",        x = 52.6, y = 40.8, faction = "A",    maxSkill = 225 },
    },
    Enchanting = {
        { npcName = "Annora",              uiMapId = 1418, zoneName = "Uldaman (Badlands)", x = 42.8, y = 13.4, faction = "BOTH", maxSkill = 300 },
        { npcName = "Godan",               uiMapId = 1454, zoneName = "Orgrimmar",        x = 53.8, y = 38.4, faction = "H",    maxSkill = 225 },
        { npcName = "Lavinia Crowe",       uiMapId = 1458, zoneName = "Undercity",        x = 62.0, y = 61.6, faction = "H",    maxSkill = 225 },
        { npcName = "Teg Dawnstrider",     uiMapId = 1456, zoneName = "Thunder Bluff",    x = 45.2, y = 38.0, faction = "H",    maxSkill = 225 },
        { npcName = "Lucan Cordell",       uiMapId = 1453, zoneName = "Stormwind City",   x = 43.0, y = 64.4, faction = "A",    maxSkill = 225 },
        { npcName = "Gimble Thistlefuzz",  uiMapId = 1455, zoneName = "Ironforge",        x = 60.0, y = 45.4, faction = "A",    maxSkill = 225 },
        { npcName = "Taladan",             uiMapId = 1457, zoneName = "Darnassus",        x = 59.2, y = 13.6, faction = "A",    maxSkill = 225 },
    },
    Engineering = {
        { npcName = "Nixx Sprocketspring", uiMapId = 1446, zoneName = "Tanaris",          x = 52.4, y = 27.0, faction = "BOTH", maxSkill = 300, spec = "Goblin" },
        { npcName = "Oglethorpe Obnoticus",uiMapId = 1434, zoneName = "Booty Bay",        x = 28.2, y = 76.2, faction = "BOTH", maxSkill = 300, spec = "Gnomish" },
        { npcName = "Buzzek Bracketswing", uiMapId = 1446, zoneName = "Tanaris",          x = 52.2, y = 27.6, faction = "BOTH", maxSkill = 300 },
        { npcName = "Roxxik",              uiMapId = 1454, zoneName = "Orgrimmar",        x = 75.8, y = 25.2, faction = "H",    maxSkill = 225 },
        { npcName = "Franklin Lloyd",      uiMapId = 1458, zoneName = "Undercity",        x = 75.8, y = 73.8, faction = "H",    maxSkill = 225 },
        { npcName = "Lilliam Sparkspindle",uiMapId = 1453, zoneName = "Stormwind City",   x = 55.0, y = 8.6,  faction = "A",    maxSkill = 225 },
        { npcName = "Springspindle Fizzlegear", uiMapId = 1455, zoneName = "Ironforge",   x = 68.8, y = 45.2, faction = "A",    maxSkill = 225 },
    },
    Leatherworking = {
        { npcName = "Peter Galen",         uiMapId = 1447, zoneName = "Azshara",          x = 37.6, y = 65.4, faction = "A",    maxSkill = 300, spec = "Dragonscale" },
        { npcName = "Thorkaf Dragoneye",   uiMapId = 1418, zoneName = "Badlands",         x = 62.6, y = 57.6, faction = "H",    maxSkill = 300, spec = "Dragonscale" },
        { npcName = "Sarah Tanner",        uiMapId = 1427, zoneName = "Searing Gorge",    x = 63.6, y = 75.8, faction = "A",    maxSkill = 300, spec = "Elemental" },
        { npcName = "Brumn Winterhoof",    uiMapId = 1417, zoneName = "Arathi Highlands", x = 28.2, y = 45.0, faction = "H",    maxSkill = 300, spec = "Elemental" },
        { npcName = "Caryssia Moonhunter", uiMapId = 1444, zoneName = "Feralas",          x = 89.4, y = 46.6, faction = "A",    maxSkill = 300, spec = "Tribal" },
        { npcName = "Se'Jib",              uiMapId = 1434, zoneName = "Stranglethorn Vale", x = 36.6, y = 34.2, faction = "H",  maxSkill = 300, spec = "Tribal" },
        { npcName = "Drakk Stonehand",     uiMapId = 1425, zoneName = "The Hinterlands",  x = 13.4, y = 43.4, faction = "A",    maxSkill = 300 },
        { npcName = "Hahrana Ironhide",    uiMapId = 1444, zoneName = "Feralas",          x = 74.4, y = 43.0, faction = "H",    maxSkill = 300 },
        { npcName = "Karolek",             uiMapId = 1454, zoneName = "Orgrimmar",        x = 62.8, y = 44.4, faction = "H",    maxSkill = 225 },
        { npcName = "Arthur Moore",        uiMapId = 1458, zoneName = "Undercity",        x = 70.4, y = 58.6, faction = "H",    maxSkill = 225 },
        { npcName = "Una",                 uiMapId = 1456, zoneName = "Thunder Bluff",    x = 41.8, y = 42.6, faction = "H",    maxSkill = 225 },
        { npcName = "Simon Tanner",        uiMapId = 1453, zoneName = "Stormwind City",   x = 67.6, y = 49.4, faction = "A",    maxSkill = 225 },
        { npcName = "Fimble Finespindle",  uiMapId = 1455, zoneName = "Ironforge",        x = 40.2, y = 33.4, faction = "A",    maxSkill = 225 },
        { npcName = "Telonis",             uiMapId = 1457, zoneName = "Darnassus",        x = 64.4, y = 21.6, faction = "A",    maxSkill = 225 },
    },
    Tailoring = {
        { npcName = "Timothy Worthington", uiMapId = 1445, zoneName = "Dustwallow Marsh", x = 66.2, y = 51.6, faction = "A",    maxSkill = 300 },
        { npcName = "Daryl Stack",         uiMapId = 1424, zoneName = "Hillsbrad Foothills", x = 63.6, y = 20.8, faction = "H", maxSkill = 300 },
        { npcName = "Magar",               uiMapId = 1454, zoneName = "Orgrimmar",        x = 63.6, y = 50.0, faction = "H",    maxSkill = 225 },
        { npcName = "Josef Gregorian",     uiMapId = 1458, zoneName = "Undercity",        x = 70.6, y = 30.6, faction = "H",    maxSkill = 225 },
        { npcName = "Tepa",                uiMapId = 1456, zoneName = "Thunder Bluff",    x = 44.4, y = 45.0, faction = "H",    maxSkill = 225 },
        { npcName = "Georgio Bolero",      uiMapId = 1453, zoneName = "Stormwind City",   x = 43.2, y = 73.6, faction = "A",    maxSkill = 225 },
        { npcName = "Jormund Stonebrow",   uiMapId = 1455, zoneName = "Ironforge",        x = 43.2, y = 29.0, faction = "A",    maxSkill = 225 },
        { npcName = "Me'lynn",             uiMapId = 1457, zoneName = "Darnassus",        x = 63.2, y = 22.4, faction = "A",    maxSkill = 225 },
    },
    Cooking = {
        { npcName = "Dirge Quikcleave",    uiMapId = 1446, zoneName = "Tanaris",          x = 52.6, y = 28.0, faction = "BOTH", maxSkill = 300 },
        { npcName = "Zamja",               uiMapId = 1454, zoneName = "Orgrimmar",        x = 57.6, y = 53.6, faction = "H",    maxSkill = 225 },
        { npcName = "Eunice Burch",        uiMapId = 1458, zoneName = "Undercity",        x = 62.2, y = 44.6, faction = "H",    maxSkill = 225 },
        { npcName = "Aska Mistrunner",     uiMapId = 1456, zoneName = "Thunder Bluff",    x = 51.2, y = 52.8, faction = "H",    maxSkill = 225 },
        { npcName = "Stephen Ryback",      uiMapId = 1453, zoneName = "Stormwind City",   x = 77.6, y = 53.2, faction = "A",    maxSkill = 225 },
        { npcName = "Daryl Riknussun",     uiMapId = 1455, zoneName = "Ironforge",        x = 60.0, y = 36.8, faction = "A",    maxSkill = 225 },
        { npcName = "Alegorn",             uiMapId = 1457, zoneName = "Darnassus",        x = 49.2, y = 21.4, faction = "A",    maxSkill = 225 },
    },
    ["First Aid"] = {
        { npcName = "Doctor Gustaf VanHowzen", uiMapId = 1445, zoneName = "Dustwallow Marsh", x = 67.8, y = 49.0, faction = "A",  maxSkill = 300 },
        { npcName = "Doctor Gregory Victor",   uiMapId = 1417, zoneName = "Arathi Highlands", x = 73.4, y = 36.8, faction = "H",  maxSkill = 300 },
        { npcName = "Arnok",               uiMapId = 1454, zoneName = "Orgrimmar",        x = 34.2, y = 84.4, faction = "H",    maxSkill = 225 },
        { npcName = "Mary Edras",          uiMapId = 1458, zoneName = "Undercity",        x = 73.6, y = 54.8, faction = "H",    maxSkill = 225 },
        { npcName = "Pand Stonebinder",    uiMapId = 1456, zoneName = "Thunder Bluff",    x = 29.6, y = 21.2, faction = "H",    maxSkill = 225 },
        { npcName = "Shaina Fuller",       uiMapId = 1453, zoneName = "Stormwind City",   x = 43.0, y = 26.2, faction = "A",    maxSkill = 225 },
        { npcName = "Nissa Firestone",     uiMapId = 1455, zoneName = "Ironforge",        x = 54.8, y = 58.6, faction = "A",    maxSkill = 225 },
        { npcName = "Dannelor",            uiMapId = 1457, zoneName = "Darnassus",        x = 51.8, y = 12.6, faction = "A",    maxSkill = 225 },
    },
}

local function lookupTrainerRecipe(profName, recipeName)
    if type(profName) ~= "string" or type(recipeName) ~= "string" or recipeName == "" then
        return nil
    end
    local tdb = getTrainerDB(profName, false)
    if type(tdb) ~= "table" then
        return nil
    end
    local low = string.lower(recipeName)
    if tdb[low] then
        return tdb[low]
    end
    local prefix = PROF_SCROLL_PREFIX[profName]
    if prefix then
        local bare = string.gsub(recipeName, "^" .. prefix, "")
        if bare ~= recipeName then
            return tdb[string.lower(bare)]
        end
    end
    return nil
end

function ProfessionsData.FindTrainerForRecipe(profName, recipeName, reqSkill, spec, observedNpc)
    if type(profName) ~= "string" or profName == "" then
        return nil
    end
    spec = spec or (recipeName and ProfessionsData.DetectRecipeSpec and ProfessionsData.DetectRecipeSpec(profName, recipeName)) or nil
    local list = ProfessionsData.TRAINERS and ProfessionsData.TRAINERS[profName]
    if observedNpc and observedNpc ~= "" and list then
        local lowObs = string.lower(observedNpc)
        for i = 1, #list do
            if string.lower(list[i].npcName) == lowObs then
                return list[i]
            end
        end
    end
    local trRec = lookupTrainerRecipe(profName, recipeName)
    if trRec and trRec.uiMapId and trRec.x and trRec.y then
        return {
            npcName = trRec.npc or observedNpc or "Trainer",
            uiMapId = trRec.uiMapId,
            zoneName = trRec.zoneName or "",
            x = trRec.x,
            y = trRec.y,
            faction = "BOTH",
            maxSkill = 300,
            spec = spec,
        }
    end
    if not list or #list == 0 then
        return nil
    end
    local playerFac = (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "H"
        or ((UnitFactionGroup and UnitFactionGroup("player") == "Alliance") and "A" or nil)
    local pMap = (C_Map and C_Map.GetBestMapForUnit) and C_Map.GetBestMapForUnit("player") or nil
    local pCont = pMap and TRAINER_CONTINENT[pMap] or nil
    local needSkill = tonumber(reqSkill) or 1

    local best, bestScore = nil, -999
    for i = 1, #list do
        local t = list[i]
        local facOk = (not playerFac) or t.faction == "BOTH" or t.faction == playerFac
        if facOk then
            local score = 0
            local valid = false
            if spec then
                if t.spec == spec then
                    valid = true
                    score = 500
                end
            elseif not t.spec then
                if needSkill > 225 then
                    if (t.maxSkill or 225) >= 300 then
                        valid = true
                        score = 400
                    end
                elseif (t.maxSkill or 225) >= needSkill then
                    valid = true
                    score = ((t.maxSkill or 225) == 225) and 350 or 200
                end
            end
            if valid then
                if pMap and t.uiMapId == pMap then
                    score = score + 100
                elseif pCont ~= nil and TRAINER_CONTINENT[t.uiMapId] == pCont then
                    score = score + 40
                end
                if observedNpc and observedNpc ~= "" and string.lower(t.npcName) == string.lower(observedNpc) then
                    score = score + 250
                end
                if score > bestScore then
                    best = t
                    bestScore = score
                end
            end
        end
    end
    return best
end

local function resolveRecipeAcquisition(recipeSrc, recipeName, house, sourceText, profName, outputID, scrollByOut, scrollByName, skipVendorLookup)
    if ProfessionsData.IsRecipeKnown(recipeName) then
        return 0, "KNOWN", "Known", recipeSrc and recipeSrc.recipeID or nil, true, nil
    end

    local recID = (recipeSrc and recipeSrc.recipeID and recipeSrc.recipeID > 0) and recipeSrc.recipeID or nil
    local prefix = profName and PROF_SCROLL_PREFIX[profName] or nil
    local scrollName = (prefix and type(recipeName) == "string" and recipeName ~= "") and (prefix .. recipeName) or nil
    if (not recID or recID <= 0) and scrollName and ns.Compat and ns.Compat.ResolveItemIDByName then
        local resolvedID = ns.Compat.ResolveItemIDByName(scrollName)
        if resolvedID and resolvedID > 0 then
            recID = resolvedID
        end
    end
    if not recID or recID <= 0 then
        local lowRec = type(recipeName) == "string" and string.lower(recipeName) or nil
        if scrollByOut or scrollByName then
            local hit = (outputID and scrollByOut and scrollByOut[outputID]) or (lowRec and scrollByName and scrollByName[lowRec])
            if hit and hit.recipeID and hit.recipeID > 0 then
                recID = hit.recipeID
            end
        else
            local learnedScrolls = ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes
            if type(learnedScrolls) == "table" then
                for lrID, lr in pairs(learnedScrolls) do
                    if type(lrID) == "number" and lr then
                        if (outputID and lr.outputID == outputID) or (lowRec and type(lr.outputName) == "string" and string.lower(lr.outputName) == lowRec) then
                            recID = lrID
                            break
                        end
                    end
                end
            end
        end
    end

    local vInfo = nil
    local closestV = nil
    if ns.VendorItems then
        if ns.VendorItems.GetVendorInfo then
            vInfo = ns.VendorItems.GetVendorInfo(scrollName and string.lower(scrollName) or nil, recID)
            if (not recID or recID <= 0) and vInfo and vInfo.id and vInfo.id > 0 then
                recID = vInfo.id
            end
        end
        if (not skipVendorLookup) and recID and ns.VendorItems.FindClosestVendor then
            closestV = ns.VendorItems.FindClosestVendor(recID)
        end
    end
    local vendPrice = (vInfo and vInfo.price and vInfo.price > 0 and vInfo.price)
        or (recipeSrc and recipeSrc.type == "VENDOR" and recipeSrc.cost and recipeSrc.cost > 0 and recipeSrc.cost)
        or nil
    local vendIsEst = false
    if (not vendPrice or vendPrice <= 0) and closestV and ns.VendorItems and ns.VendorItems.EstimateVendorBuyPrice then
        local estP, isEst = ns.VendorItems.EstimateVendorBuyPrice(recID, vInfo, closestV)
        if estP and estP > 0 then
            vendPrice = estP
            vendIsEst = (isEst == true)
        end
    end

    local ahQ, ahHouse = nil, house
    if recID and ns.DB then
        if ns.DB.GetBestQuote then
            ahQ, ahHouse = ns.DB.GetBestQuote(recID, house)
        elseif ns.DB.GetQuote then
            ahQ = ns.DB.GetQuote(recID, house)
        end
    end
    local ahPrice = (ahQ and ahQ.p and ahQ.p > 0) and ahQ.p or nil

    local trRec = lookupTrainerRecipe(profName, recipeName)
    local trainerCost = (trRec and trRec.cost and trRec.cost > 0 and trRec.cost)
        or (recipeSrc and recipeSrc.type == "TRAINER" and recipeSrc.cost and recipeSrc.cost > 0 and recipeSrc.cost)
        or nil
    local trainerNpc = (trRec and trRec.npc and trRec.npc ~= "") and trRec.npc or nil

    local vendorNpc = (closestV and closestV.npcName) or (recipeSrc and recipeSrc.type == "VENDOR" and recipeSrc.vendor) or nil
    local vendorZone = (closestV and closestV.zoneName) or nil
    local recInfo = {
        scrollName = scrollName,
        vendorPrice = vendPrice,
        vendorPriceEstimated = vendIsEst,
        vendorName = vendorNpc,
        vendorZone = vendorZone,
        ahPrice = ahPrice,
        ahHouse = ahHouse or house,
        trainerCost = trainerCost,
        trainerNpc = trainerNpc,
    }

    if vendPrice and (not ahPrice or vendPrice <= ahPrice) then
        local shop = vendorNpc and (vendorZone and (vendorNpc .. ", " .. vendorZone) or vendorNpc) or "Vendor"
        return vendPrice, ahPrice and "V/AH" or "V", shop, recID, false, recInfo
    elseif ahPrice then
        local shop = "AH" .. (recInfo.ahHouse and (" [" .. recInfo.ahHouse .. "]") or "")
        return ahPrice, (closestV or vendPrice) and "V/AH" or "AH", shop, recID, false, recInfo
    elseif closestV then
        local shop = closestV.npcName .. (closestV.zoneName and (", " .. closestV.zoneName) or "")
        return 0, "V", shop, recID, false, recInfo
    elseif trRec or (recipeSrc and recipeSrc.type == "TRAINER") then
        local trWho = trainerNpc and ("Trainer: " .. trainerNpc) or "Trainer"
        return trainerCost or 0, "TRN", trWho, recID, false, recInfo
    elseif type(sourceText) == "string" and sourceText ~= "" then
        local lowSrc = string.lower(sourceText)
        local tag = "REC"
        if string.find(lowSrc, "trainer", 1, true) then
            tag = "TRN"
        elseif string.find(lowSrc, "vendor", 1, true) or string.find(lowSrc, "sold by", 1, true) then
            tag = "V"
        elseif string.find(lowSrc, "drop", 1, true) then
            tag = "DROP"
        elseif string.find(lowSrc, "quest", 1, true) then
            tag = "QST"
        elseif string.find(lowSrc, "reputation", 1, true) or string.find(lowSrc, "favor", 1, true) then
            tag = "REP"
        end
        return 0, tag, sourceText, recID, false, recInfo
    elseif recID then
        return 0, "AH?", (scrollName or "Recipe") .. " (not on AH)", recID, false, recInfo
    end
    return 0, "REC", "Unlearned Recipe", nil, false, recInfo
end

function ProfessionsData.ResolveRecipeDetail(profName, recipeName, outputID, existingRecID, house, existingInfo)
    local info = {}
    if type(existingInfo) == "table" then
        for k, v in pairs(existingInfo) do
            info[k] = v
        end
    end
    local prefix = profName and PROF_SCROLL_PREFIX[profName] or nil
    local scrollName = info.scrollName or ((prefix and type(recipeName) == "string" and recipeName ~= "") and (prefix .. recipeName) or nil)
    local lowScroll = scrollName and string.lower(scrollName) or nil
    info.scrollName = scrollName

    local recID = (existingRecID and existingRecID > 0) and existingRecID or nil
    if (not recID) and scrollName and ns.Compat and ns.Compat.ResolveItemIDByName then
        local cid = ns.Compat.ResolveItemIDByName(scrollName)
        if cid and cid > 0 then
            recID = cid
        end
    end
    local vInfo = nil
    if ns.VendorItems and ns.VendorItems.GetVendorInfo then
        vInfo = ns.VendorItems.GetVendorInfo(lowScroll, recID)
        if (not recID) and vInfo and vInfo.id and vInfo.id > 0 then
            recID = vInfo.id
        end
    end
    if (not recID) and lowScroll then
        recID = getQuestieScrollID(lowScroll)
        if recID and ns.VendorItems and ns.VendorItems.GetVendorInfo and not vInfo then
            vInfo = ns.VendorItems.GetVendorInfo(lowScroll, recID)
        end
    end
    info.recipeID = recID

    if vInfo and vInfo.price and vInfo.price > 0 and (not info.vendorPrice or info.vendorPrice <= 0) then
        info.vendorPrice = vInfo.price
        info.vendorPriceEstimated = false
    end
    local closestV = (recID and ns.VendorItems and ns.VendorItems.FindClosestVendor)
        and ns.VendorItems.FindClosestVendor(recID) or nil
    info.closestVendor = closestV
    if closestV then
        info.vendorName = info.vendorName or closestV.npcName
        info.vendorZone = info.vendorZone or closestV.zoneName
        if (not info.vendorPrice or info.vendorPrice <= 0) and ns.VendorItems and ns.VendorItems.EstimateVendorBuyPrice then
            local estP, isEst = ns.VendorItems.EstimateVendorBuyPrice(recID, vInfo, closestV)
            if estP and estP > 0 then
                info.vendorPrice = estP
                info.vendorPriceEstimated = (isEst == true)
            end
        end
    end

    if recID and ns.DB then
        local ahQ, ahH = nil, house
        if ns.DB.GetBestQuote then
            ahQ, ahH = ns.DB.GetBestQuote(recID, house)
        elseif ns.DB.GetQuote then
            ahQ = ns.DB.GetQuote(recID, house)
        end
        if ahQ and ahQ.p and ahQ.p > 0 then
            info.ahPrice = ahQ.p
            info.ahHouse = ahH or house
        end
    end

    info.spec = info.spec or (profName and recipeName and ProfessionsData.DetectRecipeSpec and ProfessionsData.DetectRecipeSpec(profName, recipeName)) or nil
    local trRec = lookupTrainerRecipe(profName, recipeName)
    local isCuratedTrainer = false
    local reqS = info.reqSkill
    if trRec then
        if trRec.cost and trRec.cost > 0 then
            info.trainerCost = info.trainerCost or trRec.cost
        end
        if trRec.npc and trRec.npc ~= "" then
            info.trainerNpc = info.trainerNpc or trRec.npc
        end
        if trRec.reqSkill and trRec.reqSkill > 0 then
            reqS = reqS or trRec.reqSkill
        end
    end
    if profName and recipeName and curatedByName[profName] then
        local cur = curatedByName[profName][string.lower(recipeName)]
        if cur then
            reqS = reqS or cur.reqSkill
            if cur.recipeSrc and cur.recipeSrc.type == "TRAINER" then
                isCuratedTrainer = true
                if cur.recipeSrc.cost and cur.recipeSrc.cost > 0 then
                    info.trainerCost = info.trainerCost or cur.recipeSrc.cost
                end
            end
        end
    end
    info.reqSkill = reqS
    if (not closestV and (not info.vendorPrice or info.vendorPrice <= 0)) and (info.trainerCost ~= nil or info.trainerNpc ~= nil or trRec ~= nil or isCuratedTrainer or info.spec ~= nil) then
        local trLoc = ProfessionsData.FindTrainerForRecipe(profName, recipeName, reqS, info.spec, info.trainerNpc)
        if trLoc then
            info.trainerLoc = trLoc
            info.trainerNpc = info.trainerNpc or trLoc.npcName
            info.trainerZone = trLoc.zoneName
            info.trainerCoords = string.format("%.1f, %.1f", trLoc.x, trLoc.y)
        end
    end

    return info
end

local function resolveOutputResale(outputID, fallbackVendorSell, crafts, house)
    if not crafts or crafts <= 0 then
        return 0, "None", "LOW"
    end
    local vendorEach = fallbackVendorSell or 0
    if outputID and ns.Compat and ns.Compat.GetItemInfo then
        local v = select(11, ns.Compat.GetItemInfo(outputID))
        if v and v > 0 then
            vendorEach = v
        end
    end

    local ahNetEach = 0
    local actScore = 0
    local actTier = "LOW"
    local availQty = 0
    if outputID and ns.DB and (ns.DB.GetSellQuote or ns.DB.GetQuote) then
        local q, sellHouse
        if ns.DB.GetSellQuote then
            q, sellHouse = ns.DB.GetSellQuote(outputID, house)
        else
            q = ns.DB.GetQuote(outputID, house)
            sellHouse = house
        end
        sellHouse = sellHouse or house
        if q and q.p and q.p > 0 then
            local effPrice = q.p
            if q.m and q.m >= 500 and effPrice < math.floor(q.m * 0.05) then
                effPrice = q.m
            end
            if q.m and q.m > 0 then
                effPrice = math.min(effPrice, q.m)
            end
            local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[sellHouse]) or 0.05
            ahNetEach = math.floor(effPrice * (1 - fee))
            availQty = q.q or 0
            if ns.Pricing and ns.Pricing.ComputeVelocity then
                actScore, actTier = ns.Pricing.ComputeVelocity(outputID, sellHouse)
            end
        end
    end

    -- Only count AH resale for bulk leveling crafts when liquidity & supply support selling multiple outputs
    local minSupply = math.min(6, math.max(2, math.floor(crafts * 0.15)))
    if ahNetEach > vendorEach and actScore >= 35 and availQty >= minSupply then
        return ahNetEach * crafts, "Sell AH", actTier
    end
    if vendorEach > 0 then
        return vendorEach * crafts, "Vendor", actTier
    end
    return 0, "None", actTier
end

local function isLiveBlockedForBracket(lr, overlapStart, overlapEnd)
    if not lr then
        return false
    end
    local diff = normalizeDifficulty(lr.difficulty, lr.relativeDifficulty, lr.numSkillUps, lr.learned)
    local seenAt = lr.seenAtSkill or 999
    if lr.trivialAt and overlapStart >= lr.trivialAt then
        return true
    end
    if diff == "trivial" and seenAt <= overlapStart then
        return true
    end
    if lr.easyAt and overlapStart >= lr.easyAt then
        return true
    end
    if diff == "easy" and seenAt <= overlapStart then
        return true
    end
    if diff == "medium" and seenAt <= overlapStart and (overlapEnd > (seenAt + 15) or overlapStart > (seenAt + 10)) then
        return true
    end
    return false
end

local function buildLearnedScrollIndex(profName)
    local scrollByOut = {}
    local scrollByName = {}
    local learnedScrolls = ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes
    if type(learnedScrolls) == "table" then
        for recItemID, lr in pairs(learnedScrolls) do
            if type(recItemID) == "number" and lr and not lr.isBoP and lr.prof == profName then
                local scEntry = { recipeID = recItemID, reqSkill = lr.reqSkill, spec = lr.spec }
                if lr.outputID and lr.outputID > 0 and not scrollByOut[lr.outputID] then
                    scrollByOut[lr.outputID] = scEntry
                end
                if lr.outputName and lr.outputName ~= "" then
                    local oLow = string.lower(lr.outputName)
                    if not scrollByName[oLow] then
                        scrollByName[oLow] = scEntry
                    end
                end
                if lr.recipe and lr.recipe ~= "" then
                    local stripped = string.gsub(lr.recipe, "^[A-Za-z ]+:%s*", "")
                    local sLow = string.lower(stripped)
                    if sLow ~= "" and not scrollByName[sLow] then
                        scrollByName[sLow] = scEntry
                    end
                end
            end
        end
    end
    return scrollByOut, scrollByName
end

local function isScrollObtainable(recipeID, recipeName, house)
    if recipeName and ProfessionsData.IsRecipeKnown(recipeName) then
        return true
    end
    if not recipeID or recipeID <= 0 then
        return false
    end
    if ns.DB then
        local q = (ns.DB.GetBestQuote and ns.DB.GetBestQuote(recipeID, house))
            or (ns.DB.GetQuote and ns.DB.GetQuote(recipeID, house))
        if q and q.p and q.p > 0 then
            return true
        end
    end
    if ns.VendorItems then
        if ns.VendorItems.GetVendorInfo then
            local v = ns.VendorItems.GetVendorInfo(nil, recipeID)
            if v and (v.price or v.id) then
                return true
            end
        end
        if ns.VendorItems.FindClosestVendor and ns.VendorItems.FindClosestVendor(recipeID) then
            return true
        end
    end
    return false
end

local function appendLearnedScrollCandidates(addCandidate, profName, house, overlapStart, overlapEnd, dynCrafts, liveByName)
    local learnedScrolls = ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes
    if type(learnedScrolls) ~= "table" or not (ns.Compat and ns.Compat.ResolveItemIDByName) then
        return
    end
    local perCraftOnly = (dynCrafts == nil)
    for recItemID, lr in pairs(learnedScrolls) do
        local yellowCap = (lr and lr.reqSkill and lr.reqSkill > 0) and (lr.reqSkill + 25) or 0
        if type(recItemID) == "number" and lr and not lr.isBoP and lr.prof == profName
            and lr.reqSkill and lr.reqSkill > 0
            and lr.reqSkill <= (perCraftOnly and overlapEnd or (overlapEnd - 5))
            and yellowCap >= (perCraftOnly and overlapStart or (overlapStart + 5))
            and lr.reagents and #lr.reagents > 0
        then
            local outID = lr.outputID or (lr.outputName and ns.Compat.ResolveItemIDByName(lr.outputName)) or nil
            local outNm = (outID and ns.Compat.GetItemName and ns.Compat.GetItemName(outID)) or lr.outputName
            if outID and outID > 0 and outNm and not isCooldownRecipe(outNm, lr) then
                local effStart = math.max(overlapStart, lr.reqSkill)
                local effEnd = math.min(overlapEnd, yellowCap)
                local effCrafts = perCraftOnly and 1 or math.max(1, math.ceil((effEnd - effStart) * 1.15))
                local isPartial = (not perCraftOnly) and (effStart > overlapStart or effEnd < overlapEnd)
                local lowOut = string.lower(outNm)
                if not isLiveBlockedForBracket(liveByName[lowOut], effStart, effEnd)
                    and isScrollObtainable(recItemID, outNm, house)
                then
                    local sMats = {}
                    local okMats = true
                    for m = 1, #lr.reagents do
                        local rg = lr.reagents[m]
                        local mid = rg.name and ns.Compat.ResolveItemIDByName(rg.name) or nil
                        if mid and mid > 0 then
                            sMats[#sMats + 1] = { id = mid, qty = math.max(1, (rg.qty or 1) * effCrafts) }
                        else
                            okMats = false
                            break
                        end
                    end
                    if okMats and #sMats > 0 then
                        addCandidate({
                            recipe = outNm,
                            outputID = outID,
                            yield = 1,
                            crafts = effCrafts,
                            effStart = effStart,
                            effEnd = effEnd,
                            yellowEnd = yellowCap,
                            isPartialRange = isPartial,
                            reqSkill = lr.reqSkill,
                            vendorSell = nil,
                            recipeSrc = { type = "AH", recipeID = recItemID },
                            mats = sMats,
                            perCraftMats = perCraftOnly and sMats or nil,
                            liveRec = liveByName[lowOut],
                            fromLiveDB = false,
                            liveBlocked = false,
                        }, false)
                    end
                end
            end
        end
    end
end

ProfessionsData.SKILL_UNLOCK_BOOKS = {
    Cooking = {
        { reqSkill = 125, capFrom = 150, capTo = 225, itemID = 16072, name = "Expert Cookbook", vendorPrice = 10000 },
    },
    ["First Aid"] = {
        { reqSkill = 125, capFrom = 150, capTo = 225, itemID = 16084, name = "Expert First Aid - Under Wraps", vendorPrice = 10000 },
    },
}

local function insertSkillUnlockBookSteps(profName, currentSkill, targetSkill, house, steps, recipeShoppingList, totalRecipeCost)
    local books = ProfessionsData.SKILL_UNLOCK_BOOKS and ProfessionsData.SKILL_UNLOCK_BOOKS[profName]
    if not books then
        return totalRecipeCost
    end
    local charCap = ProfessionsData.GetCurrentCharSkillCap and ProfessionsData.GetCurrentCharSkillCap(profName) or nil
    for i = 1, #books do
        local bk = books[i]
        if currentSkill < bk.capFrom and targetSkill > bk.capFrom and (not charCap or charCap < bk.capTo) then
            local ownedBook = (ns.Inventory and ns.Inventory.GetTotalOwned and ns.Inventory.GetTotalOwned(bk.itemID)) or 0
            local vInfo = (ns.VendorItems and ns.VendorItems.GetVendorInfo) and ns.VendorItems.GetVendorInfo(string.lower(bk.name), bk.itemID) or nil
            local vendPrice = (vInfo and vInfo.price and vInfo.price > 0 and vInfo.price) or bk.vendorPrice or 10000
            local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(bk.itemID) or nil
            local ahQ, ahHouse = nil, house
            if ns.DB then
                if ns.DB.GetBestQuote then
                    ahQ, ahHouse = ns.DB.GetBestQuote(bk.itemID, house)
                elseif ns.DB.GetQuote then
                    ahQ = ns.DB.GetQuote(bk.itemID, house)
                end
            end
            local ahPrice = (ahQ and ahQ.p and ahQ.p > 0) and ahQ.p or nil
            local bookCost = (ownedBook > 0) and 0 or ((ahPrice and ahPrice < vendPrice) and ahPrice or vendPrice)
            totalRecipeCost = totalRecipeCost + bookCost
            local vendorNpc = closestV and closestV.npcName or nil
            local vendorZone = closestV and closestV.zoneName or nil
            local shopLbl = vendorNpc and (vendorZone and (vendorNpc .. ", " .. vendorZone) or vendorNpc) or "Vendor"
            local srcTag = (ahPrice and vendPrice) and "V/AH" or "V"
            if ownedBook == 0 then
                recipeShoppingList[#recipeShoppingList + 1] = {
                    itemID = bk.itemID,
                    name = bk.name,
                    shopLabel = shopLbl,
                    cost = bookCost,
                    srcTag = srcTag,
                }
            end
            local stepObj = {
                isUnlockBook = true,
                isRecipeStep = false,
                capTo = bk.capTo,
                startSkill = bk.capFrom,
                endSkill = bk.capFrom,
                recipe = bk.name,
                outputID = nil,
                primaryItemID = bk.itemID,
                craftsNeeded = 1,
                details = {},
                buyCost = 0,
                totalStepBuy = bookCost,
                grossCost = 0,
                needRecipeBuy = (ownedBook == 0),
                recipeCost = bookCost,
                recipeSrcTag = srcTag,
                recipeShop = shopLbl,
                recipeID = bk.itemID,
                recipeKnown = (ownedBook > 0),
                recipeInfo = {
                    scrollName = bk.name,
                    recipeID = bk.itemID,
                    vendorPrice = vendPrice,
                    vendorPriceEstimated = false,
                    vendorName = vendorNpc,
                    vendorZone = vendorZone,
                    ahPrice = ahPrice,
                    ahHouse = ahHouse or house,
                },
                resaleValue = 0,
                sellVia = "None",
                actTier = "LOW",
                netCost = bookCost,
                savedSelf = 0,
                savedAlts = 0,
                altSourcesSummary = "",
                known = true,
                fromLiveDB = false,
                alternatives = {},
            }
            local insIdx = #steps + 1
            for s = 1, #steps do
                if (steps[s].startSkill or 0) >= bk.capFrom then
                    insIdx = s
                    break
                end
            end
            table.insert(steps, insIdx, stepObj)
        end
    end
    return totalRecipeCost
end

local function buildStepAlternatives(allEvals, bestEval)
    if not allEvals or #allEvals <= 1 then
        return nil
    end
    local alts = {}
    for i = 1, #allEvals do
        local e = allEvals[i]
        if e and not e.liveBlocked and e.recipe ~= bestEval.recipe then
            alts[#alts + 1] = e
        end
    end
    if #alts == 0 then
        return nil
    end
    table.sort(alts, function(a, b)
        if a.netCost ~= b.netCost then
            return a.netCost < b.netCost
        end
        return (a.recipe or "") < (b.recipe or "")
    end)
    local out = {}
    local maxAlts = math.min(4, #alts)
    for i = 1, maxAlts do
        local e = alts[i]
        out[i] = {
            recipe = e.recipe,
            outputID = e.outputID,
            recipeID = e.recID,
            recipeKnown = e.recKnown,
            recipeSrcTag = e.recSrcTag,
            crafts = e.crafts,
            totalCost = (e.missingCost or 0) + (e.recCost or 0),
            resaleVal = e.resaleVal or 0,
            netCost = e.netCost or 0,
        }
    end
    return out
end

local function buildStepOptions(allEvals, bestEval, overlapStart, overlapEnd)
    if not allEvals or #allEvals == 0 then
        return {}
    end
    local opts = {}
    for i = 1, #allEvals do
        local e = allEvals[i]
        if e and (not e.liveBlocked or e == bestEval) then
            opts[#opts + 1] = e
        end
    end
    table.sort(opts, function(a, b)
        local aBest = (a == bestEval)
        local bBest = (b == bestEval)
        if aBest ~= bBest then
            return aBest
        end
        if (a.netCost or 0) ~= (b.netCost or 0) then
            return (a.netCost or 0) < (b.netCost or 0)
        end
        return (a.recipe or "") < (b.recipe or "")
    end)
    local out = {}
    local maxOpts = math.min(12, #opts)
    for i = 1, maxOpts do
        local e = opts[i]
        local dets = e.details or {}
        local needRec = (not e.recKnown) and (
            e.recSrcTag == "V" or e.recSrcTag == "AH" or e.recSrcTag == "V/AH"
            or (e.recipeSrc and (e.recipeSrc.type == "VENDOR" or e.recipeSrc.type == "AH"))
        )
        out[i] = {
            isRecipeStep = false,
            isBest = (e == bestEval),
            startSkill = overlapStart,
            endSkill = overlapEnd,
            effStart = e.effStart or overlapStart,
            effEnd = e.effEnd or overlapEnd,
            isPartialRange = (e.isPartialRange == true),
            reqSkill = e.reqSkill,
            spec = e.spec,
            recipe = e.recipe,
            outputID = e.outputID,
            craftsNeeded = e.crafts,
            details = dets,
            buyCost = e.missingCost or 0,
            totalStepBuy = (e.missingCost or 0) + (e.recCost or 0),
            grossCost = e.gross or 0,
            needRecipeBuy = needRec,
            recipeCost = e.recCost or 0,
            recipeSrcTag = e.recSrcTag,
            recipeShop = e.recShop,
            recipeID = e.recID,
            recipeKnown = e.recKnown,
            recipeInfo = e.recInfo,
            resaleValue = e.resaleVal or 0,
            sellVia = e.sellVia,
            actTier = e.actTier,
            netCost = e.netCost or 0,
            savedSelf = e.sSelf or 0,
            savedAlts = e.sAlts or 0,
            known = e.known,
            fromLiveDB = e.fromLiveDB,
            primaryItemID = e.outputID or e.recID or (dets[1] and dets[1].itemID),
        }
    end
    return out
end

local function resolveLiveOrStaticMats(liveRec, staticMats, crafts, brRatio, isPerCraft)
    local outMats = {}
    if liveRec and liveRec.mats and #liveRec.mats > 0 then
        for m = 1, #liveRec.mats do
            outMats[#outMats + 1] = { id = liveRec.mats[m].id, qty = math.max(1, liveRec.mats[m].qty * crafts) }
        end
        return outMats
    end
    for m = 1, #staticMats do
        local q = isPerCraft and (staticMats[m].qty * crafts) or math.ceil(staticMats[m].qty * brRatio)
        outMats[#outMats + 1] = { id = staticMats[m].id, qty = math.max(1, q) }
    end
    return outMats
end

local function buildPerCraftMats(liveRec, staticMats, staticCrafts, isPerCraft)
    if liveRec and liveRec.mats and #liveRec.mats > 0 then
        local out = {}
        for m = 1, #liveRec.mats do
            out[#out + 1] = { id = liveRec.mats[m].id, qty = math.max(1, liveRec.mats[m].qty) }
        end
        return out
    end
    local div = isPerCraft and 1 or math.max(1, staticCrafts or 1)
    local out = {}
    for m = 1, #staticMats do
        out[#out + 1] = { id = staticMats[m].id, qty = math.max(1, math.floor((staticMats[m].qty / div) + 0.5)) }
    end
    return out
end

local function scalePerCraftMats(perCraftMats, crafts)
    local out = {}
    for m = 1, #perCraftMats do
        out[#out + 1] = { id = perCraftMats[m].id, qty = math.max(1, perCraftMats[m].qty * crafts) }
    end
    return out
end

local function buildDynamicSegments(profName, currentSkill, targetSkill, house, pool, scrollByOut, scrollByName)
    if currentSkill >= targetSkill or not pool or #pool == 0 then
        return {}
    end

    for i = 1, #pool do
        local cand = pool[i]
        local _, unitGross, _, _, unitKnown = priceMatList(cand.perCraftMats, house, {})
        local recCost, _, _, _, recKnown = resolveRecipeAcquisition(
            cand.recipeSrc, cand.recipe, house, cand.sourceText, profName, cand.outputID, scrollByOut, scrollByName, true
        )
        local resale15 = resolveOutputResale(cand.outputID, cand.vendorSell, 15 * math.max(1, cand.yield or 1), house)
        local unitResale = (resale15 or 0) / 15
        local usableSpan = math.max(5, math.min(targetSkill, cand.yellowEnd) - math.max(currentSkill, cand.reqSkill))
        local amortRec = (recKnown or not recCost or recCost <= 0) and 0 or (recCost / usableSpan)
        cand._sliceKnown = (unitKnown == true)
        cand._sliceScore = ((unitGross - unitResale) * 1.15) + amortRec
        cand._poolOrder = i
    end

    local ptSet = { [currentSkill] = true, [targetSkill] = true }
    local nextGrid = math.floor(currentSkill / 5) * 5 + 5
    while nextGrid < targetSkill do
        ptSet[nextGrid] = true
        nextGrid = nextGrid + 5
    end
    local forceSplitAt = {}
    local books = ProfessionsData.SKILL_UNLOCK_BOOKS and ProfessionsData.SKILL_UNLOCK_BOOKS[profName]
    if books then
        for i = 1, #books do
            local cf = books[i] and books[i].capFrom
            if cf and cf > currentSkill and cf < targetSkill then
                ptSet[cf] = true
                forceSplitAt[cf] = true
            end
        end
    end

    local pts = {}
    for p in pairs(ptSet) do
        pts[#pts + 1] = p
    end
    table.sort(pts)

    local function pickBestForSlice(s, e, allowPartial)
        local best = nil
        local bestBlocked = false
        for i = 1, #pool do
            local cand = pool[i]
            local rangeOk = allowPartial
                and (cand.reqSkill < e and cand.yellowEnd > s)
                or (cand.reqSkill <= s and cand.yellowEnd >= e)
            if rangeOk then
                local blocked = isLiveBlockedForBracket(cand.liveRec, s, e)
                local better = false
                if not best then
                    better = true
                elseif blocked ~= bestBlocked then
                    better = not blocked
                elseif cand._sliceKnown ~= best._sliceKnown then
                    better = cand._sliceKnown
                elseif cand._sliceScore ~= best._sliceScore then
                    better = cand._sliceScore < best._sliceScore
                elseif (cand.fromLiveDB == true) ~= (best.fromLiveDB == true) then
                    better = (cand.fromLiveDB == true)
                elseif cand._poolOrder < best._poolOrder then
                    better = true
                end
                if better then
                    best = cand
                    bestBlocked = blocked
                end
            end
        end
        return best
    end

    local slices = {}
    for i = 1, #pts - 1 do
        local s = pts[i]
        local e = pts[i + 1]
        if e > s then
            local winner = pickBestForSlice(s, e, false) or pickBestForSlice(s, e, true)
            local wKey = winner and string.lower(winner.recipe) or "__NONE__"
            slices[#slices + 1] = {
                startSkill = s,
                endSkill = e,
                winnerKey = wKey,
            }
        end
    end

    local segments = {}
    for i = 1, #slices do
        local sl = slices[i]
        local prev = segments[#segments]
        if prev and prev.winnerKey == sl.winnerKey and not forceSplitAt[sl.startSkill] then
            prev.endSkill = sl.endSkill
        else
            segments[#segments + 1] = {
                startSkill = sl.startSkill,
                endSkill = sl.endSkill,
                winnerKey = sl.winnerKey,
            }
        end
    end
    return segments
end

function ProfessionsData.PlanProfession(profName, currentSkill, targetSkill, house)
    local brackets = ProfessionsData.BRACKETS[profName]
    if not brackets then
        return {
            profName = profName,
            steps = {},
            matsList = {},
            recipeShoppingList = {},
            altMailPlan = {},
            totalBuyCost = 0,
            totalGrossCost = 0,
            totalRecipeCost = 0,
            totalResaleValue = 0,
            totalNetCost = 0,
            savedBySelf = 0,
            savedByAlts = 0,
            shoppingList = {},
        }
    end

    currentSkill = math.max(1, math.floor(ns.SafeNumber(currentSkill, 1)))
    targetSkill = math.min(300, math.max(currentSkill, math.floor(ns.SafeNumber(targetSkill, 300))))
    house = house or (ns.HouseDetect and ns.HouseDetect.GetPreferredHouse()) or "A"

    local remainingPool = {}
    local steps = {}
    local shoppingMap = {}
    local matsMap = {}
    local recipeShoppingList = {}
    local seenRecipeBuy = {}
    local mailByAlt = {}
    local totalBuyCost = 0
    local totalGrossCost = 0
    local totalRecipeCost = 0
    local totalResaleValue = 0
    local savedBySelf = 0
    local savedByAlts = 0

    local liveRdb = getRecipeDB(profName, false)
    local liveByName = {}
    if liveRdb then
        for _, lr in pairs(liveRdb) do
            if lr and lr.recipe then
                local low = string.lower(lr.recipe)
                local existing = liveByName[low]
                if not existing
                    or (lr.trivialAt and not existing.trivialAt)
                    or (lr.difficulty and not existing.difficulty)
                    or ((lr.seenAtSkill or 0) > (existing.seenAtSkill or 0))
                then
                    liveByName[low] = lr
                end
            end
        end
    end
    local recipeDbCount = ProfessionsData.GetCapturedRecipeCount(profName)
    local goldList = (ProfessionsData.GOLD_RECIPES and ProfessionsData.GOLD_RECIPES[profName]) or {}
    local scrollByOut, scrollByName = buildLearnedScrollIndex(profName)

    local pool = {}
    local poolByName = {}
    local function addPoolCandidate(cand, preferOverride)
        if not cand or not cand.recipe or not cand.perCraftMats or #cand.perCraftMats == 0 then
            return
        end
        local key = string.lower(cand.recipe)
        local idx = poolByName[key]
        if idx then
            local prev = pool[idx]
            local minReq = math.min(prev.reqSkill or 1, cand.reqSkill or 1)
            local maxEnd = math.max(prev.yellowEnd or 300, cand.yellowEnd or 300)
            if preferOverride then
                cand.reqSkill = minReq
                cand.yellowEnd = maxEnd
                pool[idx] = cand
            else
                prev.reqSkill = minReq
                prev.yellowEnd = maxEnd
            end
        else
            pool[#pool + 1] = cand
            poolByName[key] = #pool
        end
    end

    for i = 1, #brackets do
        local b = brackets[i]
        if b.endSkill > currentSkill and b.startSkill < targetSkill then
            local bLive = liveByName[string.lower(b.recipe)]
            addPoolCandidate({
                recipe = b.recipe,
                outputID = b.outputID,
                yield = b.yield or 1,
                reqSkill = b.startSkill,
                yellowEnd = b.endSkill,
                vendorSell = b.vendorSell,
                recipeSrc = b.recipeSrc,
                perCraftMats = buildPerCraftMats(bLive, b.mats, b.crafts, false),
                liveRec = bLive,
                fromLiveDB = (bLive and bLive.mats and #bLive.mats > 0) and true or false,
            }, false)
            if b.alt and b.alt.mats and #b.alt.mats > 0 then
                local aLive = liveByName[string.lower(b.alt.recipe)]
                addPoolCandidate({
                    recipe = b.alt.recipe,
                    outputID = b.alt.outputID,
                    yield = b.alt.yield or 1,
                    reqSkill = b.alt.reqSkill or b.startSkill,
                    yellowEnd = b.alt.maxSkill or b.endSkill,
                    vendorSell = b.alt.vendorSell,
                    recipeSrc = b.alt.recipeSrc,
                    perCraftMats = buildPerCraftMats(aLive, b.alt.mats, b.alt.crafts or b.crafts, false),
                    liveRec = aLive,
                    fromLiveDB = (aLive and aLive.mats and #aLive.mats > 0) and true or false,
                }, false)
            end
        end
    end

    for g = 1, #goldList do
        local gr = goldList[g]
        local gReq = gr.reqSkill or 1
        local gMax = gr.maxSkill or (gReq + 25)
        if gReq < targetSkill and gMax > currentSkill and gr.mats and #gr.mats > 0 and not isCooldownRecipe(gr.recipe, gr) then
            local gLive = gr.recipe and liveByName[string.lower(gr.recipe)] or nil
            addPoolCandidate({
                recipe = gr.recipe,
                outputID = gr.outputID,
                yield = gr.yield or 1,
                reqSkill = gReq,
                yellowEnd = gMax,
                vendorSell = nil,
                recipeSrc = gr.recipeSrc,
                perCraftMats = buildPerCraftMats(gLive, gr.mats, 1, true),
                liveRec = gLive,
                fromLiveDB = (gLive and gLive.mats and #gLive.mats > 0) and true or false,
            }, false)
        end
    end

    if liveRdb then
        local cMap = curatedByName[profName]
        for _, lr in pairs(liveRdb) do
            local low = lr.recipe and string.lower(lr.recipe) or nil
            local curated = (low and cMap) and cMap[low] or nil
            local trHit = lookupTrainerRecipe(profName, lr.recipe)
            local sc = (lr.outputID and scrollByOut[lr.outputID]) or (low and scrollByName[low]) or nil
            local reqS = (curated and curated.reqSkill) or lr.reqSkill or (sc and sc.reqSkill and sc.reqSkill > 0 and sc.reqSkill) or (trHit and trHit.reqSkill) or nil
            local trCost = lr.trainerCost or (trHit and trHit.cost) or nil
            local diff = normalizeDifficulty(lr.difficulty, lr.relativeDifficulty, lr.numSkillUps, lr.learned)
            local yellowCap = reqS and ((curated and curated.maxSkill) or (lr.trivialAt and math.max(reqS + 10, lr.trivialAt - 15)) or (reqS + 25)) or 0
            local diffAllows = false
            if lr.learned == true then
                diffAllows = (diff == "optimal" or diff == "medium")
            else
                diffAllows = ((lr.reqVerified == true or trCost ~= nil or (sc and sc.reqSkill and sc.reqSkill > 0)) and diff ~= "trivial" and diff ~= "easy")
            end
            local estAllowed = (not lr.reqEstimated) or (diff == "optimal" and lr.seenAtSkill ~= nil)
            local hasScrollSource = (sc and sc.recipeID and sc.recipeID > 0 and isScrollObtainable(sc.recipeID, lr.recipe, house)) and true or false
            local skillVerified = (lr.learned == true or lr.reqVerified == true or trCost ~= nil or curated ~= nil or (sc and sc.reqSkill and sc.reqSkill > 0))
            local sourceKnown = (lr.learned == true or trCost ~= nil or (curated and curated.recipeSrc ~= nil) or hasScrollSource)
            if diffAllows and estAllowed
                and not isCooldownRecipe(lr.recipe, lr) and not (curated and isCooldownRecipe(lr.recipe, curated))
                and reqS and reqS > 0 and skillVerified and sourceKnown
                and reqS < targetSkill and yellowCap > currentSkill
                and lr.mats and #lr.mats > 0
            then
                addPoolCandidate({
                    recipe = lr.recipe,
                    outputID = lr.outputID,
                    yield = lr.yield or 1,
                    reqSkill = reqS,
                    yellowEnd = yellowCap,
                    vendorSell = nil,
                    recipeSrc = (curated and curated.recipeSrc)
                        or (trCost and { type = "TRAINER", cost = trCost })
                        or (sc and sc.recipeID and { type = "AH", recipeID = sc.recipeID })
                        or { type = "TRAINER", cost = 0 },
                    sourceText = lr.sourceText,
                    perCraftMats = buildPerCraftMats(lr, lr.mats, 1, true),
                    liveRec = lr,
                    fromLiveDB = true,
                }, true)
            end
        end
    end

    appendLearnedScrollCandidates(addPoolCandidate, profName, house, currentSkill, targetSkill, nil, liveByName)

    local segments = buildDynamicSegments(profName, currentSkill, targetSkill, house, pool, scrollByOut, scrollByName)

    for i = 1, #segments do
        local seg = segments[i]
        local overlapStart = seg.startSkill
        local overlapEnd = seg.endSkill
        if overlapEnd > overlapStart then
            local dynCrafts = math.max(1, math.ceil((overlapEnd - overlapStart) * 1.15))
            local poolBefore = clonePool(remainingPool)
            local allEvals = {}
            local bestEval = nil
            local segSpan = overlapEnd - overlapStart

            local function evalSegCandidate(cand, effStart, effEnd, blocked)
                local effCrafts = (effStart == overlapStart and effEnd == overlapEnd)
                    and dynCrafts
                    or math.max(1, math.ceil((effEnd - effStart) * 1.15))
                local isPartial = (effStart > overlapStart or effEnd < overlapEnd)
                local cPool = clonePool(poolBefore)
                local scaledMats = scalePerCraftMats(cand.perCraftMats, effCrafts)
                local gross, missingCost, sSelf, sAlts, known, details = priceMatList(scaledMats, house, cPool)
                local recCost, recSrcTag, recShop, recID, recKnown, recInfo = resolveRecipeAcquisition(cand.recipeSrc, cand.recipe, house, cand.sourceText, profName, cand.outputID, scrollByOut, scrollByName, true)
                local recSpec = cand.spec or (ProfessionsData.DetectRecipeSpec and ProfessionsData.DetectRecipeSpec(profName, cand.recipe, cand.sourceText)) or nil
                if recInfo then
                    recInfo.reqSkill = recInfo.reqSkill or cand.reqSkill
                    recInfo.spec = recInfo.spec or recSpec
                end
                local outUnits = effCrafts * math.max(1, cand.yield or 1)
                local resaleVal, sellVia, actTier = resolveOutputResale(cand.outputID, cand.vendorSell, outUnits, house)
                local netCost = missingCost + recCost - resaleVal

                local evalObj = {
                    gross = gross,
                    missingCost = missingCost,
                    sSelf = sSelf,
                    sAlts = sAlts,
                    known = known,
                    details = details,
                    recCost = recCost,
                    recSrcTag = recSrcTag,
                    recShop = recShop,
                    recID = recID,
                    recKnown = recKnown,
                    recInfo = recInfo,
                    resaleVal = resaleVal,
                    sellVia = sellVia,
                    actTier = actTier,
                    netCost = netCost,
                    poolAfter = cPool,
                    recipe = cand.recipe,
                    outputID = cand.outputID,
                    recipeSrc = cand.recipeSrc,
                    crafts = effCrafts,
                    effStart = effStart,
                    effEnd = effEnd,
                    isPartialRange = isPartial,
                    reqSkill = cand.reqSkill,
                    spec = recSpec,
                    fromLiveDB = cand.fromLiveDB,
                    liveBlocked = blocked,
                }
                allEvals[#allEvals + 1] = evalObj

                local better = false
                if not bestEval then
                    better = true
                elseif evalObj.liveBlocked ~= bestEval.liveBlocked then
                    better = not evalObj.liveBlocked
                elseif evalObj.isPartialRange ~= bestEval.isPartialRange then
                    better = not evalObj.isPartialRange
                elseif evalObj.known ~= bestEval.known then
                    better = evalObj.known
                elseif evalObj.netCost ~= bestEval.netCost then
                    better = evalObj.netCost < bestEval.netCost
                elseif evalObj.fromLiveDB and not bestEval.fromLiveDB then
                    better = true
                end

                if better then
                    bestEval = evalObj
                end
            end

            local minOverlap = (segSpan >= 10) and 5 or math.min(5, segSpan)
            for p = 1, #pool do
                local cand = pool[p]
                if cand.reqSkill <= (overlapEnd - minOverlap) and cand.yellowEnd >= (overlapStart + minOverlap) then
                    local effStart = math.max(overlapStart, cand.reqSkill)
                    local effEnd = math.min(overlapEnd, cand.yellowEnd)
                    local blocked = isLiveBlockedForBracket(cand.liveRec, effStart, effEnd)
                    if not blocked then
                        evalSegCandidate(cand, effStart, effEnd, false)
                    end
                end
            end
            if not bestEval then
                for p = 1, #pool do
                    local cand = pool[p]
                    if cand.reqSkill < overlapEnd and cand.yellowEnd > overlapStart then
                        local effStart = math.max(overlapStart, cand.reqSkill)
                        local effEnd = math.min(overlapEnd, cand.yellowEnd)
                        evalSegCandidate(cand, effStart, effEnd, isLiveBlockedForBracket(cand.liveRec, effStart, effEnd))
                    end
                end
            end

            if bestEval then

            local gross = bestEval.gross
            local missingCost = bestEval.missingCost
            local sSelf = bestEval.sSelf
            local sAlts = bestEval.sAlts
            local known = bestEval.known
            local details = bestEval.details
            local recCost = bestEval.recCost
            local recSrcTag = bestEval.recSrcTag
            local recShop = bestEval.recShop
            local recID = bestEval.recID
            local recKnown = bestEval.recKnown
            local recInfo = bestEval.recInfo
            local resaleVal = bestEval.resaleVal
            local sellVia = bestEval.sellVia
            local actTier = bestEval.actTier
            local chosenRecipe = bestEval.recipe
            local chosenOutput = bestEval.outputID
            local chosenRecSrc = bestEval.recipeSrc
            local chosenCrafts = bestEval.crafts
            local chosenFromLive = bestEval.fromLiveDB
            remainingPool = bestEval.poolAfter

            totalBuyCost = totalBuyCost + missingCost
            totalGrossCost = totalGrossCost + gross
            totalRecipeCost = totalRecipeCost + recCost
            totalResaleValue = totalResaleValue + resaleVal
            savedBySelf = savedBySelf + sSelf
            savedByAlts = savedByAlts + sAlts

            local needRecipeBuy = (not recKnown) and (
                recSrcTag == "V" or recSrcTag == "AH" or recSrcTag == "V/AH"
                or (chosenRecSrc and (chosenRecSrc.type == "VENDOR" or chosenRecSrc.type == "AH"))
            )
            if needRecipeBuy then
                if not seenRecipeBuy[chosenRecipe] then
                    seenRecipeBuy[chosenRecipe] = true
                    recipeShoppingList[#recipeShoppingList + 1] = {
                        itemID = recID,
                        name = chosenRecipe,
                        shopLabel = recShop,
                        cost = recCost,
                        srcTag = recSrcTag,
                    }
                end
            end

            local stepAltNames = {}
            local stepAltSeen = {}

            for d = 1, #details do
                local det = details[d]
                local mm = matsMap[det.itemID]
                if not mm then
                    mm = {
                        itemID = det.itemID,
                        name = det.name,
                        totalNeeded = 0,
                        usedSelf = 0,
                        usedAlts = 0,
                        altPullMap = {},
                        altPulls = {},
                        oppQty = det.oppQty or 0,
                        oppAlts = det.oppAlts or {},
                        toBuy = 0,
                        unitPrice = det.unitPrice,
                        source = det.source,
                        buyCost = 0,
                    }
                    matsMap[det.itemID] = mm
                end
                mm.totalNeeded = mm.totalNeeded + det.qty
                mm.usedSelf = mm.usedSelf + det.usedSelf
                mm.usedAlts = mm.usedAlts + det.usedAlts
                mm.toBuy = mm.toBuy + det.toBuy
                if det.unitPrice then
                    mm.buyCost = mm.buyCost + (det.unitPrice * det.toBuy)
                end

                for p = 1, #det.altPulls do
                    local pull = det.altPulls[p]
                    if not stepAltSeen[pull.shortName] then
                        stepAltSeen[pull.shortName] = true
                        stepAltNames[#stepAltNames + 1] = pull.shortName
                    end

                    local existingPull = mm.altPullMap[pull.char]
                    if not existingPull then
                        existingPull = { char = pull.char, shortName = pull.shortName, qty = 0, loc = pull.loc }
                        mm.altPullMap[pull.char] = existingPull
                        mm.altPulls[#mm.altPulls + 1] = existingPull
                    end
                    existingPull.qty = existingPull.qty + pull.qty

                    local altRec = mailByAlt[pull.char]
                    if not altRec then
                        altRec = { char = pull.char, shortName = pull.shortName, itemMap = {}, items = {}, totalValue = 0 }
                        mailByAlt[pull.char] = altRec
                    end
                    local altItem = altRec.itemMap[det.itemID]
                    if not altItem then
                        altItem = { itemID = det.itemID, name = det.name, qty = 0, loc = pull.loc }
                        altRec.itemMap[det.itemID] = altItem
                        altRec.items[#altRec.items + 1] = altItem
                    end
                    altItem.qty = altItem.qty + pull.qty
                    if det.unitPrice then
                        altRec.totalValue = altRec.totalValue + (det.unitPrice * pull.qty)
                    end
                end

                if det.toBuy > 0 then
                    if not shoppingMap[det.itemID] then
                        shoppingMap[det.itemID] = {
                            itemID = det.itemID,
                            name = det.name,
                            qty = 0,
                            unitPrice = det.unitPrice,
                        }
                    end
                    shoppingMap[det.itemID].qty = shoppingMap[det.itemID].qty + det.toBuy
                end
            end

            steps[#steps + 1] = {
                isRecipeStep = false,
                startSkill = overlapStart,
                endSkill = overlapEnd,
                recipe = chosenRecipe,
                outputID = chosenOutput,
                craftsNeeded = chosenCrafts,
                details = details,
                buyCost = missingCost,
                totalStepBuy = missingCost + recCost,
                grossCost = gross,
                needRecipeBuy = needRecipeBuy,
                recipeCost = recCost,
                recipeSrcTag = recSrcTag,
                recipeShop = recShop,
                recipeID = recID,
                recipeKnown = recKnown,
                recipeInfo = recInfo,
                resaleValue = resaleVal,
                sellVia = sellVia,
                actTier = actTier,
                netCost = missingCost + recCost - resaleVal,
                savedSelf = sSelf,
                savedAlts = sAlts,
                altSourcesSummary = table.concat(stepAltNames, ","),
                known = known,
                fromLiveDB = chosenFromLive,
                alternatives = buildStepAlternatives(allEvals, bestEval),
                options = buildStepOptions(allEvals, bestEval, overlapStart, overlapEnd),
                primaryItemID = chosenOutput or recID or (details[1] and details[1].itemID),
            }
            end
        end
    end

    totalRecipeCost = insertSkillUnlockBookSteps(profName, currentSkill, targetSkill, house, steps, recipeShoppingList, totalRecipeCost)

    local matsList = {}
    for _, mm in pairs(matsMap) do
        matsList[#matsList + 1] = mm
    end
    table.sort(matsList, function(a, b)
        if (a.toBuy > 0) ~= (b.toBuy > 0) then
            return a.toBuy > 0
        end
        if (a.usedAlts > 0) ~= (b.usedAlts > 0) then
            return a.usedAlts > 0
        end
        return (a.name or "") < (b.name or "")
    end)

    local altMailPlan = {}
    for _, altRec in pairs(mailByAlt) do
        table.sort(altRec.items, function(x, y)
            return x.qty > y.qty
        end)
        altMailPlan[#altMailPlan + 1] = altRec
    end
    table.sort(altMailPlan, function(a, b)
        return a.totalValue > b.totalValue
    end)

    local shoppingList = {}
    for _, item in pairs(shoppingMap) do
        shoppingList[#shoppingList + 1] = item
    end
    table.sort(shoppingList, function(a, b)
        return (a.name or "") < (b.name or "")
    end)

    local totalNetCost = totalBuyCost + totalRecipeCost - totalResaleValue

    return {
        profName = profName,
        currentSkill = currentSkill,
        targetSkill = targetSkill,
        house = house,
        steps = steps,
        matsList = matsList,
        recipeShoppingList = recipeShoppingList,
        altMailPlan = altMailPlan,
        totalBuyCost = totalBuyCost,
        totalGrossCost = totalGrossCost,
        totalRecipeCost = totalRecipeCost,
        totalResaleValue = totalResaleValue,
        totalNetCost = totalNetCost,
        savedBySelf = savedBySelf,
        savedByAlts = savedByAlts,
        shoppingList = shoppingList,
        recipeDbCount = recipeDbCount,
    }
end

function ProfessionsData.EvaluateGoldFarm(profName, house, currentSkill, targetSkill, specFilter)
    local recipes = {}
    local seenOut = {}
    local seenName = {}

    local function pushRecipe(spec)
        if not spec or not spec.outputID or spec.outputID <= 0 or not spec.mats or #spec.mats == 0 then
            return
        end
        local low = spec.recipe and string.lower(spec.recipe) or nil
        if seenOut[spec.outputID] or (low and seenName[low]) then
            return
        end
        recipes[#recipes + 1] = spec
        seenOut[spec.outputID] = true
        if low then
            seenName[low] = true
        end
    end

    local learnedScrolls = ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes
    local scrollByOut = {}
    local scrollByName = {}
    if type(learnedScrolls) == "table" then
        for recItemID, lr in pairs(learnedScrolls) do
            if type(recItemID) == "number" and lr and lr.prof == profName then
                local scEntry = { recipeID = recItemID, reqSkill = lr.reqSkill, spec = lr.spec }
                if lr.outputID and lr.outputID > 0 and not scrollByOut[lr.outputID] then
                    scrollByOut[lr.outputID] = scEntry
                end
                if lr.outputName and lr.outputName ~= "" then
                    local oLow = string.lower(lr.outputName)
                    if not scrollByName[oLow] then
                        scrollByName[oLow] = scEntry
                    end
                end
                if lr.recipe and lr.recipe ~= "" then
                    local stripped = string.gsub(lr.recipe, "^[A-Za-z ]+:%s*", "")
                    local sLow = string.lower(stripped)
                    if sLow ~= "" and not scrollByName[sLow] then
                        scrollByName[sLow] = scEntry
                    end
                end
            end
        end
    end

    -- 1. Live scanned profession book takes highest priority (always authoritative reagents)
    local liveRdb = getRecipeDB(profName, false)
    local cMap = curatedByName[profName]
    if liveRdb then
        for _, lr in pairs(liveRdb) do
            if lr and lr.outputID and lr.outputID > 0 and lr.mats and #lr.mats > 0 then
                local low = lr.recipe and string.lower(lr.recipe) or nil
                local cur = (low and cMap) and cMap[low] or nil
                local sc = (lr.outputID and scrollByOut[lr.outputID]) or (low and scrollByName[low]) or nil
                local reqS = (lr.reqSkill and lr.reqSkill > 0 and lr.reqSkill)
                    or (cur and cur.reqSkill)
                    or (sc and sc.reqSkill and sc.reqSkill > 0 and sc.reqSkill)
                    or nil
                local cd = (cur and cur.cooldown) or lr.cooldown or (isCooldownRecipe(lr.recipe, lr) and "CD" or nil)
                pushRecipe({
                    reqSkill = reqS,
                    recipe = lr.recipe or (cur and cur.recipe) or ("Item #" .. tostring(lr.outputID)),
                    outputID = lr.outputID,
                    yield = lr.yield or (cur and cur.yield) or 1,
                    mats = lr.mats,
                    recipeSrc = (cur and cur.recipeSrc)
                        or (lr.trainerCost and { type = "TRAINER", cost = lr.trainerCost })
                        or (sc and sc.recipeID and { type = "AH", recipeID = sc.recipeID })
                        or nil,
                    sourceText = lr.sourceText,
                    spec = lr.spec or (sc and sc.spec) or ProfessionsData.DetectRecipeSpec(profName, lr.recipe, lr.sourceText),
                    cooldown = cd,
                    fromLiveDB = true,
                    knownFromLive = (lr.learned == true),
                })
            end
        end
    end

    -- 2. Curated GOLD_RECIPES fallback (for unlearned / unvisited professions)
    local baseRecipes = ProfessionsData.GOLD_RECIPES and ProfessionsData.GOLD_RECIPES[profName] or {}
    for i = 1, #baseRecipes do
        local br = baseRecipes[i]
        local cd = br.cooldown or (isCooldownRecipe(br.recipe, br) and "CD" or nil)
        pushRecipe({
            reqSkill = br.reqSkill or 1,
            recipe = br.recipe,
            outputID = br.outputID,
            yield = br.yield or 1,
            mats = br.mats,
            recipeSrc = br.recipeSrc,
            spec = br.spec or ProfessionsData.DetectRecipeSpec(profName, br.recipe),
            cooldown = cd,
            fromLiveDB = false,
        })
    end

    -- 3. Leveling BRACKETS craftables not already in live/GOLD_RECIPES
    local bracketList = ProfessionsData.BRACKETS and ProfessionsData.BRACKETS[profName] or {}
    for i = 1, #bracketList do
        local b = bracketList[i]
        local crafts = math.max(1, b.crafts or 1)
        if b.outputID and b.outputID > 0 and b.mats and #b.mats > 0 then
            local perMats = {}
            for m = 1, #b.mats do
                perMats[#perMats + 1] = {
                    id = b.mats[m].id,
                    qty = math.max(1, math.floor((b.mats[m].qty / crafts) + 0.5)),
                }
            end
            pushRecipe({
                reqSkill = b.startSkill or 1,
                recipe = b.recipe,
                outputID = b.outputID,
                yield = b.yield or 1,
                mats = perMats,
                recipeSrc = b.recipeSrc,
                spec = b.spec or ProfessionsData.DetectRecipeSpec(profName, b.recipe),
                cooldown = isCooldownRecipe(b.recipe, b) and "CD" or nil,
                fromLiveDB = false,
            })
        end
        if b.alt and b.alt.outputID and b.alt.outputID > 0 and b.alt.mats and #b.alt.mats > 0 then
            local altCrafts = math.max(1, b.alt.crafts or crafts)
            local altMats = {}
            for m = 1, #b.alt.mats do
                altMats[#altMats + 1] = {
                    id = b.alt.mats[m].id,
                    qty = math.max(1, math.floor((b.alt.mats[m].qty / altCrafts) + 0.5)),
                }
            end
            pushRecipe({
                reqSkill = b.alt.reqSkill or b.startSkill or 1,
                recipe = b.alt.recipe,
                outputID = b.alt.outputID,
                yield = b.alt.yield or 1,
                mats = altMats,
                recipeSrc = b.alt.recipeSrc,
                spec = b.alt.spec or ProfessionsData.DetectRecipeSpec(profName, b.alt.recipe),
                cooldown = isCooldownRecipe(b.alt.recipe, b.alt) and "CD" or nil,
                fromLiveDB = false,
            })
        end
    end

    -- 4. Recipe scrolls/patterns/plans/schematics scanned from tooltips on AH/vendors/bags
    if learnedScrolls and ns.Compat and ns.Compat.ResolveItemIDByName then
        for recItemID, lr in pairs(learnedScrolls) do
            if type(recItemID) == "number" and lr and not lr.isBoP and lr.prof == profName and lr.reagents and #lr.reagents > 0 then
                local outID = lr.outputID or (lr.outputName and ns.Compat.ResolveItemIDByName(lr.outputName)) or nil
                if outID and outID > 0 and not seenOut[outID] then
                    local rMats = {}
                    local allResolved = true
                    for m = 1, #lr.reagents do
                        local rg = lr.reagents[m]
                        local mid = rg.name and ns.Compat.ResolveItemIDByName(rg.name) or nil
                        if mid and mid > 0 then
                            rMats[#rMats + 1] = { id = mid, qty = math.max(1, rg.qty or 1) }
                        else
                            allResolved = false
                            break
                        end
                    end
                    if allResolved and #rMats > 0 then
                        local outNm = lr.outputName or ns.Compat.GetItemName(outID)
                        pushRecipe({
                            reqSkill = (lr.reqSkill and lr.reqSkill > 0) and lr.reqSkill or nil,
                            recipe = outNm,
                            outputID = outID,
                            yield = 1,
                            mats = rMats,
                            recipeSrc = { type = "AH", recipeID = recItemID },
                            spec = lr.spec or ProfessionsData.DetectRecipeSpec(profName, outNm),
                            fromLiveDB = false,
                        })
                    end
                end
            end
        end
    end

    house = house or (ns.HouseDetect and ns.HouseDetect.GetPreferredHouse()) or "A"
    currentSkill = math.max(1, math.floor(ns.SafeNumber(currentSkill, 1)))
    targetSkill = math.min(300, math.max(currentSkill, math.floor(ns.SafeNumber(targetSkill, 300))))
    local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[house]) or 0.05

    local out = {}
    local specStats = {}
    for i = 1, #recipes do
        local r = recipes[i]
        if not r.reqSkill or r.reqSkill <= targetSkill then
            local craftCost = 0
            local allMatsPriced = true
            local matsDetail = {}
            for m = 1, #(r.mats or {}) do
                local mat = r.mats[m]
                local matName = ns.Compat.GetItemName(mat.id)
                local p, matSrc = resolveMatPrice(mat.id, matName, house)
                local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(mat.id) or 0
                local lineCost = nil
                if p and p > 0 then
                    lineCost = p * mat.qty
                    craftCost = craftCost + lineCost
                else
                    allMatsPriced = false
                end
                matsDetail[#matsDetail + 1] = {
                    itemID = mat.id,
                    name = matName,
                    qty = mat.qty,
                    unitPrice = p,
                    lineCost = lineCost,
                    source = matSrc,
                    owned = owned,
                }
            end

            local q, sellHouse = nil, house
            if r.outputID and ns.DB then
                if ns.DB.GetSellQuote then
                    q, sellHouse = ns.DB.GetSellQuote(r.outputID, house)
                elseif ns.DB.GetQuote then
                    q = ns.DB.GetQuote(r.outputID, house)
                end
            end
            sellHouse = sellHouse or house
            local sellFee = (ns.HOUSE_FEE and ns.HOUSE_FEE[sellHouse]) or fee
            local ahSell = (q and q.p and q.p > 0) and (q.p * (r.yield or 1)) or 0
            local netSell = math.floor(ahSell * (1 - sellFee))
            local recCost, recTag, recShop, recID, alreadyKnown, recInfo = resolveRecipeAcquisition(r.recipeSrc, r.recipe, house, r.sourceText, profName, r.outputID, scrollByOut, scrollByName, true)
            local rSpecHint = r.spec or ProfessionsData.DetectRecipeSpec(profName, r.recipe, r.sourceText)
            if recInfo then
                recInfo.reqSkill = recInfo.reqSkill or r.reqSkill
                recInfo.spec = recInfo.spec or rSpecHint
            end
            if r.knownFromLive == true then
                alreadyKnown = true
                recCost = 0
                recTag = "KNOWN"
            end
            local actScore, actTier = 0, "LOW"
            if r.outputID and ns.Pricing and ns.Pricing.ComputeVelocity then
                actScore, actTier = ns.Pricing.ComputeVelocity(r.outputID, sellHouse)
            end

            if allMatsPriced and ahSell > 0 then
                local profit = netSell - craftCost
                local rSpec = r.spec or ProfessionsData.DetectRecipeSpec(profName, r.recipe, r.sourceText)
                if rSpec and profit > 0 then
                    specStats[rSpec] = (specStats[rSpec] or 0) + 1
                end
                local specOk = true
                if specFilter == "GENERAL" then
                    specOk = (rSpec == nil)
                elseif specFilter and specFilter ~= "ALL" then
                    specOk = (rSpec == specFilter)
                end
                if specOk then
                    local roi = (craftCost > 0) and (profit / craftCost) or 0
                    local breakEven = (not alreadyKnown and recCost > 0 and profit > 0) and math.ceil(recCost / profit) or nil
                    local sortScore
                    if profit > 0 then
                        sortScore = profit * (0.25 + actScore / 100)
                    else
                        sortScore = profit
                    end
                    out[#out + 1] = {
                        recipe = r.recipe,
                        reqSkill = r.reqSkill,
                        outputID = r.outputID,
                        yield = r.yield or 1,
                        house = house,
                        sellHouse = sellHouse,
                        matsDetail = matsDetail,
                        craftCost = craftCost,
                        ahSell = ahSell,
                        netSell = netSell,
                        profit = profit,
                        roi = roi,
                        actScore = actScore,
                        actTier = actTier,
                        recipeID = recID,
                        recipeCost = recCost,
                        recipeTag = recTag,
                        recipeShop = recShop,
                        recipeInfo = recInfo,
                        spec = rSpec,
                        alreadyKnown = alreadyKnown,
                        cooldown = r.cooldown,
                        breakEvenCrafts = breakEven,
                        sortScore = sortScore,
                    }
                end
            end
        end
    end

    table.sort(out, function(a, b)
        if a.sortScore ~= b.sortScore then
            return a.sortScore > b.sortScore
        end
        return a.recipe < b.recipe
    end)
    return out, specStats
end

function ProfessionsData.CompareAllProfessions(house, targetSkill)
    house = house or (ns.HouseDetect and ns.HouseDetect.GetPreferredHouse()) or "A"
    targetSkill = math.min(300, math.max(1, math.floor(ns.SafeNumber(targetSkill, 300))))
    local rows = {}
    for i = 1, #ProfessionsData.NAMES do
        local name = ProfessionsData.NAMES[i]
        local liveSkill = ProfessionsData.GetCurrentCharSkill(name)
        local cur = liveSkill or 1
        local plan = ProfessionsData.PlanProfession(name, cur, targetSkill, house)
        local gross = math.max(0, (plan.totalGrossCost or 0) + (plan.totalRecipeCost or 0))
        local saved = (plan.savedBySelf or 0) + (plan.savedByAlts or 0)
        local readyPct = (gross > 0) and math.min(100, math.floor((saved / gross) * 100)) or ((plan.totalBuyCost == 0 and #plan.steps > 0) and 100 or 0)
        rows[#rows + 1] = {
            profIndex = i,
            profName = name,
            isLearned = (liveSkill ~= nil and liveSkill > 0),
            curSkill = cur,
            targetSkill = targetSkill,
            totalGrossCost = gross,
            totalRecipeCost = plan.totalRecipeCost or 0,
            totalResaleValue = plan.totalResaleValue or 0,
            totalNetCost = plan.totalNetCost or plan.totalBuyCost or 0,
            savedBySelf = plan.savedBySelf or 0,
            savedByAlts = plan.savedByAlts or 0,
            totalBuyCost = plan.totalBuyCost or 0,
            altCharCount = #(plan.altMailPlan or {}),
            altMailPlan = plan.altMailPlan or {},
            matsCount = #(plan.matsList or {}),
            recipeCount = #(plan.recipeShoppingList or {}),
            stepsCount = #(plan.steps or {}),
            readyPct = readyPct,
        }
    end
    table.sort(rows, function(a, b)
        if a.totalNetCost ~= b.totalNetCost then
            return a.totalNetCost < b.totalNetCost
        end
        return a.totalBuyCost < b.totalBuyCost
    end)
    return rows
end

ProfessionsData.BUILTIN_SPELL_IDS = {
    Alchemy = { 2329, 2331, 2332, 2333, 2334, 2335, 2365, 3170, 3171, 3172, 3173, 3174, 3175, 3176, 3177, 3188, 3230, 3448, 3449, 3450, 3451, 3452, 3453, 3454, 4508, 4942, 6617, 6618, 6624, 7179, 7183, 7255, 7256, 7257, 7258, 7259, 7836, 7837, 7841, 7845, 8240, 11447, 11448, 11449, 11450, 11451, 11452, 11453, 11456, 11458, 11459, 11460, 11461, 11464, 11465, 11466, 11467, 11468, 11472, 11473, 11476, 11477, 11478, 11479, 11480, 12609, 15833, 17187, 17551, 17552, 17553, 17554, 17555, 17557, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 17570, 17571, 17572, 17573, 17574, 17575, 17576, 17577, 17578, 17579, 17580, 17632, 17634, 17635, 17636, 17637, 17638, 21923, 22430, 22732, 22808, 24266, 24365, 24366, 24367, 24368, 25146, 26277, 426607, 435969, 435971, 439960, 446226, 446851, 448085, 1213544, 1213546, 1213548, 1213552, 1213559, 1213563, 1213565, 1213571, 1230564, 1231583, 1244421, 1244645, 1244646, 1244647, 1244648, 1245246, 1245250, 1249630, 1249631, 1249632, 1249633, 1250775, 1250776, 1250777, 1250778, 1250779, 1250780, 1250781, 1250782, 1250783, 1250784, 1250785, 1250786, 1250787, 1250788, 1250789, 1250790, 1250791, 1250792, 1250793, 1250794, 1250795, 1250796, 1250797, 1250798, 1250799, 1250800, 1250801, 1250802, 1251729, 1251730, 1251731, 1251732, 1251733, 1251734, 1251735, 1251736, 1251737, 1251738, 1251739, 1251740, 1251741, 1251742, 1251743, 1251744, 1251745, 1251747, 1251748, 1251749, 1251751, 1251752, 1251753, 1263005, 1263078, 1293559, 1293560, 1293561, 1293562, 1317279 },
    Blacksmithing = { 2660, 2661, 2662, 2663, 2664, 2665, 2666, 2667, 2668, 2670, 2671, 2672, 2673, 2674, 2675, 2737, 2738, 2739, 2740, 2741, 2742, 3115, 3116, 3117, 3292, 3293, 3294, 3295, 3296, 3297, 3319, 3320, 3321, 3323, 3324, 3325, 3326, 3328, 3330, 3331, 3333, 3334, 3336, 3337, 3491, 3492, 3493, 3494, 3495, 3496, 3497, 3498, 3500, 3501, 3502, 3503, 3504, 3505, 3506, 3507, 3508, 3511, 3513, 3515, 6517, 6518, 7221, 7222, 7223, 7224, 7408, 7817, 7818, 8366, 8367, 8368, 8768, 8880, 9811, 9813, 9814, 9818, 9820, 9916, 9918, 9920, 9921, 9926, 9928, 9931, 9933, 9935, 9937, 9939, 9942, 9945, 9950, 9952, 9954, 9957, 9959, 9961, 9964, 9966, 9968, 9970, 9972, 9974, 9979, 9980, 9983, 9985, 9986, 9987, 9993, 9995, 9997, 10001, 10003, 10005, 10007, 10009, 10011, 10013, 10015, 11454, 11643, 12259, 12260, 14379, 14380, 15292, 15293, 15294, 15295, 15296, 15972, 15973, 16639, 16640, 16641, 16642, 16643, 16644, 16645, 16646, 16647, 16648, 16649, 16651, 16652, 16653, 16654, 16655, 16656, 16657, 16658, 16659, 16660, 16662, 16663, 16664, 16665, 16667, 16724, 16725, 16726, 16729, 16730, 16731, 16732, 16741, 16742, 16744, 16745, 16960, 16965, 16967, 16969, 16970, 16971, 16973, 16978, 16980, 16983, 16984, 16985, 16986, 16987, 16988, 16990, 16991, 16992, 16993, 16994, 16995, 19666, 19667, 19668, 19669, 20201, 20872, 20873, 20874, 20876, 20890, 20897, 21161, 21913, 22757, 23632, 23633, 23636, 23637, 23638, 23639, 23650, 23652, 23653, 24136, 24137, 24138, 24139, 24140, 24141, 24399, 24912, 24913, 24914, 27585, 27586, 27587, 27588, 27589, 27590, 27829, 27830, 27832, 28242, 28243, 28244, 28461, 28462, 28463, 427061, 429348, 430397, 435906, 435908, 435910, 439120, 439122, 439124, 439126, 439128, 439130, 439132, 446179, 446188, 446191, 460460, 461647, 461651, 461667, 461669, 461671, 461675, 461712, 461714, 461716, 461718, 461730, 461733, 461735, 461737, 461739, 461743, 1213481, 1213484, 1213490, 1213492, 1213498, 1213500, 1213502, 1213504, 1213506, 1213643, 1213709, 1213711, 1213715, 1213746, 1213748, 1214137, 1214257, 1214270, 1214274, 1214309, 1215507, 1223787, 1223789, 1223791, 1224631, 1224632, 1224633, 1224635, 1224636, 1224637, 1224638, 1224639, 1230171, 1245287, 1252229, 1252230, 1252231, 1252232, 1252233, 1252234, 1252235, 1252236, 1252237, 1252238, 1252239, 1252240, 1252241, 1252242, 1252243, 1252244, 1252245, 1252246, 1252247, 1252248, 1252249, 1252250, 1252251, 1252252, 1252253, 1252254, 1252255, 1252256, 1252257, 1252258, 1252259, 1252260, 1252261, 1252262, 1252263, 1252264, 1252265, 1252266, 1252267, 1252268, 1252269, 1252270, 1252271, 1252272, 1252273, 1252274, 1252275, 1252276, 1252277, 1252278, 1252279, 1252280, 1252281, 1252282, 1252283, 1252284, 1252285, 1252286, 1252287, 1252288, 1252289, 1252290, 1252291, 1252292, 1252293, 1252294, 1252295, 1252296, 1252297, 1252298, 1252299, 1252300, 1252301, 1252302, 1252303, 1252304, 1252305, 1252306, 1252307, 1252308, 1252309, 1252310, 1252311, 1252312, 1252313, 1252314, 1252315, 1252316, 1252317, 1252318, 1252319, 1252320, 1252321, 1252322, 1252323, 1252324, 1252325, 1252326, 1252327, 1252328, 1252329, 1252330, 1252331, 1252332, 1252333, 1252334, 1252335, 1252336, 1252337, 1252338, 1252339, 1252340, 1252341, 1252342, 1252343, 1252344, 1252345, 1252346, 1252347, 1252348, 1252349, 1252350, 1252351, 1252352, 1252353, 1252354, 1252355, 1252356, 1252357, 1252358, 1252359, 1252360, 1252361, 1252362, 1252363, 1252364, 1252365, 1252366, 1252367, 1252368, 1263041, 1263073, 1292945, 1292946, 1292947, 1292948, 1292949, 1292950, 1292951, 1292952, 1292953, 1292954, 1292955, 1292956, 1292981, 1292982, 1292983, 1292984, 1292985, 1292986, 1292987, 1292988, 1297138, 1297139, 1297140, 1297141, 1297142, 1297143, 1301421, 1301422, 1301423, 1301424, 1301425, 1301426, 1301445, 1301446, 1301447, 1301448, 1301449, 1301450, 1301526, 1301527, 1301534, 1301535, 1302598, 1306533, 1306534, 1306535, 1306536, 1306537, 1306538, 1306539, 1317962, 1317963, 1317964 },
    Enchanting = { 7418, 7420, 7421, 7426, 7428, 7443, 7454, 7457, 7745, 7748, 7766, 7771, 7776, 7779, 7782, 7786, 7788, 7793, 7795, 7857, 7859, 7861, 7863, 7867, 13378, 13380, 13419, 13421, 13464, 13485, 13501, 13503, 13522, 13529, 13536, 13538, 13607, 13612, 13617, 13620, 13622, 13626, 13628, 13631, 13635, 13637, 13640, 13642, 13644, 13646, 13648, 13653, 13655, 13657, 13659, 13661, 13663, 13687, 13689, 13693, 13695, 13698, 13700, 13702, 13746, 13794, 13815, 13817, 13822, 13836, 13841, 13846, 13858, 13868, 13882, 13887, 13890, 13898, 13905, 13915, 13917, 13931, 13933, 13935, 13937, 13939, 13941, 13943, 13945, 13947, 13948, 14293, 14807, 14809, 14810, 15596, 17180, 17181, 20008, 20009, 20010, 20011, 20012, 20013, 20014, 20015, 20016, 20017, 20020, 20023, 20024, 20025, 20026, 20028, 20029, 20030, 20031, 20032, 20033, 20034, 20035, 20036, 20051, 21931, 22749, 22750, 23799, 23800, 23801, 23802, 23803, 23804, 25072, 25073, 25074, 25078, 25079, 25080, 25081, 25082, 25083, 25084, 25086, 25124, 25125, 25126, 25127, 25128, 25129, 25130, 27837, 430409, 435481, 435903, 439134, 439156, 446243, 448624, 463866, 463869, 463871, 471400, 1213593, 1213595, 1213598, 1213600, 1213603, 1213607, 1213610, 1213616, 1213622, 1213626, 1213628, 1213633, 1213635, 1216005, 1216007, 1216010, 1216014, 1216016, 1216018, 1216020, 1216022, 1216024, 1217189, 1217203, 1219577, 1219578, 1219579, 1219580, 1219581, 1219587, 1220623, 1220624, 1230643, 1231128, 1231139, 1231164, 1232172, 1245320, 1245321, 1248458, 1248459, 1248460, 1248461, 1248497, 1248498, 1248500, 1248505, 1248509, 1248510, 1248511, 1248515, 1248528, 1248599, 1248607, 1248636, 1248640, 1248645, 1248650, 1248661, 1248665, 1248668, 1248703, 1248739, 1248745, 1248748, 1248752, 1248754, 1248755, 1248757, 1248760, 1248805, 1248974, 1249006, 1249015, 1249019, 1249057, 1249058, 1249059, 1249060, 1249061, 1249064, 1249069, 1249070, 1249071, 1249107, 1249112, 1249114, 1249128, 1249152, 1249154, 1263056, 1263082, 1294054, 1306520, 1306521, 1306522, 1306523, 1306524, 1306525 },
    Engineering = { 3918, 3919, 3920, 3922, 3923, 3924, 3925, 3926, 3928, 3929, 3930, 3931, 3932, 3933, 3934, 3936, 3937, 3938, 3939, 3940, 3941, 3942, 3944, 3945, 3946, 3947, 3949, 3950, 3952, 3953, 3954, 3955, 3956, 3957, 3958, 3959, 3960, 3961, 3962, 3963, 3965, 3966, 3967, 3968, 3969, 3971, 3972, 3973, 3977, 3978, 3979, 6458, 7430, 8243, 8334, 8339, 8895, 9269, 9271, 9273, 12584, 12585, 12586, 12587, 12589, 12590, 12591, 12594, 12595, 12596, 12597, 12599, 12603, 12607, 12614, 12615, 12616, 12617, 12618, 12619, 12620, 12621, 12622, 12624, 12715, 12716, 12717, 12718, 12719, 12720, 12722, 12754, 12755, 12758, 12759, 12760, 12895, 12897, 12899, 12900, 12902, 12903, 12904, 12905, 12906, 12907, 12908, 13240, 15255, 15628, 15633, 19567, 19788, 19790, 19791, 19792, 19793, 19794, 19795, 19796, 19799, 19800, 19814, 19815, 19819, 19825, 19830, 19831, 19833, 21940, 22704, 22793, 22795, 22797, 23066, 23067, 23068, 23069, 23070, 23071, 23077, 23078, 23079, 23080, 23081, 23082, 23096, 23129, 23486, 23489, 23507, 24356, 24357, 26011, 26416, 26417, 26418, 26420, 26421, 26422, 26423, 26424, 26425, 26426, 26427, 26428, 26442, 26443, 28327, 424641, 431362, 435956, 435958, 435960, 435964, 435966, 446236, 446237, 446238, 461710, 1213573, 1213576, 1213578, 1213586, 1213588, 1213646, 1214145, 1217207, 1221012, 1226206, 1226207, 1226208, 1226209, 1226210, 1226211, 1226212, 1226213, 1228088, 1230656, 1249634, 1263034, 1263083, 1266893, 1266905, 1266906, 1266907, 1266908, 1266909, 1266910, 1266911, 1266912, 1266913, 1266914, 1266915, 1266916, 1266917, 1266918, 1266919, 1266920, 1266921, 1266922, 1266923, 1266924, 1266925, 1266926, 1266927, 1266928, 1266929, 1266930, 1266931, 1266932, 1266933, 1266934, 1266935, 1266936, 1266937, 1266938, 1266939, 1266940, 1266941, 1266942, 1266943, 1286792, 1286796, 1293088, 1293849, 1293850, 1302161, 1306546, 1306547, 1308178, 1308179, 1308180, 1308182, 1308183, 1308184, 1308185, 1308186, 1317270, 1317958, 1317959, 1317960, 1317961, 1319154, 1319155, 1319156, 1319157, 1319158, 1319159, 1319160, 1319161, 1319162, 1319163, 1319164, 1319165 },
    Leatherworking = { 2149, 2152, 2153, 2158, 2159, 2160, 2161, 2162, 2163, 2164, 2165, 2166, 2167, 2168, 2169, 2881, 3753, 3756, 3759, 3760, 3761, 3762, 3763, 3764, 3765, 3766, 3767, 3768, 3769, 3770, 3771, 3772, 3773, 3774, 3775, 3776, 3777, 3778, 3779, 3780, 3816, 3817, 3818, 4096, 4097, 5244, 6661, 6702, 6703, 6704, 6705, 7126, 7133, 7135, 7147, 7149, 7151, 7153, 7156, 7953, 7954, 7955, 8322, 9058, 9059, 9060, 9062, 9064, 9065, 9068, 9070, 9072, 9074, 9145, 9146, 9147, 9148, 9149, 9193, 9194, 9195, 9196, 9197, 9198, 9201, 9202, 9206, 9207, 9208, 10482, 10487, 10490, 10499, 10507, 10509, 10511, 10516, 10518, 10520, 10525, 10529, 10531, 10533, 10542, 10544, 10546, 10548, 10550, 10552, 10554, 10556, 10558, 10560, 10562, 10564, 10566, 10568, 10570, 10572, 10574, 10619, 10621, 10630, 10632, 10647, 10650, 14930, 14932, 16650, 16661, 16728, 16746, 19047, 19048, 19049, 19050, 19051, 19052, 19053, 19054, 19055, 19058, 19059, 19060, 19061, 19062, 19063, 19064, 19065, 19066, 19067, 19068, 19070, 19071, 19072, 19073, 19074, 19075, 19076, 19077, 19078, 19079, 19080, 19081, 19082, 19083, 19084, 19085, 19086, 19087, 19088, 19089, 19090, 19091, 19092, 19093, 19094, 19095, 19097, 19098, 19100, 19101, 19102, 19103, 19104, 19106, 19107, 20648, 20649, 20650, 20853, 20854, 20855, 21943, 22331, 22711, 22727, 22815, 22921, 22922, 22923, 22926, 22927, 22928, 23190, 23399, 23628, 23629, 23703, 23704, 23705, 23706, 23707, 23708, 23709, 23710, 24121, 24122, 24123, 24124, 24125, 24654, 24655, 24703, 24846, 24847, 24848, 24849, 24850, 24851, 24940, 26279, 28219, 28220, 28221, 28222, 28223, 28224, 28472, 28473, 28474, 44953, 429354, 429869, 435819, 435904, 435949, 435951, 435953, 439105, 439108, 439110, 439112, 439114, 439116, 439118, 446183, 446185, 446186, 446189, 446190, 446192, 451706, 461645, 461649, 461653, 461655, 461657, 461659, 461661, 461663, 461665, 461673, 461677, 461690, 461706, 461720, 461722, 461724, 461754, 462227, 1213513, 1213519, 1213521, 1213523, 1213525, 1213717, 1213720, 1213723, 1213726, 1213728, 1213731, 1213734, 1213736, 1213738, 1213751, 1214303, 1223774, 1223776, 1223778, 1223780, 1223782, 1223784, 1224615, 1224616, 1224617, 1224618, 1224619, 1224620, 1224621, 1224622, 1224623, 1224624, 1224625, 1224626, 1224627, 1224628, 1224629, 1224630, 1226689, 1226690, 1229432, 1254965, 1254966, 1254967, 1254968, 1254969, 1254970, 1254971, 1254972, 1254973, 1254974, 1254975, 1254976, 1254977, 1254978, 1254979, 1254980, 1254981, 1254982, 1254983, 1254984, 1254985, 1254986, 1254987, 1254988, 1254989, 1254990, 1254991, 1254992, 1254993, 1254994, 1254995, 1254996, 1254997, 1254998, 1254999, 1255000, 1255001, 1255002, 1255003, 1255004, 1255005, 1255006, 1255007, 1255008, 1255009, 1255010, 1255011, 1255012, 1255013, 1255014, 1255015, 1255016, 1255017, 1255018, 1255019, 1255020, 1255021, 1255022, 1255023, 1255024, 1255025, 1255026, 1255027, 1255028, 1255029, 1255030, 1255031, 1255032, 1255033, 1255034, 1255035, 1255036, 1255037, 1255038, 1255039, 1255040, 1255041, 1255042, 1255043, 1255044, 1255045, 1255046, 1255047, 1255048, 1255049, 1255050, 1255051, 1255052, 1255053, 1255054, 1255055, 1255056, 1255057, 1255058, 1255059, 1255060, 1255061, 1255062, 1255063, 1255064, 1255065, 1255066, 1255067, 1255068, 1255069, 1255070, 1255071, 1255073, 1255074, 1255075, 1255076, 1255077, 1255078, 1255079, 1255080, 1255081, 1255082, 1255083, 1255084, 1255085, 1255086, 1255087, 1255088, 1255089, 1255090, 1255091, 1255092, 1255093, 1255095, 1255096, 1255097, 1255098, 1255099, 1255100, 1255101, 1255102, 1255103, 1255104, 1255105, 1255106, 1255107, 1255108, 1255109, 1255110, 1255111, 1255112, 1255113, 1255114, 1255115, 1255116, 1255117, 1255118, 1255119, 1255120, 1255121, 1255123, 1255124, 1255125, 1255126, 1255127, 1255128, 1255129, 1255130, 1255131, 1255132, 1255133, 1255134, 1255135, 1255136, 1255137, 1255138, 1255139, 1255140, 1255141, 1255142, 1255143, 1255144, 1255145, 1255146, 1263031, 1263079, 1292920, 1292921, 1292923, 1292924, 1292925, 1292926, 1292927, 1292928, 1292929, 1292930, 1292931, 1292932, 1292933, 1292934, 1292935, 1292936, 1292937, 1292938, 1292939, 1292940, 1292965, 1292966, 1292967, 1292968, 1292969, 1292970, 1292971, 1292972, 1292973, 1292974, 1292975, 1292976, 1294289, 1297126, 1297127, 1297128, 1297129, 1297130, 1297131, 1297132, 1297133, 1297134, 1297135, 1297136, 1297137, 1299914, 1299915, 1299916, 1299917, 1301427, 1301428, 1301429, 1301430, 1301431, 1301432, 1301433, 1301434, 1301435, 1301436, 1301437, 1301438, 1301451, 1301452, 1301453, 1301454, 1301455, 1301456, 1301457, 1301458, 1301459, 1301460, 1301461, 1301462, 1301528, 1301529, 1301530, 1301531, 1301536, 1301537, 1301538, 1301539, 1302604, 1306526, 1306527, 1306528, 1306529, 1306530, 1306531, 1306532 },
    Tailoring = { 2385, 2386, 2387, 2389, 2392, 2393, 2394, 2395, 2396, 2397, 2399, 2401, 2402, 2403, 2406, 2963, 2964, 3755, 3757, 3758, 3813, 3839, 3840, 3841, 3842, 3843, 3844, 3845, 3847, 3848, 3849, 3850, 3851, 3852, 3854, 3855, 3856, 3857, 3858, 3859, 3860, 3861, 3862, 3863, 3864, 3865, 3866, 3868, 3869, 3870, 3871, 3872, 3873, 3914, 3915, 6521, 6686, 6688, 6690, 6692, 6693, 6695, 7623, 7624, 7629, 7630, 7633, 7636, 7639, 7643, 7892, 7893, 8465, 8467, 8483, 8489, 8758, 8760, 8762, 8764, 8766, 8770, 8772, 8774, 8776, 8778, 8780, 8782, 8784, 8786, 8789, 8791, 8793, 8795, 8797, 8799, 8802, 8804, 12044, 12045, 12046, 12047, 12048, 12049, 12050, 12052, 12053, 12055, 12056, 12059, 12060, 12061, 12062, 12063, 12064, 12065, 12066, 12067, 12068, 12069, 12070, 12071, 12072, 12073, 12074, 12075, 12076, 12077, 12078, 12079, 12080, 12081, 12082, 12083, 12084, 12085, 12086, 12087, 12088, 12089, 12090, 12091, 12092, 12093, 18401, 18402, 18403, 18404, 18405, 18406, 18407, 18408, 18409, 18410, 18411, 18412, 18413, 18414, 18415, 18416, 18417, 18418, 18419, 18420, 18421, 18422, 18423, 18424, 18434, 18436, 18437, 18438, 18439, 18440, 18441, 18442, 18444, 18445, 18446, 18447, 18448, 18449, 18450, 18451, 18452, 18453, 18454, 18455, 18456, 18457, 18458, 18560, 19435, 20848, 20849, 21945, 22759, 22813, 22866, 22867, 22868, 22869, 22870, 22902, 23662, 23663, 23664, 23665, 23666, 23667, 24091, 24092, 24093, 24901, 24902, 24903, 26085, 26086, 26087, 26403, 26407, 27658, 27659, 27660, 27724, 27725, 28205, 28207, 28208, 28209, 28210, 28480, 28481, 28482, 44950, 44958, 428424, 429351, 435610, 435827, 435841, 435848, 439085, 439086, 439088, 439091, 439093, 439094, 439097, 439098, 439100, 439102, 446193, 446194, 446195, 461692, 461708, 461727, 461747, 461750, 461752, 462282, 463972, 1213527, 1213530, 1213532, 1213534, 1213536, 1213538, 1213540, 1213740, 1213742, 1213744, 1214173, 1214306, 1214307, 1223760, 1223762, 1223764, 1223766, 1223768, 1223770, 1223772, 1224607, 1224608, 1224609, 1224610, 1224611, 1224612, 1224613, 1224614, 1227723, 1227724, 1229504, 1257013, 1257017, 1257368, 1257369, 1257370, 1257371, 1257372, 1257373, 1257374, 1257375, 1257376, 1257377, 1257378, 1257379, 1257380, 1257381, 1257382, 1257383, 1257384, 1257385, 1257386, 1257387, 1257388, 1257389, 1257390, 1257391, 1257392, 1257393, 1257394, 1257395, 1257396, 1257397, 1257398, 1257399, 1257400, 1257401, 1257402, 1257403, 1257404, 1257405, 1257406, 1257407, 1257408, 1257409, 1257410, 1257411, 1257412, 1257413, 1257414, 1257415, 1257416, 1257417, 1257418, 1257419, 1257420, 1257421, 1257422, 1257423, 1257424, 1257425, 1257426, 1257427, 1257428, 1257429, 1257430, 1257431, 1257432, 1257433, 1257434, 1257435, 1257436, 1257437, 1257438, 1257439, 1257440, 1257441, 1257442, 1257443, 1257444, 1257445, 1257446, 1257447, 1257448, 1257449, 1257450, 1257451, 1257452, 1257453, 1257454, 1257455, 1257456, 1257457, 1257458, 1257459, 1257460, 1257461, 1257462, 1257463, 1257464, 1257465, 1257466, 1257467, 1257468, 1257469, 1257470, 1257471, 1257472, 1257473, 1257474, 1257475, 1257476, 1257477, 1257478, 1257479, 1257480, 1257481, 1257482, 1257483, 1257484, 1257485, 1257486, 1257487, 1257488, 1257489, 1257490, 1257491, 1257492, 1257493, 1257494, 1257495, 1263032, 1263080, 1263425, 1292941, 1292942, 1292943, 1292944, 1292957, 1292958, 1292959, 1292960, 1292961, 1292962, 1292963, 1292964, 1292977, 1292978, 1292979, 1292980, 1297120, 1297121, 1297122, 1297123, 1297124, 1297125, 1301439, 1301440, 1301441, 1301442, 1301443, 1301444, 1301463, 1301464, 1301465, 1301466, 1301468, 1301469, 1301532, 1301533, 1301540, 1301541, 1306540, 1306541, 1306542, 1306543, 1306544, 1306545 },
    Cooking = { 818, 2538, 2539, 2540, 2541, 2542, 2543, 2544, 2545, 2546, 2547, 2548, 2549, 2795, 3370, 3371, 3372, 3373, 3376, 3377, 3397, 3398, 3399, 3400, 4094, 6412, 6413, 6414, 6415, 6416, 6417, 6418, 6419, 6499, 6500, 6501, 7213, 7751, 7752, 7753, 7754, 7755, 7827, 7828, 8238, 8604, 8607, 9513, 13028, 15853, 15855, 15856, 15861, 15863, 15865, 15906, 15910, 15915, 15933, 15935, 18238, 18239, 18240, 18241, 18242, 18243, 18244, 18245, 18246, 18247, 20626, 20916, 21143, 21144, 21175, 22480, 22761, 24418, 24801, 25659, 25704, 25954, 470359, 470370, 1225758, 1225759, 1225760, 1225762, 1225763, 1229737, 1247741, 1249957, 1249958, 1249959, 1249960, 1249961, 1249962, 1249963, 1249964, 1249965, 1249966, 1249967, 1249968, 1250142, 1250143, 1250144, 1250145, 1250146, 1250147, 1250148, 1250149, 1250150, 1250151, 1250152, 1250153, 1250154, 1250155, 1250156, 1250157, 1250158, 1252566, 1255241, 1262978, 1263067, 1270632, 1270633, 1270635, 1283400, 1291341, 1294014, 1295805, 1295834, 1319313 },
    ["First Aid"] = { 3275, 3276, 3277, 3278, 7928, 7929, 7934, 7935, 10840, 10841, 18629, 18630, 23787, 30021, 470349, 1230117, 1244431, 1244432, 1244433, 1244434, 1244435, 1244436, 1259341, 1259342, 1259343, 1259344, 1259345, 1259347, 1259348, 1259349, 1262996, 1263001 },
}
ProfessionsData.BUILTIN_SKILL_REQS = { [2152]=1, [2158]=65, [2161]=80, [2163]=40, [2164]=50, [2165]=100, [2169]=75, [2331]=40, [2333]=140, [2334]=50, [2335]=60, [2389]=25, [2403]=80, [2538]=1, [2541]=75, [2542]=50, [2543]=75, [2548]=110, [2549]=100, [2660]=1, [2661]=55, [2664]=95, [2665]=65, [2666]=75, [2667]=55, [2668]=115, [2672]=135, [2673]=105, [2674]=125, [2795]=25, [2963]=1, [2964]=75, [3171]=90, [3172]=110, [3173]=115, [3175]=250, [3230]=50, [3275]=1, [3276]=40, [3277]=80, [3278]=115, [3295]=100, [3297]=120, [3320]=30, [3321]=30, [3325]=35, [3326]=75, [3330]=100, [3334]=120, [3336]=125, [3337]=125, [3370]=80, [3372]=90, [3373]=120, [3376]=145, [3377]=110, [3398]=145, [3399]=150, [3400]=175, [3451]=180, [3452]=165, [3454]=200, [3492]=135, [3493]=150, [3495]=145, [3497]=175, [3501]=165, [3504]=135, [3505]=150, [3506]=155, [3507]=145, [3511]=170, [3513]=160, [3515]=175, [3755]=50, [3756]=55, [3757]=105, [3758]=75, [3762]=75, [3763]=80, [3765]=95, [3766]=125, [3767]=95, [3768]=165, [3769]=115, [3771]=125, [3773]=150, [3775]=145, [3777]=170, [3778]=160, [3780]=145, [3813]=150, [3816]=35, [3817]=100, [3818]=145, [3839]=125, [3840]=50, [3844]=80, [3847]=75, [3848]=110, [3849]=95, [3851]=100, [3856]=115, [3858]=135, [3860]=140, [3862]=165, [3863]=145, [3864]=165, [3865]=175, [3871]=170, [3872]=150, [3918]=1, [3922]=35, [3923]=35, [3924]=55, [3929]=75, [3931]=95, [3933]=100, [3938]=105, [3940]=120, [3942]=115, [3944]=125, [3945]=115, [3946]=135, [3952]=140, [3953]=135, [3954]=145, [3955]=155, [3958]=175, [3959]=160, [3960]=165, [3962]=175, [3966]=185, [3968]=195, [3969]=200, [3972]=200, [3973]=90, [4096]=140, [4097]=140, [4942]=215, [6412]=10, [6413]=20, [6416]=50, [6499]=40, [6500]=110, [6518]=115, [6617]=60, [6618]=175, [6624]=150, [6686]=50, [6688]=90, [6692]=125, [6693]=140, [6695]=150, [7133]=80, [7151]=165, [7153]=160, [7156]=185, [7183]=1, [7221]=150, [7223]=185, [7259]=190, [7629]=35, [7630]=35, [7633]=45, [7639]=75, [7643]=90, [7751]=1, [7752]=1, [7753]=50, [7754]=50, [7755]=100, [7827]=50, [7828]=175, [7836]=90, [7837]=115, [7892]=95, [7893]=95, [7928]=150, [7929]=180, [7935]=130, [7953]=65, [7955]=90, [8238]=85, [8240]=90, [8243]=185, [8322]=65, [8339]=100, [8367]=100, [8604]=1, [8607]=40, [8760]=145, [8762]=160, [8780]=120, [8784]=130, [8791]=185, [8793]=155, [8795]=155, [8797]=160, [8799]=195, [8895]=130, [9058]=35, [9064]=30, [9070]=75, [9072]=95, [9146]=110, [9149]=120, [9195]=140, [9197]=150, [9207]=175, [9208]=175, [9811]=135, [9813]=135, [9814]=150, [9818]=155, [9820]=160, [9918]=205, [9920]=200, [9926]=225, [9933]=185, [9935]=200, [9939]=190, [9964]=235, [9966]=210, [9968]=240, [9970]=220, [9995]=195, [10005]=215, [10487]=185, [10490]=175, [10499]=205, [10507]=205, [10520]=190, [10525]=195, [10531]=195, [10542]=200, [10548]=225, [10550]=205, [10554]=210, [10558]=225, [10560]=215, [10562]=215, [10564]=215, [10568]=220, [10570]=225, [10840]=210, [10841]=240, [11447]=180, [11448]=225, [11449]=185, [11450]=140, [11453]=210, [11456]=210, [11458]=225, [11464]=235, [11465]=245, [11466]=240, [11467]=240, [11468]=240, [11476]=250, [11643]=180, [12047]=70, [12049]=220, [12053]=220, [12056]=180, [12059]=180, [12060]=180, [12061]=215, [12062]=185, [12064]=185, [12065]=225, [12066]=190, [12072]=235, [12075]=190, [12078]=195, [12080]=195, [12081]=200, [12083]=200, [12084]=200, [12085]=200, [12086]=200, [12087]=200, [12089]=140, [12090]=205, [12091]=140, [12093]=140, [12259]=130, [12584]=155, [12585]=175, [12587]=175, [12589]=195, [12591]=200, [12596]=215, [12599]=215, [12607]=220, [12614]=220, [12615]=215, [12616]=225, [12619]=235, [12620]=240, [12624]=250, [12760]=205, [14293]=10, [14807]=70, [15292]=240, [15294]=250, [15296]=260, [15596]=265, [15853]=110, [15855]=175, [15863]=205, [15906]=200, [15915]=225, [15933]=225, [15973]=165, [16640]=250, [16641]=250, [16642]=225, [16643]=225, [16644]=260, [16645]=235, [16648]=245, [16649]=280, [16650]=245, [16651]=250, [16652]=280, [16653]=255, [16654]=260, [16656]=265, [16659]=270, [16661]=270, [16662]=275, [16724]=290, [16725]=280, [16729]=300, [16741]=300, [16970]=250, [16973]=255, [16978]=255, [16983]=260, [16984]=265, [16985]=265, [16988]=300, [16990]=300, [16991]=300, [16992]=300, [16993]=300, [16994]=300, [16995]=300, [17552]=255, [17553]=260, [17554]=195, [17555]=270, [17557]=275, [17571]=280, [17573]=285, [17574]=290, [17575]=290, [17576]=290, [17577]=290, [17578]=290, [17580]=295, [17634]=300, [17635]=300, [17636]=300, [17637]=300, [17638]=300, [18238]=225, [18240]=240, [18241]=225, [18242]=240, [18243]=250, [18245]=275, [18246]=275, [18247]=275, [18401]=250, [18402]=260, [18403]=210, [18404]=210, [18405]=260, [18407]=215, [18408]=215, [18410]=220, [18411]=215, [18412]=225, [18413]=225, [18414]=225, [18415]=225, [18416]=225, [18417]=280, [18418]=230, [18419]=230, [18420]=230, [18421]=230, [18424]=235, [18434]=235, [18437]=240, [18438]=240, [18439]=245, [18440]=245, [18441]=245, [18442]=245, [18444]=295, [18445]=255, [18446]=255, [18447]=270, [18448]=275, [18449]=260, [18450]=260, [18451]=260, [18452]=280, [18453]=265, [18455]=300, [18456]=295, [18457]=295, [18560]=250, [18629]=260, [18630]=290, [19047]=250, [19048]=255, [19049]=245, [19050]=235, [19051]=240, [19052]=265, [19055]=265, [19058]=245, [19059]=245, [19060]=245, [19061]=245, [19063]=250, [19064]=250, [19065]=285, [19066]=250, [19068]=250, [19070]=255, [19071]=285, [19072]=255, [19073]=255, [19074]=260, [19075]=260, [19076]=260, [19077]=260, [19078]=260, [19079]=260, [19081]=265, [19083]=265, [19084]=265, [19085]=265, [19086]=265, [19087]=270, [19089]=270, [19090]=270, [19091]=275, [19092]=275, [19094]=270, [19095]=290, [19097]=290, [19098]=280, [19100]=280, [19101]=280, [19102]=285, [19103]=285, [19104]=290, [19107]=290, [19666]=100, [19667]=150, [19788]=250, [19790]=260, [19791]=260, [19792]=260, [19794]=270, [19795]=280, [19799]=285, [19800]=280, [19819]=290, [19825]=280, [19830]=300, [19831]=300, [19833]=300, [20916]=175, [21143]=1, [21923]=190, [21943]=165, [21945]=155, [22480]=225, [22711]=175, [22757]=300, [22866]=295, [22902]=275, [22927]=300, [23066]=150, [23067]=150, [23069]=200, [23070]=250, [23079]=275, [23080]=275, [23081]=290, [23082]=300, [23096]=265, [23129]=250, [23190]=125, [23399]=130, [24801]=285, [24901]=285, [24902]=285, [24903]=285, [24912]=300, [24914]=300, [24940]=75, [25124]=5, [25125]=150, [25127]=250, [25128]=275, [25129]=300, [25130]=300, [25704]=75, [25954]=175, [26085]=215, [26277]=250, [26279]=290, [27658]=190, [27659]=230, [27660]=255, [27832]=300, [435841]=150, [435848]=150, [439088]=220, [439091]=160, [439093]=155, [439097]=140, [439105]=195, [439108]=190, [439110]=170, [439112]=145, [439120]=180, [439122]=175, [439124]=170, [439130]=150, [439132]=145, [463972]=300, [1244431]=1, [1244432]=80, [1244433]=115, [1244434]=155, [1244435]=240, [1244436]=275, [1249967]=200, [1250776]=195, [1250779]=45, [1250781]=145, [1250783]=175, [1250788]=25, [1250793]=15, [1250795]=115, [1250798]=150, [1250802]=135, [1251730]=85, [1251735]=40, [1251739]=240, [1251741]=30, [1251742]=80, [1251745]=230, [1252566]=85, [1257013]=5, [1257017]=70, [1257376]=75, [1257377]=75, [1257378]=75, [1257379]=75, [1257380]=75, [1257381]=75, [1257394]=100, [1257395]=100, [1257397]=100, [1257398]=100, [1257399]=100, [1257413]=125, [1257414]=125, [1257415]=125, [1257416]=125, [1257417]=125, [1257418]=125, [1257425]=140, [1257432]=145, [1257433]=150, [1257434]=160, [1257435]=165, [1257436]=165, [1257442]=170, [1257444]=190, [1257445]=190, [1257446]=190, [1257447]=190, [1257448]=190, [1257449]=190, [1257462]=215, [1257463]=215, [1257464]=215, [1257472]=225, [1257473]=235, [1257474]=235, [1257475]=235, [1257476]=235, [1257477]=235, [1257478]=235, [1257485]=240, [1257486]=250, [1257488]=245, [1257489]=250, [1257490]=255, [1257491]=255, [1257493]=260, [1257494]=260, [1257495]=300, [1259341]=215, [1259343]=140, [1259344]=210, [1259348]=200, [1259349]=265, [1266893]=25, [1266905]=25, [1266906]=55, [1266907]=100, [1266908]=130, [1266909]=145, [1266910]=145, [1266911]=150, [1266912]=175, [1266913]=175, [1266914]=190, [1266915]=190, [1266916]=200, [1266917]=215, [1266918]=215, [1266921]=240, [1266922]=240, [1266927]=275, [1266928]=285, [1266929]=285, [1266930]=300, [1266931]=300, [1266932]=300, [1266933]=300, [1266934]=300, [1270633]=25, [1270635]=35, [1306546]=300, [1317270]=260 }

function ProfessionsData.GetLiveRecipeMats(profName, recipeName, outputID, spellID)
    local lowName = (type(recipeName) == "string" and recipeName ~= "") and string.lower(recipeName) or nil
    local profsToCheck = profName and { profName } or ProfessionsData.NAMES
    local byNameMatch = nil
    for p = 1, #profsToCheck do
        local rdb = getRecipeDB(profsToCheck[p], false)
        if rdb then
            for _, rec in pairs(rdb) do
                if rec and rec.mats and #rec.mats > 0 then
                    if spellID and rec.id == spellID then
                        return rec.mats, rec.yield or 1, rec
                    end
                    if outputID and rec.outputID == outputID then
                        return rec.mats, rec.yield or 1, rec
                    end
                    if lowName and rec.recipe and string.lower(rec.recipe) == lowName and not byNameMatch then
                        byNameMatch = rec
                    end
                end
            end
        end
    end
    if byNameMatch then
        return byNameMatch.mats, byNameMatch.yield or 1, byNameMatch
    end
    if spellID and C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic then
        local _, capRec = ProfessionsData.CaptureRecipeByID(spellID, profName, true)
        if capRec and capRec.mats and #capRec.mats > 0 then
            return capRec.mats, capRec.yield or 1, capRec
        end
    end
    return nil
end

local function captureRecipeByID(rid, activeProfOverride, preserveLearned)
    if not rid or not C_TradeSkillUI or not C_TradeSkillUI.GetRecipeSchematic then
        return nil
    end
    local profName = activeProfOverride or getRecipeCanonicalProf(rid)
    if not profName or not canonicalProfByLower[string.lower(profName)] then
        return nil
    end
    profName = canonicalProfByLower[string.lower(profName)]

    local okS, schem = pcall(C_TradeSkillUI.GetRecipeSchematic, rid, false)
    if not okS or not schem or not schem.reagentSlotSchematics then
        return nil
    end

    local mats = {}
    for s = 1, #schem.reagentSlotSchematics do
        local slot = schem.reagentSlotSchematics[s]
        if slot and slot.required ~= false and slot.reagents and slot.reagents[1] and slot.reagents[1].itemID then
            mats[#mats + 1] = {
                id = slot.reagents[1].itemID,
                qty = math.max(1, slot.quantityRequired or 1),
            }
        end
    end
    if #mats == 0 then
        return nil
    end

    local info = (C_TradeSkillUI.GetRecipeInfo) and C_TradeSkillUI.GetRecipeInfo(rid) or nil
    local recName = (schem.name and schem.name ~= "" and schem.name) or (info and info.name) or nil
    if not recName or recName == "" then
        return nil
    end

    local outID = schem.outputItemID
    if (not outID or outID <= 0) and C_TradeSkillUI.GetRecipeItemLink and ns.Compat and ns.Compat.GetItemIDFromLink then
        local okL, recLink = pcall(C_TradeSkillUI.GetRecipeItemLink, rid)
        if okL and recLink then
            outID = ns.Compat.GetItemIDFromLink(recLink)
        end
    end

    local sourceText = nil
    if C_TradeSkillUI.GetRecipeSourceText then
        local okSrc, rawSrc = pcall(C_TradeSkillUI.GetRecipeSourceText, rid)
        if okSrc and type(rawSrc) == "string" and rawSrc ~= "" then
            local cleanSrc = string.gsub(rawSrc, "|c%x%x%x%x%x%x%x%x", "")
            cleanSrc = string.gsub(cleanSrc, "|r", "")
            cleanSrc = string.gsub(cleanSrc, "^%s*(.-)%s*$", "%1")
            if cleanSrc ~= "" then
                sourceText = cleanSrc
            end
        end
    end

    local reqFromReqs, reqText = extractRecipeRequirementsInfo(rid, profName, sourceText)
    local rawLvl = info and tonumber(info.skillLevel) or nil
    local learnedLvl = info and tonumber(info.learnedSkillLevel) or nil
    local reqLvl = info and tonumber(info.requiredSkillLevel) or nil
    local minLvl = info and tonumber(info.minSkillLevel) or nil
    local builtinReq = ProfessionsData.BUILTIN_SKILL_REQS and ProfessionsData.BUILTIN_SKILL_REQS[rid] or nil

    local rdb = getRecipeDB(profName, true)
    if not rdb then
        return nil
    end
    local prev = rdb[rid]
    local reqSkill = (rawLvl and rawLvl > 0 and rawLvl)
        or (learnedLvl and learnedLvl > 0 and learnedLvl)
        or (reqLvl and reqLvl > 0 and reqLvl)
        or (minLvl and minLvl > 0 and minLvl)
        or reqFromReqs
        or (prev and prev.reqSkill)
        or builtinReq
    local reqVerified = ((reqSkill ~= nil and reqSkill > 0 and (reqFromReqs ~= nil or (rawLvl and rawLvl > 0) or (learnedLvl and learnedLvl > 0) or (reqLvl and reqLvl > 0) or (minLvl and minLvl > 0) or (builtinReq ~= nil and builtinReq > 0) or (prev and prev.reqVerified))) and true) or nil

    local hasCD = isCooldownRecipe(recName, prev)
    if not hasCD and C_TradeSkillUI.GetRecipeCooldown then
        local okCD, cd, _, _, _, isDayCD = pcall(C_TradeSkillUI.GetRecipeCooldown, rid)
        if okCD and ((cd and cd > 0) or isDayCD == true) then
            hasCD = true
        end
    end
    if outID and outID > 0 and ns.Compat and ns.Compat.CacheItemName then
        local realOutName = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(outID)) or nil
        if realOutName and realOutName ~= "" then
            ns.Compat.CacheItemName(outID, realOutName)
        elseif not isNonItemRecipeName(recName) then
            ns.Compat.CacheItemName(outID, recName)
        end
    end
    local recSpec = ProfessionsData.DetectRecipeSpec(profName, recName, sourceText, reqText)
    local isLearned = (prev and prev.learned) or ((not preserveLearned) and info and info.learned == true) or (info and info.learned == true) or false

    local rec = {
        id = rid,
        recipe = recName,
        outputID = (outID and outID > 0) and outID or (prev and prev.outputID) or nil,
        yield = (schem.quantityMin and schem.quantityMin > 0) and schem.quantityMin or 1,
        mats = mats,
        reqSkill = reqSkill,
        reqVerified = reqVerified,
        reqEstimated = (prev and prev.reqEstimated) or nil,
        spec = recSpec or (prev and prev.spec) or nil,
        sourceText = sourceText or (prev and prev.sourceText) or nil,
        hasCooldown = hasCD and true or nil,
        cooldown = (prev and prev.cooldown) or (hasCD and "CD" or nil),
        trainerCost = (prev and prev.trainerCost) or nil,
        difficulty = (prev and prev.difficulty) or nil,
        relativeDifficulty = (prev and prev.relativeDifficulty) or (info and info.relativeDifficulty) or nil,
        numSkillUps = (prev and prev.numSkillUps) or (info and info.numSkillUps) or nil,
        trivialAt = (prev and prev.trivialAt) or nil,
        easyAt = (prev and prev.easyAt) or nil,
        seenAtSkill = (prev and prev.seenAtSkill) or nil,
        learned = isLearned,
        fromClientScan = true,
    }
    rdb[rid] = rec
    return profName, rec
end

ProfessionsData.CaptureRecipeByID = captureRecipeByID

local profScanState = { active = false, token = 0 }

function ProfessionsData.BuildClientRecipeDB(argStr)
    local arg = type(argStr) == "string" and string.lower(string.match(argStr, "^%s*(.-)%s*$") or "") or ""
    if arg == "stop" or arg == "cancel" then
        if profScanState.active then
            profScanState.active = false
            profScanState.token = profScanState.token + 1
            ns.Print("Stopped client profession recipe scan.")
        else
            ns.Print("No client profession recipe scan is currently running.")
        end
        return false
    end
    if not (C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic) then
        ns.Print("Client trade skill API (C_TradeSkillUI.GetRecipeSchematic) is unavailable here.")
        return false
    end

    local ranges = {}
    local sArg, eArg = string.match(arg, "^(%d+)%s+(%d+)$")
    if sArg and eArg then
        local sN, eN = tonumber(sArg), tonumber(eArg)
        if sN and eN and eN >= sN then
            ranges[1] = { sN, eN }
        end
    elseif arg == "full" then
        ranges = { { 1, 46000 }, { 420000, 475000 }, { 1210000, 1325000 } }
    else
        ranges = { { 1, 46000 }, { 420000, 475000 }, { 1210000, 1325000 } }
        local rdbRoot = getRecipeDB(nil, false)
        if type(rdbRoot) == "table" then
            local seenBands = {}
            for _, pTbl in pairs(rdbRoot) do
                if type(pTbl) == "table" then
                    for rid in pairs(pTbl) do
                        if type(rid) == "number" and rid > 46000 then
                            local bStart = math.floor(rid / 10000) * 10000
                            local inBase = (bStart >= 420000 and bStart + 9999 <= 475000) or (bStart >= 1210000 and bStart + 9999 <= 1325000)
                            if not inBase and not seenBands[bStart] then
                                seenBands[bStart] = true
                                ranges[#ranges + 1] = { bStart, bStart + 9999 }
                            end
                        end
                    end
                end
            end
        end
    end

    local totalIDs = 0
    for i = 1, #ranges do
        totalIDs = totalIDs + (ranges[i][2] - ranges[i][1] + 1)
    end

    profScanState.active = true
    profScanState.token = profScanState.token + 1
    local myToken = profScanState.token
    local rangeIdx = 1
    local curID = ranges[1][1]
    local scanned = 0
    local captured = 0
    local nextPctLog = 25
    local profCounts = {}

    ns.Print(string.format("Starting non-blocking client profession recipe scan (%d IDs)... Type '/ae buildprofdb stop' to cancel.", totalIDs))

    local function finishScan()
        profScanState.active = false
        local parts = {}
        for i = 1, #ProfessionsData.NAMES do
            local pn = ProfessionsData.NAMES[i]
            local c = profCounts[pn] or 0
            if c > 0 then
                parts[#parts + 1] = pn .. ": " .. tostring(c)
            end
        end
        ns.Print(string.format(
            "Client recipe scan complete: %d recipes captured (%s). Run '/ae exportprofdb' to export baseline spell IDs.",
            captured,
            (#parts > 0) and table.concat(parts, ", ") or "none"
        ))
        if ns.VendorItems and ns.VendorItems.InvalidateCraftIndex then
            ns.VendorItems.InvalidateCraftIndex()
        end
        ns.Emit("PROFESSIONS_UPDATED")
    end

    local function tick()
        if not profScanState.active or profScanState.token ~= myToken then
            return
        end
        if InCombatLockdown and InCombatLockdown() then
            if C_Timer and C_Timer.After then
                C_Timer.After(2.0, tick)
            end
            return
        end
        local startMs = debugprofilestop and debugprofilestop() or nil
        local batchCount = 0
        while rangeIdx <= #ranges do
            local rEnd = ranges[rangeIdx][2]
            while curID <= rEnd do
                local pName = captureRecipeByID(curID, nil, true)
                if pName then
                    captured = captured + 1
                    profCounts[pName] = (profCounts[pName] or 0) + 1
                end
                curID = curID + 1
                scanned = scanned + 1
                batchCount = batchCount + 1
                if startMs then
                    if (batchCount % 25 == 0) and ((debugprofilestop() - startMs) >= 5.0) then
                        break
                    end
                elseif batchCount >= 400 then
                    break
                end
            end
            if curID > rEnd then
                rangeIdx = rangeIdx + 1
                if rangeIdx <= #ranges then
                    curID = ranges[rangeIdx][1]
                end
            else
                break
            end
        end

        local pct = math.floor((scanned / math.max(1, totalIDs)) * 100)
        if pct >= nextPctLog and pct < 100 then
            ns.Print(string.format("Client recipe scan %d%% (%d captured so far)...", pct, captured))
            nextPctLog = nextPctLog + 25
        end

        if rangeIdx > #ranges then
            finishScan()
        elseif C_Timer and C_Timer.After then
            C_Timer.After(0.02, tick)
        else
            finishScan()
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0.02, tick)
    else
        tick()
    end
    return true
end

function ProfessionsData.ExportClientRecipeDB()
    local lines = { "ProfessionsData.BUILTIN_SPELL_IDS = {" }
    local skillReqs = {}
    local total = 0
    local sumParts = {}
    for p = 1, #ProfessionsData.NAMES do
        local pn = ProfessionsData.NAMES[p]
        local rdb = getRecipeDB(pn, false)
        local ids = {}
        if type(rdb) == "table" then
            for rid, rec in pairs(rdb) do
                if type(rid) == "number" and rid > 0 and rec and rec.mats and #rec.mats > 0 then
                    ids[#ids + 1] = rid
                    if rec.reqVerified and rec.reqSkill and rec.reqSkill > 0 then
                        skillReqs[#skillReqs + 1] = { id = rid, req = rec.reqSkill }
                    end
                end
            end
        end
        table.sort(ids)
        total = total + #ids
        sumParts[#sumParts + 1] = string.format("%s:%d", pn, #ids)
        local keyStr = string.find(pn, "%s") and ('["' .. pn .. '"]') or pn
        lines[#lines + 1] = string.format("    %s = { %s },", keyStr, table.concat(ids, ", "))
    end
    lines[#lines + 1] = "}"
    table.sort(skillReqs, function(a, b) return a.id < b.id end)
    local reqParts = {}
    for i = 1, #skillReqs do
        reqParts[#reqParts + 1] = string.format("[%d]=%d", skillReqs[i].id, skillReqs[i].req)
    end
    lines[#lines + 1] = "ProfessionsData.BUILTIN_SKILL_REQS = { " .. table.concat(reqParts, ", ") .. " }"
    return table.concat(lines, "\n"), total, table.concat(sumParts, ", ")
end

local hydratedBuiltinDone = false
function ProfessionsData.HydrateBuiltinRecipes(forceRefresh)
    if (hydratedBuiltinDone and not forceRefresh) or not (C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic) then
        return 0
    end
    hydratedBuiltinDone = true

    local curBuild = "unknown"
    if GetBuildInfo then
        local okB, ver, build = pcall(GetBuildInfo)
        if okB and ver then
            curBuild = tostring(ver) .. "." .. tostring(build or "0")
        end
    end
    local store = getLiveStore()
    local lastHyd = store and store.lastBuiltinHydrate
    local now = ns.GetNow and ns.GetNow() or 0
    if not lastHyd or lastHyd.build ~= curBuild or (now - (lastHyd.ts or 0)) >= 86400 then
        forceRefresh = true
    end

    local queue = {}
    for p = 1, #ProfessionsData.NAMES do
        local pn = ProfessionsData.NAMES[p]
        local ids = ProfessionsData.BUILTIN_SPELL_IDS and ProfessionsData.BUILTIN_SPELL_IDS[pn]
        if type(ids) == "table" and #ids > 0 then
            local rdb = getRecipeDB(pn, false)
            for i = 1, #ids do
                local rid = ids[i]
                if forceRefresh or not (rdb and rdb[rid] and rdb[rid].mats and #rdb[rid].mats > 0) then
                    queue[#queue + 1] = { prof = pn, id = rid }
                end
            end
        end
    end
    if #queue == 0 then
        if store and (not lastHyd or lastHyd.build ~= curBuild or forceRefresh) then
            store.lastBuiltinHydrate = { ts = now, build = curBuild }
        end
        return 0
    end

    local idx = 1
    local added = 0
    local function finishHydrate()
        if store then
            store.lastBuiltinHydrate = { ts = ns.GetNow and ns.GetNow() or now, build = curBuild }
        end
        if added > 0 or forceRefresh then
            if ns.VendorItems and ns.VendorItems.InvalidateCraftIndex then
                ns.VendorItems.InvalidateCraftIndex()
            end
            ns.Emit("PROFESSIONS_UPDATED")
        end
    end

    local function step()
        if InCombatLockdown and InCombatLockdown() then
            if C_Timer and C_Timer.After then
                C_Timer.After(2.0, step)
            end
            return
        end
        local startMs = debugprofilestop and debugprofilestop() or nil
        local batch = 0
        while idx <= #queue do
            local item = queue[idx]
            if captureRecipeByID(item.id, item.prof, true) then
                added = added + 1
            end
            idx = idx + 1
            batch = batch + 1
            if startMs then
                if (batch % 25 == 0) and ((debugprofilestop() - startMs) >= 3.0) then
                    break
                end
            elseif batch >= 250 then
                break
            end
        end
        if idx <= #queue and C_Timer and C_Timer.After then
            C_Timer.After(0.02, step)
        else
            finishHydrate()
        end
    end

    step()
    return #queue
end

local function formatMatSig(mats, div)
    if not mats or #mats == 0 then
        return "", "(none)"
    end
    local d = math.max(1, div or 1)
    local items = {}
    for i = 1, #mats do
        local m = mats[i]
        local q = math.max(1, math.floor(((m.qty or 1) / d) + 0.5))
        local nm = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(m.id)) or ("#" .. tostring(m.id))
        items[#items + 1] = { id = m.id, qty = q, text = string.format("%s x%d (%d)", nm, q, m.id) }
    end
    table.sort(items, function(a, b) return a.id < b.id end)
    local sigParts, txtParts = {}, {}
    for i = 1, #items do
        sigParts[i] = tostring(items[i].id) .. ":" .. tostring(items[i].qty)
        txtParts[i] = items[i].text
    end
    return table.concat(sigParts, ","), table.concat(txtParts, ", ")
end

local function auditProfCatalogEntries(lines)
    local checked, diffs = 0, 0
    for p = 1, #ProfessionsData.NAMES do
        local pn = ProfessionsData.NAMES[p]
        local seen = {}
        local function checkOne(srcTag, recipe, outID, mats, craftsDiv)
            if not recipe or not mats or #mats == 0 then return end
            local k = srcTag .. ":" .. string.lower(recipe)
            if seen[k] then return end
            seen[k] = true
            local liveMats, _, _ = ProfessionsData.GetLiveRecipeMats(pn, recipe, outID)
            if not liveMats or #liveMats == 0 then return end
            checked = checked + 1
            local sSig, sTxt = formatMatSig(mats, craftsDiv)
            local lSig, lTxt = formatMatSig(liveMats, 1)
            if sSig ~= lSig then
                diffs = diffs + 1
                lines[#lines + 1] = string.format("[PROF %s/%s] %s: static={%s} vs live={%s}", pn, srcTag, recipe, sTxt, lTxt)
            end
        end
        local br = ProfessionsData.BRACKETS and ProfessionsData.BRACKETS[pn] or {}
        for i = 1, #br do
            local b = br[i]
            checkOne("BRACKET", b.recipe, b.outputID, b.mats, b.crafts)
            if b.alt then
                checkOne("BRACKET_ALT", b.alt.recipe, b.alt.outputID, b.alt.mats, b.alt.crafts or b.crafts)
            end
        end
        local gl = ProfessionsData.GOLD_RECIPES and ProfessionsData.GOLD_RECIPES[pn] or {}
        for i = 1, #gl do
            local g = gl[i]
            checkOne("GOLD", g.recipe, g.outputID, g.mats, 1)
        end
    end
    return checked, diffs
end

local function auditDemandCatalogEntries(lines)
    local checked, diffs = 0, 0
    if ns.EnchantsData and ns.EnchantsData.CATALOG and ns.EnchantsData.ResolveLiveMeta then
        for slotKey, list in pairs(ns.EnchantsData.CATALOG) do
            for i = 1, #list do
                local e = list[i]
                local meta = ns.EnchantsData.ResolveLiveMeta(e)
                local hadAny = (meta and (meta.mats or meta.effect or meta.minItemLv or e.itemID)) and true or false
                if hadAny then
                    checked = checked + 1
                    if meta and meta.mats and #meta.mats > 0 then
                        local sSig, sTxt = formatMatSig(e.mats, 1)
                        local lSig, lTxt = formatMatSig(meta.mats, 1)
                        if sSig ~= lSig then
                            diffs = diffs + 1
                            lines[#lines + 1] = string.format("[ENCH %s] %s mats: static={%s} vs live={%s}", slotKey, e.name or "?", sTxt, lTxt)
                        end
                    end
                    if meta and meta.effect then
                        local se = ns.EnchantsData.StripEnchantEffect(e.effect or "")
                        if se ~= meta.effect then
                            diffs = diffs + 1
                            lines[#lines + 1] = string.format("[ENCH %s] %s effect: static=%s vs live=%s", slotKey, e.name or "?", se, meta.effect)
                        end
                    end
                    if meta and meta.minItemLv and (e.minItemLv or 0) ~= meta.minItemLv then
                        diffs = diffs + 1
                        lines[#lines + 1] = string.format("[ENCH %s] %s minItemLv: static=%s vs live=%d", slotKey, e.name or "?", tostring(e.minItemLv), meta.minItemLv)
                    end
                    if e.itemID and ns.Compat and ns.Compat.GetItemInfo then
                        local ok, iName, _, _, _, minLv = pcall(ns.Compat.GetItemInfo, e.itemID)
                        if ok and iName and minLv and math.max(1, minLv) ~= (e.reqLv or 1) then
                            diffs = diffs + 1
                            lines[#lines + 1] = string.format("[ENCH %s] %s reqLv: static=%d vs live=%d", slotKey, e.name or "?", e.reqLv or 1, math.max(1, minLv))
                        end
                    end
                end
            end
        end
    end
    if ns.BoostsData and ns.BoostsData.SLOTS then
        for slotKey, slot in pairs(ns.BoostsData.SLOTS) do
            local tiers = slot.tiers or {}
            for i = 1, #tiers do
                local t = tiers[i]
                local liveMats = (t.prof and ProfessionsData.GetLiveRecipeMats) and ProfessionsData.GetLiveRecipeMats(t.prof, t.name, t.id) or nil
                if liveMats and #liveMats > 0 and t.mats and #t.mats > 0 then
                    checked = checked + 1
                    local sSig, sTxt = formatMatSig(t.mats, 1)
                    local lSig, lTxt = formatMatSig(liveMats, 1)
                    if sSig ~= lSig then
                        diffs = diffs + 1
                        lines[#lines + 1] = string.format("[BOOST %s] %s mats: static={%s} vs live={%s}", slotKey, t.name or "?", sTxt, lTxt)
                    end
                end
                if t.id and ns.Compat and ns.Compat.GetItemInfo then
                    local ok, iName, _, _, _, minLv = pcall(ns.Compat.GetItemInfo, t.id)
                    if ok and iName and minLv and math.max(1, minLv) ~= (t.reqLv or 1) then
                        diffs = diffs + 1
                        lines[#lines + 1] = string.format("[BOOST %s] %s reqLv: static=%d vs live=%d", slotKey, t.name or "?", t.reqLv or 1, math.max(1, minLv))
                    end
                end
            end
        end
    end
    return checked, diffs
end

function ProfessionsData.AuditRecipesAgainstLive()
    local lines = {}
    local pChk, pDiff = auditProfCatalogEntries(lines)
    local dChk, dDiff = auditDemandCatalogEntries(lines)
    local totalChk = pChk + dChk
    local totalDiff = pDiff + dDiff
    local header = string.format(
        "-- AstralEdge Live Audit: %d verified against client/scanned recipes, %d differences found.\n-- Tip: Open your professions (e.g. Tailoring, LW, Enchanting, Alchemy, BS) once first so recipeDB captures live schematics.",
        totalChk, totalDiff
    )
    if #lines == 0 then
        return header .. "\nAll checked static entries match the live game client!", 0, totalChk
    end
    return header .. "\n\n" .. table.concat(lines, "\n"), totalDiff, totalChk
end

local scanDebouncePending = false
local function scheduleScanKnownRecipes(delaySec)
    if scanDebouncePending then
        return
    end
    if not (C_Timer and C_Timer.After) then
        ProfessionsData.ScanKnownRecipes()
        return
    end
    scanDebouncePending = true
    C_Timer.After(delaySec or 0.15, function()
        scanDebouncePending = false
        ProfessionsData.ScanKnownRecipes()
    end)
end

local profEv = CreateFrame("Frame")
local profEvents = {
    "PLAYER_ENTERING_WORLD",
    "SKILL_LINES_CHANGED",
    "TRADE_SKILL_SHOW",
    "TRADE_SKILL_LIST_UPDATE",
    "TRADE_SKILL_UPDATE",
    "TRADE_SKILL_DATA_SOURCE_CHANGED",
    "TRADE_SKILL_CLOSE",
    "NEW_RECIPE_LEARNED",
    "TRAINER_SHOW",
    "CRAFT_SHOW",
    "CRAFT_UPDATE",
}
for i = 1, #profEvents do
    pcall(profEv.RegisterEvent, profEv, profEvents[i])
end
profEv:SetScript("OnEvent", function(_, event)
    if event == "TRADE_SKILL_CLOSE" then
        pendingAutoCloseProf = nil
        pendingAutoCloseScheduled = false
        ns.Emit("PROFESSIONS_WINDOW_CHANGED")
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        ProfessionsData.SanitizeRecipeDB()
        if C_Timer and C_Timer.After then
            C_Timer.After(2.0, function()
                ProfessionsData.HydrateBuiltinRecipes(false)
            end)
        end
    end
    ProfessionsData.SaveCurrentCharSkills()
    if event == "TRAINER_SHOW" then
        ProfessionsData.ScanTrainerRecipes()
    elseif event == "TRADE_SKILL_SHOW"
        or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_UPDATE"
        or event == "TRADE_SKILL_DATA_SOURCE_CHANGED"
        or event == "NEW_RECIPE_LEARNED"
        or event == "CRAFT_SHOW"
        or event == "CRAFT_UPDATE" then
        if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
            if pendingAutoCloseProf or (GetTime and GetTime() <= keepBgUntil) then
                keepAstralEdgeOnTop()
            end
            ns.Emit("PROFESSIONS_WINDOW_CHANGED")
        end
        scheduleScanKnownRecipes(0.15)
    else
        ns.Emit("PROFESSIONS_UPDATED")
    end
end)
