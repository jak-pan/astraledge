local _, ns = ...

local DemandCatalog = {}
ns.DemandCatalog = DemandCatalog

-- Flat integer-keyed catalog of high-turnaround Raid, Dungeon/Leveling, and Buyable Quest items.
-- boost: velocity score bonus (0..40) reflecting inherent market liquidity.
DemandCatalog.ITEMS = {
    -- RAID consumables & top-tier herbs
    [13468] = { name = "Black Lotus", cat = "RAID", sub = "Herb", boost = 38 },
    [13463] = { name = "Dreamfoil", cat = "RAID", sub = "Herb", boost = 35 },
    [13465] = { name = "Mountain Silversage", cat = "RAID", sub = "Herb", boost = 35 },
    [13466] = { name = "Plaguebloom", cat = "RAID", sub = "Herb", boost = 34 },
    [13464] = { name = "Gromsblood", cat = "RAID", sub = "Herb", boost = 32 },
    [13462] = { name = "Golden Sansam", cat = "RAID", sub = "Herb", boost = 28 },
    [8838]  = { name = "Sungrass", cat = "RAID", sub = "Herb", boost = 26 },
    [3818]  = { name = "Fadeleaf", cat = "RAID", sub = "Herb", boost = 24 },
    [2452]  = { name = "Swiftthistle", cat = "RAID", sub = "Herb", boost = 26 },
    [13452] = { name = "Elixir of the Mongoose", cat = "RAID", sub = "Consumable", boost = 38 },
    [13444] = { name = "Major Mana Potion", cat = "RAID", sub = "Consumable", boost = 40 },
    [13446] = { name = "Major Healing Potion", cat = "RAID", sub = "Consumable", boost = 36 },
    [13457] = { name = "Greater Fire Protection Potion", cat = "RAID", sub = "Consumable", boost = 34 },
    [13458] = { name = "Greater Nature Protection Potion", cat = "RAID", sub = "Consumable", boost = 32 },
    [13459] = { name = "Greater Shadow Protection Potion", cat = "RAID", sub = "Consumable", boost = 32 },
    [13454] = { name = "Greater Arcane Elixir", cat = "RAID", sub = "Consumable", boost = 34 },
    [9264]  = { name = "Elixir of Shadow Power", cat = "RAID", sub = "Consumable", boost = 30 },
    [13510] = { name = "Flask of the Titans", cat = "RAID", sub = "Flask", boost = 34 },
    [13512] = { name = "Flask of Supreme Power", cat = "RAID", sub = "Flask", boost = 34 },
    [13511] = { name = "Flask of Distilled Wisdom", cat = "RAID", sub = "Flask", boost = 30 },
    [10646] = { name = "Goblin Sapper Charge", cat = "RAID", sub = "Engineering", boost = 36 },
    [20520] = { name = "Dark Rune", cat = "RAID", sub = "Consumable", boost = 36 },
    [12820] = { name = "Winterfall Firewater", cat = "RAID", sub = "Consumable", boost = 33 },

    -- DUNGEON & LEVELING staples
    [2589]  = { name = "Linen Cloth", cat = "LEVEL", sub = "Cloth", boost = 30 },
    [2592]  = { name = "Wool Cloth", cat = "LEVEL", sub = "Cloth", boost = 30 },
    [4306]  = { name = "Silk Cloth", cat = "LEVEL", sub = "Cloth", boost = 32 },
    [4338]  = { name = "Mageweave Cloth", cat = "LEVEL", sub = "Cloth", boost = 32 },
    [14047] = { name = "Runecloth", cat = "LEVEL", sub = "Cloth", boost = 36 },
    [2840]  = { name = "Copper Bar", cat = "LEVEL", sub = "Metal", boost = 30 },
    [3576]  = { name = "Tin Bar", cat = "LEVEL", sub = "Metal", boost = 28 },
    [2841]  = { name = "Bronze Bar", cat = "LEVEL", sub = "Metal", boost = 28 },
    [3575]  = { name = "Iron Bar", cat = "LEVEL", sub = "Metal", boost = 30 },
    [3860]  = { name = "Mithril Bar", cat = "LEVEL", sub = "Metal", boost = 32 },
    [12359] = { name = "Thorium Bar", cat = "LEVEL", sub = "Metal", boost = 34 },
    [12363] = { name = "Arcane Crystal", cat = "DUNGEON", sub = "Gem", boost = 35 },
    [12811] = { name = "Righteous Orb", cat = "DUNGEON", sub = "Enchant", boost = 32 },
    [14344] = { name = "Large Brilliant Shard", cat = "DUNGEON", sub = "Enchant", boost = 36 },
    [16203] = { name = "Greater Eternal Essence", cat = "DUNGEON", sub = "Enchant", boost = 34 },
    [16204] = { name = "Illusion Dust", cat = "DUNGEON", sub = "Enchant", boost = 35 },
    [7082]  = { name = "Essence of Air", cat = "DUNGEON", sub = "Elemental", boost = 32 },
    [7080]  = { name = "Essence of Water", cat = "DUNGEON", sub = "Elemental", boost = 30 },
    [7078]  = { name = "Essence of Fire", cat = "DUNGEON", sub = "Elemental", boost = 32 },
    [7076]  = { name = "Essence of Earth", cat = "DUNGEON", sub = "Elemental", boost = 28 },
    [14046] = { name = "Runecloth Bag", cat = "LEVEL", sub = "Bag", boost = 34 },
    [4500]  = { name = "Traveler's Backpack", cat = "LEVEL", sub = "Bag", boost = 28 },
    [20749] = { name = "Brilliant Wizard Oil", cat = "DUNGEON", sub = "Oil", boost = 32 },
    [20748] = { name = "Brilliant Mana Oil", cat = "DUNGEON", sub = "Oil", boost = 32 },
    [18262] = { name = "Elemental Sharpening Stone", cat = "DUNGEON", sub = "Stone", boost = 34 },

    -- BUYABLE QUEST items
    [3829]  = { name = "Frost Oil", cat = "QUEST", sub = "Badlands", quest = "Coolant Heads Prevail / Broken Alliances", zone = "Badlands", level = 40, qty = 1, boost = 24 },
    [4389]  = { name = "Gyrochronatom", cat = "QUEST", sub = "Badlands", quest = "Gyro... What?", zone = "Badlands", level = 40, qty = 1, boost = 24 },
    [929]   = { name = "Healing Potion", cat = "QUEST", sub = "Badlands", quest = "Liquid Stone / Study of the Elements", zone = "Badlands", level = 38, qty = 1, boost = 26 },
    [3823]  = { name = "Lesser Invisibility Potion", cat = "QUEST", sub = "Badlands", quest = "The Stone of the Bindings", zone = "Badlands", level = 40, qty = 1, boost = 22 },
    [3825]  = { name = "Elixir of Fortitude", cat = "QUEST", sub = "Stranglethorn", quest = "Favor for Krazek", zone = "Booty Bay", level = 37, qty = 1, boost = 22 },
    [7919]  = { name = "Patterned Bronze Bracers", cat = "QUEST", sub = "Badlands", quest = "Tremors of the Earth / Gear", zone = "Badlands", level = 42, qty = 1, boost = 18 },
    [4369]  = { name = "Deadly Blunderbuss", cat = "QUEST", sub = "Ashenvale", quest = "Warsong Supplies", zone = "Ashenvale", level = 24, qty = 1, boost = 20 },
    [3719]  = { name = "Hillman's Cloak", cat = "QUEST", sub = "Hillsbrad", quest = "Soothing Turtle Bisque / Leather", zone = "Hillsbrad", level = 28, qty = 1, boost = 18 },
    [10561] = { name = "Mithril Casing", cat = "QUEST", sub = "Un'Goro", quest = "A Little Help From My Friends", zone = "Un'Goro Crater", level = 52, qty = 1, boost = 24 },
    [15994] = { name = "Thorium Widget", cat = "QUEST", sub = "Darkmoon / Writs", quest = "Darkmoon Faire / Craftsman's Writs", zone = "Elwynn / Mulgore", level = 55, qty = 6, boost = 28 },
    [7075]  = { name = "Core of Earth", cat = "QUEST", sub = "Searing Gorge", quest = "Caught! / Incendosaurs", zone = "Searing Gorge", level = 48, qty = 4, boost = 22 },
    [7067]  = { name = "Elemental Earth", cat = "QUEST", sub = "Badlands / Raid", quest = "Study of the Elements / Potions", zone = "Badlands", level = 40, qty = 3, boost = 30 },
    [7068]  = { name = "Elemental Fire", cat = "QUEST", sub = "Raid / Quest", quest = "Fire Protection / Turn-ins", zone = "Arathi / Un'Goro", level = 45, qty = 4, boost = 32 },
    [8153]  = { name = "Wildvine", cat = "QUEST", sub = "Alchemy / Quest", quest = "Wildvine Potion / Class Quests", zone = "Hinterlands / STV", level = 45, qty = 2, boost = 24 },
    [8831]  = { name = "Purple Lotus", cat = "QUEST", sub = "Swamp of Sorrows", quest = "Lotus / Alchemy", zone = "Hinterlands", level = 50, qty = 4, boost = 24 },
    [7912]  = { name = "Solid Stone", cat = "QUEST", sub = "Engineering / Quest", quest = "Solid Blasting Powder / Writs", zone = "Badlands", level = 40, qty = 10, boost = 26 },
    [4364]  = { name = "Coarse Blasting Powder", cat = "QUEST", sub = "Darkmoon", quest = "Coarse Weightstone / Blasting", zone = "Elwynn / Mulgore", level = 20, qty = 10, boost = 20 },
    [4371]  = { name = "Bronze Tube", cat = "QUEST", sub = "Duskwood", quest = "Look To The Stars", zone = "Duskwood", level = 25, qty = 1, boost = 24 },
    [11018] = { name = "Un'Goro Soil", cat = "QUEST", sub = "Darnassus / TB", quest = "Morrowgrain Research", zone = "Un'Goro Crater", level = 50, qty = 10, boost = 24 },
    [11040] = { name = "Morrowgrain", cat = "QUEST", sub = "Darnassus / TB", quest = "Morrowgrain Turn-in", zone = "Darnassus / Thunder Bluff", level = 50, qty = 10, boost = 22 },
    [20404] = { name = "Encrypted Twilight Text", cat = "QUEST", sub = "Silithus", quest = "Cenarion Circle Rep", zone = "Silithus", level = 58, qty = 10, boost = 30 },
    [18512] = { name = "Larval Acid", cat = "QUEST", sub = "EPL / Crafting", quest = "Hide of the Wild / Quests", zone = "Eastern Plaguelands", level = 58, qty = 4, boost = 22 },
    [4234]  = { name = "Heavy Leather", cat = "QUEST", sub = "Leatherworking", quest = "Darkmoon / Leather Turn-ins", zone = "World", level = 25, qty = 10, boost = 26 },
    [8170]  = { name = "Rugged Leather", cat = "QUEST", sub = "Leatherworking", quest = "Darkmoon / Thorium Turn-ins", zone = "World", level = 50, qty = 10, boost = 30 },
    [3712]  = { name = "Turtle Meat", cat = "QUEST", sub = "Hillsbrad / Cooking", quest = "Soothing Turtle Bisque", zone = "Hillsbrad", level = 30, qty = 10, boost = 24 },
    [3713]  = { name = "Soothing Spices", cat = "QUEST", sub = "Vendor / Cooking", quest = "Soothing Turtle Bisque", zone = "Hillsbrad", level = 30, qty = 1, boost = 22 },
    [3729]  = { name = "Soothing Turtle Bisque", cat = "QUEST", sub = "Cooking", quest = "Soothing Turtle Bisque", zone = "Hillsbrad", level = 30, qty = 1, boost = 22 },
    [3404]  = { name = "Buzzard Wing", cat = "QUEST", sub = "Badlands", quest = "Barbecued Buzzard Wings", zone = "Badlands", level = 38, qty = 4, boost = 20 },
    [4655]  = { name = "Giant Clam Meat", cat = "QUEST", sub = "Cooking / Quest", quest = "Clamlette Surprise", zone = "Tanaris", level = 45, qty = 10, boost = 22 },
    [2251]  = { name = "Gooey Spider Leg", cat = "QUEST", sub = "Duskwood", quest = "Duskwood Crab Cakes", zone = "Duskwood", level = 22, qty = 6, boost = 18 },
    [12208] = { name = "Tender Wolf Meat", cat = "QUEST", sub = "Cooking / Quest", quest = "Tender Wolf Steaks", zone = "Hinterlands", level = 45, qty = 12, boost = 22 },
}

-- Build reverse name index (lowercase) for matching live quest log objectives
local nameToID = {}
for itemID, info in pairs(DemandCatalog.ITEMS) do
    if info.name then
        nameToID[string.lower(info.name)] = itemID
    end
end

function DemandCatalog.GetItemMeta(itemID)
    return DemandCatalog.ITEMS[itemID]
end

local function trimStr(s)
    return (string.gsub(tostring(s or ""), "^%s*(.-)%s*$", "%1"))
end

local function parseObjectiveLine(obj)
    if not obj or obj.finished then
        return nil
    end
    local oType = obj.type
    if oType and oType ~= "item" and oType ~= "object" then
        return nil
    end
    local text = trimStr(obj.text or "")
    if text == "" then
        return nil
    end

    -- Format 1 (Classic): "Turtle Meat: 0/10"
    local itemPart, haveStr, needStr = string.match(text, "^(.-):%s*(%d+)%s*/%s*(%d+)")
    if not itemPart then
        -- Format 2 (Modern C_QuestLog): "0/10 Turtle Meat"
        haveStr, needStr, itemPart = string.match(text, "^(%d+)%s*/%s*(%d+)%s+(.+)$")
    end
    if not itemPart and oType == "item" then
        itemPart = text
        haveStr = obj.numFulfilled or 0
        needStr = obj.numRequired or 1
    end
    if not itemPart then
        return nil
    end

    itemPart = trimStr((string.gsub(itemPart, "%s*%(Complete%)%s*$", "")))
    if itemPart == "" then
        return nil
    end
    if not oType then
        local low = string.lower(itemPart)
        if string.find(low, "%ssla?in$") or string.find(low, "%sslay$") or string.find(low, "%skilled$") or string.find(low, "%sdiscovered$") or string.find(low, "%sexplored$") then
            return nil
        end
    end

    local have = tonumber(haveStr) or 0
    local need = tonumber(needStr) or 1
    if have >= need then
        return nil
    end
    return itemPart, have, need, text
end

local function isPureSoulboundQuestDrop(itemID)
    if not itemID then
        return false
    end
    if DemandCatalog.ITEMS[itemID] then
        return false
    end
    if ns.VendorItems and ns.VendorItems.GetVendorInfo(nil, itemID) then
        return false
    end
    if ns.DB and ns.DB.GetQuote then
        if ns.DB.GetQuote(itemID, "H") or ns.DB.GetQuote(itemID, "A") or ns.DB.GetQuote(itemID, "BW") then
            return false
        end
    end
    if ns.Compat and ns.Compat.GetItemInfo then
        local _, _, _, _, _, _, _, _, _, _, _, _, _, bindType = ns.Compat.GetItemInfo(itemID)
        -- 1 = BoP, 4 = Quest Item
        if bindType == 1 or bindType == 4 then
            return true
        end
    end
    return false
end

local function resolveQuestieObjectiveItems(questID)
    if not questID or questID <= 0 or not QuestieLoader or not QuestieLoader.ImportModule then
        return nil, nil
    end
    local okQ, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
    if not okQ or not qdb or not qdb.GetQuest then
        return nil, nil
    end
    local okD, qData = pcall(qdb.GetQuest, questID)
    if not okD or not qData or not qData.ObjectiveData then
        return nil, nil
    end
    local byIndex, byLowerName = {}, {}
    for idx, od in ipairs(qData.ObjectiveData) do
        if od and od.Type == "item" and od.Id and od.Id > 0 then
            byIndex[idx] = od.Id
            local itemName = nil
            if qdb.QueryItemSingle then
                local okN, qn = pcall(qdb.QueryItemSingle, od.Id, "name")
                if okN and type(qn) == "string" and qn ~= "" then
                    itemName = qn
                end
            end
            if not itemName and ns.Compat and ns.Compat.GetItemName then
                itemName = ns.Compat.GetItemName(od.Id)
            end
            if itemName and itemName ~= "" then
                byLowerName[string.lower(itemName)] = od.Id
            end
        end
    end
    return byIndex, byLowerName
end

local function getQuestieDB()
    if not QuestieLoader or not QuestieLoader.ImportModule then
        return nil
    end
    local ok, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
    if ok and qdb then
        return qdb
    end
    return nil
end

local function parseQtyHint(textBlob, itemName)
    if type(textBlob) ~= "string" or textBlob == "" or type(itemName) ~= "string" or itemName == "" then
        return nil
    end
    local lowBlob = string.lower(textBlob)
    local lowName = string.lower(itemName)
    local esc = string.gsub(lowName, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    local n = string.match(lowBlob, "(%d+)%s+" .. esc .. "s?")
    if n then
        return tonumber(n)
    end
    return nil
end

function DemandCatalog.ResolveQuestItemGraph(itemID, questID, house)
    if not itemID or itemID <= 0 then
        return nil
    end
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H"
    local nodes = {}
    local seen = {}

    local function pushNode(node)
        if not node or not node.itemID or node.itemID <= 0 or node.itemID == itemID then
            return
        end
        local key = tostring(node.depth or 1) .. ":" .. tostring(node.itemID)
        if seen[key] then
            return
        end
        seen[key] = true
        nodes[#nodes + 1] = node
    end

    local function makeQuestItemNode(subItemID, subTag, depth, qtyHint)
        local q, usedH = nil, nil
        if ns.DB then
            if (house == "BEST" or not house) and ns.DB.GetBestQuote then
                q, usedH = ns.DB.GetBestQuote(subItemID, "BEST")
            elseif ns.DB.GetQuote then
                q = ns.DB.GetQuote(subItemID, house)
                usedH = q and house or nil
                if not q then
                    q = ns.DB.GetQuote(subItemID, "BW")
                    usedH = q and "BW" or nil
                end
            end
        end
        local name = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(subItemID)) or ("Item #" .. tostring(subItemID))
        local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo and ns.VendorItems.GetVendorInfo(string.lower(name), subItemID) or nil
        local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(subItemID) or 0
        return {
            itemID = subItemID,
            name = name,
            qty = qtyHint,
            depth = depth or 1,
            kind = "SUBQUEST",
            tag = subTag or "Sub-Quest",
            ahPrice = (q and q.p and q.p > 0) and q.p or nil,
            ahHouse = (q and q.p and q.p > 0) and usedH or nil,
            vendPrice = (vInfo and vInfo.price and vInfo.price > 0) and vInfo.price or nil,
            owned = owned,
        }
    end

    local qdb = getQuestieDB()
    local subQuestTitle = nil
    local subQuestID = nil
    local graphKind = nil

    if qdb and qdb.QueryItemSingle and qdb.QueryQuestSingle then
        local subCandidates = {}
        local okR, rewardQuests = pcall(qdb.QueryItemSingle, itemID, "questRewards")
        if okR and type(rewardQuests) == "table" then
            for _, rq in pairs(rewardQuests) do
                if type(rq) == "number" and rq > 0 and rq ~= questID then
                    subCandidates[#subCandidates + 1] = rq
                end
            end
        end
        if #subCandidates == 0 and questID and questID > 0 then
            local targetName = nil
            local okTN, qTN = pcall(qdb.QueryItemSingle, itemID, "name")
            if okTN and type(qTN) == "string" and qTN ~= "" then
                targetName = string.lower(qTN)
            elseif ns.Compat and ns.Compat.GetItemName then
                local cTN = ns.Compat.GetItemName(itemID)
                if type(cTN) == "string" and cTN ~= "" then
                    targetName = string.lower(cTN)
                end
            end
            if targetName then
                local okC, childQuests = pcall(qdb.QueryQuestSingle, questID, "childQuests")
                if okC and type(childQuests) == "table" then
                    for _, cq in pairs(childQuests) do
                        if type(cq) == "number" and cq > 0 and cq ~= questID then
                            local okCN, cqName = pcall(qdb.QueryQuestSingle, cq, "name")
                            if okCN and type(cqName) == "string" and string.lower(cqName) == targetName then
                                subCandidates[#subCandidates + 1] = cq
                            end
                        end
                    end
                end
            end
        end

        for c = 1, #subCandidates do
            local sq = subCandidates[c]
            local okO, objs = pcall(qdb.QueryQuestSingle, sq, "objectives")
            if okO and type(objs) == "table" and type(objs[3]) == "table" and #objs[3] > 0 then
                local okN, sqName = pcall(qdb.QueryQuestSingle, sq, "name")
                local okT, sqText = pcall(qdb.QueryQuestSingle, sq, "objectivesText")
                local textBlob = ""
                if okT and type(sqText) == "table" then
                    textBlob = table.concat(sqText, " ")
                elseif okT and type(sqText) == "string" then
                    textBlob = sqText
                end
                subQuestID = sq
                subQuestTitle = (okN and type(sqName) == "string" and sqName ~= "") and sqName or ("Quest #" .. tostring(sq))
                graphKind = "SUBQUEST"
                for _, itemObj in pairs(objs[3]) do
                    local subItemID = type(itemObj) == "table" and itemObj[1] or tonumber(itemObj)
                    if subItemID and subItemID > 0 and subItemID ~= itemID then
                        local qName = nil
                        local okIN, iname = pcall(qdb.QueryItemSingle, subItemID, "name")
                        if okIN and type(iname) == "string" and iname ~= "" then
                            qName = iname
                        end
                        local n = makeQuestItemNode(subItemID, subQuestTitle, 1, parseQtyHint(textBlob, qName or ""))
                        if qName and n.name == ("Item #" .. tostring(subItemID)) then
                            n.name = qName
                        end
                        pushNode(n)
                    end
                end
                if #nodes > 0 then
                    break
                end
            end
        end

        if #nodes == 0 then
            local okD, itemDrops = pcall(qdb.QueryItemSingle, itemID, "itemDrops")
            if okD and type(itemDrops) == "table" and #itemDrops > 0 then
                for k = 1, math.min(3, #itemDrops) do
                    local dropID = itemDrops[k]
                    if type(dropID) == "number" and dropID > 0 and dropID ~= itemID then
                        local n = makeQuestItemNode(dropID, "Drops From", 1, nil)
                        n.kind = "SOURCE"
                        pushNode(n)
                    end
                end
                if #nodes > 0 then
                    graphKind = "SOURCE"
                    subQuestTitle = "Container / Lockbox"
                end
            end
        end
    end

    local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(itemID, house) or nil
    if #nodes == 0 and craftSrc and craftSrc.matsDetail and #craftSrc.matsDetail > 0 then
        graphKind = "CRAFT"
        subQuestTitle = craftSrc.prof or "Craft"
        local visited = { [itemID] = true }
        for m = 1, #craftSrc.matsDetail do
            local md = craftSrc.matsDetail[m]
            local mOwned = (md.itemID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(md.itemID) or 0
            if md.itemID then
                nodes[#nodes + 1] = {
                    itemID = md.itemID,
                    name = md.name,
                    qty = md.qty or 1,
                    unitPrice = md.unitPrice,
                    lineCost = md.lineCost,
                    srcTag = md.srcTag,
                    owned = mOwned,
                    depth = 1,
                    kind = "MAT",
                    tag = craftSrc.prof,
                }
                if not visited[md.itemID] and ns.VendorItems and ns.VendorItems.FindCraftSource then
                    local subCraft = ns.VendorItems.FindCraftSource(md.itemID, house)
                    if subCraft and subCraft.matsDetail and #subCraft.matsDetail > 0 then
                        visited[md.itemID] = true
                        for s = 1, #subCraft.matsDetail do
                            local sm = subCraft.matsDetail[s]
                            local smOwned = (sm.itemID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(sm.itemID) or 0
                            nodes[#nodes + 1] = {
                                itemID = sm.itemID,
                                name = sm.name,
                                qty = (sm.qty or 1) * (md.qty or 1),
                                unitPrice = sm.unitPrice,
                                lineCost = sm.lineCost and (sm.lineCost * (md.qty or 1)) or nil,
                                srcTag = sm.srcTag,
                                owned = smOwned,
                                depth = 2,
                                kind = "SUBMAT",
                                tag = subCraft.prof,
                            }
                        end
                    end
                end
            end
        end
    end

    if #nodes == 0 then
        return nil
    end

    return {
        kind = graphKind or "SOURCE",
        label = subQuestTitle or "Components",
        subQuestID = subQuestID,
        craftSrc = craftSrc,
        nodes = nodes,
    }
end

-- Scans ALL active quest log item objectives.
-- Returns matchesByID ({ [itemID] = entry }), orderedList ({ entry1, entry2, ... })
function DemandCatalog.ScanActiveQuestItems(houseOverride)
    local matches = {}
    local ordered = {}
    local byNameKey = {}
    local house = houseOverride
        or (ns.HouseDetect and ns.HouseDetect.GetViewMode and ns.HouseDetect.GetViewMode())
        or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse())
        or "H"

    local numEntries = ns.Compat.GetNumQuestLogEntries()
    for i = 1, numEntries do
        local title, questID, isHeader, questLevel = ns.Compat.GetQuestInfoAt(i)
        if title and not isHeader then
            local objs = ns.Compat.GetQuestObjectives(questID, i)
            local qByIdx, qByName = nil, nil
            local checkedQuestie = false
            for j = 1, #objs do
                local itemPart, have, need, text = parseObjectiveLine(objs[j])
                if itemPart then
                    local low = string.lower(itemPart)
                    local itemID = nameToID[low]
                        or (ns.Compat and ns.Compat.ResolveItemIDByName and ns.Compat.ResolveItemIDByName(itemPart))
                        or nil
                    if (not itemID or itemID == 0) and questID then
                        if not checkedQuestie then
                            checkedQuestie = true
                            qByIdx, qByName = resolveQuestieObjectiveItems(questID)
                        end
                        if qByName and qByName[low] then
                            itemID = qByName[low]
                        elseif qByIdx and qByIdx[j] then
                            itemID = qByIdx[j]
                        end
                    end
                    local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo(low, itemID) or nil
                    if (not itemID or itemID == 0) and vInfo and vInfo.id and vInfo.id > 0 then
                        itemID = vInfo.id
                    end

                    local depGraph = (itemID and itemID > 0) and DemandCatalog.ResolveQuestItemGraph(itemID, questID, house) or nil
                    local keepSoulbound = depGraph and depGraph.nodes and #depGraph.nodes > 0
                    if (not isPureSoulboundQuestDrop(itemID)) or keepSoulbound then
                        if itemID and matches[itemID] then
                            matches[itemID].need = matches[itemID].need + need
                            matches[itemID].have = math.max(matches[itemID].have, have)
                        elseif not itemID and byNameKey[low] then
                            byNameKey[low].need = byNameKey[low].need + need
                            byNameKey[low].have = math.max(byNameKey[low].have, have)
                        else
                            local entry = {
                                itemID = itemID,
                                name = itemPart,
                                questTitle = title,
                                questID = questID,
                                questLevel = questLevel,
                                depGraph = depGraph,
                                have = have,
                                need = need,
                                text = text,
                                vendorInfo = vInfo,
                            }
                            if itemID then
                                matches[itemID] = entry
                            else
                                byNameKey[low] = entry
                            end
                            ordered[#ordered + 1] = entry
                        end
                    end
                end
            end
        end
    end
    return matches, ordered
end

function DemandCatalog.GetAllItemIDs()
    local list = {}
    for itemID in pairs(DemandCatalog.ITEMS) do
        list[#list + 1] = itemID
    end
    table.sort(list)
    return list
end

-- ============================================================================
-- Class & Level Weapon / Consumable Boost Advisor (Classic Era / Forever)
-- ============================================================================
local BoostsData = {}
ns.BoostsData = BoostsData

BoostsData.CLASS_ORDER = {
    "WARRIOR", "ROGUE", "HUNTER", "PALADIN", "SHAMAN",
    "DRUID", "MAGE", "WARLOCK", "PRIEST",
}

BoostsData.CLASS_LABELS = {
    WARRIOR = "Warrior",
    ROGUE   = "Rogue",
    HUNTER  = "Hunter",
    PALADIN = "Paladin",
    SHAMAN  = "Shaman",
    DRUID   = "Druid",
    MAGE    = "Mage",
    WARLOCK = "Warlock",
    PRIEST  = "Priest",
}

BoostsData.SLOTS = {
    WEAPON_BLADE = {
        label = "Weapon (Blade)",
        stackNote = "1 consumable weapon buff/hand (does NOT stack with oils or other stones on same hand). Stacks with Windfury/Flametongue Totem, Rogue Poisons, Shaman Weapon Imbues, Elixirs, Food, Flasks & Perm Enchants.",
        tiers = {
            { id = 2862,  name = "Rough Sharpening Stone",     reqLv = 1,  effect = "+2 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 1,   mats = { { id = 2835, qty = 1 } } },
            { id = 2863,  name = "Coarse Sharpening Stone",    reqLv = 5,  effect = "+3 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 65,  mats = { { id = 2836, qty = 1 } } },
            { id = 2871,  name = "Heavy Sharpening Stone",     reqLv = 15, effect = "+4 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 125, mats = { { id = 2838, qty = 1 } } },
            { id = 7964,  name = "Solid Sharpening Stone",     reqLv = 25, effect = "+6 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 200, mats = { { id = 7912, qty = 1 } } },
            { id = 12404, name = "Dense Sharpening Stone",     reqLv = 35, effect = "+8 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 250, mats = { { id = 12365, qty = 1 } } },
            { id = 18262, name = "Elemental Sharpening Stone", reqLv = 50, effect = "+2% Melee Crit (30m)", prof = "Blacksmithing", reqSkill = 300, mats = { { id = 7067, qty = 2 }, { id = 12365, qty = 3 } } },
        },
    },
    WEAPON_BLUNT = {
        label = "Weapon (Blunt)",
        stackNote = "1 consumable weapon buff/hand (maces/staves; does NOT stack with oils or other stones on same hand). Stacks with Windfury/Flametongue Totem, Rogue Poisons, Shaman Weapon Imbues, Elixirs, Food, Flasks & Perm Enchants.",
        tiers = {
            { id = 3239,  name = "Rough Weightstone",  reqLv = 1,  effect = "+2 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 1,   mats = { { id = 2835, qty = 1 } } },
            { id = 3240,  name = "Coarse Weightstone", reqLv = 5,  effect = "+3 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 65,  mats = { { id = 2836, qty = 1 } } },
            { id = 3241,  name = "Heavy Weightstone",  reqLv = 15, effect = "+4 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 125, mats = { { id = 2838, qty = 1 } } },
            { id = 7965,  name = "Solid Weightstone",  reqLv = 25, effect = "+6 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 200, mats = { { id = 7912, qty = 1 } } },
            { id = 12643, name = "Dense Weightstone",  reqLv = 35, effect = "+8 Wpn Dmg (30m)", prof = "Blacksmithing", reqSkill = 250, mats = { { id = 12365, qty = 1 } } },
        },
    },
    WEAPON_OIL_DPS = {
        label = "Weapon Oil",
        stackNote = "5 charges per oil. Stacks with Shaman Weapon Imbues, Totems, Elixirs, Food, Flask & Perm Enchants. Does NOT stack with Mana Oil or Weapon Stones on same hand.",
        tiers = {
            { id = 20744, name = "Minor Wizard Oil",     reqLv = 5,  effect = "+8 Spell Dmg (30m)",           prof = "Enchanting", reqSkill = 45,  mats = { { id = 10940, qty = 1 }, { id = 17034, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 20746, name = "Lesser Wizard Oil",    reqLv = 30, effect = "+16 Spell Dmg (30m)",          prof = "Enchanting", reqSkill = 200, mats = { { id = 11137, qty = 1 }, { id = 17035, qty = 2 }, { id = 3372, qty = 1 } } },
            { id = 20750, name = "Wizard Oil",           reqLv = 45, effect = "+24 Spell Dmg (30m)",          prof = "Enchanting", reqSkill = 275, mats = { { id = 16204, qty = 3 }, { id = 4625, qty = 2 }, { id = 8925, qty = 1 } } },
            { id = 20749, name = "Brilliant Wizard Oil", reqLv = 45, effect = "+36 SpD +1% Crit (30m)",       prof = "Enchanting", reqSkill = 300, mats = { { id = 14344, qty = 2 }, { id = 4625, qty = 3 }, { id = 18256, qty = 1 } } },
        },
    },
    WEAPON_OIL_HEAL = {
        label = "Weapon Oil",
        stackNote = "5 charges per oil. Stacks with Shaman Weapon Imbues, Totems, Elixirs, Food, Flask & Perm Enchants. Does NOT stack with Wizard Oil or Weapon Stones on same hand.",
        tiers = {
            { id = 20745, name = "Minor Mana Oil",     reqLv = 20, effect = "+4 MP5 (30m)",            prof = "Enchanting", reqSkill = 150, mats = { { id = 11083, qty = 1 }, { id = 17034, qty = 2 }, { id = 3372, qty = 1 } } },
            { id = 20747, name = "Lesser Mana Oil",    reqLv = 40, effect = "+8 MP5 (30m)",            prof = "Enchanting", reqSkill = 250, mats = { { id = 11176, qty = 1 }, { id = 8831, qty = 1 }, { id = 8925, qty = 1 } } },
            { id = 20748, name = "Brilliant Mana Oil", reqLv = 45, effect = "+12 MP5 +25 Heal (30m)",  prof = "Enchanting", reqSkill = 300, mats = { { id = 14344, qty = 2 }, { id = 8831, qty = 3 }, { id = 18256, qty = 1 } } },
        },
    },
    WEAPON_SCOPE = {
        label = "Ranged Scope",
        stackNote = "Permanent enchant on Bow/Gun/Crossbow! Stacks with ALL Food, Elixirs, Flasks & Melee Weapon Stones.",
        tiers = {
            { id = 4405,  name = "Crude Scope",    reqLv = 5,  effect = "+1 Ranged Dmg (Perm)", prof = "Engineering", reqSkill = 60,  mats = { { id = 4361, qty = 1 }, { id = 774, qty = 1 }, { id = 4359, qty = 1 } } },
            { id = 4406,  name = "Standard Scope", reqLv = 10, effect = "+2 Ranged Dmg (Perm)", prof = "Engineering", reqSkill = 110, mats = { { id = 4371, qty = 1 }, { id = 1206, qty = 1 } } },
            { id = 4407,  name = "Accurate Scope", reqLv = 20, effect = "+3 Ranged Dmg (Perm)", prof = "Engineering", reqSkill = 180, mats = { { id = 4371, qty = 1 }, { id = 3864, qty = 1 }, { id = 1529, qty = 1 } } },
            { id = 10546, name = "Deadly Scope",   reqLv = 30, effect = "+5 Ranged Dmg (Perm)", prof = "Engineering", reqSkill = 210, mats = { { id = 10559, qty = 1 }, { id = 7909, qty = 2 }, { id = 4304, qty = 2 } } },
            { id = 10548, name = "Sniper Scope",   reqLv = 40, effect = "+7 Ranged Dmg (Perm)", prof = "Engineering", reqSkill = 240, mats = { { id = 10559, qty = 1 }, { id = 7910, qty = 1 }, { id = 6037, qty = 2 } } },
        },
    },
    ELIXIR_STR = {
        label = "Strength",
        stackNote = "1 Str slot. Stacks with Agi, AP, Armor, HP, Regen, Food & Stones. Does NOT stack between Elixir/Scroll Str & Juju Power.",
        tiers = {
            { id = 2454,  name = "Elixir of Lion's Strength", reqLv = 1,  effect = "+4 Str (1h)",  prof = "Alchemy", reqSkill = 1,   mats = { { id = 2449, qty = 1 }, { id = 765, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 954,   name = "Scroll of Strength",        reqLv = 1,  effect = "+5 Str (30m)" },
            { id = 2289,  name = "Scroll of Strength II",     reqLv = 25, effect = "+9 Str (30m)" },
            { id = 3391,  name = "Elixir of Ogre's Strength", reqLv = 20, effect = "+8 Str (1h)",  prof = "Alchemy", reqSkill = 150, mats = { { id = 2449, qty = 1 }, { id = 3356, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 4426,  name = "Scroll of Strength III",    reqLv = 30, effect = "+13 Str (30m)" },
            { id = 10310, name = "Scroll of Strength IV",     reqLv = 45, effect = "+17 Str (30m)" },
            { id = 9206,  name = "Elixir of Giants",          reqLv = 48, effect = "+25 Str (1h)", prof = "Alchemy", reqSkill = 245, mats = { { id = 8838, qty = 1 }, { id = 8846, qty = 1 }, { id = 8925, qty = 1 } } },
            { id = 12451, name = "Juju Power",                reqLv = 55, effect = "+30 Str (30m)" },
        },
    },
    ELIXIR_AGI = {
        label = "Agility",
        stackNote = "1 Agi slot. Stacks with Str, AP, Armor, HP, Regen, Food & Stones. Scroll of Agility shares this slot.",
        tiers = {
            { id = 2457,  name = "Elixir of Minor Agility",   reqLv = 2,  effect = "+4 Agi (1h)",          prof = "Alchemy", reqSkill = 50,  mats = { { id = 2452, qty = 1 }, { id = 765, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 3012,  name = "Scroll of Agility",         reqLv = 1,  effect = "+5 Agi (30m)" },
            { id = 1477,  name = "Scroll of Agility II",      reqLv = 15, effect = "+9 Agi (30m)" },
            { id = 3390,  name = "Elixir of Lesser Agility",  reqLv = 18, effect = "+8 Agi (1h)",          prof = "Alchemy", reqSkill = 140, mats = { { id = 3355, qty = 1 }, { id = 2452, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 8949,  name = "Elixir of Agility",         reqLv = 27, effect = "+15 Agi (1h)",         prof = "Alchemy", reqSkill = 185, mats = { { id = 3820, qty = 1 }, { id = 3821, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 9187,  name = "Elixir of Greater Agility", reqLv = 38, effect = "+25 Agi (1h)",         prof = "Alchemy", reqSkill = 240, mats = { { id = 8838, qty = 1 }, { id = 3821, qty = 1 }, { id = 8925, qty = 1 } } },
            { id = 13452, name = "Elixir of the Mongoose",    reqLv = 46, effect = "+25 Agi +2% Crit (1h)",prof = "Alchemy", reqSkill = 280, mats = { { id = 13465, qty = 2 }, { id = 13466, qty = 2 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_AP = {
        label = "Attack Power",
        stackNote = "Stacks WITH Elixir of Mongoose & Elixir of Giants! Firewater & Juju Might overwrite each other (same AP slot).",
        tiers = {
            { id = 12820, name = "Winterfall Firewater", reqLv = 45, effect = "+35 AP (20m)" },
            { id = 12460, name = "Juju Might",           reqLv = 55, effect = "+40 AP (10m)" },
        },
    },
    ELIXIR_SPELL_ARC = {
        label = "Spell Power",
        stackNote = "Stacks WITH School Elixirs (Frost/Fire/Shadow), Int, MP5, Wizard Oil, Food & Flask of Supreme Power!",
        tiers = {
            { id = 9155,  name = "Arcane Elixir",         reqLv = 37, effect = "+20 Spell Dmg (30m)", prof = "Alchemy", reqSkill = 235, mats = { { id = 8839, qty = 1 }, { id = 3821, qty = 1 }, { id = 8925, qty = 1 } } },
            { id = 13454, name = "Greater Arcane Elixir", reqLv = 47, effect = "+35 Spell Dmg (1h)",  prof = "Alchemy", reqSkill = 285, mats = { { id = 13463, qty = 3 }, { id = 13465, qty = 1 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_SPELL_FIRE = {
        label = "Fire Power",
        stackNote = "Stacks WITH Arcane Elixir / Greater Arcane Elixir, Wizard Oil, Food & Flask!",
        tiers = {
            { id = 6373,  name = "Elixir of Firepower",         reqLv = 18, effect = "+10 Fire Dmg (30m)", prof = "Alchemy", reqSkill = 140, mats = { { id = 6371, qty = 2 }, { id = 3356, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 21546, name = "Elixir of Greater Firepower", reqLv = 40, effect = "+40 Fire Dmg (1h)",  prof = "Alchemy", reqSkill = 250, mats = { { id = 6371, qty = 3 }, { id = 4625, qty = 3 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_SPELL_FROST = {
        label = "Frost Power",
        stackNote = "Stacks WITH Arcane Elixir / Greater Arcane Elixir, Wizard Oil, Food & Flask!",
        tiers = {
            { id = 17708, name = "Elixir of Frost Power", reqLv = 28, effect = "+15 Frost Dmg (30m)", prof = "Alchemy", reqSkill = 190, mats = { { id = 3819, qty = 2 }, { id = 3358, qty = 1 }, { id = 3372, qty = 1 } } },
        },
    },
    ELIXIR_SPELL_SHADOW = {
        label = "Shadow Power",
        stackNote = "Stacks WITH Arcane Elixir / Greater Arcane Elixir, Wizard Oil, Food & Flask!",
        tiers = {
            { id = 9264, name = "Elixir of Shadow Power", reqLv = 40, effect = "+40 Shadow Dmg (30m)", prof = "Alchemy", reqSkill = 250, mats = { { id = 8845, qty = 3 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_INT = {
        label = "Intellect",
        stackNote = "Stacks with Spell Power, MP5, Food & Oil. NOTE: Does NOT stack with Mage Arcane Intellect!",
        tiers = {
            { id = 3383, name = "Elixir of Wisdom",            reqLv = 10, effect = "+6 Int (1h)",  prof = "Alchemy", reqSkill = 90,  mats = { { id = 2450, qty = 2 }, { id = 785, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 2290, name = "Scroll of Intellect II",      reqLv = 15, effect = "+9 Int (30m)" },
            { id = 4419, name = "Scroll of Intellect III",     reqLv = 35, effect = "+13 Int (30m)" },
            { id = 9179, name = "Elixir of Greater Intellect", reqLv = 37, effect = "+25 Int (1h)", prof = "Alchemy", reqSkill = 235, mats = { { id = 8839, qty = 1 }, { id = 3358, qty = 1 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_MANA = {
        label = "Mana Regen",
        stackNote = "Stacks with ALL Spell/Heal Power Elixirs, Mana Oil, Nightfin Soup & Flasks!",
        tiers = {
            { id = 20007, name = "Mageblood Potion", reqLv = 40, effect = "+12 MP5 (1h)", prof = "Alchemy", reqSkill = 275, mats = { { id = 13463, qty = 1 }, { id = 13466, qty = 2 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_DEF = {
        label = "Armor",
        stackNote = "1 Armor slot (shares slot with Scroll of Protection). Stacks with HP, Regen, Str, Agi, Food & Alcohol!",
        tiers = {
            { id = 5997,  name = "Elixir of Minor Defense",    reqLv = 1,  effect = "+50 Armor (1h)",  prof = "Alchemy", reqSkill = 1,   mats = { { id = 765, qty = 1 }, { id = 2447, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 3389,  name = "Elixir of Defense",          reqLv = 16, effect = "+150 Armor (1h)", prof = "Alchemy", reqSkill = 130, mats = { { id = 3355, qty = 1 }, { id = 3820, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 8951,  name = "Elixir of Greater Defense",  reqLv = 29, effect = "+250 Armor (1h)", prof = "Alchemy", reqSkill = 195, mats = { { id = 3355, qty = 1 }, { id = 3821, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 13445, name = "Elixir of Superior Defense", reqLv = 43, effect = "+450 Armor (1h)", prof = "Alchemy", reqSkill = 265, mats = { { id = 13423, qty = 2 }, { id = 8838, qty = 1 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_HP = {
        label = "Max HP",
        stackNote = "Stacks WITH Priest Fortitude, Food, Alcohol, Defense & Flask of the Titans!",
        tiers = {
            { id = 2458, name = "Elixir of Minor Fortitude", reqLv = 2,  effect = "+27 Max HP (1h)",  prof = "Alchemy", reqSkill = 50,  mats = { { id = 2449, qty = 2 }, { id = 2447, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 3825, name = "Elixir of Fortitude",       reqLv = 25, effect = "+120 Max HP (1h)", prof = "Alchemy", reqSkill = 175, mats = { { id = 3355, qty = 1 }, { id = 3821, qty = 1 }, { id = 3372, qty = 1 } } },
        },
    },
    ELIXIR_REGEN = {
        label = "HP Regen",
        stackNote = "Stacks with EVERYTHING! Huge leveling value for Warriors/Paladins/Hunters/Druids to eliminate eating.",
        tiers = {
            { id = 3382,  name = "Weak Troll's Blood Potion",   reqLv = 1,  effect = "+2 HP/5s (1h)",  prof = "Alchemy", reqSkill = 15,  mats = { { id = 2449, qty = 2 }, { id = 2447, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 3388,  name = "Strong Troll's Blood Potion", reqLv = 15, effect = "+6 HP/5s (1h)",  prof = "Alchemy", reqSkill = 125, mats = { { id = 2453, qty = 2 }, { id = 2450, qty = 2 }, { id = 3372, qty = 1 } } },
            { id = 3826,  name = "Mighty Troll's Blood Potion", reqLv = 26, effect = "+12 HP/5s (1h)", prof = "Alchemy", reqSkill = 180, mats = { { id = 3357, qty = 1 }, { id = 2453, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 20004, name = "Major Troll's Blood Potion",  reqLv = 53, effect = "+20 HP/5s (1h)", prof = "Alchemy", reqSkill = 290, mats = { { id = 8846, qty = 1 }, { id = 13466, qty = 2 }, { id = 8925, qty = 1 } } },
        },
    },
    ELIXIR_SPI = {
        label = "Spirit",
        stackNote = "1 Spirit scroll slot (shares slot with Priest Divine Spirit). Stacks with Elixir of the Sages, Troll's Blood HP5, Well Fed food, Alcohol & stat Elixirs! Great for Troll combat HP regen & solo grinding.",
        tiers = {
            { id = 1181,  name = "Scroll of Spirit",     reqLv = 1,  effect = "+3 Spi (30m)" },
            { id = 1712,  name = "Scroll of Spirit II",  reqLv = 15, effect = "+7 Spi (30m)" },
            { id = 4424,  name = "Scroll of Spirit III", reqLv = 30, effect = "+11 Spi (30m)" },
            { id = 10306, name = "Scroll of Spirit IV",  reqLv = 45, effect = "+15 Spi (30m)" },
        },
    },
    ELIXIR_SAGES = {
        label = "Spirit+Int",
        stackNote = "1h dual-stat Elixir (+18 Spi / +18 Int). Stacks WITH Scroll of Spirit, Troll's Blood, Well Fed food & Weapon Stones!",
        tiers = {
            { id = 13447, name = "Elixir of the Sages", reqLv = 44, effect = "+18 Spi / +18 Int (1h)", prof = "Alchemy", reqSkill = 270, mats = { { id = 13463, qty = 1 }, { id = 13466, qty = 2 }, { id = 8925, qty = 1 } } },
        },
    },
    SCROLL_STA = {
        label = "Stamina",
        stackNote = "1 Stamina scroll slot (does NOT stack with Priest Fortitude). Stacks with Elixir of Fortitude, Well Fed food & Rumsey Rum!",
        tiers = {
            { id = 1180,  name = "Scroll of Stamina",     reqLv = 1,  effect = "+3 Sta (30m)" },
            { id = 1711,  name = "Scroll of Stamina II",  reqLv = 20, effect = "+7 Sta (30m)" },
            { id = 4422,  name = "Scroll of Stamina III", reqLv = 30, effect = "+11 Sta (30m)" },
            { id = 10307, name = "Scroll of Stamina IV",  reqLv = 45, effect = "+15 Sta (30m)" },
        },
    },
    FOOD_MELEE = {
        label = "Food Buff",
        stackNote = "1 Well Fed slot. Stacks with ALL Elixirs, Alcohol, Weapon Stones & Flasks.",
        tiers = {
            { id = 6888,  name = "Herb Baked Egg",          reqLv = 1,  effect = "+2 Sta/Spi (15m)", prof = "Cooking", reqSkill = 1,   mats = { { id = 6889, qty = 1 }, { id = 2678, qty = 1 } } },
            { id = 1082,  name = "Redridge Goulash",        reqLv = 5,  effect = "+4 Sta/Spi (15m)", prof = "Cooking", reqSkill = 100, mats = { { id = 1081, qty = 1 }, { id = 1080, qty = 1 } } },
            { id = 3665,  name = "Curiously Tasty Omelet",  reqLv = 15, effect = "+6 Sta/Spi (15m)", prof = "Cooking", reqSkill = 130, mats = { { id = 3685, qty = 1 }, { id = 2692, qty = 1 } } },
            { id = 3729,  name = "Soothing Turtle Bisque",  reqLv = 15, effect = "+8 Sta/Spi (15m)", prof = "Cooking", reqSkill = 175, mats = { { id = 3712, qty = 1 }, { id = 3713, qty = 1 } } },
            { id = 12210, name = "Roast Raptor",            reqLv = 15, effect = "+8 Sta/Spi (15m)", prof = "Cooking", reqSkill = 175, mats = { { id = 12184, qty = 1 }, { id = 2692, qty = 1 } } },
            { id = 18045, name = "Tender Wolf Steak",       reqLv = 35, effect = "+12 Sta/Spi (15m)",prof = "Cooking", reqSkill = 225, mats = { { id = 12208, qty = 1 }, { id = 3713, qty = 1 } } },
            { id = 20452, name = "Smoked Desert Dumplings", reqLv = 45, effect = "+20 Str (15m)",    prof = "Cooking", reqSkill = 285, mats = { { id = 20424, qty = 1 }, { id = 3713, qty = 1 } } },
        },
    },
    FOOD_AGI = {
        label = "Food Buff",
        stackNote = "1 Well Fed slot. Stacks with ALL Elixirs, Alcohol, Weapon Stones & Flasks.",
        tiers = {
            { id = 6888,  name = "Herb Baked Egg",         reqLv = 1,  effect = "+2 Sta/Spi (15m)", prof = "Cooking", reqSkill = 1,   mats = { { id = 6889, qty = 1 }, { id = 2678, qty = 1 } } },
            { id = 1082,  name = "Redridge Goulash",       reqLv = 5,  effect = "+4 Sta/Spi (15m)", prof = "Cooking", reqSkill = 100, mats = { { id = 1081, qty = 1 }, { id = 1080, qty = 1 } } },
            { id = 3665,  name = "Curiously Tasty Omelet", reqLv = 15, effect = "+6 Sta/Spi (15m)", prof = "Cooking", reqSkill = 130, mats = { { id = 3685, qty = 1 }, { id = 2692, qty = 1 } } },
            { id = 3729,  name = "Soothing Turtle Bisque", reqLv = 15, effect = "+8 Sta/Spi (15m)", prof = "Cooking", reqSkill = 175, mats = { { id = 3712, qty = 1 }, { id = 3713, qty = 1 } } },
            { id = 13928, name = "Grilled Squid",          reqLv = 35, effect = "+10 Agi (10m)",    prof = "Cooking", reqSkill = 240, mats = { { id = 13755, qty = 1 }, { id = 3713, qty = 1 } } },
        },
    },
    FOOD_CASTER = {
        label = "Food Buff",
        stackNote = "1 Well Fed slot. Nightfin (+8 MP5) & Runn Tum (+10 Int) stack with Mageblood, Elixirs, Oil & Flasks.",
        tiers = {
            { id = 6888,  name = "Herb Baked Egg",          reqLv = 1,  effect = "+2 Sta/Spi (15m)", prof = "Cooking", reqSkill = 1,   mats = { { id = 6889, qty = 1 }, { id = 2678, qty = 1 } } },
            { id = 21072, name = "Smoked Sagefish",         reqLv = 10, effect = "+3 MP5 (15m)",     prof = "Cooking", reqSkill = 80,  mats = { { id = 21071, qty = 1 }, { id = 2678, qty = 1 } } },
            { id = 21217, name = "Sagefish Delight",        reqLv = 30, effect = "+6 MP5 (15m)",     prof = "Cooking", reqSkill = 175, mats = { { id = 21153, qty = 1 }, { id = 2692, qty = 1 } } },
            { id = 13931, name = "Nightfin Soup",           reqLv = 35, effect = "+8 MP5 (10m)",     prof = "Cooking", reqSkill = 250, mats = { { id = 13759, qty = 1 }, { id = 159, qty = 1 } } },
            { id = 18254, name = "Runn Tum Tuber Surprise", reqLv = 35, effect = "+10 Int (10m)",    prof = "Cooking", reqSkill = 275, mats = { { id = 18255, qty = 1 }, { id = 3713, qty = 1 } } },
        },
    },
    ALCOHOL = {
        label = "Alcohol (+Sta)",
        stackNote = "Stacks WITH Well Fed food, Fortitude, and ALL Elixirs!",
        tiers = {
            { id = 20709, name = "Rumsey Rum Light",       reqLv = 1, effect = "+5 Sta (15m)" },
            { id = 21114, name = "Rumsey Rum Dark",        reqLv = 1, effect = "+10 Sta (15m)" },
            { id = 21151, name = "Rumsey Rum Black Label", reqLv = 1, effect = "+15 Sta (15m)" },
        },
    },
    ALCOHOL_SPI = {
        label = "Alcohol (+Spi)",
        stackNote = "Stacks WITH Scroll of Spirit, Well Fed food, Troll's Blood & ALL Elixirs (shares alcohol slot with Rumsey Rum).",
        tiers = {
            { id = 18284, name = "Kreeg's Stout Beatdown", reqLv = 45, effect = "+25 Spi -5 Int (15m)" },
        },
    },
    FLASK_TANK = {
        label = "Flask (Raid)",
        stackNote = "1 Flask slot (2h, persists through death). Stacks with ALL Elixirs, Food & Stones!",
        tiers = {
            { id = 13510, name = "Flask of the Titans", reqLv = 50, effect = "+1200 HP (2h)", prof = "Alchemy", reqSkill = 300, mats = { { id = 8846, qty = 30 }, { id = 13423, qty = 10 }, { id = 13468, qty = 1 }, { id = 8925, qty = 1 } } },
        },
    },
    FLASK_CASTER = {
        label = "Flask (Raid)",
        stackNote = "1 Flask slot (2h, persists through death). Stacks with ALL Elixirs, Food & Oil!",
        tiers = {
            { id = 13512, name = "Flask of Supreme Power", reqLv = 50, effect = "+150 Spell Dmg (2h)", prof = "Alchemy", reqSkill = 300, mats = { { id = 13463, qty = 30 }, { id = 13465, qty = 10 }, { id = 13468, qty = 1 }, { id = 8925, qty = 1 } } },
        },
    },
    FLASK_HEAL = {
        label = "Flask (Raid)",
        stackNote = "1 Flask slot (2h, persists through death). Stacks with ALL Elixirs, Food & Oil!",
        tiers = {
            { id = 13511, name = "Flask of Distilled Wisdom", reqLv = 50, effect = "+2000 Mana (2h)", prof = "Alchemy", reqSkill = 300, mats = { { id = 13463, qty = 30 }, { id = 13467, qty = 10 }, { id = 13468, qty = 1 }, { id = 8925, qty = 1 } } },
        },
    },
    HEAL_POT = {
        label = "Healing Pot",
        stackNote = "Emergency combat heal (shares 2m potion CD with Mana Pot — does not consume buff slots).",
        tiers = {
            { id = 118,   name = "Minor Healing Potion",    reqLv = 1,  effect = "70-90 HP",     prof = "First Aid", reqSkill = 1,   mats = { { id = 3371, qty = 1 }, { id = 2678, qty = 1 }, { id = 2447, qty = 1 } } },
            { id = 858,   name = "Lesser Healing Potion",   reqLv = 3,  effect = "140-180 HP",   prof = "First Aid", reqSkill = 55,  mats = { { id = 3371, qty = 1 }, { id = 2678, qty = 2 }, { id = 2450, qty = 1 } } },
            { id = 929,   name = "Healing Potion",          reqLv = 12, effect = "280-360 HP",   prof = "First Aid", reqSkill = 135, mats = { { id = 3372, qty = 1 }, { id = 2692, qty = 1 }, { id = 2453, qty = 1 } } },
            { id = 1710,  name = "Greater Healing Potion",  reqLv = 21, effect = "455-585 HP",   prof = "First Aid", reqSkill = 155, mats = { { id = 3372, qty = 1 }, { id = 2692, qty = 3 }, { id = 3357, qty = 1 } } },
            { id = 3928,  name = "Superior Healing Potion", reqLv = 35, effect = "700-900 HP",   prof = "First Aid", reqSkill = 215, mats = { { id = 8838, qty = 1 }, { id = 3713, qty = 1 }, { id = 8925, qty = 1 } } },
            { id = 13446, name = "Major Healing Potion",    reqLv = 45, effect = "1050-1750 HP", prof = "First Aid", reqSkill = 275, mats = { { id = 8925, qty = 1 }, { id = 3713, qty = 3 }, { id = 13464, qty = 1 } } },
        },
    },
    MANA_POT = {
        label = "Mana Pot",
        stackNote = "Combat mana restore (shares 2m potion CD with Healing Pot — does not consume buff slots).",
        tiers = {
            { id = 2455,  name = "Minor Mana Potion",    reqLv = 5,  effect = "140-180 Mana",   prof = "Alchemy", reqSkill = 25,  mats = { { id = 785, qty = 1 }, { id = 2447, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 3385,  name = "Lesser Mana Potion",   reqLv = 14, effect = "280-360 Mana",   prof = "Alchemy", reqSkill = 120, mats = { { id = 785, qty = 1 }, { id = 3820, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 3827,  name = "Mana Potion",          reqLv = 22, effect = "455-585 Mana",   prof = "Alchemy", reqSkill = 160, mats = { { id = 3820, qty = 1 }, { id = 3356, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 6149,  name = "Greater Mana Potion",  reqLv = 31, effect = "700-900 Mana",   prof = "Alchemy", reqSkill = 205, mats = { { id = 3358, qty = 1 }, { id = 3821, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 13443, name = "Superior Mana Potion", reqLv = 41, effect = "900-1500 Mana",  prof = "Alchemy", reqSkill = 260, mats = { { id = 8838, qty = 2 }, { id = 8839, qty = 2 }, { id = 8925, qty = 1 } } },
            { id = 13444, name = "Major Mana Potion",    reqLv = 49, effect = "1350-2250 Mana", prof = "Alchemy", reqSkill = 295, mats = { { id = 13463, qty = 3 }, { id = 13467, qty = 2 }, { id = 8925, qty = 1 } } },
        },
    },
    ENGI_BOMB = {
        label = "Bombs (Engi)",
        reqProf = "Engineering",
        stackNote = "Requires Engineering to throw! AoE damage + stun (1m CD). Great for PvE pulls, interrupts & PvP.",
        tiers = {
            { id = 4358,  name = "Rough Dynamite",    reqLv = 1,  effect = "30 Fire AoE",       prof = "Engineering", reqSkill = 1,   mats = { { id = 4357, qty = 1 }, { id = 2589, qty = 1 } } },
            { id = 4365,  name = "Coarse Dynamite",   reqLv = 10, effect = "60 Fire AoE",       prof = "Engineering", reqSkill = 75,  mats = { { id = 4364, qty = 3 }, { id = 2589, qty = 1 } } },
            { id = 4374,  name = "Small Bronze Bomb", reqLv = 20, effect = "90 AoE + 2s Stun",  prof = "Engineering", reqSkill = 120, mats = { { id = 4364, qty = 4 }, { id = 2841, qty = 2 }, { id = 2592, qty = 1 }, { id = 4404, qty = 1 } } },
            { id = 4390,  name = "Iron Grenade",      reqLv = 1,  effect = "175 AoE + 3s Stun", prof = "Engineering", reqSkill = 175, mats = { { id = 3575, qty = 1 }, { id = 4377, qty = 1 }, { id = 4306, qty = 1 } } },
            { id = 10514, name = "Mithril Frag Bomb", reqLv = 40, effect = "190 AoE + 2s Stun", prof = "Engineering", reqSkill = 215, mats = { { id = 10561, qty = 1 }, { id = 10505, qty = 1 }, { id = 10560, qty = 1 } } },
            { id = 15993, name = "Thorium Grenade",   reqLv = 50, effect = "375 AoE + 3s Stun", prof = "Engineering", reqSkill = 260, mats = { { id = 15994, qty = 1 }, { id = 12359, qty = 3 }, { id = 15992, qty = 3 }, { id = 14047, qty = 3 } } },
        },
    },
    ENGI_SAPPER = {
        label = "Dummy / Sapper",
        reqProf = "Engineering",
        stackNote = "Requires Engineering! Target Dummy drops aggro solo; Goblin Sapper Charge deals instant AoE burst.",
        tiers = {
            { id = 4366,  name = "Target Dummy",          reqLv = 10, effect = "Taunt Decoy (15s)",  prof = "Engineering", reqSkill = 85,  mats = { { id = 2841, qty = 1 }, { id = 4359, qty = 2 }, { id = 4363, qty = 1 }, { id = 2592, qty = 1 } } },
            { id = 4392,  name = "Advanced Target Dummy", reqLv = 30, effect = "Strong Decoy (15s)", prof = "Engineering", reqSkill = 185, mats = { { id = 4387, qty = 1 }, { id = 4382, qty = 1 }, { id = 4389, qty = 1 }, { id = 4234, qty = 4 } } },
            { id = 10646, name = "Goblin Sapper Charge",  reqLv = 40, effect = "450-750 AoE Burst",  prof = "Engineering", reqSkill = 205, mats = { { id = 4338, qty = 1 }, { id = 10505, qty = 3 }, { id = 10560, qty = 1 } } },
        },
    },
    PVP_ACTION = {
        label = "PvP / Utility",
        stackNote = "Shares 2m potion CD (no profession needed!). Swiftness (escape/travel), Free Action Potion (30s stun/root immune), LIP (6s phys immune).",
        tiers = {
            { id = 2459, name = "Swiftness Potion",               reqLv = 5,  effect = "+50% Run Speed (15s)", prof = "Alchemy", reqSkill = 60,  mats = { { id = 2452, qty = 1 }, { id = 2450, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 5634, name = "Free Action Potion",             reqLv = 20, effect = "Stun/Root Immune 30s", prof = "Alchemy", reqSkill = 165, mats = { { id = 6370, qty = 2 }, { id = 3820, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 3387, name = "Limited Invulnerability Potion", reqLv = 45, effect = "Phys Immune (6s)",     prof = "Alchemy", reqSkill = 250, mats = { { id = 8839, qty = 2 }, { id = 8845, qty = 1 }, { id = 8925, qty = 1 } } },
        },
    },
    RAGE_POT = {
        label = "Rage Potion",
        stackNote = "Warrior combat burst (shares 2m potion CD). Instant Rage + Str burst for execute/boss burn & PvP!",
        tiers = {
            { id = 5631,  name = "Rage Potion",        reqLv = 4,  effect = "+20-40 Rage",            prof = "Alchemy", reqSkill = 60,  mats = { { id = 5635, qty = 1 }, { id = 2450, qty = 1 }, { id = 3371, qty = 1 } } },
            { id = 5633,  name = "Great Rage Potion",  reqLv = 25, effect = "+30-60 Rage",            prof = "Alchemy", reqSkill = 175, mats = { { id = 5637, qty = 1 }, { id = 3356, qty = 1 }, { id = 3372, qty = 1 } } },
            { id = 13442, name = "Mighty Rage Potion", reqLv = 46, effect = "+45-75 Rage +60 Str 20s",prof = "Alchemy", reqSkill = 255, mats = { { id = 8846, qty = 3 }, { id = 8925, qty = 1 } } },
        },
    },
}

BoostsData.SLOT_ORDER = {
    "WEAPON_BLADE", "WEAPON_BLUNT", "WEAPON_OIL_DPS", "WEAPON_OIL_HEAL",
    "ELIXIR_STR", "ELIXIR_AGI", "ELIXIR_AP",
    "ELIXIR_SPI", "ELIXIR_SAGES", "ELIXIR_REGEN", "ELIXIR_DEF", "ELIXIR_HP", "SCROLL_STA",
    "ELIXIR_SPELL_ARC", "ELIXIR_SPELL_FIRE", "ELIXIR_SPELL_FROST", "ELIXIR_SPELL_SHADOW", "ELIXIR_INT", "ELIXIR_MANA",
    "FOOD_MELEE", "FOOD_AGI", "FOOD_CASTER", "ALCOHOL", "ALCOHOL_SPI", "FLASK_TANK", "FLASK_CASTER", "FLASK_HEAL",
    "ENGI_BOMB", "ENGI_SAPPER", "PVP_ACTION", "RAGE_POT", "HEAL_POT", "MANA_POT",
}

local BLADE_SUBCLASSES = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true }
local BLUNT_SUBCLASSES = { [4] = true, [5] = true, [10] = true, [13] = true }
local SCOPE_SUBCLASSES = { [2] = true, [3] = true, [18] = true }

local function inspectEquipSlot(invSlot)
    if not GetInventoryItemID then
        return nil
    end
    local ok, itemID = pcall(GetInventoryItemID, "player", invSlot)
    if not ok or not itemID then
        return nil
    end
    local classID, subClassID
    if GetItemInfoInstant then
        local okInst, _, _, _, _, _, cID, sID = pcall(GetItemInfoInstant, itemID)
        if okInst then
            classID, subClassID = cID, sID
        end
    end
    local itemName = (ns.Compat and ns.Compat.GetItemName) and ns.Compat.GetItemName(itemID) or nil
    if (not classID or not itemName) and ns.Compat and ns.Compat.GetItemInfo then
        local okInfo, name, _, _, _, _, _, _, _, _, _, _, cID, sID = pcall(ns.Compat.GetItemInfo, itemID)
        if okInfo then
            itemName = itemName or name
            classID = classID or cID
            subClassID = subClassID or sID
        end
    end
    local slotKey = nil
    if classID == 2 and type(subClassID) == "number" then
        if BLADE_SUBCLASSES[subClassID] then
            slotKey = "WEAPON_BLADE"
        elseif BLUNT_SUBCLASSES[subClassID] then
            slotKey = "WEAPON_BLUNT"
        elseif SCOPE_SUBCLASSES[subClassID] then
            slotKey = "WEAPON_SCOPE"
        end
    end
    return {
        itemID = itemID,
        name = itemName,
        classID = classID,
        subClassID = subClassID,
        slotKey = slotKey,
    }
end

function BoostsData.DetectEquippedWeapons()
    local mh = inspectEquipSlot(16)
    local oh = inspectEquipSlot(17)
    local rng = inspectEquipSlot(18)
    return {
        mh = mh,
        oh = oh,
        ranged = rng,
        mhSlotKey = mh and mh.slotKey or nil,
        ohSlotKey = oh and oh.slotKey or nil,
        hasScopeRanged = (rng ~= nil and rng.slotKey == "WEAPON_SCOPE"),
    }
end

BoostsData.CLASS_ROLES = {
    WARRIOR = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_BLADE" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" },
            { key = "ELIXIR_AP" }, { key = "ELIXIR_REGEN" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" },
            { key = "FOOD_MELEE" }, { key = "ALCOHOL" }, { key = "RAGE_POT" }, { key = "HEAL_POT" },
        } },
        { label = "DPS (Blade)", slots = {
            { key = "WEAPON_BLADE" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" },
            { key = "ELIXIR_AP" }, { key = "ELIXIR_REGEN" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" },
            { key = "FOOD_MELEE" }, { key = "ALCOHOL" }, { key = "RAGE_POT" }, { key = "HEAL_POT" },
        } },
        { label = "DPS (Blunt)", slots = {
            { key = "WEAPON_BLUNT" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" },
            { key = "ELIXIR_AP" }, { key = "ELIXIR_REGEN" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" },
            { key = "FOOD_MELEE" }, { key = "ALCOHOL" }, { key = "RAGE_POT" }, { key = "HEAL_POT" },
        } },
        { label = "DW (Blade+Blunt)", slots = {
            { key = "WEAPON_BLADE", handKey = "MH", labelOverride = "Main Hand" },
            { key = "WEAPON_BLUNT", handKey = "OH", labelOverride = "Off Hand" },
            { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" },
            { key = "ELIXIR_AP" }, { key = "ELIXIR_REGEN" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" },
            { key = "FOOD_MELEE" }, { key = "ALCOHOL" }, { key = "RAGE_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Tank", slots = {
            { key = "WEAPON_BLADE" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" },
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_MELEE" },
            { key = "ALCOHOL" }, { key = "FLASK_TANK" }, { key = "HEAL_POT" },
        } },
    },
    ROGUE = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_BLADE", classNote = "WoW Forever: Rogue Poisons DO stack with Sharpening/Weightstones and Windfury Totem!" },
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AP" },
            { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_AGI" }, { key = "ALCOHOL" }, { key = "PVP_ACTION" }, { key = "HEAL_POT" },
        } },
        { label = "Combat (Blade)", slots = {
            { key = "WEAPON_BLADE", handKey = "DW", qtyMult = 2, labelOverride = "DW (Blade x2)", classNote = "WoW Forever: Rogue Poisons DO stack with Sharpening/Weightstones and Windfury Totem!" },
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AP" },
            { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_AGI" }, { key = "ALCOHOL" }, { key = "PVP_ACTION" }, { key = "HEAL_POT" },
        } },
        { label = "DW (Blade+Blunt)", slots = {
            { key = "WEAPON_BLADE", handKey = "MH", labelOverride = "Main Hand", classNote = "Blade MH takes Sharpening Stone; Blunt OH takes Weightstone — both stack with Rogue Poisons & Windfury Totem." },
            { key = "WEAPON_BLUNT", handKey = "OH", labelOverride = "Off Hand", classNote = "Blade MH takes Sharpening Stone; Blunt OH takes Weightstone — both stack with Rogue Poisons & Windfury Totem." },
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AP" },
            { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_AGI" }, { key = "ALCOHOL" }, { key = "PVP_ACTION" }, { key = "HEAL_POT" },
        } },
    },
    HUNTER = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_AP" }, { key = "ELIXIR_DEF" },
            { key = "ELIXIR_HP" }, { key = "ELIXIR_MANA" }, { key = "FOOD_AGI" }, { key = "ALCOHOL" },
            { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Ranged DPS", slots = {
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_AP" }, { key = "ELIXIR_DEF" },
            { key = "ELIXIR_HP" }, { key = "ELIXIR_MANA" }, { key = "FOOD_AGI" }, { key = "ALCOHOL" },
            { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
    },
    PALADIN = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_BLADE" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" }, { key = "ELIXIR_AP" },
            { key = "ELIXIR_REGEN" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" }, { key = "FOOD_MELEE" },
            { key = "ALCOHOL" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Ret (Blade)", slots = {
            { key = "WEAPON_BLADE" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" }, { key = "ELIXIR_AP" },
            { key = "ELIXIR_REGEN" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" }, { key = "FOOD_MELEE" },
            { key = "ALCOHOL" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Ret (Blunt)", slots = {
            { key = "WEAPON_BLUNT" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" }, { key = "ELIXIR_AP" },
            { key = "ELIXIR_REGEN" }, { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" }, { key = "FOOD_MELEE" },
            { key = "ALCOHOL" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Healer", slots = {
            { key = "WEAPON_OIL_HEAL" }, { key = "ELIXIR_INT" }, { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" },
            { key = "ELIXIR_DEF" }, { key = "FOOD_CASTER" }, { key = "ALCOHOL" }, { key = "FLASK_HEAL" }, { key = "MANA_POT" },
        } },
    },
    SHAMAN = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_BLUNT", classNote = "WoW Forever: Shaman Weapon Imbues (Windfury/Flametongue/etc.) DO stack with Weightstones/Sharpening Stones and Windfury/Flametongue Totem! (Only 1 weapon-buff totem aura at a time.)" },
            { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" }, { key = "ELIXIR_AP" }, { key = "ELIXIR_REGEN" },
            { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" }, { key = "FOOD_MELEE" }, { key = "ALCOHOL" },
            { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Enhance/Solo", slots = {
            { key = "WEAPON_BLUNT", classNote = "WoW Forever: Shaman Weapon Imbues (Windfury/Flametongue/etc.) DO stack with Weightstones/Sharpening Stones and Windfury/Flametongue Totem! (Only 1 weapon-buff totem aura at a time.)" },
            { key = "ELIXIR_STR" }, { key = "ELIXIR_AGI" }, { key = "ELIXIR_AP" }, { key = "ELIXIR_REGEN" },
            { key = "ELIXIR_DEF" }, { key = "ELIXIR_HP" }, { key = "FOOD_MELEE" }, { key = "ALCOHOL" },
            { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Elemental", slots = {
            { key = "WEAPON_OIL_DPS", classNote = "WoW Forever: Wizard Oil stacks with Shaman Weapon Imbues and totems." },
            { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_INT" }, { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" },
            { key = "FOOD_CASTER" }, { key = "ALCOHOL" }, { key = "FLASK_CASTER" }, { key = "MANA_POT" },
        } },
        { label = "Resto", slots = {
            { key = "WEAPON_OIL_HEAL", classNote = "WoW Forever: Mana Oil stacks with Shaman Weapon Imbues and totems." },
            { key = "ELIXIR_INT" }, { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" },
            { key = "FOOD_CASTER" }, { key = "ALCOHOL" }, { key = "FLASK_HEAL" }, { key = "MANA_POT" },
        } },
    },
    DRUID = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_BLUNT", classNote = "Feral Note: Sharpening/Weightstones do NOT affect Cat/Bear claw damage (only Counterweight weapon speed / perm enchants do)." },
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AP" }, { key = "ELIXIR_DEF" },
            { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_AGI" }, { key = "ALCOHOL" }, { key = "HEAL_POT" },
        } },
        { label = "Feral (Cat/Bear)", slots = {
            { key = "WEAPON_BLUNT", classNote = "Feral Note: Sharpening/Weightstones do NOT affect Cat/Bear claw damage (only Counterweight weapon speed / perm enchants do)." },
            { key = "ELIXIR_AGI" }, { key = "ELIXIR_STR" }, { key = "ELIXIR_AP" }, { key = "ELIXIR_DEF" },
            { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_AGI" }, { key = "ALCOHOL" }, { key = "HEAL_POT" },
        } },
        { label = "Balance", slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_INT" }, { key = "ELIXIR_SPI" }, { key = "ELIXIR_MANA" },
            { key = "ELIXIR_HP" }, { key = "FOOD_CASTER" }, { key = "ALCOHOL" }, { key = "FLASK_CASTER" }, { key = "MANA_POT" },
        } },
        { label = "Resto", slots = {
            { key = "WEAPON_OIL_HEAL" }, { key = "ELIXIR_INT" }, { key = "ELIXIR_SPI" }, { key = "ELIXIR_MANA" },
            { key = "ELIXIR_HP" }, { key = "FOOD_CASTER" }, { key = "ALCOHOL" }, { key = "FLASK_HEAL" }, { key = "MANA_POT" },
        } },
    },
    MAGE = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_FROST" },
            { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" }, { key = "FOOD_CASTER" }, { key = "ALCOHOL" },
            { key = "FLASK_CASTER" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Frost", slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_FROST" },
            { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" }, { key = "FOOD_CASTER" }, { key = "ALCOHOL" },
            { key = "FLASK_CASTER" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Fire", slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_FIRE" },
            { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" }, { key = "FOOD_CASTER" }, { key = "ALCOHOL" },
            { key = "FLASK_CASTER" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
    },
    WARLOCK = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_SHADOW" },
            { key = "ELIXIR_INT" }, { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_CASTER" },
            { key = "ALCOHOL" }, { key = "FLASK_CASTER" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Shadow/Afflic", slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_SHADOW" },
            { key = "ELIXIR_INT" }, { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_CASTER" },
            { key = "ALCOHOL" }, { key = "FLASK_CASTER" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
        { label = "Fire/Destro", slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_FIRE" },
            { key = "ELIXIR_INT" }, { key = "ELIXIR_HP" }, { key = "ELIXIR_REGEN" }, { key = "FOOD_CASTER" },
            { key = "ALCOHOL" }, { key = "FLASK_CASTER" }, { key = "MANA_POT" }, { key = "HEAL_POT" },
        } },
    },
    PRIEST = {
        { label = "Auto (Equipped)", isAuto = true, slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_SHADOW" },
            { key = "ELIXIR_INT" }, { key = "ELIXIR_SPI" }, { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" }, { key = "FOOD_CASTER" },
            { key = "ALCOHOL" }, { key = "FLASK_CASTER" }, { key = "MANA_POT" },
        } },
        { label = "Shadow / Wand", slots = {
            { key = "WEAPON_OIL_DPS" }, { key = "ELIXIR_SPELL_ARC" }, { key = "ELIXIR_SPELL_SHADOW" },
            { key = "ELIXIR_INT" }, { key = "ELIXIR_SPI" }, { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" }, { key = "FOOD_CASTER" },
            { key = "ALCOHOL" }, { key = "FLASK_CASTER" }, { key = "MANA_POT" },
        } },
        { label = "Healer", slots = {
            { key = "WEAPON_OIL_HEAL" }, { key = "ELIXIR_INT" }, { key = "ELIXIR_SPI" }, { key = "ELIXIR_MANA" }, { key = "ELIXIR_HP" },
            { key = "ELIXIR_DEF" }, { key = "FOOD_CASTER" }, { key = "ALCOHOL" }, { key = "FLASK_HEAL" }, { key = "MANA_POT" },
        } },
    },
}

local function priceBoostTier(tier, house)
    local q, ahHouse = nil, nil
    if tier.id and ns.DB then
        if ns.DB.GetBestQuote then
            q, ahHouse = ns.DB.GetBestQuote(tier.id, house)
        elseif ns.DB.GetQuote then
            q = ns.DB.GetQuote(tier.id, house)
            if q then ahHouse = house end
        end
        if not q and house ~= "BEST" and ns.DB.GetQuote then
            q = ns.DB.GetQuote(tier.id, "BW")
            if q then ahHouse = "BW" end
        end
    end
    local ahPrice = (q and q.p and q.p > 0) and q.p or nil

    local craftCost = nil
    local matsDetail = {}
    local liveMats, liveYield = (tier.prof and ns.ProfessionsData and ns.ProfessionsData.GetLiveRecipeMats)
        and ns.ProfessionsData.GetLiveRecipeMats(tier.prof, tier.name, tier.id)
        or nil
    local matsToUse = (liveMats and #liveMats > 0) and liveMats or tier.mats
    local yieldToUse = (liveMats and #liveMats > 0 and liveYield) or tier.yield or 1
    if tier.prof and matsToUse and #matsToUse > 0 then
        local sum = 0
        local okAll = true
        for i = 1, #matsToUse do
            local m = matsToUse[i]
            local matName = (ns.Compat and ns.Compat.GetItemName) and ns.Compat.GetItemName(m.id) or ("Item #" .. tostring(m.id))
            local mq = (ns.DB and ns.DB.GetQuote) and ns.DB.GetQuote(m.id, house) or nil
            local mAh = (mq and mq.p and mq.p > 0) and mq.p or nil
            local mv = ns.VendorItems and ns.VendorItems.GetVendorInfo(matName and string.lower(matName) or nil, m.id) or nil
            local mPrice = nil
            local mSrc = "?"
            if mv and not mv.limited and mv.price and mv.price > 0 then
                if mAh and mAh < mv.price then
                    mPrice = mAh
                    mSrc = "AH"
                else
                    mPrice = mv.price
                    mSrc = "Vendor"
                end
            elseif mAh then
                mPrice = mAh
                mSrc = "AH"
            elseif mv and mv.price and mv.price > 0 then
                mPrice = mv.price
                mSrc = mv.limited and "Vendor*" or "Vendor"
            end
            if mPrice then
                sum = sum + mPrice * m.qty
            else
                okAll = false
            end
            matsDetail[#matsDetail + 1] = {
                id = m.id,
                itemID = m.id,
                name = matName,
                qty = m.qty,
                unitPrice = mPrice,
                source = mSrc,
            }
        end
        if okAll and sum > 0 then
            craftCost = math.max(1, math.floor((sum / math.max(1, yieldToUse)) + 0.5))
        end
    end

    local crafter = nil
    if tier.prof and ns.ProfessionsData and ns.ProfessionsData.GetAccountProfCrafter then
        crafter = ns.ProfessionsData.GetAccountProfCrafter(tier.prof, tier.reqSkill or 1)
    end

    local owned = (tier.id and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(tier.id) or 0
    return {
        tier = tier,
        ahPrice = ahPrice,
        ahHouse = ahHouse,
        craftCost = craftCost,
        matsDetail = matsDetail,
        crafter = crafter,
        owned = owned,
    }
end

local function resolveAutoSlots(role, classFile)
    if not role or not role.isAuto then
        return role.slots
    end
    local playerCls = (UnitClass and select(2, UnitClass("player"))) or classFile
    if classFile ~= playerCls then
        return role.slots
    end
    local eq = BoostsData.DetectEquippedWeapons and BoostsData.DetectEquippedWeapons() or nil
    if not eq then
        return role.slots
    end
    local resolved = {}
    for i = 1, #role.slots do
        local s = role.slots[i]
        if s.key == "WEAPON_BLADE" or s.key == "WEAPON_BLUNT" then
            if eq.mhSlotKey and eq.ohSlotKey then
                if eq.mhSlotKey ~= eq.ohSlotKey then
                    resolved[#resolved + 1] = {
                        key = eq.mhSlotKey,
                        handKey = "MH",
                        qtyMult = 1,
                        labelOverride = "Main Hand",
                        equippedItem = eq.mh and eq.mh.name or nil,
                        classNote = s.classNote,
                    }
                    resolved[#resolved + 1] = {
                        key = eq.ohSlotKey,
                        handKey = "OH",
                        qtyMult = 1,
                        labelOverride = "Off Hand",
                        equippedItem = eq.oh and eq.oh.name or nil,
                        classNote = s.classNote,
                    }
                else
                    local mhName = (eq.mh and eq.mh.name) or "Main Hand"
                    local ohName = (eq.oh and eq.oh.name) or "Off Hand"
                    resolved[#resolved + 1] = {
                        key = eq.mhSlotKey,
                        handKey = "DW",
                        qtyMult = 2,
                        labelOverride = (eq.mhSlotKey == "WEAPON_BLADE") and "DW (Blade x2)" or "DW (Blunt x2)",
                        equippedItem = mhName .. " + " .. ohName,
                        classNote = s.classNote,
                    }
                end
            elseif eq.mhSlotKey then
                resolved[#resolved + 1] = {
                    key = eq.mhSlotKey,
                    handKey = "MH",
                    qtyMult = 1,
                    labelOverride = (eq.mhSlotKey == "WEAPON_BLADE") and "Weapon (Blade)" or "Weapon (Blunt)",
                    equippedItem = eq.mh and eq.mh.name or nil,
                    classNote = s.classNote,
                }
            elseif eq.ohSlotKey then
                resolved[#resolved + 1] = {
                    key = eq.ohSlotKey,
                    handKey = "OH",
                    qtyMult = 1,
                    labelOverride = "Off Hand",
                    equippedItem = eq.oh and eq.oh.name or nil,
                    classNote = s.classNote,
                }
            else
                resolved[#resolved + 1] = s
            end
        elseif s.key == "WEAPON_OIL_DPS" or s.key == "WEAPON_OIL_HEAL" then
            resolved[#resolved + 1] = {
                key = s.key,
                handKey = s.handKey,
                qtyMult = s.qtyMult or 1,
                labelOverride = s.labelOverride,
                equippedItem = (eq.mh and eq.mh.name) or nil,
                classNote = s.classNote,
            }
        elseif s.key == "WEAPON_SCOPE" then
            if classFile == "HUNTER" then
                resolved[#resolved + 1] = {
                    key = s.key,
                    qtyMult = 1,
                    equippedItem = (eq.ranged and eq.ranged.name) or nil,
                    classNote = s.classNote,
                }
            elseif eq.hasScopeRanged then
                resolved[#resolved + 1] = {
                    key = s.key,
                    qtyMult = 1,
                    equippedItem = (eq.ranged and eq.ranged.name) or nil,
                    classNote = s.classNote,
                }
            elseif not eq.mh and not eq.ranged then
                resolved[#resolved + 1] = s
            end
        else
            resolved[#resolved + 1] = s
        end
    end

    local raceFile = nil
    if UnitRace then
        local okR, _, rf = pcall(UnitRace, "player")
        if okR then
            raceFile = rf
        end
    end
    if raceFile == "Troll" then
        local hasSpi = false
        for i = 1, #resolved do
            if resolved[i].key == "ELIXIR_SPI" then
                hasSpi = true
                if not resolved[i].classNote then
                    resolved[i].classNote = "Troll Racial (Regeneration): +10% HP regen & 10% of Spirit HP regen continues IN COMBAT! Stacks with Troll's Blood & Well Fed food."
                end
                break
            end
        end
        if not hasSpi then
            local insertAt = #resolved + 1
            for i = 1, #resolved do
                if resolved[i].key == "ELIXIR_REGEN" then
                    insertAt = i + 1
                    break
                elseif string.sub(resolved[i].key or "", 1, 5) == "FOOD_" then
                    insertAt = i
                    break
                end
            end
            table.insert(resolved, insertAt, {
                key = "ELIXIR_SPI",
                classNote = "Troll Racial (Regeneration): +10% HP regen & 10% of Spirit HP regen continues IN COMBAT! Stacks with Troll's Blood & Well Fed food.",
            })
        end
    end

    if ns.ProfessionsData and ns.ProfessionsData.GetCurrentCharSkill then
        local okEng, engSkill = pcall(ns.ProfessionsData.GetCurrentCharSkill, "Engineering")
        if okEng and engSkill and engSkill > 0 then
            local hasBomb = false
            for i = 1, #resolved do
                if resolved[i].key == "ENGI_BOMB" then
                    hasBomb = true
                    break
                end
            end
            if not hasBomb then
                local insertAt = #resolved + 1
                for i = 1, #resolved do
                    if resolved[i].key == "HEAL_POT" or resolved[i].key == "MANA_POT" then
                        insertAt = i
                        break
                    end
                end
                table.insert(resolved, insertAt, {
                    key = "ENGI_BOMB",
                    classNote = "Engineering detected on this character — bombs/grenades usable in PvE & PvP!",
                })
            end
        end
    end

    return resolved
end

local liveItemReqLvCache = {}
local function resolveLiveReqLv(itemID, fallbackReqLv)
    local fb = fallbackReqLv or 1
    if not itemID then
        return fb
    end
    local cached = liveItemReqLvCache[itemID]
    if cached ~= nil then
        return cached
    end
    if ns.Compat and ns.Compat.GetItemInfo then
        local ok, itemName, _, _, _, itemMinLevel = pcall(ns.Compat.GetItemInfo, itemID)
        if ok and itemName then
            local lv = math.max(1, tonumber(itemMinLevel) or 1)
            liveItemReqLvCache[itemID] = lv
            return lv
        end
    end
    if ns.Compat and ns.Compat.RequestItemLoad then
        ns.Compat.RequestItemLoad(itemID)
    end
    return fb
end

function BoostsData.Evaluate(classFile, roleIndex, level, house, viewMode, slotOverrides)
    classFile = BoostsData.CLASS_ROLES[classFile] and classFile or "WARRIOR"
    local roles = BoostsData.CLASS_ROLES[classFile]
    roleIndex = math.max(1, math.min(#roles, math.floor(ns.SafeNumber(roleIndex, 1))))
    level = math.max(1, math.min(60, math.floor(ns.SafeNumber(level, 60))))
    local role = roles[roleIndex]
    local baseSlots = resolveAutoSlots(role, classFile)
    local defaultSlotKeys = {}
    for i = 1, #baseSlots do
        defaultSlotKeys[baseSlots[i].key] = true
    end

    local effectiveSlots = {}
    for i = 1, #baseSlots do
        local s = baseSlots[i]
        if not (slotOverrides and slotOverrides[s.key] == false) then
            effectiveSlots[#effectiveSlots + 1] = s
        end
    end
    if slotOverrides then
        local order = BoostsData.SLOT_ORDER or {}
        for i = 1, #order do
            local key = order[i]
            if slotOverrides[key] == true and not defaultSlotKeys[key] and BoostsData.SLOTS[key] then
                effectiveSlots[#effectiveSlots + 1] = { key = key, customPinned = true }
            end
        end
    end

    local activeSlotKeys = {}
    for i = 1, #effectiveSlots do
        activeSlotKeys[effectiveSlots[i].key] = true
    end

    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H"
    viewMode = viewMode or "BEST"

    local out = {}
    local totalBuy = 0
    local totalSmart = 0
    local activeSlots = 0

    for sIdx = 1, #effectiveSlots do
        local slotSpec = effectiveSlots[sIdx]
        local slot = BoostsData.SLOTS[slotSpec.key]
        if slot and slot.tiers and #slot.tiers > 0 then
            local slotLabel = slotSpec.labelOverride or slot.label
            local qtyMult = slotSpec.qtyMult or 1
            local bestIdx = nil
            local nextIdx = nil
            for tIdx = 1, #slot.tiers do
                local t = slot.tiers[tIdx]
                local effLv = resolveLiveReqLv(t.id, t.reqLv)
                if effLv <= level then
                    bestIdx = tIdx
                elseif not nextIdx then
                    nextIdx = tIdx
                end
            end

            if viewMode == "BEST" then
                local pickIdx = bestIdx or 1
                local isLocked = (bestIdx == nil)
                local tier = slot.tiers[pickIdx]
                local effLv = resolveLiveReqLv(tier.id, tier.reqLv)
                local nextTierObj = nextIdx and slot.tiers[nextIdx] or nil
                local nextEffLv = nextTierObj and resolveLiveReqLv(nextTierObj.id, nextTierObj.reqLv) or nil
                local priced = priceBoostTier(tier, house)
                local nextPriced = nextTierObj and priceBoostTier(nextTierObj, house) or nil
                if not isLocked then
                    activeSlots = activeSlots + 1
                    local ah = priced.ahPrice or 0
                    local cr = (priced.crafter and priced.crafter.ready and priced.craftCost) and priced.craftCost or nil
                    if ah > 0 then
                        totalBuy = totalBuy + ah * qtyMult
                        totalSmart = totalSmart + ((cr and cr < ah) and cr or ah) * qtyMult
                    elseif cr then
                        totalSmart = totalSmart + cr * qtyMult
                    end
                end
                out[#out + 1] = {
                    slotOrder = sIdx,
                    slotKey = slotSpec.key,
                    handKey = slotSpec.handKey,
                    qtyMult = qtyMult,
                    reqProf = slot.reqProf,
                    equippedItem = slotSpec.equippedItem,
                    slotLabel = slotLabel,
                    stackNote = slot.stackNote,
                    classNote = slotSpec.classNote,
                    tier = tier,
                    effectiveReqLv = effLv,
                    nextEffectiveReqLv = nextEffLv,
                    isBest = (bestIdx ~= nil),
                    isLocked = isLocked,
                    ahPrice = priced.ahPrice,
                    ahHouse = priced.ahHouse,
                    craftCost = priced.craftCost,
                    matsDetail = priced.matsDetail,
                    crafter = priced.crafter,
                    owned = priced.owned,
                    nextTier = nextPriced and nextPriced.tier or nil,
                    nextAhPrice = nextPriced and nextPriced.ahPrice or nil,
                    nextCraftCost = nextPriced and nextPriced.craftCost or nil,
                }
            else
                for tIdx = 1, #slot.tiers do
                    local tier = slot.tiers[tIdx]
                    local effLv = resolveLiveReqLv(tier.id, tier.reqLv)
                    local priced = priceBoostTier(tier, house)
                    local isBest = (tIdx == bestIdx)
                    local isLocked = (effLv > level)
                    local nextTierObj = (tIdx == bestIdx and nextIdx) and slot.tiers[nextIdx] or nil
                    local nextEffLv = nextTierObj and resolveLiveReqLv(nextTierObj.id, nextTierObj.reqLv) or nil
                    local nextPriced = nextTierObj and priceBoostTier(nextTierObj, house) or nil
                    out[#out + 1] = {
                        slotOrder = sIdx * 100 + tIdx,
                        slotKey = slotSpec.key,
                        handKey = slotSpec.handKey,
                        qtyMult = qtyMult,
                        reqProf = slot.reqProf,
                        equippedItem = slotSpec.equippedItem,
                        slotLabel = slotLabel,
                        stackNote = slot.stackNote,
                        classNote = slotSpec.classNote,
                        tier = tier,
                        effectiveReqLv = effLv,
                        nextEffectiveReqLv = nextEffLv,
                        isBest = isBest,
                        isLocked = isLocked,
                        isPast = (bestIdx ~= nil and tIdx < bestIdx),
                        ahPrice = priced.ahPrice,
                        ahHouse = priced.ahHouse,
                        craftCost = priced.craftCost,
                        matsDetail = priced.matsDetail,
                        crafter = priced.crafter,
                        owned = priced.owned,
                        nextTier = nextPriced and nextPriced.tier or nil,
                        nextAhPrice = nextPriced and nextPriced.ahPrice or nil,
                        nextCraftCost = nextPriced and nextPriced.craftCost or nil,
                    }
                end
            end
        end
    end

    return out, {
        classFile = classFile,
        roleLabel = role.label,
        level = level,
        totalBuy = totalBuy,
        totalSmart = totalSmart,
        activeSlots = activeSlots,
        activeSlotKeys = activeSlotKeys,
        defaultSlotKeys = defaultSlotKeys,
    }
end

-- ============================================================================
-- Permanent Enchants, Weapon Chains, Armor Kits, Shield Spikes & Scopes Advisor
-- ============================================================================
local EnchantsData = {}
ns.EnchantsData = EnchantsData

EnchantsData.FOCUS_ORDER = { "AUTO", "MELEE", "TANK", "SPIRIT", "CASTER", "HEALER", "PVP" }
EnchantsData.FOCUS_LABELS = {
    AUTO   = "Auto (Equipped)",
    MELEE  = "Melee DPS",
    TANK   = "Tank",
    SPIRIT = "Spirit / Regen",
    CASTER = "Caster DPS",
    HEALER = "Healer",
    PVP    = "PvP / Utility",
}

EnchantsData.SLOT_ORDER = {
    "MAINHAND", "OFFHAND", "SHIELD", "RANGED", "CHEST", "CLOAK", "BRACER", "GLOVES", "LEGS", "BOOTS",
}

EnchantsData.SLOT_LABELS = {
    MAINHAND = "Main Hand",
    OFFHAND  = "Off Hand",
    SHIELD   = "Shield",
    RANGED   = "Ranged",
    CHEST    = "Chest",
    CLOAK    = "Cloak",
    BRACER   = "Bracer",
    GLOVES   = "Gloves",
    LEGS     = "Legs",
    BOOTS    = "Boots",
}

EnchantsData.SLOT_INV_IDS = {
    MAINHAND = 16,
    OFFHAND  = 17,
    SHIELD   = 17,
    RANGED   = 18,
    CHEST    = 5,
    CLOAK    = 15,
    BRACER   = 9,
    GLOVES   = 10,
    LEGS     = 7,
    BOOTS    = 8,
}

EnchantsData.CATALOG = {
    MAINHAND = {
        { id = "mh_minor_striking",  name = "Minor Striking (+2 Dmg)",  spellID = 7788,  reqLv = 1,  effect = "+2 Wpn Dmg (Perm)",       method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 90,  fairTip = 2500,  iconItemID = 10938, focus = { MELEE = 40, TANK = 30 }, mats = { { id = 10940, qty = 1 }, { id = 10938, qty = 1 }, { id = 10978, qty = 1 } } },
        { id = "mh_lesser_striking", name = "Lesser Striking (+3 Dmg)", spellID = 13503, reqLv = 1,  effect = "+3 Wpn Dmg (Perm)",       method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 140, fairTip = 5000,  iconItemID = 11083, focus = { MELEE = 55, TANK = 45 }, mats = { { id = 11083, qty = 1 }, { id = 11084, qty = 1 } } },
        { id = "mh_counterweight",   name = "Iron Counterweight",       itemID = 6043, enchantIDs = { 34 }, reqLv = 20, effect = "+3% Atk Speed (2H Only)", twoHandOnly = true, method = "BOE_ITEM", prof = "Blacksmithing", reqSkill = 165, focus = { MELEE = 82, TANK = 30 }, mats = { { id = 3575, qty = 4 }, { id = 3478, qty = 2 }, { id = 1705, qty = 1 } } },
        { id = "mh_striking",        name = "Striking (+4 Dmg)",        spellID = 13693, reqLv = 1,  effect = "+4 Wpn Dmg (Perm)",       method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 195, fairTip = 10000, iconItemID = 11082, focus = { MELEE = 70, TANK = 55 }, mats = { { id = 11135, qty = 1 }, { id = 11139, qty = 1 } } },
        { id = "mh_chain",           name = "Steel Weapon Chain",       itemID = 6041, enchantIDs = { 37 }, reqLv = 25, effect = "Immune to Disarm",        method = "BOE_ITEM", prof = "Blacksmithing", reqSkill = 190, focus = { PVP = 96, TANK = 75, MELEE = 50 }, mats = { { id = 3859, qty = 8 }, { id = 3486, qty = 2 }, { id = 4234, qty = 4 } } },
        { id = "mh_greater_strike",  name = "Greater Striking (+5 Dmg)",spellID = 13943, reqLv = 1,  effect = "+5 Wpn Dmg (Perm)",       method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 245, fairTip = 15000, iconItemID = 11175, focus = { MELEE = 80, TANK = 65 }, mats = { { id = 11175, qty = 1 }, { id = 11178, qty = 1 } } },
        { id = "mh_fiery",           name = "Fiery Weapon",             spellID = 13898, reqLv = 1,  enchantIDs = { 803 }, effect = "40 Fire Proc (~4 DPS)",   method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 265, fairTip = 20000, iconItemID = 7078,  focus = { MELEE = 92, TANK = 80 }, mats = { { id = 11177, qty = 2 }, { id = 7078, qty = 1 } } },
        { id = "mh_crusader",        name = "Crusader",                 spellID = 20034, reqLv = 1,  enchantIDs = { 1900 }, effect = "+100 Str & Heal Proc",    method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 300, fairTip = 50000, iconItemID = 12811, focus = { MELEE = 100, TANK = 92, PVP = 90 }, mats = { { id = 14344, qty = 4 }, { id = 12811, qty = 2 } } },
        { id = "mh_agi15",           name = "Agility (+15 Agi)",        spellID = 23800, reqLv = 1,  enchantIDs = { 2564 }, effect = "+15 Agility (Perm)",      method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 290, fairTip = 50000, iconItemID = 7082,  focus = { MELEE = 86 }, mats = { { id = 14344, qty = 6 }, { id = 16203, qty = 6 }, { id = 16204, qty = 4 }, { id = 7082, qty = 2 } } },
        { id = "mh_spirit20",        name = "Mighty Spirit (+20 Spi)",  spellID = 23803, reqLv = 1,  enchantIDs = { 2567 }, effect = "+20 Spirit (Perm)",       method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 300, fairTip = 50000, iconItemID = 16203, focus = { SPIRIT = 100, HEALER = 75 }, mats = { { id = 14344, qty = 10 }, { id = 16203, qty = 8 }, { id = 16204, qty = 15 } } },
        { id = "mh_sp30",            name = "Spell Power (+30 SpD)",    spellID = 22749, reqLv = 1,  enchantIDs = { 2504 }, effect = "+30 Spell Dmg (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 300, fairTip = 50000, iconItemID = 7078,  focus = { CASTER = 100 }, mats = { { id = 14344, qty = 4 }, { id = 16203, qty = 12 }, { id = 7078, qty = 4 }, { id = 7080, qty = 4 }, { id = 7082, qty = 4 }, { id = 13926, qty = 2 } } },
        { id = "mh_heal55",          name = "Healing Power (+55 Heal)", spellID = 22750, reqLv = 1,  enchantIDs = { 2505 }, effect = "+55 Healing (Perm)",      method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 300, fairTip = 50000, iconItemID = 12803, focus = { HEALER = 100 }, mats = { { id = 14344, qty = 4 }, { id = 16203, qty = 8 }, { id = 12803, qty = 6 }, { id = 7080, qty = 6 }, { id = 12811, qty = 1 } } },
    },
    SHIELD = {
        { id = "sh_sta3",         name = "Lesser Stamina (+3 Sta)",    spellID = 13631, reqLv = 1,  effect = "+3 Stamina (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 105, fairTip = 2500,  iconItemID = 11083, focus = { TANK = 45 }, mats = { { id = 11134, qty = 1 } } },
        { id = "sh_iron_spike",   name = "Iron Shield Spike",          itemID = 6042, enchantIDs = { 43 }, reqLv = 15, effect = "8-12 Block Dmg", method = "BOE_ITEM", prof = "Blacksmithing", reqSkill = 150, focus = { TANK = 75, MELEE = 75 }, mats = { { id = 3575, qty = 6 }, { id = 3478, qty = 4 } } },
        { id = "sh_spirit5",      name = "Spirit (+5 Spi)",            spellID = 13659, reqLv = 1,  effect = "+5 Spirit (Perm)",     method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 180, fairTip = 5000,  iconItemID = 11135, focus = { SPIRIT = 85, HEALER = 75 }, mats = { { id = 11134, qty = 1 }, { id = 11137, qty = 1 } } },
        { id = "sh_sta7",         name = "Greater Stamina (+7 Sta)",   spellID = 20017, reqLv = 1,  effect = "+7 Stamina (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 265, fairTip = 15000, iconItemID = 11176, focus = { TANK = 88, PVP = 90 }, mats = { { id = 11176, qty = 6 } } },
        { id = "sh_mithril_spk",  name = "Mithril Shield Spike",       itemID = 7967, enchantIDs = { 463 }, reqLv = 25, effect = "16-20 Block Dmg",method = "BOE_ITEM", prof = "Blacksmithing", reqSkill = 215, focus = { TANK = 84, MELEE = 85 }, mats = { { id = 3860, qty = 4 }, { id = 7966, qty = 4 }, { id = 6037, qty = 2 } } },
        { id = "sh_spirit9",      name = "Superior Spirit (+9 Spi)",   spellID = 20016, reqLv = 1,  effect = "+9 Spirit (Perm)",     method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 280, fairTip = 25000, iconItemID = 16203, focus = { SPIRIT = 100, HEALER = 95, CASTER = 80 }, mats = { { id = 16203, qty = 2 }, { id = 16204, qty = 4 } } },
        { id = "sh_thorium_spk",  name = "Thorium Shield Spike",       itemID = 12645, enchantIDs = { 1704 }, reqLv = 45, effect = "20-30 Block Dmg",method = "BOE_ITEM", prof = "Blacksmithing", reqSkill = 275, focus = { TANK = 95, MELEE = 95 }, mats = { { id = 12359, qty = 4 }, { id = 12644, qty = 4 }, { id = 7076, qty = 2 } } },
    },
    RANGED = {
        { id = "rng_crude",    name = "Crude Scope (+1 Dmg)",    itemID = 4405,  reqLv = 5,  effect = "+1 Ranged Dmg (Perm)", method = "BOE_ITEM", prof = "Engineering", reqSkill = 60,  focus = { MELEE = 40, TANK = 30, PVP = 40 }, mats = { { id = 4361, qty = 1 }, { id = 774, qty = 1 }, { id = 4359, qty = 1 } } },
        { id = "rng_standard", name = "Standard Scope (+2 Dmg)", itemID = 4406,  reqLv = 10, effect = "+2 Ranged Dmg (Perm)", method = "BOE_ITEM", prof = "Engineering", reqSkill = 110, focus = { MELEE = 55, TANK = 45, PVP = 55 }, mats = { { id = 4371, qty = 1 }, { id = 1206, qty = 1 } } },
        { id = "rng_accurate", name = "Accurate Scope (+3 Dmg)", itemID = 4407,  reqLv = 20, effect = "+3 Ranged Dmg (Perm)", method = "BOE_ITEM", prof = "Engineering", reqSkill = 180, focus = { MELEE = 70, TANK = 60, PVP = 70 }, mats = { { id = 4371, qty = 1 }, { id = 3864, qty = 1 }, { id = 1529, qty = 1 } } },
        { id = "rng_deadly",   name = "Deadly Scope (+5 Dmg)",   itemID = 10546, reqLv = 30, effect = "+5 Ranged Dmg (Perm)", method = "BOE_ITEM", prof = "Engineering", reqSkill = 210, focus = { MELEE = 85, TANK = 75, PVP = 85 }, mats = { { id = 10559, qty = 1 }, { id = 7909, qty = 2 }, { id = 4304, qty = 2 } } },
        { id = "rng_sniper",   name = "Sniper Scope (+7 Dmg)",   itemID = 10548, reqLv = 40, effect = "+7 Ranged Dmg (Perm)", method = "BOE_ITEM", prof = "Engineering", reqSkill = 240, focus = { MELEE = 95, TANK = 85, PVP = 95 }, mats = { { id = 10559, qty = 1 }, { id = 7910, qty = 1 }, { id = 6037, qty = 2 } } },
    },
    CHEST = {
        { id = "ch_kit_light",  name = "Light Armor Kit (+8 Armor)",  itemID = 2304, enchantIDs = { 15 },  reqLv = 1,  effect = "+8 Armor (Perm)",  method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 1,   focus = { TANK = 30 }, mats = { { id = 2318, qty = 1 } } },
        { id = "ch_kit_med",    name = "Medium Armor Kit (+16 Arm)",  itemID = 2313, enchantIDs = { 16 },  reqLv = 5,  effect = "+16 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 100, focus = { TANK = 45 }, mats = { { id = 2319, qty = 4 }, { id = 2320, qty = 1 } } },
        { id = "ch_hp35",       name = "Greater Health (+35 HP)",     spellID = 13640, reqLv = 1,  effect = "+35 Max HP (Perm)",method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 120, fairTip = 5000,  iconItemID = 11083, focus = { MELEE = 55, TANK = 60, CASTER = 55, HEALER = 55, SPIRIT = 55, PVP = 60 }, mats = { { id = 11083, qty = 2 } } },
        { id = "ch_kit_heavy",  name = "Heavy Armor Kit (+3 Sta, +24 Arm)",  itemID = 4265, enchantIDs = { 17 },  reqLv = 20, minItemLv = 15, effect = "+3 Stamina, +24 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 150, focus = { TANK = 55 }, mats = { { id = 4234, qty = 5 }, { id = 2321, qty = 1 } } },
        { id = "ch_hp50",       name = "Superior Health (+50 HP)",    spellID = 13858, reqLv = 1,  effect = "+50 Max HP (Perm)",method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 185, fairTip = 10000, iconItemID = 11137, focus = { MELEE = 68, TANK = 72, CASTER = 68, HEALER = 68, SPIRIT = 68, PVP = 72 }, mats = { { id = 11137, qty = 3 } } },
        { id = "ch_kit_thick",  name = "Thick Armor Kit (+4 Sta, +32 Arm)",  itemID = 8173, enchantIDs = { 18 },  reqLv = 30, minItemLv = 25, effect = "+4 Stamina, +32 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 200, focus = { TANK = 65 }, mats = { { id = 4304, qty = 5 }, { id = 4291, qty = 1 } } },
        { id = "ch_kit_rugged", name = "Rugged Armor Kit (+5 Sta, +40 Arm)", itemID = 15564, enchantIDs = { 1843 }, reqLv = 40, minItemLv = 35, effect = "+5 Stamina, +40 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 250, focus = { TANK = 75 }, mats = { { id = 8170, qty = 5 } } },
        { id = "ch_stats3",     name = "Stats (+3 All Stats)",        spellID = 13941, reqLv = 1,  effect = "+3 All Stats (Perm)",method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 245, fairTip = 20000, iconItemID = 11178, focus = { MELEE = 82, TANK = 82, CASTER = 82, HEALER = 82, SPIRIT = 85, PVP = 82 }, mats = { { id = 11178, qty = 1 }, { id = 11176, qty = 1 }, { id = 11175, qty = 1 } } },
        { id = "ch_hp100",      name = "Major Health (+100 HP)",      spellID = 20026, reqLv = 1, enchantIDs = { 1892 }, effect = "+100 Max HP (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 275, fairTip = 25000, iconItemID = 14343, focus = { TANK = 92, PVP = 94, CASTER = 85, HEALER = 85, MELEE = 85 }, mats = { { id = 16204, qty = 6 }, { id = 14343, qty = 1 } } },
        { id = "ch_stats4",     name = "Greater Stats (+4 All Stats)",spellID = 20025, reqLv = 1, enchantIDs = { 1891 }, effect = "+4 All Stats (Perm)",method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 300, fairTip = 50000, iconItemID = 14344, focus = { MELEE = 100, TANK = 96, CASTER = 95, HEALER = 95, SPIRIT = 100, PVP = 100 }, mats = { { id = 14344, qty = 4 }, { id = 16204, qty = 15 }, { id = 16203, qty = 10 } } },
    },
    CLOAK = {
        { id = "cl_def30",  name = "Defense (+30 Armor)",         spellID = 13635, reqLv = 1, effect = "+30 Armor (Perm)",  method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 155, fairTip = 5000,  iconItemID = 11082, focus = { TANK = 50, MELEE = 40, CASTER = 40, HEALER = 40 }, mats = { { id = 11083, qty = 1 }, { id = 11138, qty = 1 } } },
        { id = "cl_def50",  name = "Greater Defense (+50 Armor)", spellID = 13746, reqLv = 1, effect = "+50 Armor (Perm)",  method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 205, fairTip = 10000, iconItemID = 11176, focus = { TANK = 70, MELEE = 55, CASTER = 65, HEALER = 65, SPIRIT = 65 }, mats = { { id = 11137, qty = 1 } } },
        { id = "cl_agi3",   name = "Lesser Agility (+3 Agi)",     spellID = 13882, reqLv = 1, effect = "+3 Agility (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 225, fairTip = 15000, iconItemID = 11174, focus = { MELEE = 95, PVP = 90 }, mats = { { id = 11174, qty = 1 } } },
        { id = "cl_def70",  name = "Superior Defense (+70 Armor)",spellID = 20015, reqLv = 1, effect = "+70 Armor (Perm)",  method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 265, fairTip = 20000, iconItemID = 16204, focus = { TANK = 92, CASTER = 85, HEALER = 85, SPIRIT = 85, PVP = 85 }, mats = { { id = 16204, qty = 8 } } },
        { id = "cl_res5",   name = "Greater Resistance (+5 Res)", spellID = 20014, reqLv = 1, effect = "+5 All Resist",     method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 300, fairTip = 40000, iconItemID = 16202, focus = { TANK = 96, PVP = 96, CASTER = 90, HEALER = 90 }, mats = { { id = 16202, qty = 1 }, { id = 7075, qty = 1 }, { id = 7077, qty = 1 }, { id = 7079, qty = 1 }, { id = 7081, qty = 1 }, { id = 7972, qty = 1 } } },
    },
    BRACER = {
        { id = "br_spi1",   name = "Minor Spirit (+3 Spi)",       spellID = 7766,  reqLv = 1, effect = "+3 Spirit (Perm)",   method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 60,  fairTip = 2500,  iconItemID = 10938, focus = { SPIRIT = 30 }, mats = { { id = 10938, qty = 1 } } },
        { id = "br_str1",   name = "Minor Strength (+3 Str)",     spellID = 7782,  reqLv = 1, effect = "+3 Strength (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 80,  fairTip = 2500,  iconItemID = 10940, focus = { MELEE = 35 }, mats = { { id = 10940, qty = 3 } } },
        { id = "br_spi3",   name = "Lesser Spirit (+4 Spi)",      spellID = 7859,  reqLv = 1, effect = "+4 Spirit (Perm)",   method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 120, fairTip = 5000,  iconItemID = 10998, focus = { SPIRIT = 55, HEALER = 45 }, mats = { { id = 10998, qty = 1 } } },
        { id = "br_str3",   name = "Lesser Strength (+4 Str)",    spellID = 13536, reqLv = 1, effect = "+4 Strength (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 140, fairTip = 5000,  iconItemID = 11083, focus = { MELEE = 55 }, mats = { { id = 11083, qty = 1 } } },
        { id = "br_spi5",   name = "Spirit (+5 Spi)",             spellID = 13642, reqLv = 1, effect = "+5 Spirit (Perm)",   method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 165, fairTip = 10000, iconItemID = 11134, focus = { SPIRIT = 75, HEALER = 60 }, mats = { { id = 11134, qty = 1 } } },
        { id = "br_str5",   name = "Strength (+5 Str)",           spellID = 13661, reqLv = 1, effect = "+5 Strength (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 180, fairTip = 10000, iconItemID = 11137, focus = { MELEE = 72 }, mats = { { id = 11137, qty = 1 } } },
        { id = "br_spi7",   name = "Greater Spirit (+7 Spi)",     spellID = 13846, reqLv = 1, effect = "+7 Spirit (Perm)",   method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 220, fairTip = 15000, iconItemID = 11174, focus = { SPIRIT = 88, HEALER = 75 }, mats = { { id = 11137, qty = 1 }, { id = 11174, qty = 1 } } },
        { id = "br_int7",   name = "Greater Intellect (+7 Int)",  spellID = 20008, reqLv = 1, effect = "+7 Intellect (Perm)",method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 235, fairTip = 15000, iconItemID = 11175, focus = { CASTER = 95, HEALER = 82 }, mats = { { id = 16202, qty = 2 } } },
        { id = "br_str7",   name = "Greater Strength (+7 Str)",   spellID = 13939, reqLv = 1, effect = "+7 Strength (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 240, fairTip = 15000, iconItemID = 11176, focus = { MELEE = 88 }, mats = { { id = 11174, qty = 2 }, { id = 11176, qty = 1 } } },
        { id = "br_sta7",   name = "Greater Stamina (+7 Sta)",    spellID = 13945, reqLv = 1, effect = "+7 Stamina (Perm)",  method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 245, fairTip = 15000, iconItemID = 11176, focus = { TANK = 88, PVP = 88, CASTER = 75 }, mats = { { id = 11176, qty = 3 } } },
        { id = "br_spi9",   name = "Superior Spirit (+9 Spi)",    spellID = 20009, reqLv = 1, effect = "+9 Spirit (Perm)",   method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 270, fairTip = 25000, iconItemID = 16202, focus = { SPIRIT = 100, HEALER = 90 }, mats = { { id = 16202, qty = 2 }, { id = 11176, qty = 7 } } },
        { id = "br_str9",   name = "Superior Strength (+9 Str)",  spellID = 20010, reqLv = 1, effect = "+9 Strength (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 295, fairTip = 35000, iconItemID = 16203, focus = { MELEE = 100 }, mats = { { id = 16203, qty = 6 }, { id = 16204, qty = 6 } } },
        { id = "br_sta9",   name = "Superior Stamina (+9 Sta)",   spellID = 20011, reqLv = 1, effect = "+9 Stamina (Perm)",  method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 295, fairTip = 35000, iconItemID = 16204, focus = { TANK = 100, PVP = 100, CASTER = 90 }, mats = { { id = 16204, qty = 15 } } },
        { id = "br_heal24", name = "Healing Power (+24 Heal)",    spellID = 23802, reqLv = 1, enchantIDs = { 2566 }, effect = "+24 Healing (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 300, fairTip = 50000, iconItemID = 12803, focus = { HEALER = 100 }, mats = { { id = 14344, qty = 2 }, { id = 16204, qty = 20 }, { id = 16203, qty = 4 }, { id = 12803, qty = 6 } } },
    },
    GLOVES = {
        { id = "gl_agi5",    name = "Agility (+5 Agi)",        spellID = 13815, reqLv = 1, effect = "+5 Agility (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 210, fairTip = 10000, iconItemID = 11174, focus = { MELEE = 70, TANK = 70, PVP = 70 }, mats = { { id = 11137, qty = 1 } } },
        { id = "gl_str5",    name = "Strength (+5 Str)",       spellID = 13887, reqLv = 1, effect = "+5 Strength (Perm)",   method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 225, fairTip = 15000, iconItemID = 11174, focus = { MELEE = 76 }, mats = { { id = 11137, qty = 2 }, { id = 11174, qty = 1 } } },
        { id = "gl_haste1",  name = "Minor Haste (+1% Spd)",   spellID = 13948, reqLv = 1, effect = "+1% Attack Speed",     method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 250, fairTip = 20000, iconItemID = 11178, focus = { MELEE = 92, TANK = 88 }, mats = { { id = 11178, qty = 1 }, { id = 8153, qty = 1 } } },
        { id = "gl_riding",  name = "Riding Skill (+2% Mount)",spellID = 13947, reqLv = 1, effect = "+2% Mount Speed",      method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 260, fairTip = 20000, iconItemID = 11178, focus = { PVP = 95, SPIRIT = 75, CASTER = 80, HEALER = 80 }, mats = { { id = 11178, qty = 1 }, { id = 11176, qty = 2 } } },
        { id = "gl_agi7",    name = "Greater Agility (+7 Agi)",spellID = 20012, reqLv = 1, effect = "+7 Agility (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 270, fairTip = 30000, iconItemID = 16202, focus = { MELEE = 96, TANK = 95 }, mats = { { id = 16202, qty = 2 }, { id = 16204, qty = 2 } } },
        { id = "gl_str7",    name = "Greater Strength (+7 Str)",spellID = 20013, reqLv = 1,effect = "+7 Strength (Perm)",   method = "TRADE_ENCHANT", prof = "Enchanting", reqSkill = 295, fairTip = 35000, iconItemID = 16203, focus = { MELEE = 100 }, mats = { { id = 16203, qty = 4 }, { id = 16204, qty = 4 } } },
    },
    LEGS = {
        { id = "lg_kit_light",  name = "Light Armor Kit (+8 Armor)",  itemID = 2304,  enchantIDs = { 15 }, reqLv = 1,  effect = "+8 Armor (Perm)",  method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 1,   focus = { MELEE = 30, TANK = 30, CASTER = 30, HEALER = 30, SPIRIT = 30, PVP = 30 }, mats = { { id = 2318, qty = 1 } } },
        { id = "lg_kit_med",    name = "Medium Armor Kit (+16 Arm)",  itemID = 2313,  enchantIDs = { 16 }, reqLv = 5,  effect = "+16 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 100, focus = { MELEE = 45, TANK = 45, CASTER = 45, HEALER = 45, SPIRIT = 45, PVP = 45 }, mats = { { id = 2319, qty = 4 }, { id = 2320, qty = 1 } } },
        { id = "lg_kit_heavy",  name = "Heavy Armor Kit (+3 Sta, +24 Arm)",   itemID = 4265,  enchantIDs = { 17 }, reqLv = 20, minItemLv = 15, effect = "+3 Stamina, +24 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 150, focus = { MELEE = 65, TANK = 65, CASTER = 65, HEALER = 65, SPIRIT = 65, PVP = 65 }, mats = { { id = 4234, qty = 5 }, { id = 2321, qty = 1 } } },
        { id = "lg_kit_thick",  name = "Thick Armor Kit (+4 Sta, +32 Arm)",   itemID = 8173,  enchantIDs = { 18 }, reqLv = 30, minItemLv = 25, effect = "+4 Stamina, +32 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 200, focus = { MELEE = 80, TANK = 80, CASTER = 80, HEALER = 80, SPIRIT = 80, PVP = 80 }, mats = { { id = 4304, qty = 5 }, { id = 4291, qty = 1 } } },
        { id = "lg_kit_rugged", name = "Rugged Armor Kit (+5 Sta, +40 Arm)", itemID = 15564, enchantIDs = { 1843 }, reqLv = 40, minItemLv = 35, effect = "+5 Stamina, +40 Armor (Perm)", method = "BOE_ITEM", prof = "Leatherworking", reqSkill = 250, focus = { MELEE = 95, TANK = 95, CASTER = 95, HEALER = 95, SPIRIT = 95, PVP = 95 }, mats = { { id = 8170, qty = 5 } } },
    },
    BOOTS = {
        { id = "bt_sta5",   name = "Stamina (+5 Sta)",         spellID = 13836, reqLv = 1,  effect = "+5 Stamina (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 215, fairTip = 10000, iconItemID = 11137, focus = { TANK = 65, MELEE = 55 }, mats = { { id = 11137, qty = 2 } } },
        { id = "bt_spi5",   name = "Spirit (+5 Spi)",          spellID = 20024, reqLv = 1,  effect = "+5 Spirit (Perm)",     method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 255, fairTip = 20000, iconItemID = 16202, focus = { SPIRIT = 100, HEALER = 85 }, mats = { { id = 16202, qty = 1 }, { id = 16203, qty = 2 } } },
        { id = "bt_spurs",  name = "Mithril Spurs (+4% Mount)",itemID = 7969, enchantIDs = { 464 }, reqLv = 25, effect = "+4% Mount Speed (Perm)", method = "BOE_ITEM", prof = "Blacksmithing", reqSkill = 215, focus = { PVP = 80 }, mats = { { id = 3860, qty = 4 }, { id = 7966, qty = 3 } } },
        { id = "bt_speed",  name = "Minor Speed (+4% Run)",    spellID = 13890, reqLv = 1, enchantIDs = { 911 }, effect = "+4% Run Speed (Perm)", method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 225, fairTip = 15000, iconItemID = 7909,  focus = { MELEE = 100, TANK = 96, CASTER = 100, HEALER = 100, PVP = 100 }, mats = { { id = 11177, qty = 1 }, { id = 7909, qty = 1 }, { id = 11174, qty = 1 } } },
        { id = "bt_sta7",   name = "Greater Stamina (+7 Sta)", spellID = 20020, reqLv = 1,  effect = "+7 Stamina (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 260, fairTip = 20000, iconItemID = 11176, focus = { TANK = 88, CASTER = 75 }, mats = { { id = 11176, qty = 6 } } },
        { id = "bt_agi7",   name = "Greater Agility (+7 Agi)", spellID = 20023, reqLv = 1,  effect = "+7 Agility (Perm)",    method = "TRADE_ENCHANT", prof = "Enchanting",    reqSkill = 295, fairTip = 35000, iconItemID = 16203, focus = { MELEE = 88 }, mats = { { id = 16203, qty = 8 } } },
    },
}

EnchantsData.SLOT_SHORT = {
    MAINHAND = "MH",
    OFFHAND  = "OH",
    SHIELD   = "Sh",
    RANGED   = "Rng",
    CHEST    = "Chst",
    CLOAK    = "Clk",
    BRACER   = "Brc",
    GLOVES   = "Glv",
    LEGS     = "Leg",
    BOOTS    = "Boot",
}

local function extractEnchantIDFromLink(link)
    if type(link) ~= "string" then
        return 0
    end
    local _, _, ench = string.find(link, "Hitem:%d+:(%d+)")
    return tonumber(ench) or 0
end

local enchantScanTip = nil
local function isIgnoredEnchantLine(txt)
    if type(txt) ~= "string" or txt == "" then
        return true
    end
    local low = string.lower(txt)
    if string.find(low, "^use:") or string.find(low, "^equip:") or string.find(low, "^set:")
        or string.find(low, "^chance on hit:") or string.find(low, "^requires ")
        or string.find(low, "%(%d+%s*min%)") or string.find(low, "%(%d+%s*sec%)")
        or string.find(low, "%(%d+%s*hr%)") then
        return true
    end
    return false
end

local function isGreenTipColor(r, g, b)
    return (r and g and b and r < 0.25 and g > 0.75 and b < 0.25) == true
end

local function readEquippedEnchantLine(invID)
    if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
        local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", invID)
        if ok and data and type(data.lines) == "table" then
            for i = 1, #data.lines do
                local ln = data.lines[i]
                if ln and ln.leftText and ln.leftText ~= "" then
                    if ln.type == 2 and not isIgnoredEnchantLine(ln.leftText) then
                        return ln.leftText
                    end
                end
            end
            for i = 2, #data.lines do
                local ln = data.lines[i]
                if ln and ln.leftText and ln.leftText ~= "" and ln.leftColor then
                    if isGreenTipColor(ln.leftColor.r, ln.leftColor.g, ln.leftColor.b) and not isIgnoredEnchantLine(ln.leftText) then
                        return ln.leftText
                    end
                end
            end
        end
    end
    if CreateFrame and UIParent then
        if not enchantScanTip then
            enchantScanTip = CreateFrame("GameTooltip", "AstralEdgeEnchantScanTooltip", UIParent, "GameTooltipTemplate")
        end
        if enchantScanTip then
            local okSet = pcall(function()
                enchantScanTip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
                enchantScanTip:ClearLines()
                enchantScanTip:SetInventoryItem("player", invID)
            end)
            if okSet then
                for i = 2, 20 do
                    local fs = _G and _G["AstralEdgeEnchantScanTooltipTextLeft" .. i]
                    local txt = fs and fs.GetText and fs:GetText()
                    if txt and txt ~= "" and fs.GetTextColor then
                        local r, g, b = fs:GetTextColor()
                        if isGreenTipColor(r, g, b) and not isIgnoredEnchantLine(txt) then
                            return txt
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function matchEnchantText(enchantText, entry)
    if type(enchantText) ~= "string" or enchantText == "" or not entry then
        return false
    end
    local low = string.lower(enchantText)
    local eid = entry.id or ""
    local eff = string.lower(entry.effect or "")

    if eid == "mh_crusader" then return string.find(low, "crusader", 1, true) ~= nil end
    if eid == "mh_fiery" then return string.find(low, "fiery", 1, true) ~= nil end
    if eid == "mh_counterweight" then return string.find(low, "counterweight", 1, true) ~= nil or string.find(low, "attack speed", 1, true) ~= nil end
    if eid == "mh_chain" then return string.find(low, "weapon chain", 1, true) ~= nil or string.find(low, "disarm", 1, true) ~= nil end
    if eid == "bt_speed" then return string.find(low, "minor speed", 1, true) ~= nil or string.find(low, "run speed", 1, true) ~= nil end
    if eid == "bt_spurs" then return string.find(low, "mithril spurs", 1, true) ~= nil or (string.find(low, "mount", 1, true) ~= nil and string.find(low, "4", 1, true) ~= nil) end
    if eid == "gl_riding" then return string.find(low, "riding", 1, true) ~= nil or (string.find(low, "mount", 1, true) ~= nil and string.find(low, "2", 1, true) ~= nil) end
    if eid == "gl_haste1" then return string.find(low, "haste", 1, true) ~= nil or string.find(low, "attack speed", 1, true) ~= nil end
    if eid == "sh_iron_spike" then return string.find(low, "8%-12") ~= nil or string.find(low, "iron shield spike", 1, true) ~= nil end
    if eid == "sh_mithril_spk" then return string.find(low, "16%-20") ~= nil or string.find(low, "mithril shield spike", 1, true) ~= nil end
    if eid == "sh_thorium_spk" then return string.find(low, "20%-30") ~= nil or string.find(low, "thorium shield spike", 1, true) ~= nil end
    if string.sub(eid, 1, 4) == "rng_" then
        local _, _, dmg = string.find(eff, "%+(%d+)")
        return dmg ~= nil and string.find(low, "%+" .. dmg .. "%s*damage") ~= nil or (dmg ~= nil and string.find(low, "scope", 1, true) ~= nil and string.find(low, dmg, 1, true) ~= nil)
    end
    if eid == "ch_stats3" or eid == "ch_stats4" then
        local _, _, st = string.find(eff, "%+(%d+)")
        return st ~= nil and string.find(low, "all stats", 1, true) ~= nil and string.find(low, st, 1, true) ~= nil
    end
    if eid == "cl_res5" then
        return string.find(low, "5", 1, true) ~= nil and string.find(low, "resist", 1, true) ~= nil
    end

    if string.find(eff, "wpn dmg", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+wpn dmg")
        if num then
            return (string.find(low, "%+" .. num) ~= nil) and (string.find(low, "damage", 1, true) ~= nil or string.find(low, "striking", 1, true) ~= nil)
        end
    elseif string.find(eff, "spell dmg", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+spell dmg")
        if num then
            return string.find(low, num, 1, true) ~= nil and (string.find(low, "spell", 1, true) ~= nil)
        end
    elseif string.find(eff, "healing", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+healing")
        if num then
            return string.find(low, num, 1, true) ~= nil and (string.find(low, "heal", 1, true) ~= nil)
        end
    elseif string.find(eff, "max hp", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+max hp")
        if num then
            return string.find(low, num, 1, true) ~= nil and (string.find(low, "health", 1, true) ~= nil or string.find(low, "hp", 1, true) ~= nil)
        end
    elseif string.find(eff, "armor", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+armor")
        if num then
            return (string.find(low, "%+" .. num) ~= nil or string.find(low, "reinforced armor %+" .. num) ~= nil) and string.find(low, "armor", 1, true) ~= nil
        end
    elseif string.find(eff, "strength", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+strength")
        if num then
            return string.find(low, "%+" .. num) ~= nil and string.find(low, "strength", 1, true) ~= nil
        end
    elseif string.find(eff, "agility", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+agility")
        if num then
            return string.find(low, "%+" .. num) ~= nil and string.find(low, "agility", 1, true) ~= nil
        end
    elseif string.find(eff, "stamina", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+stamina")
        if num then
            return string.find(low, "%+" .. num) ~= nil and string.find(low, "stamina", 1, true) ~= nil
        end
    elseif string.find(eff, "intellect", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+intellect")
        if num then
            return string.find(low, "%+" .. num) ~= nil and string.find(low, "intellect", 1, true) ~= nil
        end
    elseif string.find(eff, "spirit", 1, true) then
        local _, _, num = string.find(eff, "%+(%d+)%s+spirit")
        if num then
            return string.find(low, "%+" .. num) ~= nil and string.find(low, "spirit", 1, true) ~= nil
        end
    end
    return false
end

local function doesEquipMatchEntry(equipInfo, entry)
    if not equipInfo or not equipInfo.isEnchanted or not entry then
        return false
    end
    if entry.enchantIDs and equipInfo.enchantID and equipInfo.enchantID > 0 then
        for i = 1, #entry.enchantIDs do
            if entry.enchantIDs[i] == equipInfo.enchantID then
                return true
            end
        end
    end
    if equipInfo.enchantText and equipInfo.enchantText ~= "" then
        return matchEnchantText(equipInfo.enchantText, entry)
    end
    return false
end

function EnchantsData.GetSpellIcon(spellID)
    if spellID and C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellID)
        if ok and tex then
            return tex
        end
    end
    if spellID and GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, spellID)
        if ok and tex then
            return tex
        end
    end
    return "Interface\\Icons\\Trade_Engraving"
end

function EnchantsData.StripEnchantName(name)
    if type(name) ~= "string" then
        return ""
    end
    return (string.gsub(name, "%s*%([^%)]*%)$", ""))
end

function EnchantsData.StripEnchantEffect(eff)
    if type(eff) ~= "string" then
        return ""
    end
    return (string.gsub(eff, "%s*%(Perm%)$", ""))
end

function EnchantsData.InspectEquippedGear()
    local res = { slots = {}, mhIs2H = false, ohIsWeapon = false, ohIsShield = false, rangedIsScopeable = false, raceFile = nil }
    if UnitRace then
        local okR, _, rf = pcall(UnitRace, "player")
        if okR then res.raceFile = rf end
    end
    for slotKey, invID in pairs(EnchantsData.SLOT_INV_IDS) do
        local info = nil
        if GetInventoryItemID then
            local ok, itemID = pcall(GetInventoryItemID, "player", invID)
            if ok and itemID then
                local link = nil
                if GetInventoryItemLink then
                    local okL, lnk = pcall(GetInventoryItemLink, "player", invID)
                    if okL then link = lnk end
                end
                local classID, subClassID, equipLoc = nil, nil, nil
                if GetItemInfoInstant then
                    local okI, _, _, _, eLoc, _, cID, sID = pcall(GetItemInfoInstant, itemID)
                    if okI then
                        equipLoc, classID, subClassID = eLoc, cID, sID
                    end
                end
                local itemName = (ns.Compat and ns.Compat.GetItemName) and ns.Compat.GetItemName(itemID) or ("Item #" .. tostring(itemID))
                local itemIcon = (ns.Compat and ns.Compat.GetItemIcon) and ns.Compat.GetItemIcon(itemID) or nil
                local itemLevel = nil
                if link and GetDetailedItemLevelInfo then
                    local okIL, ilvl = pcall(GetDetailedItemLevelInfo, link)
                    if okIL and type(ilvl) == "number" and ilvl > 0 then
                        itemLevel = ilvl
                    end
                end
                if not itemLevel and ns.Compat and ns.Compat.GetItemInfo then
                    local okII, iName, _, _, ilvl = pcall(ns.Compat.GetItemInfo, link or itemID)
                    if okII and iName and type(ilvl) == "number" and ilvl > 0 then
                        itemLevel = ilvl
                    end
                end
                local enchID = extractEnchantIDFromLink(link)
                local enchText = (enchID > 0) and readEquippedEnchantLine(invID) or nil
                info = {
                    itemID = itemID,
                    name = itemName,
                    link = link,
                    icon = itemIcon,
                    itemLevel = itemLevel,
                    enchantID = enchID,
                    enchantText = enchText,
                    isEnchanted = (enchID > 0),
                    classID = classID,
                    subClassID = subClassID,
                    equipLoc = equipLoc,
                }
            end
        end
        res.slots[slotKey] = info
    end
    local mh = res.slots.MAINHAND
    local oh = res.slots.OFFHAND
    local rng = res.slots.RANGED
    if mh and mh.equipLoc == "INVTYPE_2HWEAPON" then
        res.mhIs2H = true
    end
    if oh and oh.classID == 2 then
        res.ohIsWeapon = true
    elseif oh and oh.classID == 4 and oh.subClassID == 6 then
        res.ohIsShield = true
    end
    if rng and rng.classID == 2 and type(rng.subClassID) == "number" and SCOPE_SUBCLASSES[rng.subClassID] then
        res.rangedIsScopeable = true
    end
    return res
end

local liveEnchantMetaCache = {}

local function readSpellDescText(spellID)
    if not spellID then
        return nil
    end
    local desc = nil
    if C_Spell and C_Spell.GetSpellDescription then
        local ok, s = pcall(C_Spell.GetSpellDescription, spellID)
        if ok and type(s) == "string" and s ~= "" then
            desc = s
        end
    end
    if (not desc or desc == "") and GetSpellDescription then
        local ok, s = pcall(GetSpellDescription, spellID)
        if ok and type(s) == "string" and s ~= "" then
            desc = s
        end
    end
    if (not desc or desc == "") and C_TooltipInfo and C_TooltipInfo.GetSpellByID then
        local ok, data = pcall(C_TooltipInfo.GetSpellByID, spellID)
        if ok and data and type(data.lines) == "table" then
            local parts = {}
            for i = 2, #data.lines do
                local t = data.lines[i] and data.lines[i].leftText
                if type(t) == "string" and t ~= "" and not string.find(string.lower(t), "^reagents:") and not string.find(string.lower(t), "^tools:") then
                    parts[#parts + 1] = t
                end
            end
            if #parts > 0 then
                desc = table.concat(parts, " ")
            end
        end
    end
    return desc
end

local function readItemUseText(itemID)
    if not itemID then
        return nil
    end
    if C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local ok, data = pcall(C_TooltipInfo.GetItemByID, itemID)
        if ok and data and type(data.lines) == "table" then
            local parts = {}
            for i = 2, #data.lines do
                local t = data.lines[i] and data.lines[i].leftText
                if type(t) == "string" and t ~= "" then
                    local low = string.lower(t)
                    if string.find(low, "^use:") or string.find(low, "only usable on") then
                        parts[#parts + 1] = t
                    end
                end
            end
            if #parts > 0 then
                return table.concat(parts, " ")
            end
        end
    end
    if CreateFrame and UIParent then
        if not enchantScanTip then
            enchantScanTip = CreateFrame("GameTooltip", "AstralEdgeEnchantScanTooltip", UIParent, "GameTooltipTemplate")
        end
        if enchantScanTip and enchantScanTip.SetItemByID then
            local okSet = pcall(function()
                enchantScanTip:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
                enchantScanTip:ClearLines()
                enchantScanTip:SetItemByID(itemID)
            end)
            if okSet then
                local parts = {}
                for i = 2, 16 do
                    local fs = _G and _G["AstralEdgeEnchantScanTooltipTextLeft" .. i]
                    local t = fs and fs.GetText and fs:GetText()
                    if type(t) == "string" and t ~= "" then
                        local low = string.lower(t)
                        if string.find(low, "^use:") or string.find(low, "only usable on") then
                            parts[#parts + 1] = t
                        end
                    end
                end
                if #parts > 0 then
                    return table.concat(parts, " ")
                end
            end
        end
    end
    return nil
end

local function parseLiveEffectFromText(txt, entryID)
    if type(txt) ~= "string" or txt == "" then
        return nil
    end
    local low = string.gsub(string.lower(txt), "%s+", " ")
    if string.find(low, "often ", 1, true)
        or string.find(low, "chance ", 1, true)
        or string.find(low, "when struck", 1, true)
        or string.find(low, "healing you for", 1, true) then
        return nil
    end
    local _, _, staV, armV = string.find(low, "stamina value by (%d+) and armor value by (%d+)")
    if staV and armV then
        return string.format("+%s Stamina, +%s Armor", staV, armV)
    end
    local _, _, movP = string.find(low, "movement speed by (%d+)%%")
    if movP then
        return string.format("+%s%% Run Speed", movP)
    end
    local _, _, mntP = string.find(low, "mount speed by (%d+)%%")
    if mntP then
        return string.format("+%s%% Mount Speed", mntP)
    end
    local _, _, atkP = string.find(low, "attack speed by (%d+)%%")
    if atkP then
        return string.format("+%s%% Atk Speed", atkP)
    end
    local _, _, armVal = string.find(low, "armor value by (%d+)")
    if armVal then
        return string.format("+%s Armor", armVal)
    end
    local _, _, allS = string.find(low, "all stats by (%d+)")
    if allS then
        return string.format("+%s All Stats", allS)
    end
    local _, _, resA = string.find(low, "all resistances by (%d+)")
    if resA then
        return string.format("+%s All Resist", resA)
    end
    local _, _, spD = string.find(low, "damage and healing done by magical spells and effects by up to (%d+)")
    if spD then
        return string.format("+%s Spell Dmg", spD)
    end
    local _, _, hlD = string.find(low, "healing done by spells and effects by up to (%d+)")
    if hlD then
        return string.format("+%s Healing", hlD)
    end
    local _, _, hpV = string.find(low, "health by (%d+)")
    if hpV then
        return string.format("+%s Max HP", hpV)
    end
    local _, _, strV = string.find(low, "strength by (%d+)")
    if strV then
        return string.format("+%s Strength", strV)
    end
    local _, _, agiV = string.find(low, "agility by (%d+)")
    if agiV then
        return string.format("+%s Agility", agiV)
    end
    local _, _, staOnly = string.find(low, "stamina by (%d+)")
    if staOnly then
        return string.format("+%s Stamina", staOnly)
    end
    local _, _, intV = string.find(low, "intellect by (%d+)")
    if intV then
        return string.format("+%s Intellect", intV)
    end
    local _, _, spiV = string.find(low, "spirit by (%d+)")
    if spiV then
        return string.format("+%s Spirit", spiV)
    end
    local _, _, armV2 = string.find(low, "armor by (%d+)")
    if armV2 then
        return string.format("+%s Armor", armV2)
    end
    local _, _, dmgV = string.find(low, "additional (%d+) points? of damage")
    if not dmgV then
        _, _, dmgV = string.find(low, "%+(%d+) weapon damage")
    end
    if dmgV then
        if entryID and string.sub(entryID, 1, 4) == "rng_" then
            return string.format("+%s Ranged Dmg", dmgV)
        end
        return string.format("+%s Wpn Dmg", dmgV)
    end
    return nil
end

function EnchantsData.ResolveLiveMeta(entry)
    if not entry or not entry.id then
        return nil
    end
    local cached = liveEnchantMetaCache[entry.id]
    if cached ~= nil then
        return cached or nil
    end

    local meta = {}
    local gotAny = false
    local tipTxt = nil
    if entry.itemID then
        tipTxt = readItemUseText(entry.itemID)
        if not tipTxt and ns.Compat and ns.Compat.RequestItemLoad then
            ns.Compat.RequestItemLoad(entry.itemID)
        end
    elseif entry.spellID then
        tipTxt = readSpellDescText(entry.spellID)
    end

    if tipTxt and tipTxt ~= "" then
        gotAny = true
        local parsedEff = parseLiveEffectFromText(tipTxt, entry.id)
        if parsedEff then
            meta.effect = parsedEff
        end
        local _, _, minIL = string.find(string.lower(tipTxt), "only usable on items level (%d+) and above")
        if minIL then
            meta.minItemLv = tonumber(minIL)
        end
    end

    if entry.spellID and C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic then
        local okS, schem = pcall(C_TradeSkillUI.GetRecipeSchematic, entry.spellID, false)
        if okS and schem and schem.reagentSlotSchematics then
            local lm = {}
            for s = 1, #schem.reagentSlotSchematics do
                local sl = schem.reagentSlotSchematics[s]
                if sl and sl.required ~= false and sl.reagents and sl.reagents[1] and sl.reagents[1].itemID then
                    lm[#lm + 1] = { id = sl.reagents[1].itemID, qty = math.max(1, sl.quantityRequired or 1) }
                end
            end
            if #lm > 0 then
                meta.mats = lm
                gotAny = true
            end
        end
    elseif entry.itemID and entry.prof and ns.ProfessionsData and ns.ProfessionsData.GetLiveRecipeMats then
        local lm = ns.ProfessionsData.GetLiveRecipeMats(entry.prof, EnchantsData.StripEnchantName(entry.name or ""), entry.itemID)
        if lm and #lm > 0 then
            meta.mats = lm
            gotAny = true
        end
    end

    if gotAny then
        liveEnchantMetaCache[entry.id] = meta
        return meta
    end
    return nil
end

local function priceEnchantEntry(entry, house, liveMeta)
    local grossMatsCost = 0
    local ownedMatsValue = 0
    local buyMissingCost = 0
    local pricedCount = 0
    local matsDetail = {}
    local meta = liveMeta or EnchantsData.ResolveLiveMeta(entry)
    local mats = (meta and meta.mats and #meta.mats > 0) and meta.mats or entry.mats or {}

    for i = 1, #mats do
        local m = mats[i]
        local matName = (ns.Compat and ns.Compat.GetItemName) and ns.Compat.GetItemName(m.id) or ("Item #" .. tostring(m.id))
        local mq = (ns.DB and ns.DB.GetQuote) and (ns.DB.GetQuote(m.id, house) or ns.DB.GetQuote(m.id, "BW")) or nil
        local mAh = (mq and mq.p and mq.p > 0) and mq.p or nil
        local mv = ns.VendorItems and ns.VendorItems.GetVendorInfo(matName and string.lower(matName) or nil, m.id) or nil
        local mPrice = nil
        local mSrc = "?"
        if mv and not mv.limited and mv.price and mv.price > 0 then
            if mAh and mAh < mv.price then
                mPrice = mAh
                mSrc = "AH"
            else
                mPrice = mv.price
                mSrc = "Vendor"
            end
        elseif mAh then
            mPrice = mAh
            mSrc = "AH"
        elseif mv and mv.price and mv.price > 0 then
            mPrice = mv.price
            mSrc = mv.limited and "Vendor*" or "Vendor"
        end
        local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(m.id) or 0
        local haveUsed = math.min(m.qty, owned)
        local buyQty = math.max(0, m.qty - haveUsed)
        local lineCost = mPrice and (mPrice * m.qty) or 0
        local missingCost = mPrice and (mPrice * buyQty) or 0
        if mPrice then
            pricedCount = pricedCount + 1
            grossMatsCost = grossMatsCost + lineCost
            ownedMatsValue = ownedMatsValue + mPrice * haveUsed
            buyMissingCost = buyMissingCost + missingCost
        end
        matsDetail[#matsDetail + 1] = {
            id = m.id,
            itemID = m.id,
            name = matName,
            qty = m.qty,
            owned = owned,
            buyQty = buyQty,
            unitPrice = mPrice,
            lineCost = lineCost,
            missingCost = missingCost,
            source = mSrc,
        }
    end

    local ahPrice = nil
    local ahHouse = nil
    if entry.method == "BOE_ITEM" and entry.itemID and ns.DB then
        local eq, eqH = nil, nil
        if ns.DB.GetBestQuote then
            eq, eqH = ns.DB.GetBestQuote(entry.itemID, house)
        elseif ns.DB.GetQuote then
            eq = ns.DB.GetQuote(entry.itemID, house)
            if eq then eqH = house end
        end
        if not eq and house ~= "BEST" and ns.DB.GetQuote then
            eq = ns.DB.GetQuote(entry.itemID, "BW")
            if eq then eqH = "BW" end
        end
        if eq and eq.p and eq.p > 0 then
            ahPrice = eq.p
            ahHouse = eqH
        end
    end
    local fairTip = (entry.method == "TRADE_ENCHANT") and (entry.fairTip or 0) or 0
    local matsSum = (pricedCount > 0) and grossMatsCost or nil
    local fairTotal = nil
    if entry.method == "TRADE_ENCHANT" then
        fairTotal = matsSum and (matsSum + fairTip) or nil
    else
        if ahPrice and matsSum then
            fairTotal = math.min(ahPrice, matsSum)
        else
            fairTotal = ahPrice or matsSum
        end
    end
    local crafter = nil
    if entry.prof and ns.ProfessionsData and ns.ProfessionsData.GetAccountProfCrafter then
        crafter = ns.ProfessionsData.GetAccountProfCrafter(entry.prof, entry.reqSkill or 1)
    end
    local ownedItem = (entry.itemID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(entry.itemID) or 0
    local displayItemID = entry.itemID
    local displayIcon = (entry.itemID and ns.Compat and ns.Compat.GetItemIcon and ns.Compat.GetItemIcon(entry.itemID))
        or EnchantsData.GetSpellIcon(entry.spellID)

    return {
        grossMatsCost = matsSum,
        ownedMatsValue = ownedMatsValue,
        buyMissingCost = buyMissingCost,
        ahPrice = ahPrice,
        ahHouse = ahHouse,
        fairTip = fairTip,
        fairTotal = fairTotal,
        matsDetail = matsDetail,
        crafter = crafter,
        ownedItem = ownedItem,
        displayItemID = displayItemID,
        spellID = entry.spellID,
        displayIcon = displayIcon,
    }
end

local function resolveAutoEnchantFocus(classFile, gear)
    if classFile == "MAGE" or classFile == "WARLOCK" then
        return "CASTER"
    elseif classFile == "PRIEST" then
        return "HEALER"
    elseif classFile == "WARRIOR" or classFile == "PALADIN" then
        if gear and gear.ohIsShield then
            return "TANK"
        end
        return "MELEE"
    elseif classFile == "SHAMAN" then
        return (gear and gear.ohIsShield) and "HEALER" or "MELEE"
    elseif classFile == "DRUID" then
        return "MELEE"
    end
    return "MELEE"
end

function EnchantsData.Evaluate(classFile, focusKey, level, house, viewMode, openOnly)
    classFile = BoostsData.CLASS_ROLES[classFile] and classFile or "WARRIOR"
    level = math.max(1, math.min(60, math.floor(ns.SafeNumber(level, 60))))
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H"
    viewMode = viewMode or "BEST"
    focusKey = EnchantsData.FOCUS_LABELS[focusKey] and focusKey or "AUTO"

    local gear = EnchantsData.InspectEquippedGear()
    local effectiveFocus = (focusKey == "AUTO") and resolveAutoEnchantFocus(classFile, gear) or focusKey

    local activeSlots = {}
    activeSlots[#activeSlots + 1] = "MAINHAND"
    if gear.ohIsWeapon or ((classFile == "WARRIOR" or classFile == "ROGUE" or classFile == "HUNTER") and not gear.mhIs2H and not gear.ohIsShield) then
        activeSlots[#activeSlots + 1] = "OFFHAND"
    end
    if gear.ohIsShield or effectiveFocus == "TANK" or ((classFile == "PALADIN" or classFile == "SHAMAN") and not gear.mhIs2H and not gear.ohIsWeapon) then
        activeSlots[#activeSlots + 1] = "SHIELD"
    end
    if classFile == "HUNTER" or gear.rangedIsScopeable or (not gear.slots.RANGED and (classFile == "WARRIOR" or classFile == "ROGUE")) then
        activeSlots[#activeSlots + 1] = "RANGED"
    end
    activeSlots[#activeSlots + 1] = "CHEST"
    activeSlots[#activeSlots + 1] = "CLOAK"
    activeSlots[#activeSlots + 1] = "BRACER"
    activeSlots[#activeSlots + 1] = "GLOVES"
    activeSlots[#activeSlots + 1] = "LEGS"
    activeSlots[#activeSlots + 1] = "BOOTS"

    local out = {}
    local gearSlots = {}
    local emptyCount = 0
    local upgradeCount = 0
    local bestCount = 0
    local openMatsTotal = 0
    local openFairTotal = 0
    local statSums = { Str = 0, Agi = 0, Sta = 0, Int = 0, Spi = 0, AllStats = 0, HP = 0, Armor = 0, SpD = 0, Heal = 0, WpnDmg = 0, RngDmg = 0 }
    local extraEffects = {}

    local function recordBoostGain(entry, effOverride)
        if not entry then
            return
        end
        local eff = effOverride or EnchantsData.StripEnchantEffect(entry.effect or "")
        local matched = false
        local _, _, nStr = string.find(eff, "%+(%d+)%s+Strength")
        if nStr then statSums.Str = statSums.Str + tonumber(nStr); matched = true end
        local _, _, nAgi = string.find(eff, "%+(%d+)%s+Agility")
        if nAgi then statSums.Agi = statSums.Agi + tonumber(nAgi); matched = true end
        local _, _, nSta = string.find(eff, "%+(%d+)%s+Stamina")
        if nSta then statSums.Sta = statSums.Sta + tonumber(nSta); matched = true end
        local _, _, nInt = string.find(eff, "%+(%d+)%s+Intellect")
        if nInt then statSums.Int = statSums.Int + tonumber(nInt); matched = true end
        local _, _, nSpi = string.find(eff, "%+(%d+)%s+Spirit")
        if nSpi then statSums.Spi = statSums.Spi + tonumber(nSpi); matched = true end
        local _, _, nAll = string.find(eff, "%+(%d+)%s+All Stats")
        if nAll then statSums.AllStats = statSums.AllStats + tonumber(nAll); matched = true end
        local _, _, nHP = string.find(eff, "%+(%d+)%s+Max HP")
        if nHP then statSums.HP = statSums.HP + tonumber(nHP); matched = true end
        local _, _, nArm = string.find(eff, "%+(%d+)%s+Armor")
        if nArm then statSums.Armor = statSums.Armor + tonumber(nArm); matched = true end
        local _, _, nSpd = string.find(eff, "%+(%d+)%s+Spell Dmg")
        if nSpd then statSums.SpD = statSums.SpD + tonumber(nSpd); matched = true end
        local _, _, nHeal = string.find(eff, "%+(%d+)%s+Healing")
        if nHeal then statSums.Heal = statSums.Heal + tonumber(nHeal); matched = true end
        local _, _, nWpn = string.find(eff, "%+(%d+)%s+Wpn Dmg")
        if nWpn then statSums.WpnDmg = statSums.WpnDmg + tonumber(nWpn); matched = true end
        local _, _, nRng = string.find(eff, "%+(%d+)%s+Ranged Dmg")
        if nRng then statSums.RngDmg = statSums.RngDmg + tonumber(nRng); matched = true end
        if not matched and eff ~= "" then
            extraEffects[#extraEffects + 1] = (entry.id == "mh_crusader") and "Crusader" or eff
        end
    end

    for sIdx = 1, #activeSlots do
        local slotKey = activeSlots[sIdx]
        local slotLabel = EnchantsData.SLOT_LABELS[slotKey] or slotKey
        local equipInfo = gear.slots[slotKey]
        local catalogKey = (slotKey == "OFFHAND") and "MAINHAND" or slotKey
        local entries = EnchantsData.CATALOG[catalogKey] or {}

        local function getEntryReqLv(e)
            return (e.itemID and resolveLiveReqLv(e.itemID, e.reqLv)) or (e.reqLv or 1)
        end
        local function getEntryMinItemLv(e, meta)
            return (meta and meta.minItemLv) or e.minItemLv
        end
        local function isLockedByItemLevel(e, eqInfo, meta)
            local reqIL = getEntryMinItemLv(e, meta)
            return (reqIL ~= nil and eqInfo ~= nil and type(eqInfo.itemLevel) == "number" and eqInfo.itemLevel > 0 and eqInfo.itemLevel < reqIL)
        end

        local bestEntry = nil
        local bestMeta = nil
        local bestScore = -1
        for i = 1, #entries do
            local e = entries[i]
            local m = EnchantsData.ResolveLiveMeta(e)
            if getEntryReqLv(e) <= level and not isLockedByItemLevel(e, equipInfo, m) and not (slotKey == "OFFHAND" and e.twoHandOnly) and not (slotKey == "MAINHAND" and e.twoHandOnly and gear.slots.MAINHAND and not gear.mhIs2H) then
                local sc = (e.focus and e.focus[effectiveFocus]) or 0
                if sc == 0 and effectiveFocus == "SPIRIT" and e.focus then
                    sc = e.focus.MELEE or e.focus.CASTER or e.focus.HEALER or 10
                end
                if e.id == "bt_speed" and (effectiveFocus == "MELEE" or effectiveFocus == "PVP") then
                    sc = sc + 5
                end
                if sc > bestScore then
                    bestScore = sc
                    bestEntry = e
                    bestMeta = m
                end
            end
        end

        local listToEmit = {}
        if viewMode == "BEST" then
            if bestEntry then
                listToEmit[1] = bestEntry
            elseif entries[1] then
                listToEmit[1] = entries[1]
            end
        else
            for i = 1, #entries do
                local e = entries[i]
                if not (slotKey == "OFFHAND" and e.twoHandOnly) then
                    listToEmit[#listToEmit + 1] = e
                end
            end
        end

        local isEnchanted = (equipInfo ~= nil and equipInfo.isEnchanted == true)
        local hasItem = (equipInfo ~= nil and equipInfo.itemID ~= nil)
        local bestMatched = (hasItem and isEnchanted and bestEntry ~= nil and doesEquipMatchEntry(equipInfo, bestEntry))
        local slotState = "NO_ITEM"
        if hasItem then
            if not isEnchanted then
                slotState = "EMPTY"
                emptyCount = emptyCount + 1
            elseif bestMatched then
                slotState = "BEST"
                bestCount = bestCount + 1
            else
                slotState = "UPGRADE"
                upgradeCount = upgradeCount + 1
            end
        end

        local bestPriced = bestEntry and priceEnchantEntry(bestEntry, house, bestMeta) or nil
        if (slotState == "EMPTY" or slotState == "UPGRADE") and bestPriced then
            openMatsTotal = openMatsTotal + (bestPriced.grossMatsCost or 0)
            openFairTotal = openFairTotal + (bestPriced.fairTotal or bestPriced.grossMatsCost or 0)
            recordBoostGain(bestEntry, bestMeta and bestMeta.effect or nil)
        end

        gearSlots[#gearSlots + 1] = {
            slot = slotKey,
            slotLabel = slotLabel,
            slotShort = EnchantsData.SLOT_SHORT[slotKey] or string.sub(slotLabel, 1, 3),
            equipInfo = equipInfo,
            bestEntry = bestEntry,
            slotState = slotState,
            fairTotal = bestPriced and bestPriced.fairTotal or nil,
            grossMatsCost = bestPriced and bestPriced.grossMatsCost or nil,
            ahPrice = bestPriced and bestPriced.ahPrice or nil,
            rowKey = "ENCH:" .. tostring(slotKey) .. ":" .. tostring(bestEntry and bestEntry.id or 1),
        }

        local includeSlot = true
        if openOnly and slotState == "BEST" then
            includeSlot = false
        end

        if includeSlot then
            for idx = 1, #listToEmit do
                local entry = listToEmit[idx]
                local entryMeta = (bestEntry and entry.id == bestEntry.id and bestMeta) or EnchantsData.ResolveLiveMeta(entry)
                local priced = (viewMode == "BEST" and bestEntry and entry.id == bestEntry.id and bestPriced)
                    or priceEnchantEntry(entry, house, entryMeta)
                local note = entry.note
                if not note and gear.raceFile == "Troll" and (slotKey == "BRACER" or slotKey == "BOOTS" or slotKey == "MAINHAND") and entry.focus and entry.focus.SPIRIT then
                    note = "Troll Racial: Spirit boosts combat HP regen (Bracer/Boots Spirit enchants are strong leveling picks)."
                end
                local effReqLv = getEntryReqLv(entry)
                local effMinItemLv = getEntryMinItemLv(entry, entryMeta)
                local lockedByLv = (effReqLv > level)
                local lockedByItemLv = (not lockedByLv) and isLockedByItemLevel(entry, equipInfo, entryMeta)
                local liveShortEff = (entryMeta and entryMeta.effect) or EnchantsData.StripEnchantEffect(entry.effect or "")
                out[#out + 1] = {
                    slotOrder = (viewMode == "BEST") and sIdx or (sIdx * 100 + idx),
                    slot = slotKey,
                    slotLabel = slotLabel,
                    slotShort = EnchantsData.SLOT_SHORT[slotKey] or string.sub(slotLabel, 1, 3),
                    slotState = slotState,
                    isBestMatched = bestMatched,
                    isEntryActive = (hasItem and isEnchanted and doesEquipMatchEntry(equipInfo, entry)),
                    entry = entry,
                    shortName = EnchantsData.StripEnchantName(entry.name or ""),
                    shortEffect = liveShortEff,
                    isBest = (bestEntry ~= nil and entry.id == bestEntry.id),
                    effectiveReqLv = effReqLv,
                    isLocked = (lockedByLv or lockedByItemLv),
                    lockedByItemLv = lockedByItemLv,
                    minItemLv = effMinItemLv,
                    equipInfo = equipInfo,
                    isEnchanted = isEnchanted,
                    grossMatsCost = priced.grossMatsCost,
                    ownedMatsValue = priced.ownedMatsValue,
                    buyMissingCost = priced.buyMissingCost,
                    ahPrice = priced.ahPrice,
                    ahHouse = priced.ahHouse,
                    fairTip = priced.fairTip,
                    fairTotal = priced.fairTotal,
                    matsDetail = priced.matsDetail,
                    crafter = priced.crafter,
                    ownedItem = priced.ownedItem,
                    displayItemID = priced.displayItemID,
                    spellID = priced.spellID,
                    displayIcon = priced.displayIcon,
                    note = note,
                }
            end
        end
    end

    local gainParts = {}
    local gainPairs = {
        { statSums.Str, "Str" }, { statSums.Agi, "Agi" }, { statSums.Sta, "Sta" },
        { statSums.Int, "Int" }, { statSums.Spi, "Spi" }, { statSums.AllStats, "All Stats" },
        { statSums.HP, "HP" }, { statSums.Armor, "Armor" }, { statSums.SpD, "SpD" },
        { statSums.Heal, "Heal" }, { statSums.WpnDmg, "Wpn Dmg" }, { statSums.RngDmg, "Rng Dmg" },
    }
    for i = 1, #gainPairs do
        if gainPairs[i][1] > 0 then
            gainParts[#gainParts + 1] = string.format("+%d %s", gainPairs[i][1], gainPairs[i][2])
        end
    end
    for i = 1, #extraEffects do
        gainParts[#gainParts + 1] = extraEffects[i]
    end
    local boostsGainSummary = ""
    if #gainParts > 0 then
        if #gainParts > 5 then
            local head = { gainParts[1], gainParts[2], gainParts[3], gainParts[4], gainParts[5] }
            boostsGainSummary = table.concat(head, ", ") .. string.format(" +%d more", #gainParts - 5)
        else
            boostsGainSummary = table.concat(gainParts, ", ")
        end
    end

    return out, {
        classFile = classFile,
        focusKey = focusKey,
        focusLabel = EnchantsData.FOCUS_LABELS[focusKey] or focusKey,
        effectiveFocus = effectiveFocus,
        level = level,
        emptyCount = emptyCount,
        upgradeCount = upgradeCount,
        bestCount = bestCount,
        openCount = emptyCount + upgradeCount,
        enchantedCount = bestCount,
        openMatsTotal = openMatsTotal,
        openFairTotal = openFairTotal,
        boostsGainSummary = boostsGainSummary,
        gearSlots = gearSlots,
    }
end
