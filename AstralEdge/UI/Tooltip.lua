local _, ns = ...

local lastTooltip = nil
local lastItemID = nil
local lastValidHover = nil
local outputPreviewTip = nil
local lastRecipeOutputID = nil
local lastRecipeOutputName = nil
local lastRecipeTooltip = nil

local HOUSE_ORDER_PRIMARY = { "H", "A", "BW" }
local wipeTbl = wipe or function(t)
    for k in pairs(t) do
        t[k] = nil
    end
    return t
end
local scratchLines = {}
local scratchQuotes = {}
local scratchOrderedHouses = {}
local scratchCraftParts = {}
local scratchMatParts = {}
local scratchDeParts = {}
local scratchLocParts = {}

local function hideRecipeOutputPreview()
    if outputPreviewTip and outputPreviewTip:IsShown() then
        outputPreviewTip:Hide()
    end
end

local function ensureOutputPreviewTip()
    if outputPreviewTip then
        return outputPreviewTip
    end
    local ok, tip = pcall(CreateFrame, "GameTooltip", "AstralEdgeOutputPreviewTooltip", UIParent, "GameTooltipTemplate")
    if not ok or not tip then
        tip = CreateFrame("GameTooltip", "AstralEdgeOutputPreviewTooltip", UIParent)
    end
    tip._aeIsPreview = true
    tip:SetFrameStrata("TOOLTIP")
    outputPreviewTip = tip
    return tip
end

local function updateRecipeOutputPreview(parentTip, outputItemID, outputName)
    local altOnly = (IsAltKeyDown and IsAltKeyDown()) and not (IsShiftKeyDown and IsShiftKeyDown())
    if not altOnly or not parentTip or not parentTip:IsShown() or (not outputItemID and (not outputName or outputName == "")) then
        hideRecipeOutputPreview()
        return
    end
    local tip = ensureOutputPreviewTip()
    local screenW = (GetScreenWidth and GetScreenWidth()) or 1400
    local parentRight = (parentTip.GetRight and parentTip:GetRight()) or screenW
    tip:SetOwner(parentTip, "ANCHOR_NONE")
    tip:ClearAllPoints()
    if parentRight < (screenW - 290) then
        tip:SetPoint("TOPLEFT", parentTip, "TOPRIGHT", 4, 0)
    else
        tip:SetPoint("TOPRIGHT", parentTip, "TOPLEFT", -4, 0)
    end
    local ok = false
    if outputItemID and outputItemID > 0 and tip.SetItemByID then
        ok = pcall(tip.SetItemByID, tip, outputItemID)
    end
    if not ok or (tip.NumLines and (tip:NumLines() or 0) == 0) then
        tip:ClearLines()
        tip:AddLine((outputName and outputName ~= "") and outputName or ("Item #" .. tostring(outputItemID or "?")), 1, 0.82, 0)
        tip:AddLine("Crafted item details not cached yet.", 0.72, 0.75, 0.80, true)
    end
    tip:Show()
end

local function resetTooltipState(tooltip)
    if not tooltip then
        return
    end
    tooltip._aeAppended = false
    tooltip._aeLastData = nil
    if tooltip == lastTooltip then
        lastTooltip = nil
        lastItemID = nil
        ns.TooltipHover = nil
    end
    if tooltip == lastRecipeTooltip then
        lastRecipeOutputID = nil
        lastRecipeOutputName = nil
        lastRecipeTooltip = nil
        hideRecipeOutputPreview()
    end
end

local function ensureTooltipResetHooks(tooltip)
    if not tooltip or tooltip._aeResetHooked then
        return
    end
    tooltip._aeResetHooked = true
    if tooltip.HookScript then
        pcall(tooltip.HookScript, tooltip, "OnTooltipCleared", resetTooltipState)
        pcall(tooltip.HookScript, tooltip, "OnHide", function(self)
            self._aeRequestedItemID = nil
            self._aeRequestedSuffix = nil
            self._aeRequestedName = nil
            if lastValidHover and lastValidHover.tooltip == self then
                lastValidHover = nil
            end
            resetTooltipState(self)
        end)
    end
    if hooksecurefunc and tooltip.ClearLines then
        pcall(hooksecurefunc, tooltip, "ClearLines", resetTooltipState)
    end
end

local function extractTooltipLines(tooltip, data)
    local lines = wipeTbl(scratchLines)
    if data and data.lines then
        for i = 1, #data.lines do
            local l = data.lines[i]
            if l and l.leftText and l.leftText ~= "" then
                lines[#lines + 1] = l.leftText
            end
        end
    end
    if #lines == 0 and tooltip and tooltip.NumLines and tooltip.GetName then
        local tName = tooltip:GetName()
        if tName then
            local n = tooltip:NumLines() or 0
            for i = 1, n do
                local fs = _G[tName .. "TextLeft" .. i]
                if fs and fs.GetText then
                    local txt = fs:GetText()
                    if txt and txt ~= "" then
                        lines[#lines + 1] = txt
                    end
                end
            end
        end
    end
    return lines
end

local function isCompareTooltip(tooltip)
    if not tooltip then
        return false
    end
    if tooltip == ShoppingTooltip1 or tooltip == ShoppingTooltip2
        or tooltip == ItemRefShoppingTooltip1 or tooltip == ItemRefShoppingTooltip2
    then
        return true
    end
    local name = tooltip.GetName and tooltip:GetName()
    if type(name) == "string" and string.find(name, "ShoppingTooltip", 1, true) then
        return true
    end
    return false
end

local function isHiddenScanTooltip(tooltip)
    if not tooltip or tooltip._aeIsPreview then
        return true
    end
    if tooltip == GameTooltip or tooltip == ItemRefTooltip or isCompareTooltip(tooltip) then
        return false
    end
    local name = tooltip.GetName and tooltip:GetName()
    if type(name) == "string" then
        local low = string.lower(name)
        if string.find(low, "scan", 1, true) or string.find(low, "hidden", 1, true) then
            return true
        end
    end
    return false
end

local function stripTipColor(s)
    if type(s) ~= "string" then
        return ""
    end
    s = string.gsub(s, "|c%x%x%x%x%x%x%x%x", "")
    s = string.gsub(s, "|r", "")
    return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

local function detectTooltipBinding(lines, itemID, hoveredLink)
    local isSoulbound = false
    local isBoP = false
    local isUnbuyableType = false
    local soulStr = ITEM_SOULBOUND and string.lower(ITEM_SOULBOUND) or "soulbound"
    local bopStr = ITEM_BIND_ON_PICKUP and string.lower(ITEM_BIND_ON_PICKUP) or "binds when picked up"
    local questStr = ITEM_BIND_QUEST and string.lower(ITEM_BIND_QUEST) or "quest item"
    local conjStr = ITEM_CONJURED and string.lower(ITEM_CONJURED) or "conjured item"

    if lines then
        local limit = math.min(8, #lines)
        for i = 1, limit do
            local low = string.lower(stripTipColor(lines[i]))
            if low == soulStr or low == "soulbound" then
                isSoulbound = true
            elseif low == bopStr or low == "binds when picked up" then
                isBoP = true
            elseif low == questStr or low == "quest item" or low == conjStr or low == "conjured item"
                or low == "binds to battle.net account" or low == "warbound"
            then
                isUnbuyableType = true
            end
        end
    end

    local bindType = ns.Compat and ns.Compat.GetItemInfo and select(14, ns.Compat.GetItemInfo(hoveredLink or itemID)) or nil
    if bindType == 1 then
        isBoP = true
    elseif bindType == 4 then
        isUnbuyableType = true
    end

    return isSoulbound, isBoP, isUnbuyableType
end

local function addPair(tooltip, left, right, lr, lg, lb, rr, rg, rb)
    if tooltip.AddDoubleLine then
        tooltip:AddDoubleLine(left, right, lr or 0.90, lg or 0.82, lb or 0.50, rr or 1, rg or 1, rb or 1)
    else
        tooltip:AddLine(left .. "  " .. right)
    end
end

local function formatCount(n)
    local s = tostring(math.floor(ns.SafeNumber(n, 0)))
    local left, num, right = string.match(s, "^([^%d]*%d)(%d*)(.-)$")
    if not left then
        return s
    end
    return left .. string.reverse(string.gsub(string.reverse(num), "(%d%d%d)", "%1,")) .. right
end

local function getHoveredStackCount(tooltip, itemID)
    local owner = tooltip.GetOwner and tooltip:GetOwner()
    if not owner then
        return 1
    end
    if owner.GetBagID and owner.GetID and ns.Compat and ns.Compat.GetContainerItemInfo then
        local okB, bag = pcall(owner.GetBagID, owner)
        local okS, slot = pcall(owner.GetID, owner)
        if okB and okS and type(bag) == "number" and type(slot) == "number" then
            local foundID, count = ns.Compat.GetContainerItemInfo(bag, slot)
            if foundID == itemID and type(count) == "number" and count > 1 and count < 10000 then
                return count
            end
        end
    end
    local direct = tonumber(owner.count)
    if direct and direct > 1 and direct < 10000 then
        return direct
    end
    if owner.Count and owner.Count.GetText then
        local txt = tonumber(owner.Count:GetText())
        if txt and txt > 1 and txt < 10000 then
            return txt
        end
    end
    return 1
end

local function appendRecipeSection(tooltip, itemID, lines)
    if not ns.RecipeCalc then
        return
    end
    local parsed = ns.RecipeCalc.ParseTooltipLines(itemID, lines)
    if not parsed or not parsed.reagents or #parsed.reagents == 0 then
        return
    end

    local house = ns.HouseDetect and ns.HouseDetect.GetActiveHouse() or "H"
    local ev = ns.RecipeCalc.Evaluate(itemID, parsed, house)
    if not ev then
        return
    end
    if ns.TooltipHover and ns.TooltipHover.itemID == itemID and ev.lines and #ev.lines > 0 then
        ns.TooltipHover.mats = ev.lines
        ns.TooltipHover.matsLabel = ev.outputName or ns.TooltipHover.name
    end

    local parts = {}
    if ev.vendorEasyCost > 0 then
        parts[#parts + 1] = "V " .. ns.FormatMoneyShort(ev.vendorEasyCost, false)
    end
    if ev.vendorLtdCost > 0 then
        parts[#parts + 1] = "V* " .. ns.FormatMoneyShort(ev.vendorLtdCost, false)
    end
    if ev.ahCost > 0 then
        parts[#parts + 1] = "AH " .. ns.FormatMoneyShort(ev.ahCost, false)
    end
    if ev.craftSubCost > 0 then
        parts[#parts + 1] = "Sub " .. ns.FormatMoneyShort(ev.craftSubCost, false)
    end
    local splitTag = (#parts > 0) and (" (" .. table.concat(parts, " + ") .. ")") or ""
    local missStr = (ev.missingCount > 0) and string.format(" |cfff0b90b[%d/%d]|r", ev.pricedCount, ev.totalCount) or ""
    local costStr = (ev.pricedCount > 0) and ns.FormatMoney(ev.totalCost, true) or "|cff8b949e--|r"

    addPair(tooltip, "Craft Cost" .. splitTag, costStr .. missStr, 1, 0.82, 0)

    if ev.isBoP then
        addPair(tooltip, "Craft Output", "|cffff5c5cBoP (not tradeable)|r", 0.82, 0.82, 0.82)
    elseif ev.sellPrice then
        local ageTxt = ev.sellAge and ns.FormatAge(ev.sellAge) or "?"
        local sellRight = string.format("%s |cff8b949e(%s, net %s)|r", ns.FormatMoney(ev.sellPrice, true), ageTxt, ns.FormatMoneyShort(ev.netSell, false))
        addPair(tooltip, "Craft Sell (" .. (ns.HOUSE_NAME[house] or house) .. ")", sellRight, 0.82, 0.82, 0.82)
        if ev.profit then
            local pCol = (ev.profit >= 0) and "|cff26a69a" or "|cffff5c5c"
            local roiTxt = ev.roi and (" " .. ns.FormatPctAbs(ev.roi)) or ""
            local payTxt = ev.breakEvenCrafts and string.format("  |cff8b949e• Payback %dx|r", ev.breakEvenCrafts) or ""
            addPair(tooltip, "Craft Profit", string.format("%s%s%s|r%s", pCol, ns.FormatMoneyShort(math.abs(ev.profit), false), roiTxt, payTxt), 0.82, 0.82, 0.82)
        end
        if ev.bestSellHouse and ev.bestSellHouse ~= house and ev.bestProfit and (not ev.profit or ev.bestProfit > (ev.profit + 1000)) then
            local bestCol = (ev.bestProfit >= 0) and "|cff26a69a" or "|cffff5c5c"
            addPair(tooltip, "  Best AH (" .. (ns.HOUSE_NAME[ev.bestSellHouse] or ev.bestSellHouse) .. ")", bestCol .. ns.FormatMoneyShort(math.abs(ev.bestProfit), false) .. "|r", 0.72, 0.75, 0.80)
        end
    else
        addPair(tooltip, "Craft Output", "|cff8b949e" .. (ev.outputName or "Unknown") .. " (unpriced)|r", 0.72, 0.75, 0.80)
    end

    local showBreakdown = (ns.DB.settings.showRecipeBreakdown ~= false) or (IsShiftKeyDown and IsShiftKeyDown())
    if showBreakdown then
        for i = 1, #ev.lines do
            local r = ev.lines[i]
            local tagCol = "|cff8b949e"
            if r.sourceType == "V" then
                tagCol = "|cff26a69a"
            elseif r.sourceType == "V_LTD" then
                tagCol = "|cfff0b90b"
            elseif r.sourceType == "AH" then
                tagCol = "|cff4da3ff"
            elseif r.sourceType == "CRAFT" then
                tagCol = "|cff00d4aa"
            end
            local priceTxt = r.lineCost and ns.FormatMoneyShort(r.lineCost, true) or "|cff8b949e?|r"
            local altTxt = r.altHint and (" |cff8b949e(" .. r.altHint .. ")|r") or ""
            addPair(tooltip, string.format("  %s x%d", r.name, r.qty), string.format("%s %s[%s]|r%s", priceTxt, tagCol, r.tag, altTxt), 0.72, 0.75, 0.80)
        end
    end

    if ev.outputItemID or (ev.outputName and ev.outputName ~= "") then
        lastRecipeOutputID = ev.outputItemID
        lastRecipeOutputName = ev.outputName
        lastRecipeTooltip = tooltip
        updateRecipeOutputPreview(tooltip, ev.outputItemID, ev.outputName)
        if not ((IsAltKeyDown and IsAltKeyDown()) and not (IsShiftKeyDown and IsShiftKeyDown())) then
            tooltip:AddLine("Hold Alt to preview crafted item", 0.55, 0.62, 0.68)
        end
    end
end

local function onItemTooltip(tooltip, itemID, data)
    if isHiddenScanTooltip(tooltip) then
        return
    end
    if not ns.DB or not ns.DB.settings or not ns.DB.settings.showTooltips then
        return
    end
    if not itemID or not tooltip.AddLine then
        return
    end

    local isCompareTip = isCompareTooltip(tooltip)

    ensureTooltipResetHooks(tooltip)
    if data ~= nil then
        if tooltip._aeAppended and tooltip._aeLastData == data then
            return
        end
        tooltip._aeAppended = true
        tooltip._aeLastData = data
    else
        if tooltip._aeAppended then
            return
        end
        tooltip._aeAppended = true
    end
    if not isCompareTip then
        lastTooltip = tooltip
        lastItemID = itemID
    end

    local lines = extractTooltipLines(tooltip, data)
    local isRecipe = ns.RecipeCalc and ns.RecipeCalc.IsRecipeItem(itemID, lines)

    local hoveredLink = (data and data.hyperlink) or nil
    if (not hoveredLink or hoveredLink == "") and tooltip.GetItem then
        local _, tipLink = tooltip:GetItem()
        hoveredLink = tipLink
    end
    local hoveredSfx = (hoveredLink and ns.Compat and ns.Compat.GetItemSuffixFromLink)
        and ns.Compat.GetItemSuffixFromLink(hoveredLink) or 0
    if (hoveredSfx == 0 or hoveredSfx == "") and tooltip._aeRequestedItemID == itemID and tooltip._aeRequestedSuffix and tooltip._aeRequestedSuffix ~= 0 then
        hoveredSfx = tooltip._aeRequestedSuffix
    end
    local hoveredName = (hoveredLink and ns.Compat and ns.Compat.ExtractItemNameFromLink and ns.Compat.ExtractItemNameFromLink(hoveredLink, true))
        or (lines and lines[1])
        or ((tooltip._aeRequestedItemID == itemID) and tooltip._aeRequestedName or nil)
    if (hoveredSfx == 0 or hoveredSfx == "") and hoveredName and ns.Compat and ns.Compat.ExtractSuffixKeyFromName then
        local nameSfx = ns.Compat.ExtractSuffixKeyFromName(itemID, hoveredName)
        if nameSfx then
            hoveredSfx = nameSfx
        end
    end

    local isSoulbound, isBoP, isUnbuyableType = detectTooltipBinding(lines, itemID, hoveredLink)

    if not isCompareTip then
        ns.TooltipHover = {
            itemID = itemID,
            link = hoveredLink,
            name = hoveredName,
            suffix = (type(hoveredSfx) == "number") and hoveredSfx or 0,
            tooltip = tooltip,
            canBuy = not isUnbuyableType and not isSoulbound and not isBoP,
            ts = GetTime and GetTime() or 0,
        }
        lastValidHover = ns.TooltipHover
    end

    local learnedCrate = nil
    if not isCompareTip and hoveredName and ns.WritsData and ns.WritsData.LearnCrateFromTooltip then
        local itemQual = ns.Compat and ns.Compat.GetItemInfo and select(3, ns.Compat.GetItemInfo(hoveredLink or itemID)) or nil
        learnedCrate = ns.WritsData.LearnCrateFromTooltip(itemID, hoveredName, itemQual, lines)
    end

    local hasSfxFilter = (hoveredSfx ~= nil and hoveredSfx ~= 0 and hoveredSfx ~= "")
    local quotes = wipeTbl(scratchQuotes)
    if hasSfxFilter and ns.DB.GetSuffixQuote then
        quotes.A = ns.DB.GetSuffixQuote(itemID, "A", hoveredSfx, hoveredName)
        quotes.H = ns.DB.GetSuffixQuote(itemID, "H", hoveredSfx, hoveredName)
        quotes.BW = ns.DB.GetSuffixQuote(itemID, "BW", hoveredSfx, hoveredName)
    else
        quotes.A = ns.DB.GetQuote(itemID, "A")
        quotes.H = ns.DB.GetQuote(itemID, "H")
        quotes.BW = ns.DB.GetQuote(itemID, "BW")
    end

    local activeHouse = ns.HouseDetect and ns.HouseDetect.GetActiveHouse() or "H"
    local accHouses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or HOUSE_ORDER_PRIMARY
    local orderedHouses = wipeTbl(scratchOrderedHouses)
    for i = 1, #accHouses do
        if accHouses[i] == activeHouse then
            orderedHouses[#orderedHouses + 1] = accHouses[i]
            break
        end
    end
    for i = 1, #accHouses do
        if accHouses[i] ~= activeHouse then
            orderedHouses[#orderedHouses + 1] = accHouses[i]
        end
    end

    local primaryHouse = nil
    for i = 1, #orderedHouses do
        local code = orderedHouses[i]
        if quotes[code] and quotes[code].p and quotes[code].p > 0 then
            primaryHouse = code
            break
        end
    end
    local primaryQ = primaryHouse and quotes[primaryHouse] or nil

    local showArbDE = (ns.DB.settings.showTooltipArbDE ~= false)
    local showSources = (ns.DB.settings.showTooltipSources ~= false)
    local totalOwned, breakdown, cb, willShowOwned = 0, nil, nil, false
    local meta, vInfo, closestV, craftSrc, shopLists = nil, nil, nil, nil, nil
    if not isCompareTip then
        totalOwned, breakdown = ns.Inventory.GetItemHoldings(itemID)
        local synTooltipOn = ns.Inventory and ns.Inventory.IsSyndicatorTooltipActive and ns.Inventory.IsSyndicatorTooltipActive()
        cb = (totalOwned > 0 and ns.Ledger and ns.Ledger.GetCostBasis) and ns.Ledger.GetCostBasis(itemID) or nil
        willShowOwned = (totalOwned > 0) and ((not synTooltipOn) or (cb and cb.avg and cb.avg > 0))
        meta = ns.DemandCatalog and ns.DemandCatalog.GetItemMeta(itemID)
        vInfo = (showSources and ns.VendorItems) and ns.VendorItems.GetVendorInfo(nil, itemID) or nil
        closestV = (showSources and ns.VendorItems and ns.VendorItems.FindClosestVendor)
            and ns.VendorItems.FindClosestVendor(itemID) or nil
        craftSrc = (showSources and not isRecipe and ns.VendorItems and ns.VendorItems.FindCraftSource)
            and ns.VendorItems.FindCraftSource(itemID, activeHouse) or nil
        if craftSrc and craftSrc.matsDetail and #craftSrc.matsDetail > 0 and ns.TooltipHover and ns.TooltipHover.itemID == itemID and not ns.TooltipHover.mats then
            ns.TooltipHover.mats = craftSrc.matsDetail
            ns.TooltipHover.matsLabel = hoveredName
        elseif ns.TooltipHover and ns.TooltipHover.itemID == itemID and not ns.TooltipHover.mats and not isRecipe and ns.WritsData and ns.WritsData.GetWritByScrollID then
            local writRec = ns.WritsData.GetWritByScrollID(itemID)
            if writRec and writRec.reqItemID and writRec.reqItemID > 0 then
                ns.TooltipHover.mats = {
                    { itemID = writRec.reqItemID, name = writRec.shortName, qty = math.max(1, writRec.reqQty or 1) },
                }
                ns.TooltipHover.matsLabel = hoveredName
            end
        end
        shopLists = (ns.Shopping and ns.Shopping.GetItemLists) and ns.Shopping.GetItemLists(itemID) or nil
    end
    local hasVendorSource = ((vInfo and vInfo.price and vInfo.price > 0) or (closestV ~= nil))
    local canBuy = (not isUnbuyableType) and ((not isSoulbound and not isBoP) or hasVendorSource)
    if not isCompareTip and ns.TooltipHover and ns.TooltipHover.itemID == itemID then
        ns.TooltipHover.canBuy = canBuy
    end

    local deInfo = (showArbDE and not isRecipe and ns.Pricing and ns.Pricing.ComputeDisenchantValue)
        and ns.Pricing.ComputeDisenchantValue(itemID, primaryHouse or activeHouse, hoveredLink) or nil

    if not isCompareTip and ns.VendorItems and showSources then
        ns.VendorItems.lastHoveredItemID = itemID
        ns.VendorItems.lastHoveredVendor = closestV
    end

    local hasTooltipHoverMats = (ns.TooltipHover and ns.TooltipHover.itemID == itemID and ns.TooltipHover.mats and #ns.TooltipHover.mats > 0) and true or false
    if not isRecipe and not primaryQ and not willShowOwned and not meta and not (vInfo and vInfo.price and vInfo.price > 0) and not closestV and not craftSrc and not deInfo and not (shopLists and #shopLists > 0) and not hasTooltipHoverMats and not learnedCrate then
        return
    end

    local now = ns.GetNow()
    local hardStale = ns.DB.settings.hardStaleSec or 86400
    local stackCount = getHoveredStackCount(tooltip, itemID)

    tooltip:AddLine(" ")

    for i = 1, #orderedHouses do
        local code = orderedHouses[i]
        local q = quotes[code]
        if q and q.p and q.p > 0 then
            local age = math.max(0, now - (q.t or 0))
            local ageStr = ns.FormatAge(age)
            local pText = (age > hardStale)
                and ("|cff8b949e" .. ns.FormatMoneyShort(q.p, false) .. "|r")
                or ns.FormatMoneyShort(q.p, true)
            local hLabel = ((ns.FormatHouseTag and ns.FormatHouseTag(code, true, 12))
                or ((ns.HOUSE_COLOR[code] or "") .. (ns.HOUSE_NAME[code] or code) .. "|r")) .. " |cff8b949eAH|r"
            local rightTxt = string.format("%s |cff8b949e(%s)|r", pText, ageStr)
            if q.q and q.q > 0 then
                rightTxt = rightTxt .. "  |cff555555•|r  |cff8b949e" .. formatCount(q.q) .. " listed|r"
            end
            addPair(tooltip, hLabel, rightTxt, 1, 0.82, 0)
        end
    end

    if primaryQ and primaryQ.p then
        local hasMed = (primaryQ.m and primaryQ.m > 0)
        if hasMed or stackCount > 1 then
            if hasMed and stackCount > 1 then
                local diffPct = ((primaryQ.p - primaryQ.m) / primaryQ.m) * 100
                local pCol = (diffPct <= -5) and "|cff26a69a" or ((diffPct >= 10) and "|cffff5c5c" or "|cff8b949e")
                local sign = (diffPct > 0) and "+" or ""
                local leftTxt = string.format("  7d Avg %s %s(%s%.0f%%)|r", ns.FormatMoneyShort(primaryQ.m, true), pCol, sign, diffPct)
                local rightTxt = "x" .. stackCount .. ": " .. ns.FormatMoneyShort(primaryQ.p * stackCount, true)
                addPair(tooltip, leftTxt, rightTxt, 0.72, 0.75, 0.80)
            elseif hasMed then
                local diffPct = ((primaryQ.p - primaryQ.m) / primaryQ.m) * 100
                local pCol = (diffPct <= -5) and "|cff26a69a" or ((diffPct >= 10) and "|cffff5c5c" or "|cff8b949e")
                local sign = (diffPct > 0) and "+" or ""
                local rightTxt = string.format("%s %s(%s%.0f%%)|r", ns.FormatMoneyShort(primaryQ.m, true), pCol, sign, diffPct)
                addPair(tooltip, "  7d Avg", rightTxt, 0.72, 0.75, 0.80)
            else
                addPair(tooltip, "  Stack (x" .. stackCount .. ")", ns.FormatMoneyShort(primaryQ.p * stackCount, true), 0.72, 0.75, 0.80)
            end
        end

        if primaryQ.bm and primaryQ.bm > 0 and ((primaryQ.d5 and primaryQ.d5 > 0) or primaryQ.bm ~= primaryQ.p) then
            local d5 = primaryQ.d5 or 0
            local medStr = ns.FormatMoneyShort(primaryQ.bm, true)
            local isThinAsk = primaryQ.bm >= (primaryQ.p * 1.5) and d5 <= 3
            local valTxt
            if isThinAsk then
                valTxt = (d5 > 0)
                    and string.format("|cfff0b90bThin ask|r • Med %s (%d @+5%%)", medStr, d5)
                    or string.format("|cfff0b90bThin ask|r • Med %s", medStr)
            elseif d5 > 0 then
                valTxt = string.format("Med %s (%d @+5%%)", medStr, d5)
            else
                valTxt = "Med " .. medStr
            end
            addPair(tooltip, "  Book Depth", valTxt, 0.72, 0.75, 0.80)
        end

        local vendorSell = ns.Compat and select(11, ns.Compat.GetItemInfo(itemID)) or nil
        if vendorSell and vendorSell > 0 and primaryQ.p < vendorSell then
            addPair(tooltip, "  Below Vendor", "|cff26a69a+" .. ns.FormatMoneyShort(vendorSell - primaryQ.p, false) .. " vendor flip|r", 0.15, 0.80, 0.60)
        end
    end

    if primaryQ and primaryQ.p and ns.DB and ns.DB.GetItemAnalytics then
        local okAn, an = pcall(ns.DB.GetItemAnalytics, itemID, primaryHouse)
        if okAn and an and (an.sold7d > 0 or math.abs(an.supplyChangePct or 0) >= 15) then
            local parts = {}
            if an.sold7d > 0 then
                parts[#parts + 1] = string.format("~%d sold", an.sold7d)
                parts[#parts + 1] = string.format("%.0f%% ST", an.sellThroughPct or 0)
            end
            if math.abs(an.supplyChangePct or 0) >= 15 then
                local sc = an.supplyChangePct
                local scCol = (sc <= -25) and "|cffff8800" or ((sc >= 25) and "|cff4da3ff" or "|cff8b949e")
                parts[#parts + 1] = string.format("%sSup %+.0f%%|r", scCol, sc)
            end
            if #parts > 0 then
                addPair(tooltip, "  Turnover (7d)", table.concat(parts, " • ") .. " |cff8b949e[" .. (an.confidence or "EST") .. "]|r", 0.72, 0.75, 0.80)
            end
        end
    end

    if isRecipe then
        appendRecipeSection(tooltip, itemID, lines)
    end

    local arb = (showArbDE and not isCompareTip and not isSoulbound and not isBoP and not isUnbuyableType)
        and ns.Pricing.ComputeArbitrage(itemID, nil, hasSfxFilter and hoveredSfx or nil, hasSfxFilter and hoveredName or nil)
        or nil
    if arb and arb.profit > 0 then
        local _, actTier = ns.Pricing.ComputeVelocity(itemID, arb.dst, arb.itemSuffix, arb.suffixName)
        local pCol = arb.isStale and "|cff8b949e"
            or (arb.isOutlier and "|cffff8800"
            or (arb.isThin and "|cfff0b90b" or "|cff26a69a"))
        local arbRight = string.format("%s%s %s|r  |cff8b949e• %s vol|r", pCol, ns.FormatMoneyShort(arb.profit, false), ns.FormatPctAbs(arb.roi), actTier)
        local srcLbl = (ns.FormatHouseShortColored and ns.FormatHouseShortColored(arb.src)) or ((ns.HOUSE_SHORT and ns.HOUSE_SHORT[arb.src]) or arb.src)
        local dstLbl = (ns.FormatHouseShortColored and ns.FormatHouseShortColored(arb.dst)) or ((ns.HOUSE_SHORT and ns.HOUSE_SHORT[arb.dst]) or arb.dst)
        local arr = (ns.FormatArrow and ns.FormatArrow(10)) or "->"
        addPair(tooltip, string.format("Arbitrage (%s %s %s)", srcLbl, arr, dstLbl), arbRight, 0.15, 0.82, 0.65)
        if arb.isOutlier then
            addPair(tooltip, "  High Sell Ask", string.format("|cffff8800%.1fx above %s (%s)|r", arb.outlierRatio or 2.5, (arb.outlierSource == "base") and "base" or "7d avg", arb.baseRefPrice and ns.FormatMoneyShort(arb.baseRefPrice, false) or "?"), 1.0, 0.55, 0.0)
        elseif arb.isThin then
            addPair(tooltip, "  Thin Supply", string.format("|cfff0b90bOnly %d listed on %s|r", arb.dstQty or 0, ns.HOUSE_NAME[arb.dst] or arb.dst), 0.94, 0.73, 0.10)
        end
        if arb.isStale then
            addPair(tooltip, "  Stale Price", "|cff8b949eScan AH to refresh|r", 0.55, 0.58, 0.62)
        end
    end

    local shiftHeld = (IsShiftKeyDown and IsShiftKeyDown()) == true

    local vendBuyPrice, vendIsEst = nil, false
    if ns.VendorItems and ns.VendorItems.EstimateVendorBuyPrice then
        vendBuyPrice, vendIsEst = ns.VendorItems.EstimateVendorBuyPrice(itemID, vInfo, closestV)
    elseif vInfo and vInfo.price and vInfo.price > 0 then
        vendBuyPrice = vInfo.price
    end

    if (vendBuyPrice and vendBuyPrice > 0) or closestV then
        if vendBuyPrice and vendBuyPrice > 0 then
            local right = (vendIsEst and "~" or "") .. ns.FormatMoneyShort(vendBuyPrice, true)
            if closestV then
                local dStr = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(closestV.yards, closestV.sameContinent)) or ""
                local locBit = (dStr ~= "") and (closestV.zoneName .. ", " .. dStr) or closestV.zoneName
                right = right .. string.format("  |cff8b949e•  %s (%s)|r", closestV.npcName, locBit)
            end
            local vLbl = (vInfo and vInfo.limited) and "Vendor (Ltd)" or (vendIsEst and "Vendor (Est)" or "Vendor")
            addPair(tooltip, vLbl, right, 0.65, 0.85, 0.75)
            if primaryQ and primaryQ.p and primaryQ.p > vendBuyPrice and not isSoulbound then
                addPair(tooltip, "  Vendor Cheaper", "|cff26a69aSave " .. (vendIsEst and "~" or "") .. ns.FormatMoneyShort(primaryQ.p - vendBuyPrice, false) .. " vs AH|r", 0.15, 0.80, 0.60)
            end
        elseif closestV then
            local dStr = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(closestV.yards, closestV.sameContinent)) or ""
            local distSuffix = (dStr ~= "") and (", " .. dStr) or ""
            addPair(tooltip, "Closest Vendor", string.format("%s |cff8b949e(%s%s)|r", closestV.npcName, closestV.zoneName, distSuffix), 0.65, 0.85, 0.75)
        end

        if shiftHeld and closestV then
            local dStr = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(closestV.yards, closestV.sameContinent)) or ""
            local dPart = (dStr ~= "") and (" • " .. dStr) or ""
            local countPart = (closestV.totalVendors and closestV.totalVendors > 1) and string.format(" • 1 of %d", closestV.totalVendors) or ""
            addPair(tooltip, "  Location", string.format("%s (%.1f, %.1f)%s%s", closestV.zoneName, closestV.x, closestV.y, dPart, countPart), 0.72, 0.75, 0.80, 0.90, 0.92, 0.95)
            if closestV.alternatives and #closestV.alternatives > 0 then
                for a = 1, #closestV.alternatives do
                    local alt = closestV.alternatives[a]
                    local aDist = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(alt.yards, alt.sameContinent)) or ""
                    local aDPart = (aDist ~= "") and (" • " .. aDist) or ""
                    addPair(tooltip, "  Nearby Vendor", string.format("%s • %s (%.1f, %.1f)%s", alt.npcName, alt.zoneName, alt.x, alt.y, aDPart), 0.72, 0.75, 0.80, 0.75, 0.78, 0.82)
                end
            end
            addPair(tooltip, "  Pin Vendor", "|cff00d4aaPress Shift+Alt to pin vendor on map|r", 0.72, 0.75, 0.80)
        end
    end

    if craftSrc then
        local cdTag = craftSrc.hasCooldown and " • CD" or ""
        local hasReq = (craftSrc.reqSkill and craftSrc.reqSkill > 0)
        local cLabel
        if craftSrc.prof and craftSrc.prof ~= "Craft" then
            if hasReq then
                cLabel = string.format("Craft (%s %d%s)", craftSrc.prof, craftSrc.reqSkill, cdTag)
            else
                cLabel = string.format("Craft (%s%s)", craftSrc.prof, cdTag)
            end
        else
            cLabel = craftSrc.hasCooldown and "Craft (CD)" or "Craft"
        end
        local cRightParts = wipeTbl(scratchCraftParts)
        if craftSrc.craftCost and craftSrc.craftCost > 0 then
            cRightParts[#cRightParts + 1] = ns.FormatMoneyShort(craftSrc.craftCost, true)
            if primaryQ and primaryQ.p and craftSrc.craftCost < primaryQ.p then
                cRightParts[#cRightParts + 1] = "|cff26a69a(-" .. ns.FormatMoneyShort(primaryQ.p - craftSrc.craftCost, false) .. " vs AH)|r"
            end
        end
        if craftSrc.unlearned then
            cRightParts[#cRightParts + 1] = "|cfff0b90bUnlearned|r"
        elseif craftSrc.crafter then
            if craftSrc.crafter.ready then
                cRightParts[#cRightParts + 1] = string.format("|cff26a69a%s Ready!|r", craftSrc.crafter.char)
            else
                cRightParts[#cRightParts + 1] = string.format("|cfff0b90b%s (+%d)|r", craftSrc.crafter.char, craftSrc.crafter.gap or 0)
            end
        end
        addPair(tooltip, cLabel, (#cRightParts > 0) and table.concat(cRightParts, "  ") or "|cff8b949eRecipe known|r", 0.55, 0.88, 0.78)
        if shiftHeld and craftSrc.matsDetail and #craftSrc.matsDetail > 0 then
            local matParts = wipeTbl(scratchMatParts)
            for m = 1, #craftSrc.matsDetail do
                local md = craftSrc.matsDetail[m]
                local mp = md.lineCost and ns.FormatMoneyShort(md.lineCost, false) or "?"
                matParts[#matParts + 1] = string.format("%s x%d (%s [%s])", md.name, md.qty, mp, md.srcTag or "?")
            end
            tooltip:AddLine("  Mats: " .. table.concat(matParts, ", "), 0.75, 0.78, 0.82, true)
            if craftSrc.prof and craftSrc.prof ~= "Craft" then
                if craftSrc.unlearned then
                    local unlTxt = "|cfff0b90bUnlearned|r"
                    if type(craftSrc.sourceText) == "string" and craftSrc.sourceText ~= "" then
                        unlTxt = unlTxt .. "  |cff8b949e•  " .. craftSrc.sourceText .. "|r"
                    end
                    addPair(tooltip, "  Crafter", unlTxt, 0.72, 0.75, 0.80, 1, 1, 1)
                elseif craftSrc.crafter then
                    if craftSrc.crafter.ready then
                        if hasReq then
                            addPair(tooltip, "  Crafter", string.format("|cff26a69a%s (%s %d/%d — Ready!)|r", craftSrc.crafter.char, craftSrc.prof, craftSrc.crafter.rank, craftSrc.reqSkill), 0.72, 0.75, 0.80, 1, 1, 1)
                        else
                            addPair(tooltip, "  Crafter", string.format("|cff26a69a%s (%s %d — Known!)|r", craftSrc.crafter.char, craftSrc.prof, craftSrc.crafter.rank), 0.72, 0.75, 0.80, 1, 1, 1)
                        end
                    else
                        addPair(tooltip, "  Crafter", string.format("|cfff0b90b%s (%s %d/%d — need +%d)|r", craftSrc.crafter.char, craftSrc.prof, craftSrc.crafter.rank, craftSrc.reqSkill or 1, craftSrc.crafter.gap or 0), 0.72, 0.75, 0.80, 1, 1, 1)
                    end
                else
                    addPair(tooltip, "  Crafter", "|cff8b949eNo same-faction alt logged with " .. craftSrc.prof .. "|r", 0.72, 0.75, 0.80)
                end
            end
        end
    end

    if deInfo and deInfo.value and deInfo.value > 0 then
        local deVend = ns.Compat and select(11, ns.Compat.GetItemInfo(hoveredLink or itemID)) or 0
        local deRight = ns.FormatMoneyShort(deInfo.value, true)
        if primaryQ and primaryQ.p and primaryQ.p > 0 and deInfo.netValue > primaryQ.p then
            deRight = deRight .. "  |cff26a69a(+" .. ns.FormatMoneyShort(deInfo.netValue - primaryQ.p, false) .. " vs AH)|r"
        elseif deVend and deVend > 0 and deInfo.netValue > deVend and (not primaryQ or not primaryQ.p or primaryQ.p <= 0) then
            deRight = deRight .. "  |cff26a69a(+" .. ns.FormatMoneyShort(deInfo.netValue - deVend, false) .. " vs Vend)|r"
        end
        addPair(tooltip, "Disenchant", deRight, 0.74, 0.54, 0.98)
        if shiftHeld and deInfo.outcomes and #deInfo.outcomes > 0 then
            local parts = wipeTbl(scratchDeParts)
            for i = 1, #deInfo.outcomes do
                local o = deInfo.outcomes[i]
                local pctTxt = (o.prob < 0.01) and string.format("%.1f%%", o.prob * 100) or string.format("%.0f%%", o.prob * 100)
                local qTxt = (o.minQ == o.maxQ) and ("x" .. tostring(o.minQ)) or string.format("%d-%d", o.minQ, o.maxQ)
                local pTxt = (o.unitPrice and o.unitPrice > 0) and (" @ " .. ns.FormatMoneyShort(o.unitPrice, false)) or ""
                parts[#parts + 1] = string.format("%s %s (%s%s)", pctTxt, o.name, qTxt, pTxt)
            end
            tooltip:AddLine("  DE: " .. table.concat(parts, ", "), 0.75, 0.78, 0.82, true)
        end
    end

    if totalOwned > 0 then
        if synTooltipOn then
            if cb and cb.avg and cb.avg > 0 then
                addPair(tooltip, "Avg Cost", ns.FormatMoney(cb.avg, true), 0.72, 0.75, 0.80)
            end
        else
            addPair(tooltip, "Inventory", string.format("|cff71d5ffTotal:|r |cffffffff%d|r", totalOwned), 1, 0.82, 0)
            local shown = math.min(6, #breakdown)
            for i = 1, shown do
                local b = breakdown[i]
                local locParts = wipeTbl(scratchLocParts)
                if (b.bags or 0) > 0 then
                    locParts[#locParts + 1] = "|cff71d5ffBags:|r |cffffffff" .. b.bags .. "|r"
                end
                if (b.bank or 0) > 0 then
                    locParts[#locParts + 1] = "|cff71d5ffBank:|r |cffffffff" .. b.bank .. "|r"
                end
                if (b.mail or 0) > 0 then
                    locParts[#locParts + 1] = "|cff71d5ffMail:|r |cffffffff" .. b.mail .. "|r"
                end
                if (b.ah or 0) > 0 then
                    locParts[#locParts + 1] = "|cff71d5ffAH:|r |cffffffff" .. b.ah .. "|r"
                end
                local displayName = ns.GetCharDisplayName and ns.GetCharDisplayName(b.char) or (b.char or "")
                local nameCol = ns.GetClassColorHex and ns.GetClassColorHex(b.className) or "|cffffffff"
                addPair(tooltip, "  " .. nameCol .. displayName .. "|r", table.concat(locParts, "|cff71d5ff, |r"), 1, 1, 1, 1, 1, 1)
            end
            if #breakdown > 6 then
                tooltip:AddLine("  |cff8b949e...|r")
            end
            if cb and cb.avg and cb.avg > 0 then
                addPair(tooltip, "  Avg Cost", ns.FormatMoney(cb.avg, true), 0.72, 0.75, 0.80)
            end
        end
    end

    if meta then
        if meta.quest then
            addPair(tooltip, "Quest", meta.quest, 0.72, 0.75, 0.80, 0.90, 0.78, 0.35)
        elseif shiftHeld and (meta.sub or meta.cat) then
            addPair(tooltip, "Used For", meta.sub or meta.cat, 0.72, 0.75, 0.80, 0.90, 0.78, 0.35)
        end
    end

    if learnedCrate then
        local fav = learnedCrate.favor or 10
        local typeTxt = learnedCrate.isCrafted and "|cff1eff00Crafted 2x|r" or "White Raw"
        addPair(tooltip, "Waylaid Reward", string.format("|cff00d4aa+%d Merchant's Favor|r (%s • no Rep)", fav, typeTxt), 0.15, 0.85, 0.70, 0.90, 0.95, 0.92)
        if learnedCrate.bundles and #learnedCrate.bundles > 0 then
            local bestBName, bestBQty, bestBCost, bestBID = nil, 1, nil, nil
            for b = 1, #learnedCrate.bundles do
                local opt = learnedCrate.bundles[b]
                local bid = opt.itemID or (opt.name and ns.Compat and ns.Compat.ResolveItemIDByName and ns.Compat.ResolveItemIDByName(opt.name))
                local bq = bid and ((ns.DB.GetBestQuote and ns.DB.GetBestQuote(bid, activeHouse)) or ns.DB.GetQuote(bid, activeHouse)) or nil
                local bv = (bid and ns.VendorItems and ns.VendorItems.GetVendorInfo) and ns.VendorItems.GetVendorInfo(nil, bid) or nil
                local bc = (bid and ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(bid, activeHouse) or nil
                local uP = nil
                if bv and bv.price and bv.price > 0 then uP = bv.price end
                if bc and bc.craftCost and bc.craftCost > 0 and (not uP or bc.craftCost < uP) then uP = bc.craftCost end
                if bq and bq.p and bq.p > 0 and (not uP or bq.p < uP) then uP = bq.p end
                local totP = uP and (uP * (opt.qty or 1)) or nil
                if totP and (not bestBCost or totP < bestBCost) then
                    bestBCost = totP
                    bestBName = (bid and ns.Compat and ns.Compat.GetItemName(bid)) or opt.name
                    bestBQty = opt.qty or 1
                    bestBID = bid
                elseif not bestBName then
                    bestBName = opt.name
                    bestBQty = opt.qty or 1
                    bestBID = bid
                end
            end
            if bestBName then
                if bestBID and ns.TooltipHover and ns.TooltipHover.itemID == itemID then
                    ns.TooltipHover.mats = { { itemID = bestBID, name = bestBName, qty = bestBQty } }
                    ns.TooltipHover.matsLabel = hoveredName
                end
                local fillCostTxt = bestBCost and ns.FormatMoneyShort(bestBCost, true) or "?"
                addPair(tooltip, "  Cheapest Fill", string.format("%s x%d (%s)", bestBName, bestBQty, fillCostTxt), 0.72, 0.75, 0.80, 0.90, 0.94, 0.90)
                if bestBCost and primaryQ and primaryQ.p and primaryQ.p > 0 then
                    local totalRun = primaryQ.p + bestBCost
                    local perFav = math.floor(totalRun / math.max(1, fav))
                    addPair(tooltip, "  Crate + Fill", string.format("%s (%s/fav)", ns.FormatMoneyShort(totalRun, true), ns.FormatMoneyShort(perFav, false)), 0.72, 0.75, 0.80, 1, 0.82, 0)
                end
            end
        end
    end

    if shopLists and #shopLists > 0 then
        addPair(tooltip, "Shopping List", table.concat(shopLists, ", "), 0.00, 0.83, 0.67, 0.90, 0.96, 0.94)
    end

    if not shiftHeld and not isCompareTip then
        local hasShiftVendor = (closestV ~= nil)
        local hasShiftMats = (craftSrc ~= nil and craftSrc.matsDetail ~= nil and #craftSrc.matsDetail > 0)
        local hasShiftDE = (deInfo ~= nil and deInfo.value and deInfo.value > 0 and deInfo.outcomes ~= nil and #deInfo.outcomes > 0)
        local hasRealMats = (ns.TooltipHover and ns.TooltipHover.itemID == itemID and ns.TooltipHover.mats and #ns.TooltipHover.mats > 0) and true or false
        local atVendorOrAH = (MerchantFrame and MerchantFrame:IsShown()) or (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH())

        local hints = {}
        if hasShiftVendor and hasShiftMats then
            hints[#hints + 1] = "Shift: vendor & mats"
        elseif hasShiftVendor then
            hints[#hints + 1] = "Shift: vendor info"
        elseif hasShiftMats then
            hints[#hints + 1] = "Shift: craft mats"
        elseif hasShiftDE then
            hints[#hints + 1] = "Shift: DE details"
        end

        if hasShiftVendor then
            hints[#hints + 1] = "Shift+Alt: Pin Vendor"
        end
        if canBuy and (hasShiftVendor or hasRealMats or atVendorOrAH) then
            hints[#hints + 1] = "Ctrl+Alt: +Shop List"
        end
        if hasRealMats then
            hints[#hints + 1] = "Ctrl+Shift: +Mats to List"
        end

        if #hints > 0 then
            if #hints <= 2 then
                tooltip:AddLine(table.concat(hints, "  •  "), 0.55, 0.62, 0.68)
            else
                tooltip:AddLine(hints[1] .. "  •  " .. hints[2], 0.55, 0.62, 0.68)
                tooltip:AddLine(table.concat(hints, "  •  ", 3), 0.55, 0.62, 0.68)
            end
        end
    end
end

local hoveredQuestLine = nil
local hoveredQuestInfoBtn = nil
local questInfoOverlays = {}
local lastPinKeyTs = 0
local lastShopAddTs = 0

local PROF_SHORT_MAP = {
    Alchemy = "Alch",
    Blacksmithing = "BS",
    Engineering = "Eng",
    Leatherworking = "LW",
    Tailoring = "Tail",
    Enchanting = "Ench",
    Cooking = "Cook",
    ["First Aid"] = "FA",
}

local function shortProfTag(prof)
    if not prof or prof == "" then
        return "Craft"
    end
    return PROF_SHORT_MAP[prof] or string.sub(prof, 1, 4)
end

local function trimQuestText(s)
    if type(s) ~= "string" then
        return ""
    end
    s = string.gsub(s, "^%s*[-*]%s*", "")
    s = string.gsub(s, "%s*%(Complete%)%s*$", "")
    s = string.gsub(s, "^%s*(.-)%s*$", "%1")
    return s
end

local function parseObjectiveItemName(desc)
    if type(desc) ~= "string" or desc == "" then
        return nil
    end
    local clean = trimQuestText(desc)
    local name = string.match(clean, "^(.-):%s*%d+%s*/%s*%d+")
    if not name then
        name = string.match(clean, "^%d+%s*/%s*%d+%s+(.+)$")
    end
    name = name or clean
    return (string.gsub(name, "^%s*(.-)%s*$", "%1"))
end

local function parseQuestObjectiveText(desc)
    if type(desc) ~= "string" or desc == "" then
        return nil, nil, nil
    end
    local clean = trimQuestText(desc)
    local itemName, have, need = string.match(clean, "^(.-):%s*(%d+)%s*/%s*(%d+)%s*$")
    if not itemName then
        have, need, itemName = string.match(clean, "^(%d+)%s*/%s*(%d+)%s+(.+)$")
    end
    if not itemName or itemName == "" then
        return nil, nil, nil
    end
    itemName = string.gsub(itemName, "^%s*(.-)%s*$", "%1")
    return itemName, tonumber(have) or 0, tonumber(need) or 1
end

local function queryQuestieObjectiveItem(questID, objIndex, itemName)
    if not questID or questID <= 0 or not QuestieLoader or not QuestieLoader.ImportModule then
        return nil
    end
    local okQ, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
    if not okQ or not qdb or not qdb.GetQuest then
        return nil
    end
    local okD, qData = pcall(qdb.GetQuest, questID)
    if not okD or not qData or not qData.ObjectiveData then
        return nil
    end
    local lowTarget = itemName and string.lower(itemName) or nil
    local fallbackId = nil
    for idx, od in ipairs(qData.ObjectiveData) do
        if od and od.Type == "item" and od.Id and od.Id > 0 then
            if idx == objIndex then
                fallbackId = od.Id
            end
            local qName = od.Text
            if (not qName or qName == "") and qdb.QueryItemSingle then
                local okN, resName = pcall(qdb.QueryItemSingle, od.Id, "name")
                if okN and type(resName) == "string" and resName ~= "" then
                    qName = resName
                end
            end
            if (not qName or qName == "") and ns.Compat and ns.Compat.GetItemName then
                qName = ns.Compat.GetItemName(od.Id)
            end
            if lowTarget and type(qName) == "string" and string.lower(qName) == lowTarget then
                return od.Id
            end
        end
    end
    return fallbackId
end

local function resolveQuestItemID(questID, objIndex, itemName)
    if questID and questID > 0 then
        local qidMatch = queryQuestieObjectiveItem(questID, objIndex, itemName)
        if qidMatch and qidMatch > 0 then
            return qidMatch
        end
    end
    if itemName and itemName ~= "" then
        if ns.Compat and ns.Compat.ResolveItemIDByName then
            local id = ns.Compat.ResolveItemIDByName(itemName)
            if id and id > 0 then
                return id
            end
        end
        if ns.VendorItems and ns.VendorItems.GetVendorInfo then
            local vi = ns.VendorItems.GetVendorInfo(string.lower(itemName))
            if vi and vi.id and vi.id > 0 then
                return vi.id
            end
        end
    end
    return nil
end

local function getDisplayedQuestID()
    if QuestInfoFrame and QuestInfoFrame.questLog then
        if QuestMapFrame and QuestMapFrame.DetailsFrame and QuestMapFrame.DetailsFrame.IsShown and QuestMapFrame.DetailsFrame:IsShown() and QuestMapFrame.DetailsFrame.questID then
            local qid = QuestMapFrame.DetailsFrame.questID
            if type(qid) == "number" and qid > 0 then
                return qid
            end
        end
        if QuestLogPopupDetailFrame and QuestLogPopupDetailFrame.IsShown and QuestLogPopupDetailFrame:IsShown() and QuestLogPopupDetailFrame.questID then
            local qid = QuestLogPopupDetailFrame.questID
            if type(qid) == "number" and qid > 0 then
                return qid
            end
        end
        if C_QuestLog and C_QuestLog.GetSelectedQuest then
            local ok, qid = pcall(C_QuestLog.GetSelectedQuest)
            if ok and type(qid) == "number" and qid > 0 then
                return qid
            end
        end
        if GetQuestLogSelection and GetQuestLogTitle then
            local sel = GetQuestLogSelection()
            if sel and sel > 0 then
                local _, _, _, _, _, _, _, qid = GetQuestLogTitle(sel)
                if type(qid) == "number" and qid > 0 then
                    return qid
                end
            end
        end
    elseif GetQuestID then
        local qid = GetQuestID()
        if type(qid) == "number" and qid > 0 then
            return qid
        end
    end
    return nil
end

local function buildQuestNeedOptions(remaining, q, vInfo, craftSrc)
    local opts = {}
    if remaining <= 0 then
        return opts, nil
    end
    if vInfo and vInfo.price and vInfo.price > 0 then
        opts[#opts + 1] = { kind = "VENDOR", cost = vInfo.price * remaining, label = string.format("Vendor x%d (%s)", remaining, ns.FormatMoneyShort(vInfo.price * remaining, false)) }
    end
    if craftSrc and craftSrc.craftCost and craftSrc.craftCost > 0 then
        opts[#opts + 1] = { kind = "CRAFT", cost = craftSrc.craftCost * remaining, label = string.format("Craft x%d %s (%s)", remaining, shortProfTag(craftSrc.prof), ns.FormatMoneyShort(craftSrc.craftCost * remaining, false)) }
    end
    if q and q.p and q.p > 0 then
        opts[#opts + 1] = { kind = "AH", cost = q.p * remaining, label = string.format("Buy x%d AH (%s)", remaining, ns.FormatMoneyShort(q.p * remaining, false)) }
    end
    table.sort(opts, function(a, b) return a.cost < b.cost end)
    return opts, opts[1]
end

local function appendQuestNeedSummary(tooltip, itemID, have, need, house, q, vInfo, craftSrc, owned, includeHint)
    have = tonumber(have) or 0
    need = tonumber(need) or 1
    local remaining = math.max(0, need - have)

    tooltip:AddLine(" ")
    if remaining == 0 then
        addPair(tooltip, "Quest Objective", string.format("|cff26a69a%d/%d (Complete!)|r", have, need), 0.90, 0.78, 0.35)
    else
        addPair(tooltip, "Quest Objective", string.format("|cffffffff%d/%d|r |cff8b949e(need %d more)|r", have, need, remaining), 0.90, 0.78, 0.35)
        local onAlts = math.max(0, (owned or 0) - have)
        if onAlts > 0 then
            addPair(tooltip, "  On Alts / Bank", string.format("|cff71d5ff%d already on account|r", onAlts), 0.72, 0.75, 0.80)
        end
        local opts, best = buildQuestNeedOptions(remaining, q, vInfo, craftSrc)
        if best then
            addPair(tooltip, "  Cheapest (x" .. remaining .. ")", "|cff26a69a" .. best.label .. "|r", 0.72, 0.75, 0.80)
        end
        if #opts > 1 then
            local compParts = {}
            for k = 1, math.min(3, #opts) do
                compParts[#compParts + 1] = opts[k].label
            end
            tooltip:AddLine("  Options: " .. table.concat(compParts, "  |cff666666•|r  "), 0.75, 0.78, 0.82, true)
        end
    end

    if includeHint then
        local hintParts = { "Click: Open in AstralEdge" }
        if craftSrc and craftSrc.prof and craftSrc.prof ~= "Craft" then
            hintParts[#hintParts + 1] = "Right-Click: " .. craftSrc.prof
        end
        if ns.VendorItems and ns.VendorItems.lastHoveredVendor then
            hintParts[#hintParts + 1] = "Shift+Alt: Pin Vendor"
        end
        tooltip:AddLine(table.concat(hintParts, "  •  "), 0.00, 0.83, 0.67, true)
    end
end

local function collectQuestLineItemIDs(line)
    local ids = {}
    local seen = {}
    if not line then
        return ids
    end
    local function addId(id, nameFallback)
        if not id and nameFallback and ns.Compat and ns.Compat.ResolveItemIDByName then
            id = ns.Compat.ResolveItemIDByName(nameFallback)
        end
        if id and id > 0 and not seen[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end

    if line.mode == "objective" and line.Objective then
        local obj = line.Objective
        if obj.Type == "item" and obj.Id then
            addId(obj.Id)
        end
        if #ids == 0 and line.Quest and line.Quest.Id and QuestieLoader and QuestieLoader.ImportModule then
            local okQ, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
            if okQ and qdb and qdb.GetQuest then
                local okD, qData = pcall(qdb.GetQuest, line.Quest.Id)
                if okD and qData and qData.ObjectiveData and obj.NativeIndex then
                    local od = qData.ObjectiveData[obj.NativeIndex] or qData.ObjectiveData[obj.Index]
                    if od and od.Type == "item" and od.Id then
                        addId(od.Id)
                    end
                end
            end
        end
        if #ids == 0 and (obj.Type == "item" or obj.Type == "object" or obj.Description) then
            addId(nil, parseObjectiveItemName(obj.Description))
        end
    elseif line.mode == "quest" and line.Quest and (IsShiftKeyDown and IsShiftKeyDown()) then
        if line.Quest.Objectives then
            for i = 1, #line.Quest.Objectives do
                local obj = line.Quest.Objectives[i]
                if obj and not obj.Completed then
                    if obj.Type == "item" and obj.Id then
                        addId(obj.Id)
                    else
                        addId(nil, parseObjectiveItemName(obj.Description))
                    end
                end
            end
        end
        if #ids == 0 and line.Quest.Id and QuestieLoader and QuestieLoader.ImportModule then
            local okQ, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
            if okQ and qdb and qdb.GetQuest then
                local okD, qData = pcall(qdb.GetQuest, line.Quest.Id)
                if okD and qData and qData.ObjectiveData then
                    for i = 1, #qData.ObjectiveData do
                        local od = qData.ObjectiveData[i]
                        if od and od.Type == "item" and od.Id then
                            addId(od.Id)
                        end
                    end
                end
            end
        end
    end
    return ids
end

local function showQuestObjectiveTooltip(line)
    if not GameTooltip or not line or not line:IsShown() then
        return
    end
    if not ns.DB or not ns.DB.settings or not ns.DB.settings.showTooltips then
        return
    end
    local ids = collectQuestLineItemIDs(line)
    if #ids == 0 then
        return
    end

    local house = ns.HouseDetect and ns.HouseDetect.GetActiveHouse() or "H"
    local shiftHeld = (IsShiftKeyDown and IsShiftKeyDown()) == true
    local renderedCount = 0
    local primaryPinID = nil
    local primaryVendor = nil

    for i = 1, math.min(3, #ids) do
        local itemID = ids[i]
        local q = ns.DB.GetQuote(itemID, house) or ns.DB.GetQuote(itemID, "BW")
        local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo(nil, itemID) or nil
        local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(itemID) or nil
        local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(itemID, house) or nil
        local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(itemID) or 0

        if q or vInfo or closestV or craftSrc then
            if renderedCount == 0 then
                local screenW = (GetScreenWidth and GetScreenWidth()) or 1400
                local leftPos = line.GetLeft and line:GetLeft() or screenW
                local anchor = (leftPos and leftPos > (screenW * 0.5)) and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
                GameTooltip:SetOwner(line, anchor)
                GameTooltip:ClearLines()
            else
                GameTooltip:AddLine(" ")
            end
            renderedCount = renderedCount + 1

            local itemName = (ns.Compat and ns.Compat.GetItemName(itemID)) or ("Item #" .. tostring(itemID))
            GameTooltip:AddLine("|cff00d4aaAstralEdge:|r " .. itemName, 1, 1, 1)

            if q and q.p then
                local hLbl = (ns.FormatHouseTag and ns.FormatHouseTag(house, false, 11)) or (ns.HOUSE_SHORT[house] or house)
                addPair(GameTooltip, "  AH (" .. hLbl .. ")", ns.FormatMoney(q.p, true), 1, 0.82, 0)
            end
            if closestV then
                if not primaryPinID then
                    primaryPinID = itemID
                    primaryVendor = closestV
                end
                local dStr = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(closestV.yards, closestV.sameContinent)) or ""
                local dPart = (dStr ~= "") and (" • " .. dStr) or ""
                local pricePart = (vInfo and vInfo.price and vInfo.price > 0) and (ns.FormatMoneyShort(vInfo.price, true) .. " • ") or ""
                addPair(GameTooltip, "  Closest Vendor", string.format("%s%s (%s %.1f, %.1f%s)", pricePart, closestV.npcName, closestV.zoneName, closestV.x, closestV.y, dPart), 0.65, 0.85, 0.75, 0.90, 0.95, 0.92)
            elseif vInfo and vInfo.price and vInfo.price > 0 then
                addPair(GameTooltip, vInfo.limited and "  Buy at Vendor*" or "  Buy at Vendor", ns.FormatMoney(vInfo.price, true), 0.65, 0.85, 0.75)
            end
            if craftSrc then
                local cCost = craftSrc.craftCost and ns.FormatMoney(craftSrc.craftCost, true) or "?"
                local cWho = ""
                if craftSrc.crafter then
                    cWho = craftSrc.crafter.ready
                        and (" • |cff26a69a" .. craftSrc.crafter.char .. " Ready!|r")
                        or (" • |cfff0b90b" .. craftSrc.crafter.char .. " (+" .. (craftSrc.crafter.gap or 0) .. ")|r")
                end
                addPair(GameTooltip, "  Craft (" .. (craftSrc.prof or "Craft") .. ")", cCost .. cWho, 0.55, 0.88, 0.78)
                if shiftHeld and craftSrc.matsDetail and #craftSrc.matsDetail > 0 then
                    local matParts = {}
                    for m = 1, #craftSrc.matsDetail do
                        local md = craftSrc.matsDetail[m]
                        matParts[#matParts + 1] = string.format("%s x%d", md.name, md.qty)
                    end
                    GameTooltip:AddLine("    Mats: " .. table.concat(matParts, ", "), 0.75, 0.78, 0.82, true)
                end
            end
            if owned > 0 then
                addPair(GameTooltip, "  Owned on Account", tostring(owned), 0.72, 0.75, 0.80, 1, 1, 1)
            end

            if line.mode == "objective" and line.Objective and i == 1 then
                local need = tonumber(line.Objective.Needed)
                local have = tonumber(line.Objective.Collected)
                if not need or not have then
                    local _, pHave, pNeed = parseQuestObjectiveText(line.Objective.Description or "")
                    have = have or pHave
                    need = need or pNeed
                end
                if need and need > 1 then
                    local rem = math.max(0, need - (have or 0))
                    if rem > 1 then
                        local _, best = buildQuestNeedOptions(rem, q, vInfo, craftSrc)
                        if best then
                            addPair(GameTooltip, "  Need x" .. rem, "|cff26a69a" .. best.label .. "|r", 0.90, 0.78, 0.35)
                        end
                    end
                end
            end
        end
    end

    if renderedCount > 0 then
        if ns.VendorItems and primaryPinID then
            ns.VendorItems.lastHoveredItemID = primaryPinID
            ns.VendorItems.lastHoveredVendor = primaryVendor
            GameTooltip:AddLine("Press Shift+Alt to pin closest vendor on map", 0.00, 0.83, 0.67)
        elseif not shiftHeld then
            GameTooltip:AddLine("Hold Shift for details", 0.55, 0.62, 0.68)
        end
        GameTooltip:Show()
    end
end

local function showQuestInfoBtnTooltip(btn)
    if not GameTooltip or not btn or not btn._aeItemID then
        return
    end
    local itemID = btn._aeItemID
    local house = ns.HouseDetect and ns.HouseDetect.GetActiveHouse() or "H"
    local q = ns.DB.GetQuote(itemID, house) or ns.DB.GetQuote(itemID, "BW")
    local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo(nil, itemID) or nil
    local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(itemID, house) or nil
    local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(itemID) or 0

    lastStamp = 0
    GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
    local ok = pcall(GameTooltip.SetItemByID, GameTooltip, itemID)
    if not ok then
        GameTooltip:ClearLines()
        GameTooltip:AddLine((ns.Compat and ns.Compat.GetItemName(itemID)) or ("Item #" .. tostring(itemID)), 1, 1, 1)
    end
    appendQuestNeedSummary(GameTooltip, itemID, btn._aeHave or 0, btn._aeNeed or 1, house, q, vInfo, craftSrc, owned, true)
    GameTooltip:Show()
end

local function hideQuestInfoOverlays()
    hoveredQuestInfoBtn = nil
    for i = 1, #questInfoOverlays do
        questInfoOverlays[i]:Hide()
    end
end

local function getOrCreateQuestInfoOverlay(idx)
    local btn = questInfoOverlays[idx]
    if btn then
        return btn
    end
    btn = CreateFrame("Button", nil, QuestInfoObjectivesFrame)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local hl = btn:CreateTexture(nil, "BACKGROUND")
    hl:SetAllPoints()
    hl:SetColorTexture(0.94, 0.73, 0.04, 0.16)
    hl:Hide()
    btn.hl = hl

    local pill = CreateFrame("Frame", nil, btn)
    pill:SetHeight(14)
    local pbg = pill:CreateTexture(nil, "BACKGROUND")
    pbg:SetAllPoints()
    pbg:SetColorTexture(0.05, 0.08, 0.12, 0.90)
    pill.bg = pbg

    local function edge(pt1, pt2, w, h)
        local t = pill:CreateTexture(nil, "BORDER")
        t:SetColorTexture(0.00, 0.72, 0.58, 0.85)
        t:SetPoint(pt1)
        t:SetPoint(pt2)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
    end
    edge("TOPLEFT", "TOPRIGHT", nil, 1)
    edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    edge("TOPLEFT", "BOTTOMLEFT", 1, nil)
    edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)

    local ptxt = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ptxt:SetPoint("CENTER", 0, 0)
    ptxt:SetFont("Fonts\\FRIZQT__.TTF", 9, "")
    ptxt:SetTextColor(0.25, 0.95, 0.80)
    pill.txt = ptxt
    btn.pill = pill

    btn:SetScript("OnEnter", function(self)
        hoveredQuestInfoBtn = self
        if self.hl then self.hl:Show() end
        showQuestInfoBtnTooltip(self)
    end)
    btn:SetScript("OnLeave", function(self)
        if hoveredQuestInfoBtn == self then
            hoveredQuestInfoBtn = nil
        end
        if self.hl then self.hl:Hide() end
        if GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    btn:SetScript("OnClick", function(self, mouseBtn)
        if not self._aeItemID then
            return
        end
        if mouseBtn == "RightButton" and IsShiftKeyDown and IsShiftKeyDown() then
            if ns.VendorItems and ns.VendorItems.PinClosestVendor then
                ns.VendorItems.PinClosestVendor(self._aeItemID)
            end
            return
        end
        if mouseBtn == "RightButton" and self._aeCraftProf and self._aeCraftProf ~= "Craft" and ns.Terminal and ns.Terminal.OpenProf then
            ns.Terminal.OpenProf(self._aeCraftProf, "PROFIT")
            return
        end
        if ns.Terminal and ns.Terminal.Show then
            ns.Terminal.Show("Hot")
            if ns.Terminal.SelectItem then
                ns.Terminal.SelectItem(self._aeItemID)
            end
        end
    end)

    questInfoOverlays[idx] = btn
    return btn
end

local function updateQuestInfoOverlays()
    hideQuestInfoOverlays()
    if not ns.DB or not ns.DB.settings or not ns.DB.settings.showTooltips then
        return
    end
    if not QuestInfoObjectivesFrame or not QuestInfoObjectivesFrame:IsShown() or not QuestInfoObjectivesFrame.Objectives then
        return
    end

    local questID = getDisplayedQuestID()
    local house = ns.HouseDetect and ns.HouseDetect.GetActiveHouse() or "H"
    local objectives = QuestInfoObjectivesFrame.Objectives
    local usedIdx = 0

    for i = 1, #objectives do
        local fs = objectives[i]
        if fs and fs:IsShown() and fs.GetText then
            local itemName, have, need = parseQuestObjectiveText(fs:GetText())
            if itemName then
                local itemID = resolveQuestItemID(questID, i, itemName)
                if itemID and itemID > 0 then
                    local q = ns.DB.GetQuote(itemID, house) or ns.DB.GetQuote(itemID, "BW")
                    local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo(string.lower(itemName), itemID) or nil
                    local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(itemID) or nil
                    local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(itemID, house) or nil

                    if q or (vInfo and vInfo.price and vInfo.price > 0) or closestV or craftSrc then
                        usedIdx = usedIdx + 1
                        local btn = getOrCreateQuestInfoOverlay(usedIdx)
                        btn:SetParent(QuestInfoObjectivesFrame)
                        btn:SetFrameLevel((QuestInfoObjectivesFrame:GetFrameLevel() or 5) + 3)
                        btn:ClearAllPoints()
                        btn:SetPoint("TOPLEFT", fs, "TOPLEFT", -2, 2)
                        btn:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 2, -2)

                        btn._aeItemID = itemID
                        btn._aeHave = have
                        btn._aeNeed = need
                        btn._aeCraftProf = craftSrc and craftSrc.prof or nil

                        local tagParts = {}
                        if q and q.p then
                            tagParts[#tagParts + 1] = "AH"
                        end
                        if craftSrc then
                            tagParts[#tagParts + 1] = shortProfTag(craftSrc.prof)
                        elseif (vInfo and vInfo.price and vInfo.price > 0) or closestV then
                            tagParts[#tagParts + 1] = "Vend"
                        end
                        local fullTag = (#tagParts > 0) and table.concat(tagParts, "·") or "AE"
                        local textW = (fs.GetStringWidth and fs:GetStringWidth()) or 220
                        local boxW = (fs.GetWidth and fs:GetWidth()) or 250
                        local numLines = (fs.GetNumLines and fs:GetNumLines()) or 1
                        local fullPillW = math.max(28, (#fullTag * 6) + 10)

                        btn.pill:ClearAllPoints()
                        if numLines <= 1 and (boxW - textW) >= (fullPillW + 8) then
                            btn.pill.txt:SetText(fullTag)
                            btn.pill:SetWidth(fullPillW)
                            btn.pill:SetPoint("LEFT", fs, "TOPLEFT", math.ceil(textW) + 6, -((fs.GetFont and 6) or 6))
                        else
                            btn.pill.txt:SetText("AE")
                            btn.pill:SetWidth(20)
                            btn.pill:SetPoint("RIGHT", fs, "TOPLEFT", -3, -6)
                        end
                        btn.pill:Show()
                        if btn.hl then btn.hl:Hide() end
                        btn:Show()
                    end
                end
            end
        end
    end
end

local questInfoHooked = false
local function installQuestInfoHooks()
    if questInfoHooked then
        return
    end
    questInfoHooked = true
    if QuestInfo_Display and hooksecurefunc then
        hooksecurefunc("QuestInfo_Display", updateQuestInfoOverlays)
    end
    if QuestInfoObjectivesFrame and QuestInfoObjectivesFrame.HookScript then
        QuestInfoObjectivesFrame:HookScript("OnHide", hideQuestInfoOverlays)
    end
end

local function installQuestieTrackerHook()
    if not QuestieLoader or not QuestieLoader.ImportModule or not hooksecurefunc then
        return
    end
    local ok, trackerTip = pcall(QuestieLoader.ImportModule, QuestieLoader, "TrackerQuestTooltip")
    if not ok or not trackerTip or not trackerTip.Show or trackerTip._aeHooked then
        return
    end
    trackerTip._aeHooked = true
    hooksecurefunc(trackerTip, "Show", function(line)
        hoveredQuestLine = line
        showQuestObjectiveTooltip(line)
    end)
    if trackerTip.Hide then
        hooksecurefunc(trackerTip, "Hide", function(line)
            if line and hoveredQuestLine and line ~= hoveredQuestLine then
                return
            end
            hoveredQuestLine = nil
            if GameTooltip and GameTooltip:IsShown() and line and GameTooltip.GetOwner and GameTooltip:GetOwner() == line then
                GameTooltip:Hide()
            end
        end)
    end
end

local function isOwnerInProfessionsFrame(owner)
    local cur = owner
    for _ = 1, 8 do
        if not cur then
            return false
        end
        if cur == ProfessionsFrame then
            return true
        end
        cur = cur.GetParent and cur:GetParent() or nil
    end
    return false
end

local function getHoveredProfessionSchematicMats()
    if not ProfessionsFrame or not ProfessionsFrame:IsShown() or not C_TradeSkillUI or not C_TradeSkillUI.GetRecipeSchematic then
        return nil, nil
    end
    local owner = GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() or nil
    local recipeID = nil
    local hasExplicitRecipe = false
    if owner then
        local recInfo = owner.recipeInfo or (owner.GetRecipeInfo and owner:GetRecipeInfo()) or nil
        if not recInfo and owner.GetElementData then
            local okED, ed = pcall(owner.GetElementData, owner)
            if okED and ed and ed.data and ed.data.recipeInfo then
                recInfo = ed.data.recipeInfo
            end
        end
        recipeID = (recInfo and recInfo.recipeID) or owner.recipeID or nil
        if recipeID then
            hasExplicitRecipe = true
        end
    end
    if not recipeID and isOwnerInProfessionsFrame(owner) then
        local curInfo = ProfessionsFrame.CraftingPage
            and ProfessionsFrame.CraftingPage.SchematicForm
            and ProfessionsFrame.CraftingPage.SchematicForm.currentRecipeInfo
        recipeID = curInfo and curInfo.recipeID or nil
    end
    if not recipeID then
        return nil, nil
    end
    local okS, schem = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not okS or not schem or not schem.reagentSlotSchematics then
        return nil, nil
    end
    if not hasExplicitRecipe and GameTooltip and GameTooltip.GetItem then
        local _, tipLink = GameTooltip:GetItem()
        local tipID = tipLink and ns.Compat and ns.Compat.GetItemIDFromLink and ns.Compat.GetItemIDFromLink(tipLink) or nil
        if tipID and schem.outputItemID and tipID ~= schem.outputItemID then
            return nil, nil
        end
    end
    local mats = {}
    for s = 1, #schem.reagentSlotSchematics do
        local slot = schem.reagentSlotSchematics[s]
        if slot and slot.required ~= false and slot.reagents and slot.reagents[1] and slot.reagents[1].itemID then
            local rid = slot.reagents[1].itemID
            local rName = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(rid)) or nil
            mats[#mats + 1] = {
                itemID = rid,
                name = rName,
                qty = math.max(1, slot.quantityRequired or 1),
            }
        end
    end
    if #mats == 0 then
        return nil, nil
    end
    local label = schem.name or (schem.outputItemID and ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(schem.outputItemID)) or nil
    return mats, label
end

local function resolveActiveHover(nowG)
    if ns.TooltipHover and (ns.TooltipHover.itemID or ns.TooltipHover.mats) then
        return ns.TooltipHover
    end
    if lastValidHover then
        if (nowG - (lastValidHover.ts or 0)) <= 5.0 then
            return lastValidHover
        end
        if GameTooltip and GameTooltip.GetItem then
            local _, gLink = GameTooltip:GetItem()
            local gID = gLink and ns.Compat and ns.Compat.GetItemIDFromLink and ns.Compat.GetItemIDFromLink(gLink) or nil
            if gID and gID == lastValidHover.itemID then
                return lastValidHover
            end
        end
    end
    return nil
end

local modEv = CreateFrame("Frame")
modEv:RegisterEvent("MODIFIER_STATE_CHANGED")
modEv:RegisterEvent("PLAYER_LOGIN")
modEv:SetScript("OnEvent", function(_, event, key)
    if event == "PLAYER_LOGIN" then
        installQuestInfoHooks()
        if C_Timer and C_Timer.After then
            C_Timer.After(1.0, installQuestieTrackerHook)
        else
            installQuestieTrackerHook()
        end
        return
    end
    if IsControlKeyDown and IsControlKeyDown() and IsAltKeyDown and IsAltKeyDown() and not (IsShiftKeyDown and IsShiftKeyDown()) then
        hideRecipeOutputPreview()
        local tipVisible = (GameTooltip and GameTooltip:IsShown()) or (ItemRefTooltip and ItemRefTooltip:IsShown())
        local nowG = GetTime and GetTime() or 0
        local h = resolveActiveHover(nowG)
        if tipVisible and h and h.itemID and h.itemID > 0 and h.canBuy ~= false and (nowG - lastShopAddTs) >= 0.6 and ns.Shopping and ns.Shopping.QuickAdd then
            lastShopAddTs = nowG
            ns.Shopping.QuickAdd(h.itemID, { name = h.name, link = h.link, suffix = h.suffix })
        end
        return
    end
    if IsControlKeyDown and IsControlKeyDown() and IsShiftKeyDown and IsShiftKeyDown() and not (IsAltKeyDown and IsAltKeyDown()) then
        hideRecipeOutputPreview()
        local tipVisible = (GameTooltip and GameTooltip:IsShown()) or (ItemRefTooltip and ItemRefTooltip:IsShown())
        local nowG = GetTime and GetTime() or 0
        if tipVisible and (nowG - lastShopAddTs) >= 0.6 and ns.Shopping and ns.Shopping.QuickAddMats then
            local h = resolveActiveHover(nowG)
            local mats = h and h.mats or nil
            local label = h and (h.matsLabel or h.name) or nil
            if (not mats or #mats == 0) and h and h.itemID and h.itemID > 0 and ns.Shopping.GetCraftMatsForItem then
                mats = ns.Shopping.GetCraftMatsForItem(h.itemID)
            end
            if not mats or #mats == 0 then
                local pMats, pLabel = getHoveredProfessionSchematicMats()
                if pMats and #pMats > 0 then
                    mats = pMats
                    label = pLabel or label
                end
            end
            if mats and #mats > 0 then
                lastShopAddTs = nowG
                ns.Shopping.QuickAddMats(mats, label)
            end
        end
        return
    end
    if IsShiftKeyDown and IsShiftKeyDown() and IsAltKeyDown and IsAltKeyDown() then
        hideRecipeOutputPreview()
        local ownerVisible = (GameTooltip and GameTooltip:IsShown())
            or (hoveredQuestLine and hoveredQuestLine:IsMouseOver())
            or (hoveredQuestInfoBtn and hoveredQuestInfoBtn:IsMouseOver())
        local nowG = GetTime and GetTime() or 0
        if ownerVisible and ns.VendorItems and ns.VendorItems.lastHoveredItemID and (nowG - lastPinKeyTs) >= 0.6 then
            lastPinKeyTs = nowG
            ns.VendorItems.PinClosestVendor(ns.VendorItems.lastHoveredItemID)
        end
        return
    end
    if key == "LSHIFT" or key == "RSHIFT" then
        if hoveredQuestInfoBtn and hoveredQuestInfoBtn:IsMouseOver() then
            showQuestInfoBtnTooltip(hoveredQuestInfoBtn)
        elseif hoveredQuestLine and hoveredQuestLine:IsMouseOver() then
            showQuestObjectiveTooltip(hoveredQuestLine)
        elseif GameTooltip and GameTooltip:IsShown() and lastTooltip == GameTooltip and lastItemID then
            local _, liveLink = GameTooltip.GetItem and GameTooltip:GetItem()
            local owner = GameTooltip.GetOwner and GameTooltip:GetOwner()
            local ownerItemID = (owner and owner._data and owner._data.itemID) or nil
            if not liveLink and not ownerItemID then
                return
            end
            GameTooltip._aeAppended = false
            GameTooltip._aeLastData = nil
            if owner and owner.IsVisible and owner:IsVisible() and owner.IsMouseOver and owner:IsMouseOver() then
                if type(owner.UpdateTooltip) == "function" then
                    pcall(owner.UpdateTooltip, owner)
                    return
                end
                local onEnter = owner.GetScript and owner:GetScript("OnEnter")
                if onEnter then
                    pcall(onEnter, owner)
                    return
                end
            end
            if liveLink then
                pcall(GameTooltip.SetHyperlink, GameTooltip, liveLink)
                GameTooltip:Show()
            end
        end
    elseif key == "LALT" or key == "RALT" then
        if lastRecipeTooltip and lastRecipeTooltip:IsShown() and (lastRecipeOutputID or lastRecipeOutputName) then
            updateRecipeOutputPreview(lastRecipeTooltip, lastRecipeOutputID, lastRecipeOutputName)
        else
            hideRecipeOutputPreview()
        end
    elseif hoveredQuestInfoBtn and hoveredQuestInfoBtn:IsMouseOver() then
        showQuestInfoBtnTooltip(hoveredQuestInfoBtn)
    elseif hoveredQuestLine and hoveredQuestLine:IsMouseOver() then
        showQuestObjectiveTooltip(hoveredQuestLine)
    end
end)

ns.On("DB_READY", function()
    ns.Compat.RegisterTooltipHook(onItemTooltip)
    installQuestInfoHooks()
end)
