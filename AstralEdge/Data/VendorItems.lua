local _, ns = ...

local VendorItems = {}
ns.VendorItems = VendorItems

-- Easy, unlimited-stock vendor reagents (keyed by lowercase item name)
VendorItems.EASY = {
    -- Tailoring / Leatherworking threads, dyes, bleach, salt
    ["coarse thread"]      = { id = 2320,  price = 10,    name = "Coarse Thread" },
    ["fine thread"]        = { id = 2321,  price = 100,   name = "Fine Thread" },
    ["silken thread"]      = { id = 4291,  price = 500,   name = "Silken Thread" },
    ["heavy silken thread"]= { id = 8343,  price = 2000,  name = "Heavy Silken Thread" },
    ["rune thread"]        = { id = 14341, price = 5000,  name = "Rune Thread" },
    ["bleach"]             = { id = 2324,  price = 25,    name = "Bleach" },
    ["blue dye"]           = { id = 6260,  price = 50,    name = "Blue Dye" },
    ["red dye"]            = { id = 2604,  price = 50,    name = "Red Dye" },
    ["yellow dye"]         = { id = 4341,  price = 500,   name = "Yellow Dye" },
    ["orange dye"]         = { id = 6261,  price = 1000,  name = "Orange Dye" },
    ["purple dye"]         = { id = 4342,  price = 2500,  name = "Purple Dye" },
    ["green dye"]          = { id = 2605,  price = 100,   name = "Green Dye" },
    ["gray dye"]           = { id = 4340,  price = 350,   name = "Gray Dye" },
    ["pink dye"]           = { id = 10290, price = 2500,  name = "Pink Dye" },
    ["black dye"]          = { id = 2325,  price = 1000,  name = "Black Dye" },
    ["cerulean dye"]       = { id = 0,     price = 1000,  name = "Cerulean Dye" },
    ["salt"]               = { id = 4289,  price = 50,    name = "Salt" },
    ["cured light hide"]   = { id = 4231,  price = 0,     name = "Cured Light Hide" }, -- craftable, not vendor
    -- Alchemy vials
    ["empty vial"]         = { id = 3371,  price = 5,     name = "Empty Vial" },
    ["leaded vial"]        = { id = 3372,  price = 40,    name = "Leaded Vial" },
    ["crystal vial"]       = { id = 8925,  price = 500,   name = "Crystal Vial" },
    -- Blacksmithing / Engineering flux, coal, stocks
    ["weak flux"]          = { id = 2880,  price = 100,   name = "Weak Flux" },
    ["strong flux"]        = { id = 3466,  price = 2000,  name = "Strong Flux" },
    ["elemental flux"]     = { id = 18567, price = 15000, name = "Elemental Flux" },
    ["coal"]               = { id = 3857,  price = 500,   name = "Coal" },
    ["wooden stock"]       = { id = 4399,  price = 200,   name = "Wooden Stock" },
    ["heavy stock"]        = { id = 4400,  price = 2000,  name = "Heavy Stock" },
    ["blasting powder"]    = { id = 0,     price = 0,     name = "" },
    ["copper modulator"]   = { id = 0,     price = 0,     name = "" },
    -- Enchanting rods & woods
    ["copper rod"]         = { id = 6217,  price = 124,   name = "Copper Rod" },
    ["simple wood"]        = { id = 4470,  price = 38,    name = "Simple Wood" },
    ["star wood"]          = { id = 11291, price = 4500,  name = "Star Wood" },
    -- Cooking spices & staples
    ["mild spices"]        = { id = 2678,  price = 5,     name = "Mild Spices" },
    ["hot spices"]         = { id = 2692,  price = 40,    name = "Hot Spices" },
    ["soothing spices"]    = { id = 3713,  price = 160,   name = "Soothing Spices" },
    ["refreshing spring water"] = { id = 159, price = 5,  name = "Refreshing Spring Water" },
    ["ice cold milk"]      = { id = 1179,  price = 25,    name = "Ice Cold Milk" },
    ["simple flour"]       = { id = 30817, price = 25,    name = "Simple Flour" },
    -- Profession leveling books & First Aid manuals
    ["expert cookbook"]                   = { id = 16072, price = 10000, name = "Expert Cookbook" },
    ["expert first aid - under wraps"]    = { id = 16084, price = 10000, name = "Expert First Aid - Under Wraps" },
    ["expert fishing - the bass and you"] = { id = 16083, price = 10000, name = "Expert Fishing - The Bass and You" },
    ["manual: heavy silk bandage"]        = { id = 16112, price = 2200,  name = "Manual: Heavy Silk Bandage" },
    ["manual: mageweave bandage"]         = { id = 16113, price = 5000,  name = "Manual: Mageweave Bandage" },
}

-- Remove empty placeholders so nil checks stay clean
VendorItems.EASY["blasting powder"] = nil
VendorItems.EASY["copper modulator"] = nil
VendorItems.EASY["cured light hide"] = nil
VendorItems.EASY["cerulean dye"] = nil -- Alchemist-crafted in WoW: Forever (2x Frilled Lichen + Empty Vial), not a vendor item

-- Limited-stock / harder-to-get vendor reagents (marked limited = true)
VendorItems.LIMITED = {
    ["silver contact"]        = { id = 4404,  price = 500,   name = "Silver Contact", limited = true },
    ["gyrochronatom"]         = { id = 4389,  price = 3000,  name = "Gyrochronatom", limited = true },
    ["shadowgem"]             = { id = 1210,  price = 2500,  name = "Shadowgem", limited = true },
    ["moss agate"]            = { id = 1206,  price = 2000,  name = "Moss Agate", limited = true },
    ["jade"]                  = { id = 1529,  price = 7000,  name = "Jade", limited = true },
    ["citrine"]               = { id = 3864,  price = 9000,  name = "Citrine", limited = true },
    ["elixir of fortitude"]   = { id = 3825,  price = 1500,  name = "Elixir of Fortitude", limited = true },
    ["engineer's ink"]        = { id = 10647, price = 2000,  name = "Engineer's Ink", limited = true },
    ["blank parchment"]       = { id = 10648, price = 500,   name = "Blank Parchment", limited = true },
    ["strange dust"]          = { id = 10940, price = 400,   name = "Strange Dust", limited = true },
    ["lesser magic essence"]  = { id = 10938, price = 800,   name = "Lesser Magic Essence", limited = true },
    ["soul dust"]             = { id = 11083, price = 2000,  name = "Soul Dust", limited = true },
    ["lesser astral essence"] = { id = 10998, price = 4000,  name = "Lesser Astral Essence", limited = true },
}

-- Intermediate craftables so recipe pricing can evaluate raw mats vs buying bolts/powder on AH
VendorItems.SUB_CRAFTS = {
    ["bolt of linen cloth"]      = { matName = "Linen Cloth",     matID = 2589,  matQty = 2 },
    ["bolt of woolen cloth"]     = { matName = "Wool Cloth",      matID = 2592,  matQty = 3 },
    ["bolt of silk cloth"]       = { matName = "Silk Cloth",      matID = 4306,  matQty = 4 },
    ["bolt of mageweave"]        = { matName = "Mageweave Cloth", matID = 4338,  matQty = 4 },
    ["bolt of mageweave cloth"]  = { matName = "Mageweave Cloth", matID = 4338,  matQty = 4 },
    ["bolt of runecloth"]        = { matName = "Runecloth",       matID = 14047, matQty = 4 },
    ["rough blasting powder"]    = { matName = "Rough Stone",     matID = 2835,  matQty = 1 },
    ["coarse blasting powder"]   = { matName = "Coarse Stone",    matID = 2836,  matQty = 1 },
    ["heavy blasting powder"]    = { matName = "Heavy Stone",     matID = 2838,  matQty = 1 },
    ["solid blasting powder"]    = { matName = "Solid Stone",     matID = 7912,  matQty = 2 },
    ["dense blasting powder"]    = { matName = "Dense Stone",     matID = 12365, matQty = 2 },
}

-- Build ID lookup for easy/limited static vendor tables
VendorItems.BY_ID = {}
for _, tbl in ipairs({ VendorItems.EASY, VendorItems.LIMITED }) do
    for _, v in pairs(tbl) do
        if v.id and v.id > 0 and v.price and v.price > 0 then
            VendorItems.BY_ID[v.id] = v
        end
    end
end

function VendorItems.GetVendorInfo(nameLower, itemID)
    local staticRec = (itemID and VendorItems.BY_ID[itemID])
        or (nameLower and (VendorItems.EASY[nameLower] or VendorItems.LIMITED[nameLower]))
        or nil
    local vp = ns.DB and ns.DB.raw and ns.DB.raw.vendorPrices
    if vp then
        local rec = nil
        if itemID and vp.byID and vp.byID[itemID] then
            rec = vp.byID[itemID]
        elseif nameLower and vp.byName and vp.byName[nameLower] then
            rec = vp.byName[nameLower]
        end
        if type(rec) == "table" and rec.name and rec.name ~= "" then
            if staticRec and staticRec.limited and not rec.limited then
                rec.limited = true
            end
            return rec
        end
    end
    return staticRec
end

function VendorItems.EstimateVendorBuyPrice(itemID, vInfo, closestV)
    if vInfo and vInfo.price and vInfo.price > 0 then
        return vInfo.price, false
    end
    if closestV and itemID and itemID > 0 then
        local vSell = (ns.Compat and ns.Compat.GetVendorSell and ns.Compat.GetVendorSell(itemID)) or 0
        if vSell <= 0 and ns.Compat and ns.Compat.GetItemInfo then
            vSell = select(11, ns.Compat.GetItemInfo(itemID)) or 0
        end
        if vSell and vSell > 0 then
            return vSell * 4, true
        end
    end
    return nil, false
end

function VendorItems.GetAllKnownVendorItems()
    local out = {}
    for id, rec in pairs(VendorItems.BY_ID) do
        if id and id > 0 and rec and rec.price and rec.price > 0 and not rec.bop then
            out[id] = rec
        end
    end
    local vp = ns.DB and ns.DB.raw and ns.DB.raw.vendorPrices and ns.DB.raw.vendorPrices.byID
    if vp then
        for id, rec in pairs(vp) do
            if type(id) == "number" and id > 0 and type(rec) == "table" and rec.name and rec.name ~= "" and rec.price and rec.price > 0 then
                if rec.bop then
                    out[id] = nil
                else
                    local staticRec = VendorItems.BY_ID[id]
                    if staticRec and staticRec.limited and not rec.limited then
                        rec.limited = true
                    end
                    out[id] = rec
                end
            end
        end
    end
    return out
end

function VendorItems.GetSubCraft(nameLower)
    return nameLower and VendorItems.SUB_CRAFTS[nameLower] or nil
end

local questieMods = nil
local questieChecked = false
local vendorQueryCache = {}
local closestVendorCache = {}
local craftIndex = nil
local learnedByOutputCache = nil
local learnedByOutputCount = -1

VendorItems.SMELTING_RECIPES = {
    [2840]  = { prof = "Mining", reqSkill = 1,   recipe = "Smelt Copper",    yield = 1, mats = { { id = 2770, qty = 1 } } },
    [3576]  = { prof = "Mining", reqSkill = 65,  recipe = "Smelt Tin",       yield = 1, mats = { { id = 2771, qty = 1 } } },
    [2841]  = { prof = "Mining", reqSkill = 65,  recipe = "Smelt Bronze",    yield = 2, mats = { { id = 2840, qty = 1 }, { id = 3576, qty = 1 } } },
    [2842]  = { prof = "Mining", reqSkill = 75,  recipe = "Smelt Silver",    yield = 1, mats = { { id = 2775, qty = 1 } } },
    [3575]  = { prof = "Mining", reqSkill = 125, recipe = "Smelt Iron",      yield = 1, mats = { { id = 2772, qty = 1 } } },
    [3577]  = { prof = "Mining", reqSkill = 155, recipe = "Smelt Gold",      yield = 1, mats = { { id = 2776, qty = 1 } } },
    [3859]  = { prof = "Mining", reqSkill = 165, recipe = "Smelt Steel",     yield = 1, mats = { { id = 3575, qty = 1 }, { id = 3857, qty = 1 } } },
    [3860]  = { prof = "Mining", reqSkill = 175, recipe = "Smelt Mithril",   yield = 1, mats = { { id = 3858, qty = 1 } } },
    [6037]  = { prof = "Mining", reqSkill = 230, recipe = "Smelt Truesilver",yield = 1, mats = { { id = 7911, qty = 1 } } },
    [12359] = { prof = "Mining", reqSkill = 250, recipe = "Smelt Thorium",   yield = 1, mats = { { id = 10620, qty = 1 } } },
    [11371] = { prof = "Mining", reqSkill = 230, recipe = "Smelt Dark Iron", yield = 1, mats = { { id = 11370, qty = 8 } } },
}

function VendorItems.InvalidateCraftIndex()
    craftIndex = nil
    learnedByOutputCache = nil
    learnedByOutputCount = -1
end

local function getQuestieModules()
    if questieMods then
        return questieMods
    end
    if not QuestieLoader or not QuestieLoader.ImportModule then
        return nil
    end
    local ok1, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
    local ok2, zdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "ZoneDB")
    local ok3, hbd = pcall(QuestieLoader.ImportModule, QuestieLoader, "HBD")
    if ok1 and ok2 and ok3 and qdb and qdb.QueryItemSingle and qdb.QueryNPCSingle and zdb and hbd then
        questieMods = { QuestieDB = qdb, ZoneDB = zdb, HBD = hbd }
        return questieMods
    end
    if questieChecked then
        return nil
    end
    questieChecked = true
    return nil
end

function VendorItems.FormatDistance(yards, sameContinent)
    if sameContinent == false then
        return "other continent"
    end
    if not yards or yards < 0 then
        return ""
    end
    if yards < 1000 then
        return string.format("%d yd", math.floor(yards + 0.5))
    end
    return string.format("%.1fk yd", yards / 1000)
end

local function resolveZoneName(uiMapId, areaId)
    if C_Map and C_Map.GetMapInfo and uiMapId then
        local ok, info = pcall(C_Map.GetMapInfo, uiMapId)
        if ok and info and info.name and info.name ~= "" then
            return info.name
        end
    end
    return areaId and ("Zone " .. tostring(areaId)) or "Unknown Zone"
end

local MAP_CONTINENT = {
    [1411] = 1, [1412] = 1, [1413] = 1, [1438] = 1, [1440] = 1, [1443] = 1, [1445] = 1, [1446] = 1, [1452] = 1, [1454] = 1, [1456] = 1, [1457] = 1,
    [1417] = 0, [1420] = 0, [1426] = 0, [1429] = 0, [1434] = 0, [1453] = 0, [1455] = 0, [1458] = 0,
}

VendorItems.BUILTIN_VENDOR_GROUPS = {
    tailor = { 2320, 2321, 4291, 8343, 14341, 2324, 6260, 2604, 4341, 6261, 4342, 2605, 4340, 10290, 2325 },
    leather = { 2320, 2321, 4291, 8343, 14341, 4289, 2604, 2605, 4340, 6260 },
    alchemy = { 3371, 3372, 8925 },
    smith = { 2880, 3466, 18567, 3857 },
    eng = { 4399, 4400, 2880, 3466, 3857, 4404, 4389, 10647, 10648 },
    enchant = { 6217, 4470, 11291 },
    cooking = { 2678, 2692, 3713, 159, 1179, 30817 },
    cooking_books = { 16072 },
    fa_books = { 16084, 16112, 16113 },
    fishing_books = { 16083 },
}

VendorItems.BUILTIN_VENDORS = {
    -- Orgrimmar (Horde)
    { npcName = "Borya",             uiMapId = 1454, zoneName = "Orgrimmar",        x = 63.0, y = 51.2, faction = "H",    groups = { "tailor" } },
    { npcName = "Tamar",             uiMapId = 1454, zoneName = "Orgrimmar",        x = 63.0, y = 45.2, faction = "H",    groups = { "leather" } },
    { npcName = "Kor'geld",          uiMapId = 1454, zoneName = "Orgrimmar",        x = 56.2, y = 34.4, faction = "H",    groups = { "alchemy" } },
    { npcName = "Sumi",              uiMapId = 1454, zoneName = "Orgrimmar",        x = 82.6, y = 22.8, faction = "H",    groups = { "smith" } },
    { npcName = "Sovik",             uiMapId = 1454, zoneName = "Orgrimmar",        x = 75.6, y = 25.2, faction = "H",    groups = { "eng" } },
    { npcName = "Kithas",            uiMapId = 1454, zoneName = "Orgrimmar",        x = 53.8, y = 38.4, faction = "H",    groups = { "enchant" } },
    { npcName = "Suja",              uiMapId = 1454, zoneName = "Orgrimmar",        x = 57.6, y = 53.6, faction = "H",    groups = { "cooking" } },
    -- Undercity (Horde)
    { npcName = "Millie Gregorian",  uiMapId = 1458, zoneName = "Undercity",        x = 70.8, y = 30.0, faction = "H",    groups = { "tailor" } },
    { npcName = "Joseph Moore",      uiMapId = 1458, zoneName = "Undercity",        x = 70.2, y = 58.6, faction = "H",    groups = { "leather" } },
    { npcName = "Algernon",          uiMapId = 1458, zoneName = "Undercity",        x = 51.8, y = 74.4, faction = "H",    groups = { "alchemy" } },
    { npcName = "Samuel Van Brunt",  uiMapId = 1458, zoneName = "Undercity",        x = 61.4, y = 30.2, faction = "H",    groups = { "smith" } },
    { npcName = "Elizabeth Van Talen",uiMapId = 1458,zoneName = "Undercity",        x = 76.0, y = 74.6, faction = "H",    groups = { "eng" } },
    { npcName = "Thaddeus Webb",     uiMapId = 1458, zoneName = "Undercity",        x = 62.0, y = 60.8, faction = "H",    groups = { "enchant" } },
    { npcName = "Ronald Burch",      uiMapId = 1458, zoneName = "Undercity",        x = 62.6, y = 43.4, faction = "H",    groups = { "cooking" } },
    -- Thunder Bluff (Horde)
    { npcName = "Mahu",              uiMapId = 1456, zoneName = "Thunder Bluff",    x = 43.8, y = 44.6, faction = "H",    groups = { "tailor", "leather" } },
    { npcName = "Mani",              uiMapId = 1456, zoneName = "Thunder Bluff",    x = 47.4, y = 33.4, faction = "H",    groups = { "alchemy" } },
    { npcName = "Kurm Stonehoof",    uiMapId = 1456, zoneName = "Thunder Bluff",    x = 39.4, y = 55.6, faction = "H",    groups = { "smith" } },
    { npcName = "Naal Mistrunner",   uiMapId = 1456, zoneName = "Thunder Bluff",    x = 51.0, y = 52.6, faction = "H",    groups = { "cooking" } },
    -- Stormwind City (Alliance)
    { npcName = "Alexandra Bolero",  uiMapId = 1453, zoneName = "Stormwind City",   x = 43.2, y = 73.6, faction = "A",    groups = { "tailor" } },
    { npcName = "Jillian Tanner",    uiMapId = 1453, zoneName = "Stormwind City",   x = 67.4, y = 49.4, faction = "A",    groups = { "leather" } },
    { npcName = "Maria Lumere",      uiMapId = 1453, zoneName = "Stormwind City",   x = 46.2, y = 78.6, faction = "A",    groups = { "alchemy" } },
    { npcName = "Kaita Deepforge",   uiMapId = 1453, zoneName = "Stormwind City",   x = 56.4, y = 16.8, faction = "A",    groups = { "smith" } },
    { npcName = "Billibub Cogspinner",uiMapId = 1453,zoneName = "Stormwind City",   x = 55.2, y = 7.6,  faction = "A",    groups = { "eng" } },
    { npcName = "Jessara Cordell",   uiMapId = 1453, zoneName = "Stormwind City",   x = 42.8, y = 64.4, faction = "A",    groups = { "enchant" } },
    { npcName = "Erika Tate",        uiMapId = 1453, zoneName = "Stormwind City",   x = 77.6, y = 53.0, faction = "A",    groups = { "cooking" } },
    -- Ironforge (Alliance)
    { npcName = "Outfitter Eric",    uiMapId = 1455, zoneName = "Ironforge",        x = 43.2, y = 29.2, faction = "A",    groups = { "tailor" } },
    { npcName = "Bombus Finespindle",uiMapId = 1455, zoneName = "Ironforge",        x = 39.6, y = 34.2, faction = "A",    groups = { "leather" } },
    { npcName = "Soolie Berryfizz",  uiMapId = 1455, zoneName = "Ironforge",        x = 66.6, y = 54.6, faction = "A",    groups = { "alchemy" } },
    { npcName = "Burdrak Harglhelm", uiMapId = 1455, zoneName = "Ironforge",        x = 50.8, y = 43.6, faction = "A",    groups = { "smith" } },
    { npcName = "Gearcutter Cogspinner",uiMapId = 1455,zoneName = "Ironforge",      x = 67.8, y = 43.0, faction = "A",    groups = { "eng" } },
    { npcName = "Tilli Thistlefuzz", uiMapId = 1455, zoneName = "Ironforge",        x = 60.8, y = 44.8, faction = "A",    groups = { "enchant" } },
    { npcName = "Emrul Riknussun",   uiMapId = 1455, zoneName = "Ironforge",        x = 60.4, y = 38.2, faction = "A",    groups = { "cooking" } },
    -- Darnassus (Alliance)
    { npcName = "Elynna",            uiMapId = 1457, zoneName = "Darnassus",        x = 64.4, y = 21.6, faction = "A",    groups = { "tailor" } },
    { npcName = "Saenorion",         uiMapId = 1457, zoneName = "Darnassus",        x = 63.8, y = 22.2, faction = "A",    groups = { "leather" } },
    { npcName = "Ulthir",            uiMapId = 1457, zoneName = "Darnassus",        x = 55.6, y = 24.4, faction = "A",    groups = { "alchemy" } },
    { npcName = "Mythrin'dir",       uiMapId = 1457, zoneName = "Darnassus",        x = 60.6, y = 19.0, faction = "A",    groups = { "enchant" } },
    { npcName = "Fyldan",            uiMapId = 1457, zoneName = "Darnassus",        x = 48.6, y = 21.6, faction = "A",    groups = { "cooking" } },
    -- Booty Bay (Neutral)
    { npcName = "Xizk Goodstitch",   uiMapId = 1434, zoneName = "Booty Bay",        x = 28.6, y = 76.8, faction = "BOTH", groups = { "tailor" } },
    { npcName = "Rikqiz",            uiMapId = 1434, zoneName = "Booty Bay",        x = 28.4, y = 76.6, faction = "BOTH", groups = { "leather" } },
    { npcName = "Glyx Brewright",    uiMapId = 1434, zoneName = "Booty Bay",        x = 28.0, y = 78.0, faction = "BOTH", groups = { "alchemy" } },
    { npcName = "Zarena Cromwind",   uiMapId = 1434, zoneName = "Booty Bay",        x = 28.4, y = 75.4, faction = "BOTH", groups = { "smith" } },
    { npcName = "Mazk Snipeshot",    uiMapId = 1434, zoneName = "Booty Bay",        x = 28.6, y = 75.0, faction = "BOTH", groups = { "eng" } },
    { npcName = "Kelsey Yance",      uiMapId = 1434, zoneName = "Booty Bay",        x = 28.2, y = 74.4, faction = "BOTH", groups = { "cooking" } },
    -- Profession leveling books & First Aid manuals
    { npcName = "Shandrina",         uiMapId = 1440, zoneName = "Ashenvale",        x = 49.5, y = 67.1, faction = "A",    groups = { "cooking_books" } },
    { npcName = "Wulan",             uiMapId = 1443, zoneName = "Desolace",         x = 26.2, y = 69.7, faction = "H",    groups = { "cooking_books" } },
    { npcName = "Deneb Walker",      uiMapId = 1417, zoneName = "Arathi Highlands", x = 27.0, y = 58.8, faction = "A",    groups = { "fa_books" } },
    { npcName = "Balai Lok'Wein",    uiMapId = 1445, zoneName = "Dustwallow Marsh", x = 36.5, y = 30.4, faction = "H",    groups = { "fa_books" } },
    { npcName = "Old Man Heming",    uiMapId = 1434, zoneName = "Booty Bay",        x = 27.4, y = 77.0, faction = "BOTH", groups = { "fishing_books" } },
}

local builtinVendorsByItem = nil

local function getBuiltinVendorsForItem(itemID)
    if not itemID or itemID <= 0 then
        return nil
    end
    if not builtinVendorsByItem then
        builtinVendorsByItem = {}
        for i = 1, #VendorItems.BUILTIN_VENDORS do
            local v = VendorItems.BUILTIN_VENDORS[i]
            if v and v.groups then
                for g = 1, #v.groups do
                    local gIds = VendorItems.BUILTIN_VENDOR_GROUPS[v.groups[g]]
                    if gIds then
                        for k = 1, #gIds do
                            local iid = gIds[k]
                            local bucket = builtinVendorsByItem[iid]
                            if not bucket then
                                bucket = {}
                                builtinVendorsByItem[iid] = bucket
                            end
                            bucket[#bucket + 1] = v
                        end
                    end
                end
            end
        end
    end
    return builtinVendorsByItem[itemID]
end

local function resolveMapContinent(uiMapId)
    if not uiMapId then
        return nil
    end
    if MAP_CONTINENT[uiMapId] ~= nil then
        return MAP_CONTINENT[uiMapId]
    end
    if C_Map and C_Map.GetMapInfo then
        local cur = uiMapId
        for _ = 1, 5 do
            if cur == 1414 then
                return 1
            elseif cur == 1415 then
                return 0
            end
            local ok, info = pcall(C_Map.GetMapInfo, cur)
            if not ok or not info or not info.parentMapID or info.parentMapID == 0 or info.parentMapID == cur then
                break
            end
            cur = info.parentMapID
        end
    end
    return nil
end

local function findStandaloneVendor(itemID)
    if not itemID or itemID <= 0 then
        return nil
    end
    local playerFaction = (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "H"
        or ((UnitFactionGroup and UnitFactionGroup("player") == "Alliance") and "A" or nil)

    local pool = {}
    local seen = {}
    local function addCandidate(v, learned)
        if type(v) ~= "table" or not v.uiMapId or not v.x or not v.y then
            return
        end
        local fac = v.faction or "BOTH"
        if playerFaction and fac ~= "BOTH" and fac ~= playerFaction then
            return
        end
        local key = tostring(v.npcName or "") .. ":" .. tostring(v.uiMapId)
        if seen[key] then
            return
        end
        seen[key] = true
        pool[#pool + 1] = {
            npcName = v.npcName or "Vendor",
            uiMapId = v.uiMapId,
            zoneName = v.zoneName or resolveZoneName(v.uiMapId),
            x = v.x,
            y = v.y,
            learned = learned == true,
        }
    end

    local vLocs = ns.DB and ns.DB.raw and ns.DB.raw.vendorLocations and ns.DB.raw.vendorLocations[itemID]
    if type(vLocs) == "table" then
        for i = 1, #vLocs do
            addCandidate(vLocs[i], true)
        end
    end
    local builtins = getBuiltinVendorsForItem(itemID)
    if builtins then
        for i = 1, #builtins do
            addCandidate(builtins[i], false)
        end
    end

    if #pool == 0 then
        return nil
    end

    local playerMapId = (C_Map and C_Map.GetBestMapForUnit) and C_Map.GetBestMapForUnit("player") or nil
    local px, py = nil, nil
    if playerMapId and C_Map and C_Map.GetPlayerMapPosition then
        local okPos, pos = pcall(C_Map.GetPlayerMapPosition, playerMapId, "player")
        if okPos and pos and pos.GetXY then
            local okXY, rx, ry = pcall(pos.GetXY, pos)
            if okXY and rx and ry and rx > 0 and ry > 0 then
                px = rx * 100.0
                py = ry * 100.0
            end
        end
    end
    local playerCont = resolveMapContinent(playerMapId)

    local scored = {}
    for i = 1, #pool do
        local c = pool[i]
        local cCont = resolveMapContinent(c.uiMapId)
        local score = 10000
        local yards = nil
        local sameCont = nil
        if playerMapId and c.uiMapId == playerMapId then
            sameCont = true
            if px and py then
                local dx = c.x - px
                local dy = c.y - py
                yards = math.sqrt(dx * dx + dy * dy) * 15.0
                score = yards
            else
                score = 500
            end
        elseif playerCont ~= nil and cCont ~= nil then
            if playerCont == cCont then
                sameCont = true
                score = 5000 + (c.uiMapId % 100)
            else
                sameCont = false
                score = 500000
            end
        end
        scored[#scored + 1] = {
            npcName = c.npcName,
            uiMapId = c.uiMapId,
            zoneName = c.zoneName,
            x = c.x,
            y = c.y,
            yards = yards,
            sameContinent = sameCont,
            score = score,
            learned = c.learned,
        }
    end

    table.sort(scored, function(a, b)
        if a.score ~= b.score then
            return a.score < b.score
        end
        return (a.npcName or "") < (b.npcName or "")
    end)

    local best = scored[1]
    local alts = {}
    for i = 2, math.min(3, #scored) do
        alts[#alts + 1] = scored[i]
    end
    best.totalVendors = #scored
    best.alternatives = alts
    return best
end

function VendorItems.FindClosestVendor(itemID)
    if not itemID or itemID <= 0 then
        return nil
    end
    local nowT = (GetTime and GetTime()) or 0
    local cvCached = closestVendorCache[itemID]
    if cvCached and (nowT - cvCached.ts) < 2.0 then
        return cvCached.res or nil
    end

    local qm = getQuestieModules()
    if not qm then
        local fallback = findStandaloneVendor(itemID)
        closestVendorCache[itemID] = { ts = nowT, res = fallback or false }
        return fallback
    end
    local qdb, zdb, hbd = qm.QuestieDB, qm.ZoneDB, qm.HBD

    local rawVendors = vendorQueryCache[itemID]
    if rawVendors == nil then
        local ok, res = pcall(qdb.QueryItemSingle, itemID, "vendors")
        if ok and type(res) == "table" and #res > 0 then
            rawVendors = res
        else
            rawVendors = false
        end
        vendorQueryCache[itemID] = rawVendors
    end
    if not rawVendors then
        local fallback = findStandaloneVendor(itemID)
        closestVendorCache[itemID] = { ts = nowT, res = fallback or false }
        return fallback
    end

    local okP, playerX, playerY, playerInstance = pcall(hbd.GetPlayerWorldPosition, hbd)
    if not okP or not playerX or not playerY then
        playerX, playerY, playerInstance = nil, nil, nil
    end

    local bestByNpc = {}
    local candidates = {}

    for i = 1, #rawVendors do
        local npcId = rawVendors[i]
        local okF, friendly = pcall(qdb.QueryNPCSingle, npcId, "friendlyToFaction")
        local isFriendly = true
        if okF and qdb.IsFriendlyToPlayer then
            local okChk, chk = pcall(qdb.IsFriendlyToPlayer, friendly)
            if okChk then
                isFriendly = (chk == true)
            end
        end
        if isFriendly then
            local okS, spawns = pcall(qdb.QueryNPCSingle, npcId, "spawns")
            if okS and type(spawns) == "table" then
                local okN, npcName = pcall(qdb.QueryNPCSingle, npcId, "name")
                npcName = (okN and type(npcName) == "string" and npcName ~= "") and npcName or ("NPC #" .. tostring(npcId))

                for areaId, coordsList in pairs(spawns) do
                    if type(coordsList) == "table" then
                        for c = 1, #coordsList do
                            local pt = coordsList[c]
                            if type(pt) == "table" and pt[1] and pt[2] then
                                local targetArea = areaId
                                local sx, sy = pt[1], pt[2]
                                if (sx == -1 or sy == -1) and zdb.GetDungeonLocation then
                                    local okD, dLoc = pcall(zdb.GetDungeonLocation, zdb, areaId)
                                    if okD and type(dLoc) == "table" and dLoc[1] then
                                        targetArea = dLoc[1][1] or areaId
                                        sx = dLoc[1][2] or 50
                                        sy = dLoc[1][3] or 50
                                    end
                                end
                                if sx > 0 and sy > 0 then
                                    local okU, uiMapId = pcall(zdb.GetUiMapIdByAreaId, zdb, targetArea)
                                    if okU and uiMapId then
                                        local okW, wx, wy, wInstance = pcall(hbd.GetWorldCoordinatesFromZone, hbd, sx / 100.0, sy / 100.0, uiMapId)
                                        local yards = 999999
                                        local sameCont = false
                                        local score = 999999999
                                        if okW and wx and wy and playerX and playerY then
                                            local dx = wx - playerX
                                            local dy = wy - playerY
                                            yards = math.sqrt(dx * dx + dy * dy)
                                            sameCont = (playerInstance ~= nil and wInstance == playerInstance)
                                            score = sameCont and yards or (500000 + yards)
                                        elseif playerX and playerY then
                                            sameCont = false
                                        else
                                            sameCont = nil
                                        end

                                        local rec = {
                                            npcId = npcId,
                                            npcName = npcName,
                                            uiMapId = uiMapId,
                                            areaId = targetArea,
                                            zoneName = resolveZoneName(uiMapId, targetArea),
                                            x = sx,
                                            y = sy,
                                            yards = (playerX and playerY) and yards or nil,
                                            sameContinent = sameCont,
                                            score = score,
                                        }
                                        local prev = bestByNpc[npcId]
                                        if not prev or rec.score < prev.score then
                                            bestByNpc[npcId] = rec
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    for _, rec in pairs(bestByNpc) do
        candidates[#candidates + 1] = rec
    end
    if #candidates == 0 then
        local fallback = findStandaloneVendor(itemID)
        closestVendorCache[itemID] = { ts = nowT, res = fallback or false }
        return fallback
    end

    table.sort(candidates, function(a, b)
        if a.score ~= b.score then
            return a.score < b.score
        end
        return (a.npcName or "") < (b.npcName or "")
    end)

    local best = candidates[1]
    local alts = {}
    for i = 2, math.min(3, #candidates) do
        alts[#alts + 1] = candidates[i]
    end
    best.totalVendors = #candidates
    best.alternatives = alts
    closestVendorCache[itemID] = { ts = nowT, res = best }
    return best
end

local function isCooldownSpec(r)
    if not r then
        return false
    end
    if r.hasCooldown == true or r.cooldown ~= nil then
        return true
    end
    if type(r.recipe) == "string" and string.find(string.lower(r.recipe), "^transmute:") then
        return true
    end
    return false
end

local function buildCuratedReqSkillLookup()
    local byProf = {}
    if ns.ProfessionsData and ns.ProfessionsData.GOLD_RECIPES then
        for profName, list in pairs(ns.ProfessionsData.GOLD_RECIPES) do
            local p = { byOut = {}, byName = {} }
            byProf[profName] = p
            for i = 1, #list do
                local r = list[i]
                if r.reqSkill and r.reqSkill > 0 then
                    if r.outputID and r.outputID > 0 and not p.byOut[r.outputID] then
                        p.byOut[r.outputID] = r.reqSkill
                    end
                    if r.recipe and r.recipe ~= "" and not p.byName[string.lower(r.recipe)] then
                        p.byName[string.lower(r.recipe)] = r.reqSkill
                    end
                end
            end
        end
    end
    if ns.ProfessionsData and ns.ProfessionsData.BRACKETS then
        for profName, list in pairs(ns.ProfessionsData.BRACKETS) do
            local p = byProf[profName]
            if not p then
                p = { byOut = {}, byName = {} }
                byProf[profName] = p
            end
            for i = 1, #list do
                local b = list[i]
                local bReq = b.startSkill
                if bReq and bReq > 0 then
                    if b.outputID and b.outputID > 0 and not p.byOut[b.outputID] then
                        p.byOut[b.outputID] = bReq
                    end
                    if b.recipe and b.recipe ~= "" and not p.byName[string.lower(b.recipe)] then
                        p.byName[string.lower(b.recipe)] = bReq
                    end
                end
                if b.alt then
                    local altReq = b.alt.reqSkill or b.startSkill
                    if altReq and altReq > 0 then
                        if b.alt.outputID and b.alt.outputID > 0 and not p.byOut[b.alt.outputID] then
                            p.byOut[b.alt.outputID] = altReq
                        end
                        if b.alt.recipe and b.alt.recipe ~= "" and not p.byName[string.lower(b.alt.recipe)] then
                            p.byName[string.lower(b.alt.recipe)] = altReq
                        end
                    end
                end
            end
        end
    end
    return byProf
end

local function ensureCraftIndex()
    if craftIndex then
        return craftIndex
    end
    if ns.ProfessionsData and ns.ProfessionsData.SanitizeRecipeDB then
        ns.ProfessionsData.SanitizeRecipeDB()
    end
    craftIndex = {}

    local curatedReq = buildCuratedReqSkillLookup()
    local cdLive = {}
    local liveDB = (ns.DB and ns.DB.raw and ns.DB.raw.recipeDB) or (AstralEdgeDB and AstralEdgeDB.recipeDB)
    if liveDB then
        for profName, tbl in pairs(liveDB) do
            if type(tbl) == "table" then
                local cp = curatedReq[profName]
                for _, lr in pairs(tbl) do
                    if lr and lr.outputID and lr.outputID > 0 and lr.mats and #lr.mats > 0 then
                        local lrReq = (lr.reqSkill and lr.reqSkill > 0) and lr.reqSkill or nil
                        if not lrReq and cp then
                            lrReq = cp.byOut[lr.outputID] or (lr.recipe and cp.byName[string.lower(lr.recipe)]) or nil
                        end
                        if isCooldownSpec(lr) then
                            cdLive[#cdLive + 1] = { profName = profName, lr = lr, reqSkill = lrReq }
                        elseif not craftIndex[lr.outputID] then
                            craftIndex[lr.outputID] = {
                                prof = profName,
                                reqSkill = lrReq,
                                recipe = lr.recipe,
                                mats = lr.mats,
                                yield = math.max(1, lr.yield or 1),
                                fromLiveDB = true,
                                learned = (lr.learned == true),
                                sourceText = lr.sourceText,
                            }
                        end
                    end
                end
            end
        end
    end

    for outID, s in pairs(VendorItems.SMELTING_RECIPES) do
        if not craftIndex[outID] then
            craftIndex[outID] = {
                prof = s.prof,
                reqSkill = s.reqSkill or 1,
                recipe = s.recipe,
                mats = s.mats,
                yield = math.max(1, s.yield or 1),
            }
        end
    end

    if ns.BoostsData and ns.BoostsData.SLOTS then
        for _, slot in pairs(ns.BoostsData.SLOTS) do
            if slot and slot.tiers then
                for i = 1, #slot.tiers do
                    local t = slot.tiers[i]
                    if t.id and t.prof and t.mats and not craftIndex[t.id] then
                        craftIndex[t.id] = {
                            prof = t.prof,
                            reqSkill = t.reqSkill or 1,
                            recipe = t.name,
                            mats = t.mats,
                            yield = 1,
                        }
                    end
                end
            end
        end
    end

    if ns.ProfessionsData and ns.ProfessionsData.GOLD_RECIPES then
        local cdGold = {}
        for profName, list in pairs(ns.ProfessionsData.GOLD_RECIPES) do
            for i = 1, #list do
                local r = list[i]
                if r.outputID and r.mats then
                    if isCooldownSpec(r) then
                        cdGold[#cdGold + 1] = { profName = profName, r = r }
                    elseif not craftIndex[r.outputID] then
                        craftIndex[r.outputID] = {
                            prof = profName,
                            reqSkill = r.reqSkill or 1,
                            recipe = r.recipe,
                            mats = r.mats,
                            yield = math.max(1, r.yield or 1),
                        }
                    end
                end
            end
        end
        for i = 1, #cdGold do
            local entry = cdGold[i]
            local r = entry.r
            if not craftIndex[r.outputID] then
                craftIndex[r.outputID] = {
                    prof = entry.profName,
                    reqSkill = r.reqSkill or 1,
                    recipe = r.recipe,
                    mats = r.mats,
                    yield = math.max(1, r.yield or 1),
                    hasCooldown = true,
                }
            end
        end
    end

    if ns.ProfessionsData and ns.ProfessionsData.BRACKETS then
        for profName, list in pairs(ns.ProfessionsData.BRACKETS) do
            for i = 1, #list do
                local b = list[i]
                local crafts = math.max(1, b.crafts or 1)
                if b.outputID and b.mats and not craftIndex[b.outputID] then
                    local perMats = {}
                    for m = 1, #b.mats do
                        perMats[#perMats + 1] = {
                            id = b.mats[m].id,
                            qty = math.max(1, math.floor((b.mats[m].qty / crafts) + 0.5)),
                        }
                    end
                    craftIndex[b.outputID] = {
                        prof = profName,
                        reqSkill = b.startSkill or 1,
                        recipe = b.recipe,
                        mats = perMats,
                        yield = 1,
                        hasCooldown = isCooldownSpec(b) or nil,
                    }
                end
                if b.alt and b.alt.outputID and b.alt.mats and not craftIndex[b.alt.outputID] then
                    local altCrafts = math.max(1, b.alt.crafts or crafts)
                    local perMats = {}
                    for m = 1, #b.alt.mats do
                        perMats[#perMats + 1] = {
                            id = b.alt.mats[m].id,
                            qty = math.max(1, math.floor((b.alt.mats[m].qty / altCrafts) + 0.5)),
                        }
                    end
                    craftIndex[b.alt.outputID] = {
                        prof = profName,
                        reqSkill = b.startSkill or 1,
                        recipe = b.alt.recipe,
                        mats = perMats,
                        yield = 1,
                        hasCooldown = isCooldownSpec(b.alt) or nil,
                    }
                end
            end
        end
    end

    for i = 1, #cdLive do
        local entry = cdLive[i]
        local lr = entry.lr
        if not craftIndex[lr.outputID] then
            craftIndex[lr.outputID] = {
                prof = entry.profName,
                reqSkill = entry.reqSkill,
                recipe = lr.recipe,
                mats = lr.mats,
                yield = math.max(1, lr.yield or 1),
                fromLiveDB = true,
                learned = (lr.learned == true),
                sourceText = lr.sourceText,
                hasCooldown = true,
            }
        end
    end

    return craftIndex
end

local function findLiveTradeSkillCraft(itemID)
    if not itemID or itemID <= 0 or not C_TradeSkillUI or not C_TradeSkillUI.GetRecipeSchematic then
        return nil
    end
    local recInfo = ProfessionsFrame
        and ProfessionsFrame.CraftingPage
        and ProfessionsFrame.CraftingPage.SchematicForm
        and ProfessionsFrame.CraftingPage.SchematicForm.currentRecipeInfo
    if not recInfo or not recInfo.recipeID then
        return nil
    end
    local okS, schem = pcall(C_TradeSkillUI.GetRecipeSchematic, recInfo.recipeID, false)
    if not okS or not schem or schem.outputItemID ~= itemID or not schem.reagentSlotSchematics then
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
    local profName = "Craft"
    if C_TradeSkillUI.GetChildProfessionInfo then
        local okP, pInfo = pcall(C_TradeSkillUI.GetChildProfessionInfo)
        if okP and pInfo and pInfo.professionName and pInfo.professionName ~= "" then
            profName = pInfo.professionName
        end
    end
    return {
        prof = profName,
        reqSkill = recInfo.skillLevel or 1,
        recipe = schem.name or recInfo.name,
        mats = mats,
        yield = math.max(1, schem.quantityMin or 1),
    }
end

function VendorItems.FindCraftSource(itemID, house)
    if not itemID or itemID <= 0 then
        return nil
    end
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H"
    local idx = ensureCraftIndex()
    local spec = idx[itemID]

    if not spec and ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes and ns.Compat then
        local learnedTbl = ns.DB.raw.learnedRecipes
        if not learnedByOutputCache then
            learnedByOutputCache = {}
            for _, lr in pairs(learnedTbl) do
                if lr and lr.outputName and lr.reagents and #lr.reagents > 0 then
                    local oLow = string.lower(lr.outputName)
                    if not learnedByOutputCache[oLow] then
                        learnedByOutputCache[oLow] = lr
                    end
                end
            end
        end
        local itemName = ns.Compat.GetItemName(itemID)
        local itemLow = itemName and string.lower(itemName) or nil
        local lr = itemLow and itemLow ~= "" and (
            learnedByOutputCache[itemLow]
            or learnedByOutputCache["a " .. itemLow]
            or learnedByOutputCache["an " .. itemLow]
        ) or nil
        if lr then
            local resolvedMats = {}
            local allIds = true
            for m = 1, #lr.reagents do
                local rg = lr.reagents[m]
                local matID = rg.name and ns.Compat.ResolveItemIDByName(rg.name) or nil
                if matID then
                    resolvedMats[#resolvedMats + 1] = { id = matID, name = rg.name, qty = rg.qty or 1 }
                else
                    allIds = false
                    resolvedMats[#resolvedMats + 1] = { id = nil, name = rg.name, qty = rg.qty or 1 }
                end
            end
            if allIds or #resolvedMats > 0 then
                spec = {
                    prof = lr.prof or "Craft",
                    reqSkill = (lr.reqSkill and lr.reqSkill > 0) and lr.reqSkill or nil,
                    recipe = itemName,
                    mats = resolvedMats,
                    yield = 1,
                }
            end
        end
    end

    if not spec or not spec.mats then
        spec = findLiveTradeSkillCraft(itemID)
    end

    if not spec or not spec.mats then
        return nil
    end

    local totalCost = 0
    local allPriced = true
    local matsDetail = {}
    for i = 1, #spec.mats do
        local m = spec.mats[i]
        local matName = m.name or (m.id and ns.Compat and ns.Compat.GetItemName(m.id)) or "Reagent"
        local matLow = string.lower(matName)
        local vInfo = VendorItems.GetVendorInfo(matLow, m.id)
        local q = nil
        if m.id and ns.DB then
            if house == "BEST" and ns.DB.GetBestQuote then
                q = ns.DB.GetBestQuote(m.id, "BEST")
            elseif ns.DB.GetQuote then
                q = ns.DB.GetQuote(m.id, house)
            end
        end
        local ahP = (q and q.p and q.p > 0) and q.p or nil

        local unitPrice, srcTag
        if vInfo and not vInfo.limited and vInfo.price and vInfo.price > 0 then
            if ahP and ahP < vInfo.price then
                unitPrice, srcTag = ahP, "AH"
            else
                unitPrice, srcTag = vInfo.price, "V"
            end
        elseif ahP then
            unitPrice, srcTag = ahP, "AH"
        elseif vInfo and vInfo.price and vInfo.price > 0 then
            unitPrice, srcTag = vInfo.price, "V*"
        else
            unitPrice, srcTag = nil, "?"
            allPriced = false
        end

        local qty = m.qty or 1
        if unitPrice then
            totalCost = totalCost + (unitPrice * qty)
        end
        matsDetail[#matsDetail + 1] = {
            itemID = m.id,
            name = matName,
            qty = qty,
            unitPrice = unitPrice,
            lineCost = unitPrice and (unitPrice * qty) or nil,
            srcTag = srcTag,
        }
    end

    local perUnitCost = allPriced and math.floor(totalCost / math.max(1, spec.yield or 1)) or nil
    local specReq = (spec.reqSkill and spec.reqSkill > 0) and spec.reqSkill or nil
    local charKnown = (spec.recipe and ns.ProfessionsData and ns.ProfessionsData.IsRecipeKnown)
        and ns.ProfessionsData.IsRecipeKnown(spec.recipe) or false
    local selfSkill = (spec.prof and spec.prof ~= "Craft" and ns.ProfessionsData and ns.ProfessionsData.GetCurrentCharSkill)
        and ns.ProfessionsData.GetCurrentCharSkill(spec.prof) or nil
    local unlearned = (spec.fromLiveDB == true and selfSkill ~= nil and selfSkill > 0 and not charKnown and spec.learned ~= true)

    local crafter = nil
    if not unlearned and spec.prof and spec.prof ~= "Craft" then
        if specReq and ns.ProfessionsData and ns.ProfessionsData.GetAccountProfCrafter then
            crafter = ns.ProfessionsData.GetAccountProfCrafter(spec.prof, specReq)
        elseif charKnown and selfSkill and selfSkill > 0 then
            local selfKey = ns.GetCharKey and ns.GetCharKey() or ""
            local selfDisp = (ns.GetCharDisplayName and ns.GetCharDisplayName(selfKey)) or selfKey
            crafter = { char = selfDisp, rank = selfSkill, ready = true, isSelf = true, known = true }
        end
    end

    return {
        prof = spec.prof,
        reqSkill = specReq,
        recipe = spec.recipe,
        matsDetail = matsDetail,
        craftCost = perUnitCost,
        crafter = crafter,
        unlearned = unlearned,
        sourceText = spec.sourceText,
        hasCooldown = (spec.hasCooldown == true),
    }
end

function VendorItems.SetMapWaypoint(uiMapId, x, y, label, itemName)
    if not uiMapId or not x or not y then
        return false
    end
    local setNative = false
    if C_Map and C_Map.CanSetUserWaypointOnMap and UiMapPoint and UiMapPoint.CreateFromCoordinates and C_Map.SetUserWaypoint then
        local okCan, canSet = pcall(C_Map.CanSetUserWaypointOnMap, uiMapId)
        if okCan and canSet then
            local okPt, pt = pcall(UiMapPoint.CreateFromCoordinates, uiMapId, x / 100.0, y / 100.0)
            if okPt and pt then
                local okSet = pcall(C_Map.SetUserWaypoint, pt)
                if okSet then
                    setNative = true
                    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                    end
                end
            end
        end
    end

    local setTomTom = false
    if TomTom and TomTom.AddWaypoint then
        local title = itemName and string.format("%s (%s)", label or "Vendor", itemName) or (label or "Vendor")
        local okTT = pcall(TomTom.AddWaypoint, TomTom, uiMapId, x / 100.0, y / 100.0, {
            title = title,
            crazy = true,
            from = "AstralEdge",
        })
        if okTT then
            setTomTom = true
        end
    end

    if not setNative and not setTomTom then
        return false
    end

    local zoneName = resolveZoneName(uiMapId)
    local linkTxt = ""
    if setNative and C_Map and C_Map.GetUserWaypointHyperlink then
        local okL, link = pcall(C_Map.GetUserWaypointHyperlink)
        if okL and link and link ~= "" then
            linkTxt = " " .. link
        end
    end
    local itemPart = (itemName and itemName ~= "") and (" for " .. itemName) or ""
    ns.Print(string.format("Map Pin set%s: %s (%s %.1f, %.1f)%s", itemPart, label or "Vendor", zoneName, x, y, linkTxt))
    return true
end

function VendorItems.PinClosestVendor(itemID)
    if not itemID then
        ns.Print("Hover an item first (or pass an item name: /ae pin <item>).")
        return false
    end
    local v = VendorItems.FindClosestVendor(itemID)
    local itemName = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(itemID)) or ("Item #" .. tostring(itemID))
    if not v then
        ns.Print("No known vendor location for " .. itemName .. " (visit a merchant selling it to learn its coordinates).")
        return false
    end
    local ok = VendorItems.SetMapWaypoint(v.uiMapId, v.x, v.y, v.npcName, itemName)
    if not ok then
        ns.Print(string.format("Closest vendor for %s: %s in %s (%.1f, %.1f) — cannot pin that map directly.", itemName, v.npcName, v.zoneName, v.x, v.y))
    end
    return ok
end

-- Passive merchant scanner: learns WoW: Forever vendor prices and limited-stock flags automatically
local merchantWatcher = CreateFrame("Frame")
local function sanitizeVendorPrices()
    local vp = ns.DB and ns.DB.raw and ns.DB.raw.vendorPrices
    if not vp then
        return
    end
    if type(vp.byID) == "table" then
        for id, rec in pairs(vp.byID) do
            if type(rec) ~= "table" or not rec.name or rec.name == "" then
                vp.byID[id] = nil
            else
                local staticRec = VendorItems.BY_ID[id] or VendorItems.LIMITED[string.lower(rec.name)]
                if staticRec and staticRec.limited then
                    rec.limited = true
                end
            end
        end
    end
    if type(vp.byName) == "table" then
        for nm, rec in pairs(vp.byName) do
            if type(rec) ~= "table" or not rec.name or rec.name == "" then
                vp.byName[nm] = nil
            else
                local staticRec = (rec.id and VendorItems.BY_ID[rec.id]) or VendorItems.LIMITED[nm]
                if staticRec and staticRec.limited then
                    rec.limited = true
                end
            end
        end
    end
end

merchantWatcher:RegisterEvent("MERCHANT_SHOW")
merchantWatcher:SetScript("OnEvent", function()
    local hasModernMerchant = (C_MerchantFrame and C_MerchantFrame.GetItemInfo) ~= nil
    if not GetMerchantNumItems or (not GetMerchantItemInfo and not hasModernMerchant) then
        return
    end
    if not ns.DB or not ns.DB.raw then
        return
    end
    local vp = ns.DB.raw.vendorPrices
    if not vp then
        vp = { byName = {}, byID = {} }
        ns.DB.raw.vendorPrices = vp
    end

    local num = GetMerchantNumItems() or 0
    local now = ns.GetNow()

    local npcName = UnitName and UnitName("npc") or nil
    local uiMapId = (C_Map and C_Map.GetBestMapForUnit) and C_Map.GetBestMapForUnit("player") or nil
    local vx, vy, zoneName, playerFaction = nil, nil, nil, nil
    if npcName and npcName ~= "" and uiMapId and C_Map and C_Map.GetPlayerMapPosition then
        local okPos, pos = pcall(C_Map.GetPlayerMapPosition, uiMapId, "player")
        if okPos and pos and pos.GetXY then
            local okXY, px, py = pcall(pos.GetXY, pos)
            if okXY and px and py and px > 0 and py > 0 then
                vx = math.floor(px * 1000 + 0.5) / 10
                vy = math.floor(py * 1000 + 0.5) / 10
                zoneName = resolveZoneName(uiMapId)
                playerFaction = (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "H"
                    or ((UnitFactionGroup and UnitFactionGroup("player") == "Alliance") and "A" or "BOTH")
                ns.DB.raw.vendorLocations = ns.DB.raw.vendorLocations or {}
            end
        end
    end

    for i = 1, num do
        local name, price, quantity, numAvailable, extendedCost
        if hasModernMerchant then
            local info = C_MerchantFrame.GetItemInfo(i)
            if type(info) == "table" then
                name = info.name
                price = info.price
                quantity = info.stackCount
                numAvailable = info.numAvailable
                extendedCost = info.hasExtendedCost
            end
        end
        if not name and GetMerchantItemInfo then
            local n, _, p, q, na, _, _, ec = GetMerchantItemInfo(i)
            name, price, quantity, numAvailable, extendedCost = n, p, q, na, ec
        end
        if name and price and price > 0 and not extendedCost then
            local link = GetMerchantItemLink and GetMerchantItemLink(i)
            local itemID = ns.Compat.GetItemIDFromLink(link)
            local bindType = nil
            if (link or itemID) and ns.Compat and ns.Compat.GetItemInfo then
                local _, _, _, _, _, _, _, _, _, _, _, _, _, bt = ns.Compat.GetItemInfo(link or itemID)
                bindType = bt
            end
            local unitPrice = math.floor(price / math.max(1, quantity or 1))
            local staticRec = (itemID and VendorItems.BY_ID[itemID]) or VendorItems.LIMITED[string.lower(name)]
            local isLimited = (numAvailable ~= nil and numAvailable >= 0) or (staticRec ~= nil and staticRec.limited == true)
            local rec = {
                id = itemID or 0,
                name = name,
                price = unitPrice,
                limited = isLimited,
                bop = (bindType == 1) and true or nil,
                ts = now,
            }
            vp.byName[string.lower(name)] = rec
            if itemID then
                vp.byID[itemID] = rec
                ns.Compat.CacheItemName(itemID, name)
                if vx and vy and ns.DB.raw.vendorLocations then
                    local locs = ns.DB.raw.vendorLocations[itemID]
                    if not locs then
                        locs = {}
                        ns.DB.raw.vendorLocations[itemID] = locs
                    end
                    local updated = false
                    for li = 1, #locs do
                        local entry = locs[li]
                        if entry and entry.npcName == npcName and entry.uiMapId == uiMapId then
                            entry.x = vx
                            entry.y = vy
                            entry.zoneName = zoneName
                            entry.faction = playerFaction
                            entry.ts = now
                            updated = true
                            break
                        end
                    end
                    if not updated then
                        table.insert(locs, 1, {
                            npcName = npcName,
                            uiMapId = uiMapId,
                            zoneName = zoneName,
                            x = vx,
                            y = vy,
                            faction = playerFaction,
                            ts = now,
                        })
                        while #locs > 5 do
                            table.remove(locs)
                        end
                    end
                    closestVendorCache[itemID] = nil
                end
            end
        end
    end
end)

function VendorItems.ExportLearnedVendorsLua()
    local vp = ns.DB and ns.DB.raw and ns.DB.raw.vendorPrices and ns.DB.raw.vendorPrices.byID or {}
    local vlocs = ns.DB and ns.DB.raw and ns.DB.raw.vendorLocations or {}

    local itemRows = {}
    for id, rec in pairs(vp) do
        if type(id) == "number" and id > 0 and type(rec) == "table" and rec.price and rec.price > 0 then
            local st = VendorItems.BY_ID[id]
            local differs = (not st) or (st.price ~= rec.price) or ((st.limited == true) ~= (rec.limited == true))
            if differs then
                itemRows[#itemRows + 1] = {
                    id = id,
                    name = rec.name or ("Item #" .. tostring(id)),
                    price = rec.price,
                    limited = (rec.limited == true),
                    status = st and "UPDATED" or "NEW",
                }
            end
        end
    end
    table.sort(itemRows, function(a, b) return a.id < b.id end)

    local locRows = {}
    for id, locs in pairs(vlocs) do
        if type(id) == "number" and id > 0 and type(locs) == "table" and #locs > 0 then
            local nm = (vp[id] and vp[id].name) or (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(id)) or ("Item #" .. tostring(id))
            for li = 1, #locs do
                local l = locs[li]
                if l and l.npcName and l.uiMapId and l.x and l.y then
                    locRows[#locRows + 1] = {
                        id = id,
                        itemName = nm,
                        npc = l.npcName,
                        map = l.uiMapId,
                        zone = l.zoneName or "",
                        x = l.x,
                        y = l.y,
                        fac = l.faction or "BOTH",
                    }
                end
            end
        end
    end
    table.sort(locRows, function(a, b)
        if a.id ~= b.id then return a.id < b.id end
        return tostring(a.npc) < tostring(b.npc)
    end)

    local lines = {
        string.format("-- AstralEdge Learned Vendors Export (%d new/updated prices, %d NPC locations)", #itemRows, #locRows),
        "-- New / Updated Vendor Items:",
    }
    for i = 1, #itemRows do
        local r = itemRows[i]
        lines[#lines + 1] = string.format(
            '    { id = %d, name = %q, price = %d, limited = %s }, -- %s',
            r.id, r.name, r.price, tostring(r.limited), r.status
        )
    end
    lines[#lines + 1] = "-- Learned Vendor NPC Coordinates:"
    for i = 1, #locRows do
        local l = locRows[i]
        lines[#lines + 1] = string.format(
            '    [%d] = { npc = %q, map = %d, zone = %q, x = %.1f, y = %.1f, f = %q }, -- %s',
            l.id, l.npc, l.map, l.zone, l.x, l.y, l.fac, l.itemName
        )
    end
    return table.concat(lines, "\n"), #itemRows, #locRows
end

if ns.On then
    ns.On("PROFESSIONS_UPDATED", function()
        VendorItems.InvalidateCraftIndex()
    end)
    ns.On("DB_READY", function()
        sanitizeVendorPrices()
        VendorItems.InvalidateCraftIndex()
    end)
end
