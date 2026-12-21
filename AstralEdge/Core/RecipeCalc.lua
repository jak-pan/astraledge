local _, ns = ...

local RecipeCalc = {}
ns.RecipeCalc = RecipeCalc

local RECIPE_PREFIXES = {
    "pattern:",
    "plans:",
    "schematic:",
    "formula:",
    "recipe:",
    "manual:",
    "design:",
    "technique:",
}

local function trim(s)
    if not s then
        return ""
    end
    return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

local function cleanLine(s)
    if type(s) ~= "string" then
        return ""
    end
    s = string.gsub(s, "|T.-|t", "")
    s = string.gsub(s, "|A.-|a", "")
    s = string.gsub(s, "|c%x%x%x%x%x%x%x%x", "")
    s = string.gsub(s, "|r", "")
    return trim(s)
end

local function isStopLine(line)
    local low = string.lower(trim(line))
    if low == "" then
        return true
    end
    if string.find(low, "^requires%s")
        or string.find(low, "^vendor")
        or string.find(low, "^auction")
        or string.find(low, "^sell price")
        or string.find(low, "^astraledge")
        or string.find(low, "^already known")
        or string.find(low, "^classes:")
        or string.find(low, "^races:")
        or string.find(low, "^\"")
    then
        return true
    end
    return false
end

local function isBopLine(line)
    local low = string.lower(trim(line))
    local target = ITEM_BIND_ON_PICKUP and string.lower(ITEM_BIND_ON_PICKUP) or "binds when picked up"
    return low == target or low == "binds when picked up"
end

function RecipeCalc.IsRecipeItem(itemID, lines)
    if itemID then
        if C_Item and C_Item.GetItemInfoInstant then
            local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
            if classID == 9 then
                return true
            end
        elseif GetItemInfoInstant then
            local _, _, _, _, _, classID = GetItemInfoInstant(itemID)
            if classID == 9 then
                return true
            end
        end
    end

    local first = lines and lines[1] or (itemID and ns.Compat.GetItemName(itemID)) or ""
    local low = string.lower(trim(first))
    for i = 1, #RECIPE_PREFIXES do
        if string.sub(low, 1, #RECIPE_PREFIXES[i]) == RECIPE_PREFIXES[i] then
            return true
        end
    end
    return false
end

function RecipeCalc.ParseTooltipLines(recipeItemID, lines)
    if not lines or #lines == 0 then
        return recipeItemID and ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes and ns.DB.raw.learnedRecipes[recipeItemID] or nil
    end

    local flatLines = {}
    for i = 1, #lines do
        local raw = lines[i]
        if type(raw) == "string" and raw ~= "" then
            for sub in string.gmatch(raw, "[^\r\n]+") do
                local cl = cleanLine(sub)
                if cl ~= "" then
                    flatLines[#flatLines + 1] = cl
                end
            end
        end
    end
    if #flatLines == 0 then
        return recipeItemID and ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes and ns.DB.raw.learnedRecipes[recipeItemID] or nil
    end

    local useIdx = nil
    local outputName = nil
    for i = 2, #flatLines do
        local line = flatLines[i]
        local matchName = string.match(line, "^[Uu]se:%s*[Tt]eaches you how to%s+%a+%s+(.-)%.?$")
        if matchName and matchName ~= "" then
            useIdx = i
            outputName = trim(matchName)
            break
        end
    end

    if not useIdx then
        return recipeItemID and ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes and ns.DB.raw.learnedRecipes[recipeItemID] or nil
    end

    -- Fallback output name from line 2 if Use: matched weirdly
    if (not outputName or outputName == "") and flatLines[2] and not isBopLine(flatLines[2]) and not isStopLine(flatLines[2]) then
        outputName = flatLines[2]
    end
    if outputName and outputName ~= "" then
        outputName = trim(string.gsub(outputName, "^[Aa]n?%s+", ""))
    end

    -- Detect crafted output BoP carefully:
    -- If line 2 is BoP (scroll itself is BoP) and line 3 is the embedded output item name,
    -- only a BoP line AFTER the embedded output name marks the crafted item as BoP.
    local isBoP = false
    local checkStart = 2
    if flatLines[2] and isBopLine(flatLines[2]) and useIdx > 3 then
        -- Scroll itself is BoP; embedded item header starts at line 3
        checkStart = 4
    end
    for i = checkStart, useIdx - 1 do
        if isBopLine(flatLines[i]) then
            isBoP = true
            break
        end
    end

    -- Collect wrapped reagent lines immediately after Use:
    local parts = {}
    for i = useIdx + 1, #flatLines do
        local line = flatLines[i]
        if isStopLine(line) then
            break
        end
        parts[#parts + 1] = line
    end

    local reagents = {}
    if #parts > 0 then
        local joined = table.concat(parts, " ")
        for token in string.gmatch(joined, "[^,]+") do
            local t = trim(token)
            if t ~= "" then
                local rName, qtyStr = string.match(t, "^(.-)%s*%((%d+)%)$")
                if rName and rName ~= "" then
                    reagents[#reagents + 1] = {
                        name = trim(rName),
                        qty = tonumber(qtyStr) or 1,
                    }
                else
                    reagents[#reagents + 1] = {
                        name = t,
                        qty = 1,
                    }
                end
            end
        end
    end

    local PROF_CANONICAL = {
        alchemy = "Alchemy",
        blacksmithing = "Blacksmithing",
        cooking = "Cooking",
        enchanting = "Enchanting",
        engineering = "Engineering",
        ["first aid"] = "First Aid",
        leatherworking = "Leatherworking",
        tailoring = "Tailoring",
    }
    local reqProf, reqSkill = nil, nil
    for i = 2, #flatLines do
        local pName, pLvl = string.match(flatLines[i], "^[Rr]equires%s+(.-)%s*%((%d+)%)$")
        if pName and pLvl then
            reqProf = PROF_CANONICAL[string.lower(trim(pName))]
            reqSkill = tonumber(pLvl)
            if reqProf then
                break
            end
        end
    end

    local reqSpec = nil
    for i = 2, #flatLines do
        local lowLine = string.lower(flatLines[i])
        if string.find(lowLine, "gnomish engineer", 1, true) then
            reqSpec = "Gnomish"
            break
        elseif string.find(lowLine, "goblin engineer", 1, true) then
            reqSpec = "Goblin"
            break
        elseif string.find(lowLine, "armorsmith", 1, true) then
            reqSpec = "Armorsmith"
            break
        elseif string.find(lowLine, "weaponsmith", 1, true)
            or string.find(lowLine, "master swordsmith", 1, true)
            or string.find(lowLine, "master axesmith", 1, true)
            or string.find(lowLine, "master hammersmith", 1, true)
        then
            reqSpec = "Weaponsmith"
            break
        elseif string.find(lowLine, "dragonscale leatherwork", 1, true) then
            reqSpec = "Dragonscale"
            break
        elseif string.find(lowLine, "elemental leatherwork", 1, true) then
            reqSpec = "Elemental"
            break
        elseif string.find(lowLine, "tribal leatherwork", 1, true) then
            reqSpec = "Tribal"
            break
        end
    end

    local resolvedOutID = (outputName and ns.Compat and ns.Compat.ResolveItemIDByName)
        and ns.Compat.ResolveItemIDByName(outputName) or nil

    local parsed = {
        outputName = outputName,
        outputID = resolvedOutID,
        prof = reqProf,
        reqSkill = reqSkill,
        spec = reqSpec,
        isBoP = isBoP,
        reagents = reagents,
    }

    if recipeItemID and #reagents > 0 and ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes then
        ns.DB.raw.learnedRecipes[recipeItemID] = parsed
        if ns.VendorItems and ns.VendorItems.InvalidateCraftIndex then
            ns.VendorItems.InvalidateCraftIndex()
        end
    end

    return parsed
end

function RecipeCalc.PriceReagent(name, qty, house)
    qty = math.max(1, qty or 1)
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "A"

    local low = string.lower(trim(name))
    local itemID = ns.Compat.ResolveItemIDByName(name)
    local vendor = ns.VendorItems and ns.VendorItems.GetVendorInfo(low, itemID) or nil
    local q = itemID and ns.DB and ns.DB.GetQuote(itemID, house) or nil

    local now = ns.GetNow()
    local maxAge = (ns.DB and ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
    local ahPrice = (q and q.p and q.p > 0) and q.p or nil
    local ahAge = (q and q.t) and math.max(0, now - q.t) or nil
    local ahFresh = (ahPrice ~= nil) and (ahAge ~= nil) and (ahAge <= maxAge)

    -- Sub-craft price (e.g. Bolt of Silk Cloth = 4x Silk Cloth)
    local subUnit = nil
    local subAge = nil
    local subFresh = false
    local subCraft = ns.VendorItems and ns.VendorItems.GetSubCraft(low) or nil
    if subCraft then
        local bq = ns.DB and ns.DB.GetQuote(subCraft.matID, house) or nil
        if bq and bq.p and bq.p > 0 then
            subUnit = bq.p * subCraft.matQty
            subAge = math.max(0, now - (bq.t or 0))
            subFresh = (subAge <= maxAge)
        end
    end

    local unitCost = nil
    local sourceType = "MISSING"
    local tag = "?"
    local isStale = false
    local altHint = nil

    -- 1. Easy unlimited vendor vs Fresh AH
    if vendor and not vendor.limited and vendor.price and vendor.price > 0 then
        unitCost = vendor.price
        sourceType = "V"
        tag = "V"
        if ahFresh and ahPrice < unitCost then
            unitCost = ahPrice
            sourceType = "AH"
            tag = "AH " .. ns.FormatAge(ahAge)
        end
    elseif ahFresh then
        unitCost = ahPrice
        sourceType = "AH"
        tag = "AH " .. ns.FormatAge(ahAge)
        if vendor and vendor.limited and vendor.price and vendor.price > 0 then
            altHint = "V* ltd " .. ns.FormatMoneyShort(vendor.price, false)
        end
    elseif vendor and vendor.limited and vendor.price and vendor.price > 0 then
        unitCost = vendor.price
        sourceType = "V_LTD"
        tag = "V* ltd"
        if ahPrice then
            isStale = true
            if ahPrice < unitCost then
                altHint = "AH " .. ns.FormatMoneyShort(ahPrice, false) .. " OLD"
            end
        end
    elseif ahPrice then
        unitCost = ahPrice
        sourceType = "AH"
        isStale = true
        tag = "AH " .. ns.FormatAge(ahAge or 0) .. " OLD"
    end

    -- 2. Check if crafting the intermediate reagent from base mats is cheaper
    if subUnit and (not unitCost or (subFresh and subUnit < unitCost) or (isStale and subUnit < unitCost)) then
        unitCost = subUnit
        sourceType = "CRAFT"
        isStale = not subFresh
        tag = subFresh and "Craft" or "Craft OLD"
    end

    return {
        name = name,
        itemID = itemID,
        qty = qty,
        unitCost = unitCost,
        lineCost = unitCost and (unitCost * qty) or nil,
        sourceType = sourceType,
        tag = tag,
        age = ahAge,
        isStale = isStale,
        altHint = altHint,
    }
end

function RecipeCalc.Evaluate(recipeItemID, parsed, house)
    if not parsed or not parsed.reagents then
        return nil
    end
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "A"

    local lines = {}
    local totalCost = 0
    local vendorEasyCost = 0
    local vendorLtdCost = 0
    local ahCost = 0
    local craftSubCost = 0
    local pricedCount = 0
    local totalCount = #parsed.reagents
    local hasStale = false
    local hasLtdVendor = false

    for i = 1, totalCount do
        local r = parsed.reagents[i]
        local p = RecipeCalc.PriceReagent(r.name, r.qty, house)
        lines[#lines + 1] = p
        if p.lineCost then
            pricedCount = pricedCount + 1
            totalCost = totalCost + p.lineCost
            if p.sourceType == "V" then
                vendorEasyCost = vendorEasyCost + p.lineCost
            elseif p.sourceType == "V_LTD" then
                vendorLtdCost = vendorLtdCost + p.lineCost
                hasLtdVendor = true
            elseif p.sourceType == "CRAFT" then
                craftSubCost = craftSubCost + p.lineCost
            else
                ahCost = ahCost + p.lineCost
            end
        end
        if p.isStale then
            hasStale = true
        end
    end

    local outputItemID = nil
    if parsed.outputName and parsed.outputName ~= "" then
        outputItemID = ns.Compat.ResolveItemIDByName(parsed.outputName)
    end
    if not outputItemID and ns.ProfessionsData and ns.ProfessionsData.GetRecipeOutputID then
        outputItemID = ns.ProfessionsData.GetRecipeOutputID(recipeItemID, parsed.outputName)
    end
    local sellQuote = (not parsed.isBoP and outputItemID) and ns.DB.GetQuote(outputItemID, house) or nil
    local sellPrice = (sellQuote and sellQuote.p and sellQuote.p > 0) and sellQuote.p or nil
    local fee = ns.HOUSE_FEE[house] or 0.05
    local netSell = sellPrice and math.floor(sellPrice * (1 - fee)) or nil

    local profit = (netSell and pricedCount > 0) and (netSell - totalCost) or nil
    local roi = (profit and totalCost > 0) and (profit / totalCost) or nil

    -- Also check best cross-house sell price (e.g. if another house pays significantly more)
    local bestSellHouse, bestNetSell, bestProfit = nil, nil, nil
    if outputItemID and not parsed.isBoP then
        for i = 1, #ns.HOUSES do
            local h = ns.HOUSES[i]
            local qh = ns.DB.GetQuote(outputItemID, h)
            if qh and qh.p and qh.p > 0 then
                local hNet = math.floor(qh.p * (1 - (ns.HOUSE_FEE[h] or 0.05)))
                if not bestNetSell or hNet > bestNetSell then
                    bestNetSell = hNet
                    bestSellHouse = h
                    bestProfit = (pricedCount > 0) and (hNet - totalCost) or nil
                end
            end
        end
    end

    local recipeQuote = recipeItemID and ns.DB.GetQuote(recipeItemID, house) or nil
    local recipePrice = (recipeQuote and recipeQuote.p and recipeQuote.p > 0) and recipeQuote.p or nil
    local breakEvenCrafts = nil
    if recipePrice and profit and profit > 0 then
        breakEvenCrafts = math.ceil(recipePrice / profit)
    end

    return {
        recipeItemID = recipeItemID,
        outputName = parsed.outputName,
        outputItemID = outputItemID,
        isBoP = parsed.isBoP,
        house = house,
        lines = lines,
        totalCost = totalCost,
        vendorEasyCost = vendorEasyCost,
        vendorLtdCost = vendorLtdCost,
        ahCost = ahCost,
        craftSubCost = craftSubCost,
        pricedCount = pricedCount,
        totalCount = totalCount,
        missingCount = totalCount - pricedCount,
        hasStale = hasStale,
        hasLtdVendor = hasLtdVendor,
        sellPrice = sellPrice,
        sellAge = (sellQuote and sellQuote.t) and math.max(0, ns.GetNow() - sellQuote.t) or nil,
        netSell = netSell,
        fee = fee,
        profit = profit,
        roi = roi,
        bestSellHouse = bestSellHouse,
        bestNetSell = bestNetSell,
        bestProfit = bestProfit,
        breakEvenCrafts = breakEvenCrafts,
    }
end

local recipeScanTooltip = nil
local ahRecipeScanAttempts = {}
local ahRecipeTicker = nil
local ahRecipeRetryScheduled = false

local function getRecipeScanTooltip()
    if recipeScanTooltip then
        return recipeScanTooltip
    end
    if not CreateFrame then
        return nil
    end
    local ok, tip = pcall(CreateFrame, "GameTooltip", "AstralEdgeRecipeScanTooltip", nil, "GameTooltipTemplate")
    if not ok or not tip then
        tip = CreateFrame("GameTooltip", "AstralEdgeRecipeScanTooltip", nil)
    end
    if tip then
        tip._aeIsPreview = true
        recipeScanTooltip = tip
    end
    return recipeScanTooltip
end

local function readRecipeTooltipLines(itemID)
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
    local tip = getRecipeScanTooltip()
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
                local fs = _G["AstralEdgeRecipeScanTooltipTextLeft" .. li]
                local txt = fs and fs.GetText and fs:GetText()
                if type(txt) == "string" and txt ~= "" then
                    lines[#lines + 1] = txt
                end
            end
        end
    end
    return lines
end

local function startAHRecipeQueue(queue, isRetryPass)
    if #queue == 0 then
        return 0
    end
    if ahRecipeTicker and ahRecipeTicker.Cancel then
        ahRecipeTicker:Cancel()
        ahRecipeTicker = nil
    end

    local cursor = 1
    local newlyParsed = 0
    local retryQueue = {}

    local function finishPass()
        if ahRecipeTicker and ahRecipeTicker.Cancel then
            ahRecipeTicker:Cancel()
            ahRecipeTicker = nil
        end
        if newlyParsed > 0 then
            if ns.ProfessionsData and ns.ProfessionsData.SanitizeRecipeDB then
                ns.ProfessionsData.SanitizeRecipeDB(true)
            end
            if ns.VendorItems and ns.VendorItems.InvalidateCraftIndex then
                ns.VendorItems.InvalidateCraftIndex()
            end
            if ns.Emit then
                ns.Emit("PROFESSIONS_UPDATED")
            end
        end
        if #retryQueue > 0 and not isRetryPass and not ahRecipeRetryScheduled and C_Timer and C_Timer.After then
            ahRecipeRetryScheduled = true
            C_Timer.After(1.0, function()
                ahRecipeRetryScheduled = false
                startAHRecipeQueue(retryQueue, true)
            end)
        end
    end

    local function processBatch()
        local batchEnd = math.min(#queue, cursor + 14)
        for i = cursor, batchEnd do
            local id = queue[i]
            local lines = readRecipeTooltipLines(id)
            if #lines >= 2 then
                local parsed = RecipeCalc.ParseTooltipLines(id, lines)
                if parsed and parsed.reagents and #parsed.reagents > 0 and (parsed.prof or parsed.reqSkill) then
                    newlyParsed = newlyParsed + 1
                end
            else
                if C_Item and C_Item.RequestLoadItemDataByID then
                    pcall(C_Item.RequestLoadItemDataByID, id)
                elseif ns.Compat and ns.Compat.GetItemInfo then
                    pcall(ns.Compat.GetItemInfo, id)
                end
                if not isRetryPass then
                    retryQueue[#retryQueue + 1] = id
                end
            end
        end
        cursor = batchEnd + 1
        if cursor > #queue then
            finishPass()
        end
    end

    if C_Timer and C_Timer.NewTicker then
        ahRecipeTicker = C_Timer.NewTicker(0.12, processBatch)
    else
        while cursor <= #queue do
            processBatch()
        end
    end
    return #queue
end

function RecipeCalc.ScanAHRecipes(force)
    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    if not root then
        return 0
    end
    if force then
        ahRecipeScanAttempts = {}
    end
    root.learnedRecipes = root.learnedRecipes or {}
    local learned = root.learnedRecipes

    local candidates = {}
    local seen = {}
    local function consider(id)
        id = tonumber(id)
        if not id or id <= 0 or seen[id] then
            return
        end
        seen[id] = true
        if not RecipeCalc.IsRecipeItem(id) then
            return
        end
        local ex = learned[id]
        if ex and ex.prof ~= nil and ex.reqSkill ~= nil and ex.reqSkill > 0 and ex.reagents and #ex.reagents > 0 then
            return
        end
        if not force and (ahRecipeScanAttempts[id] or 0) >= 2 then
            return
        end
        ahRecipeScanAttempts[id] = (ahRecipeScanAttempts[id] or 0) + 1
        candidates[#candidates + 1] = id
    end

    if type(root.itemNames) == "table" then
        for id in pairs(root.itemNames) do
            consider(id)
        end
    end
    local mk = (ns.DB and ns.DB.GetMarketKey and ns.DB.GetMarketKey()) or nil
    local mkt = mk and root.markets and root.markets[mk] or nil
    if mkt and type(mkt.houses) == "table" then
        for _, hTbl in pairs(mkt.houses) do
            if type(hTbl) == "table" and type(hTbl.items) == "table" then
                for id in pairs(hTbl.items) do
                    consider(id)
                end
            end
        end
    end

    return startAHRecipeQueue(candidates, false)
end

local lastAHRecipeScan = 0
local lastAHRecipeMarketVer = -1
local ahRecipeDebounce = false
local pendingSingleRecipes = {}
local singleRecipeFlushScheduled = false
if ns.On then
    local function scheduleFullRecipeScan(delaySec)
        if ahRecipeDebounce then
            return
        end
        ahRecipeDebounce = true
        local function runScan()
            ahRecipeDebounce = false
            lastAHRecipeScan = (ns.GetNow and ns.GetNow()) or time()
            lastAHRecipeMarketVer = (ns.DB and ns.DB.marketVersion) or 0
            RecipeCalc.ScanAHRecipes(false)
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(delaySec or 2.0, runScan)
        else
            runScan()
        end
    end

    local function scheduleSingleRecipeFlush()
        if singleRecipeFlushScheduled then
            return
        end
        singleRecipeFlushScheduled = true
        local function flushSingleRecipes()
            singleRecipeFlushScheduled = false
            if ahRecipeTicker then
                scheduleSingleRecipeFlush()
                return
            end
            local batch = {}
            for id in pairs(pendingSingleRecipes) do
                batch[#batch + 1] = id
                pendingSingleRecipes[id] = nil
            end
            if #batch > 0 then
                startAHRecipeQueue(batch, false)
            end
        end
        if C_Timer and C_Timer.After then
            C_Timer.After(1.5, flushSingleRecipes)
        else
            flushSingleRecipes()
        end
    end

    ns.On("DB_READY", function()
        if C_Timer and C_Timer.After then
            C_Timer.After(3.5, function()
                lastAHRecipeMarketVer = (ns.DB and ns.DB.marketVersion) or 0
                RecipeCalc.ScanAHRecipes(false)
            end)
        end
    end)
    ns.On("SCAN_COMPLETE", function()
        scheduleFullRecipeScan(2.0)
    end)
    ns.On("MARKET_UPDATED", function(itemID)
        if type(itemID) == "number" and itemID > 0 then
            if not RecipeCalc.IsRecipeItem(itemID) then
                return
            end
            local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
            local learned = root and root.learnedRecipes
            local ex = learned and learned[itemID]
            if ex and ex.prof ~= nil and ex.reqSkill ~= nil and ex.reqSkill > 0 and ex.reagents and #ex.reagents > 0 then
                return
            end
            if (ahRecipeScanAttempts[itemID] or 0) >= 2 then
                return
            end
            ahRecipeScanAttempts[itemID] = (ahRecipeScanAttempts[itemID] or 0) + 1
            pendingSingleRecipes[itemID] = true
            scheduleSingleRecipeFlush()
            return
        end
        local now = (ns.GetNow and ns.GetNow()) or time()
        local curMarketVer = (ns.DB and ns.DB.marketVersion) or 0
        if curMarketVer ~= lastAHRecipeMarketVer and (now - lastAHRecipeScan) >= 120 then
            scheduleFullRecipeScan(2.0)
        end
    end)
end
