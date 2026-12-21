local _, ns = ...

local Compat = {}
ns.Compat = Compat

local itemNameCache = {}
local itemNameToID = nil
local vendorSellChecked = {}
local pendingItemLoads = {}
local itemLoadNotifyPending = false

local function ensureNameIndex()
    if itemNameToID then
        return itemNameToID
    end
    itemNameToID = {}
    if ns.DemandCatalog and ns.DemandCatalog.ITEMS then
        for id, meta in pairs(ns.DemandCatalog.ITEMS) do
            if meta.name and meta.name ~= "" then
                itemNameToID[string.lower(meta.name)] = id
            end
        end
    end
    for id, cachedName in pairs(itemNameCache) do
        if type(cachedName) == "string" and cachedName ~= "" then
            itemNameToID[string.lower(cachedName)] = id
        end
    end
    if ns.DB and ns.DB.raw and ns.DB.raw.itemNames then
        for id, dbName in pairs(ns.DB.raw.itemNames) do
            if type(dbName) == "string" and dbName ~= "" then
                itemNameToID[string.lower(dbName)] = id
            end
        end
    end
    return itemNameToID
end

function Compat.GetContainerNumSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    elseif GetContainerNumSlots then
        return GetContainerNumSlots(bag) or 0
    end
    return 0
end

function Compat.GetContainerItemInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if not info then
            return nil, 0, nil, nil
        end
        return info.itemID, info.stackCount or 1, info.hyperlink, info.isBound == true
    elseif GetContainerItemInfo then
        local _, count, _, _, _, _, link, _, _, itemID, isBound = GetContainerItemInfo(bag, slot)
        if not itemID and link then
            itemID = tonumber(string.match(link, "item:(%d+)"))
        end
        return itemID, count or 0, link, isBound == true
    end
    return nil, 0, nil, nil
end

function Compat.FindItemBagSlot(itemID, targetSuffix, targetName)
    if not itemID then
        return nil, nil, 0
    end
    local hasNumSfx = (type(targetSuffix) == "number" and targetSuffix ~= 0)
    local strSfx = (type(targetSuffix) == "string" and targetSuffix ~= "") and string.lower(string.gsub(targetSuffix, "^n:", "")) or nil
    local checkSellValid = (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH()
        and ItemLocation and C_AuctionHouse and C_AuctionHouse.IsSellItemValid) and true or false
    local firstBag, firstSlot
    local totalCount = 0

    for bag = 0, 4 do
        local slots = Compat.GetContainerNumSlots(bag)
        for slot = 1, slots do
            local id, count, link, isBound = Compat.GetContainerItemInfo(bag, slot)
            if id == itemID and count > 0 and not isBound then
                local matches = true
                if hasNumSfx or strSfx then
                    local linkName = Compat.ExtractItemNameFromLink(link, true)
                    if hasNumSfx then
                        local slotSfx = Compat.GetItemSuffixFromLink(link)
                        if slotSfx ~= targetSuffix then
                            matches = (slotSfx == 0 and targetName and targetName ~= "" and linkName == targetName) or false
                        end
                    elseif strSfx then
                        if targetName and targetName ~= "" and linkName == targetName then
                            matches = true
                        elseif linkName then
                            local low = string.lower(linkName)
                            matches = (string.sub(low, -#strSfx) == strSfx)
                        else
                            matches = false
                        end
                    end
                end
                if matches and checkSellValid then
                    local loc = ItemLocation:CreateFromBagAndSlot(bag, slot)
                    if loc then
                        local okV, isValid = pcall(C_AuctionHouse.IsSellItemValid, loc, false)
                        if okV and isValid == false then
                            matches = false
                        end
                    end
                end
                if matches then
                    if not firstBag then
                        firstBag = bag
                        firstSlot = slot
                    end
                    totalCount = totalCount + count
                end
            end
        end
    end
    return firstBag, firstSlot, totalCount
end

function Compat.GetItemInfo(idOrLink)
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(idOrLink)
    elseif GetItemInfo then
        return GetItemInfo(idOrLink)
    end
    return nil
end

function Compat.GetVendorSell(itemID)
    if not itemID then
        return 0
    end
    if ns.DB and ns.DB.raw and ns.DB.raw.vendorSell and ns.DB.raw.vendorSell[itemID] then
        return ns.DB.raw.vendorSell[itemID]
    end
    if vendorSellChecked[itemID] then
        return 0
    end
    vendorSellChecked[itemID] = true
    local _, _, _, _, _, _, _, _, _, _, vSell = Compat.GetItemInfo(itemID)
    if vSell and vSell > 0 then
        if ns.DB and ns.DB.raw then
            ns.DB.raw.vendorSell = ns.DB.raw.vendorSell or {}
            ns.DB.raw.vendorSell[itemID] = vSell
        end
        return vSell
    end
    return 0
end

function Compat.RequestItemLoad(itemID)
    if not itemID or pendingItemLoads[itemID] then
        return
    end
    pendingItemLoads[itemID] = true
    if C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
end

function Compat.CacheItemName(itemID, name)
    if not itemID or type(name) ~= "string" or name == "" or string.find(name, "^Item #") then
        return
    end
    if ns.DB and ns.DB.raw then
        ns.DB.raw.itemNames = ns.DB.raw.itemNames or {}
        ns.DB.raw.itemNames[itemID] = name
    else
        itemNameCache[itemID] = name
    end
    if itemNameToID then
        itemNameToID[string.lower(name)] = itemID
    end
end

function Compat.ExtractItemNameFromLink(link, skipCache)
    if type(link) ~= "string" or link == "" then
        return nil
    end
    local name = string.match(link, "%[(.-)%]")
    if not name or name == "" or string.find(name, "^Item #") then
        return nil
    end
    local id = Compat.GetItemIDFromLink and Compat.GetItemIDFromLink(link)
    local sfx = Compat.GetItemSuffixFromLink and Compat.GetItemSuffixFromLink(link) or 0
    if id and not skipCache and sfx == 0 then
        Compat.CacheItemName(id, name)
    end
    return name
end

function Compat.GetBaseItemName(itemID)
    if not itemID then
        return nil
    end
    local name = Compat.GetItemInfo(itemID)
    if name and name ~= "" and not string.find(name, "^Item #") then
        return name
    end
    if C_Item and C_Item.GetItemNameByID then
        name = C_Item.GetItemNameByID(itemID)
        if name and name ~= "" and not string.find(name, "^Item #") then
            return name
        end
    end
    local cat = ns.DemandCatalog and ns.DemandCatalog.ITEMS and ns.DemandCatalog.ITEMS[itemID]
    if cat and cat.name and cat.name ~= "" then
        return cat.name
    end
    if QuestieLoader and QuestieLoader.ImportModule then
        local okQ, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
        if okQ and qdb and qdb.QueryItemSingle then
            local okN, qName = pcall(qdb.QueryItemSingle, itemID, "name")
            if okN and type(qName) == "string" and qName ~= "" and not string.find(qName, "^Item #") then
                return qName
            end
        end
    end
    return nil
end

function Compat.GetItemName(itemID, fallbackLink)
    if not itemID then
        return nil
    end
    if ns.DB and ns.DB.raw and ns.DB.raw.itemNames and ns.DB.raw.itemNames[itemID] then
        local dbName = ns.DB.raw.itemNames[itemID]
        if type(dbName) == "string" and dbName ~= "" and not string.find(dbName, "^Item #") then
            return dbName
        end
    end
    local cached = itemNameCache[itemID]
    if cached then
        return cached
    end
    if fallbackLink then
        local linkName = Compat.ExtractItemNameFromLink(fallbackLink)
        if linkName then
            return linkName
        end
    end
    local cat = ns.DemandCatalog and ns.DemandCatalog.ITEMS and ns.DemandCatalog.ITEMS[itemID]
    if cat and cat.name then
        itemNameCache[itemID] = cat.name
        return cat.name
    end
    local name = Compat.GetItemInfo(itemID)
    if name then
        Compat.CacheItemName(itemID, name)
        return name
    end
    if C_Item and C_Item.GetItemNameByID then
        name = C_Item.GetItemNameByID(itemID)
        if name then
            Compat.CacheItemName(itemID, name)
            return name
        end
    end
    Compat.RequestItemLoad(itemID)
    if QuestieLoader and QuestieLoader.ImportModule then
        local okQ, qdb = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
        if okQ and qdb and qdb.QueryItemSingle then
            local okN, qName = pcall(qdb.QueryItemSingle, itemID, "name")
            if okN and type(qName) == "string" and qName ~= "" and not string.find(qName, "^Item #") then
                Compat.CacheItemName(itemID, qName)
                return qName
            end
        end
    end
    return "Item #" .. tostring(itemID)
end

function Compat.ResolveItemIDByName(name)
    if not name or name == "" then
        return nil
    end
    local low = string.lower(name)
    local idx = ensureNameIndex()
    local hit = idx[low]
    if hit then
        return hit
    end
    if ns.VendorItems then
        local v = ns.VendorItems.GetVendorInfo(low, nil)
        if v and v.id and v.id > 0 then
            idx[low] = v.id
            return v.id
        end
    end
    local _, link = Compat.GetItemInfo(name)
    if link then
        local id = Compat.GetItemIDFromLink(link)
        if id then
            Compat.CacheItemName(id, name)
            return id
        end
    end
    return nil
end

function Compat.GetItemIDFromLink(link)
    if not link then
        return nil
    end
    local id = string.match(link, "item:(%d+)")
    return id and tonumber(id) or nil
end

function Compat.GetItemSuffixFromLink(link)
    if type(link) ~= "string" or link == "" then
        return 0
    end
    local sfx = string.match(link, "item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:|]+)")
    return (sfx and tonumber(sfx)) or 0
end

function Compat.ExtractSuffixKeyFromName(itemID, fullName)
    if not itemID or type(fullName) ~= "string" or fullName == "" then
        return nil
    end
    local baseName = Compat.GetBaseItemName(itemID)
    if baseName and baseName ~= "" and #fullName > #baseName + 1 then
        if string.sub(fullName, 1, #baseName + 1) == (baseName .. " ") then
            local tail = string.sub(fullName, #baseName + 2)
            if tail and tail ~= "" then
                return "n:" .. string.lower(tail)
            end
        end
    elseif (not baseName or baseName == "") and ns.DB and ns.DB.IsSuffixedItem and ns.DB.IsSuffixedItem(itemID) then
        local tail = string.match(string.lower(fullName), "%s+(of%s+.+)$")
        if tail and tail ~= "" then
            return "n:" .. tail
        end
    end
    return nil
end

function Compat.GetItemIcon(itemID)
    if C_Item and C_Item.GetItemIconByID then
        return C_Item.GetItemIconByID(itemID)
    elseif GetItemIcon then
        return GetItemIcon(itemID)
    end
    return 134400 -- question mark icon
end

function Compat.GetItemQualityColor(quality)
    if quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] then
        local c = ITEM_QUALITY_COLORS[quality]
        return c.r, c.g, c.b
    end
    return 0.90, 0.93, 0.95
end

function Compat.IsModernAH()
    return C_AuctionHouse ~= nil and C_AuctionHouse.SendBrowseQuery ~= nil
end

function Compat.MakeItemKey(itemID, itemLevel, itemSuffix)
    local ilv = (type(itemLevel) == "number") and itemLevel or 0
    local sfx = (type(itemSuffix) == "number") and itemSuffix or 0
    if C_AuctionHouse and C_AuctionHouse.MakeItemKey then
        return C_AuctionHouse.MakeItemKey(itemID, ilv, sfx)
    end
    return { itemID = itemID, itemLevel = ilv, itemSuffix = sfx, battlePetSpeciesID = 0 }
end

local function getTooltipTitle(tt)
    if not tt or not tt.GetName then
        return nil
    end
    local okN, tName = pcall(tt.GetName, tt)
    if not okN or not tName then
        return nil
    end
    local fs = _G and _G[tName .. "TextLeft1"]
    if fs and fs.GetText then
        local okT, txt = pcall(fs.GetText, fs)
        if okT and type(txt) == "string" and txt ~= "" then
            return txt
        end
    end
    return nil
end

function Compat.SetTooltipItem(tooltip, itemID, house, explicitLink, explicitSuffix, explicitIlvl, explicitName)
    if not tooltip or not itemID then
        return false
    end
    local lnk = explicitLink
    local sfx = explicitSuffix or 0
    local ilv = explicitIlvl or 0
    if lnk and lnk ~= "" and sfx == 0 and Compat.GetItemSuffixFromLink then
        sfx = Compat.GetItemSuffixFromLink(lnk)
    end
    local targetLow = (type(explicitName) == "string" and explicitName ~= "") and string.lower(explicitName) or nil
    if (not lnk or lnk == "") and ns.Scanner and ns.Scanner.GetOrderBook then
        local book = ns.Scanner.GetOrderBook(itemID)
        if book and book.asks then
            for i = 1, #book.asks do
                local a = book.asks[i]
                if a and a.itemLink and a.itemLink ~= "" then
                    local matchSfx = (sfx and sfx ~= 0 and a.itemSuffix == sfx)
                    local matchNm = false
                    if not matchSfx and targetLow and Compat.ExtractItemNameFromLink then
                        local lName = Compat.ExtractItemNameFromLink(a.itemLink, true)
                        if lName and string.lower(lName) == targetLow then
                            matchNm = true
                        end
                    end
                    if matchSfx or matchNm then
                        lnk = a.itemLink
                        if ilv == 0 and a.itemLevel and a.itemLevel > 0 then
                            ilv = a.itemLevel
                        end
                        if (type(sfx) ~= "number" or sfx == 0) and type(a.itemSuffix) == "number" and a.itemSuffix ~= 0 then
                            sfx = a.itemSuffix
                        end
                        break
                    end
                end
            end
        end
    end
    if not lnk or lnk == "" then
        if ((sfx and sfx ~= 0 and sfx ~= "") or targetLow) and ns.DB then
            local houses = {}
            if house and house ~= "" and house ~= "BEST" then
                houses[#houses + 1] = house
            end
            for _, hCode in ipairs({ "H", "BW", "A" }) do
                if hCode ~= house then
                    houses[#houses + 1] = hCode
                end
            end
            for i = 1, #houses do
                local h = houses[i]
                if ns.DB.GetSuffixQuote then
                    local q = ns.DB.GetSuffixQuote(itemID, h, sfx, explicitName)
                    if q then
                        if (not lnk or lnk == "") and q.lnk and q.lnk ~= "" then
                            lnk = q.lnk
                        end
                        if ilv == 0 and q.ilv and q.ilv > 0 then
                            ilv = q.ilv
                        end
                    end
                end
                if ns.DB.GetQuote then
                    local q2 = ns.DB.GetQuote(itemID, h)
                    if q2 and q2.bySfx then
                        for k, rec in pairs(q2.bySfx) do
                            if type(rec) == "table" then
                                local matchK = (sfx ~= 0 and k == sfx) or (targetLow and rec.nm and string.lower(rec.nm) == targetLow)
                                if matchK then
                                    if (not lnk or lnk == "") and rec.lnk and rec.lnk ~= "" then
                                        lnk = rec.lnk
                                    end
                                    if ilv == 0 and rec.ilv and rec.ilv > 0 then
                                        ilv = rec.ilv
                                    end
                                    if (type(sfx) ~= "number" or sfx == 0) and type(k) == "number" and k ~= 0 then
                                        sfx = k
                                    end
                                end
                            end
                        end
                    end
                end
                if lnk and lnk ~= "" and type(sfx) == "number" and sfx ~= 0 then
                    break
                end
            end
        elseif ns.DB and ns.DB.GetItemDisplayMeta then
            local dbLnk, dbSfx, dbIlv = ns.DB.GetItemDisplayMeta(itemID, house)
            lnk = dbLnk
            sfx = dbSfx or 0
            ilv = dbIlv or 0
        end
    end

    tooltip._aeRequestedItemID = itemID
    tooltip._aeRequestedSuffix = (sfx and sfx ~= 0 and sfx ~= "") and sfx or nil
    tooltip._aeRequestedName = (explicitName and explicitName ~= "") and explicitName or nil

    local function hasLines()
        return tooltip.NumLines and (tooltip:NumLines() or 0) > 0
    end

    local ok = false
    local usedRealLink = false
    if lnk and lnk ~= "" and tooltip.SetHyperlink then
        ok = pcall(tooltip.SetHyperlink, tooltip, lnk) and hasLines()
        if ok then
            usedRealLink = true
        end
    end
    if not ok and type(sfx) == "number" and sfx ~= 0 then
        if C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
            pcall(C_AuctionHouse.GetItemKeyInfo, Compat.MakeItemKey(itemID, ilv or 0, sfx))
        end
        if targetLow and tooltip.SetHyperlink then
            local candidates = { sfx }
            local neg = -math.abs(sfx)
            if neg ~= sfx then
                candidates[2] = neg
            end
            for i = 1, #candidates do
                if tooltip.ClearLines then
                    pcall(tooltip.ClearLines, tooltip)
                end
                local sOk = pcall(tooltip.SetHyperlink, tooltip, string.format("item:%d:0:0:0:0:0:%d", itemID, candidates[i]))
                if sOk and hasLines() then
                    local ttTitle = getTooltipTitle(tooltip)
                    if ttTitle and string.lower(ttTitle) == targetLow then
                        ok = true
                        usedRealLink = true
                        break
                    end
                end
            end
            if not ok and tooltip.ClearLines then
                pcall(tooltip.ClearLines, tooltip)
            end
        end
        if not ok and tooltip.SetItemKey then
            ok = pcall(tooltip.SetItemKey, tooltip, itemID, ilv or 0, sfx) and hasLines()
        end
        if not ok and not targetLow and tooltip.SetHyperlink then
            ok = pcall(tooltip.SetHyperlink, tooltip, string.format("item:%d:0:0:0:0:0:%d", itemID, sfx)) and hasLines()
        end
    end
    if not ok and tooltip.SetItemByID then
        ok = pcall(tooltip.SetItemByID, tooltip, itemID)
    end
    if ok and not usedRealLink and explicitName and explicitName ~= "" and tooltip.AddLine then
        local ttTitle = getTooltipTitle(tooltip)
        if not ttTitle or #ttTitle < #explicitName then
            pcall(tooltip.AddLine, tooltip, "Variant: " .. explicitName .. " (click row for live stats)", 0.65, 0.72, 0.80, true)
        end
    end
    return ok
end

function Compat.GetNumQuestLogEntries()
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries then
        local n = C_QuestLog.GetNumQuestLogEntries() or 0
        if n > 0 then
            return n
        end
    end
    if GetNumQuestLogEntries then
        return GetNumQuestLogEntries() or 0
    end
    return 0
end

function Compat.GetQuestInfoAt(index)
    if C_QuestLog and C_QuestLog.GetInfo then
        local info = C_QuestLog.GetInfo(index)
        if info and info.title then
            return info.title, info.questID, info.isHeader, info.level
        end
    end
    if GetQuestLogTitle then
        local title, level, _, isHeader, _, _, _, questID = GetQuestLogTitle(index)
        return title, questID, isHeader, level
    end
    return nil
end

function Compat.GetQuestObjectives(questID, index)
    if C_QuestLog and C_QuestLog.GetQuestObjectives and questID and questID > 0 then
        local res = C_QuestLog.GetQuestObjectives(questID)
        if res and #res > 0 then
            return res
        end
    end
    if GetQuestObjectives and questID and questID > 0 then
        local res = GetQuestObjectives(questID)
        if res and #res > 0 then
            return res
        end
    end
    if GetNumQuestLeaderBoards and GetQuestLogLeaderBoard and index then
        local out = {}
        local n = GetNumQuestLeaderBoards(index) or 0
        for i = 1, n do
            local text, objType, finished = GetQuestLogLeaderBoard(i, index)
            if text then
                out[#out + 1] = { text = text, type = objType, finished = finished }
            end
        end
        return out
    end
    return {}
end

function Compat.RegisterTooltipHook(fn)
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if not tooltip then
                return
            end
            local itemID = data and data.id
            if not itemID and tooltip.GetItem then
                local _, link = tooltip:GetItem()
                itemID = Compat.GetItemIDFromLink(link)
            end
            if itemID then
                fn(tooltip, itemID, data)
            end
        end)
        return
    end

    local function legacyHook(tooltip)
        if not tooltip or not tooltip.GetItem then
            return
        end
        local _, link = tooltip:GetItem()
        local itemID = Compat.GetItemIDFromLink(link)
        if itemID then
            fn(tooltip, itemID, nil)
        end
    end

    if GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetItem", legacyHook)
    end
    if ItemRefTooltip and ItemRefTooltip.HookScript then
        ItemRefTooltip:HookScript("OnTooltipSetItem", legacyHook)
    end
end

if ns.On then
    ns.On("DB_READY", function()
        itemNameToID = nil
    end)
end

if CreateFrame then
    local itemEv = CreateFrame("Frame")
    pcall(itemEv.RegisterEvent, itemEv, "GET_ITEM_INFO_RECEIVED")
    pcall(itemEv.RegisterEvent, itemEv, "ITEM_DATA_LOAD_RESULT")
    itemEv:SetScript("OnEvent", function(_, _, itemID, success)
        if itemID then
            vendorSellChecked[itemID] = nil
        end
        if not itemID or not success or not pendingItemLoads[itemID] then
            return
        end
        pendingItemLoads[itemID] = nil
        local resolved = Compat.GetItemInfo(itemID)
        if not resolved and C_Item and C_Item.GetItemNameByID then
            resolved = C_Item.GetItemNameByID(itemID)
        end
        if resolved then
            Compat.CacheItemName(itemID, resolved)
        end
        if not itemLoadNotifyPending and ns.Emit then
            itemLoadNotifyPending = true
            local function notify()
                itemLoadNotifyPending = false
                if ns.Emit then
                    ns.Emit("ITEM_INFO_LOADED")
                end
            end
            if C_Timer and C_Timer.After then
                C_Timer.After(0.40, notify)
            else
                notify()
            end
        end
    end)
end
