local _, ns = ...

local Inventory = {}
ns.Inventory = Inventory

local bagTimer = nil
local bankOpen = false
local lastOwnedQueryAt = 0

local function getPlayerBagIndices()
    local list = { 0, 1, 2, 3, 4 }
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag ~= nil then
        local rb = Enum.BagIndex.ReagentBag
        local found = false
        for i = 1, #list do
            if list[i] == rb then
                found = true
                break
            end
        end
        if not found then
            list[#list + 1] = rb
        end
    end
    return list
end

local function getBankBagIndices()
    if Enum and Enum.BagIndex and Enum.BagIndex.CharacterBankTab_1 ~= nil then
        local list = {}
        local reagentBag = Enum.BagIndex.ReagentBag
        for i = 1, 12 do
            local idx = Enum.BagIndex["CharacterBankTab_" .. i]
            if idx ~= nil and idx ~= reagentBag then
                list[#list + 1] = idx
            end
        end
        if #list > 0 then
            return list
        end
    end
    return { -1, 5, 6, 7, 8, 9, 10, 11 }
end

function Inventory.ScanBags()
    local char = ns.DB.GetCharRecord()
    local bags = {}
    local boundBags = {}
    char.itemLinks = char.itemLinks or {}
    local bagIndices = getPlayerBagIndices()
    for bIdx = 1, #bagIndices do
        local bag = bagIndices[bIdx]
        local slots = ns.Compat.GetContainerNumSlots(bag)
        for slot = 1, slots do
            local itemID, count, link, isBound = ns.Compat.GetContainerItemInfo(bag, slot)
            if itemID and count and count > 0 then
                bags[itemID] = (bags[itemID] or 0) + count
                if isBound then
                    boundBags[itemID] = (boundBags[itemID] or 0) + count
                end
                if link then
                    if not char.itemLinks[itemID] then
                        char.itemLinks[itemID] = link
                    end
                    if ns.Compat and ns.Compat.ExtractItemNameFromLink then
                        ns.Compat.ExtractItemNameFromLink(link)
                    end
                    local name = ns.Compat.GetItemInfo(link)
                    if name then
                        ns.Compat.CacheItemName(itemID, name)
                    end
                end
            end
        end
    end
    char.bags = bags
    char.boundBags = boundBags
    char.money = GetMoney and GetMoney() or char.money or 0
    char.faction = UnitFactionGroup and UnitFactionGroup("player") or char.faction
    char.class = (UnitClass and select(2, UnitClass("player"))) or char.class
    char.marketKey = ns.DB.GetMarketKey()
    char.updated = ns.GetNow()
    ns.Emit("INVENTORY_UPDATED")
end

function Inventory.ScanBank()
    if not bankOpen then
        return
    end
    local char = ns.DB.GetCharRecord()
    local bank = {}
    local boundBank = {}
    char.itemLinks = char.itemLinks or {}
    local bankIndices = getBankBagIndices()

    for bIdx = 1, #bankIndices do
        local bag = bankIndices[bIdx]
        local slots = ns.Compat.GetContainerNumSlots(bag)
        for slot = 1, slots do
            local itemID, count, link, isBound = ns.Compat.GetContainerItemInfo(bag, slot)
            if itemID and count and count > 0 then
                bank[itemID] = (bank[itemID] or 0) + count
                if isBound then
                    boundBank[itemID] = (boundBank[itemID] or 0) + count
                end
                if link then
                    if not char.itemLinks[itemID] then
                        char.itemLinks[itemID] = link
                    end
                    if ns.Compat and ns.Compat.ExtractItemNameFromLink then
                        ns.Compat.ExtractItemNameFromLink(link)
                    end
                end
            end
        end
    end

    char.bank = bank
    char.boundBank = boundBank
    char.class = (UnitClass and select(2, UnitClass("player"))) or char.class
    char.marketKey = ns.DB.GetMarketKey()
    char.updated = ns.GetNow()
    ns.Emit("INVENTORY_UPDATED")
end

function Inventory.ScanMail()
    local char = ns.DB.GetCharRecord()
    local mail = {}
    local mailMoney = 0
    local mailPendingMoney = 0
    local mailPendingList = {}
    local now = ns.GetNow()
    local numItems = GetInboxNumItems and GetInboxNumItems() or 0
    for i = 1, numItems do
        local _, _, _, subject, money, codAmount, _, hasItem = GetInboxHeaderInfo(i)
        if money and money > 0 and (not codAmount or codAmount == 0) then
            mailMoney = mailMoney + money
        end
        if GetInboxInvoiceInfo then
            local invType, itemName, _, bid, buyout, deposit, consignment = GetInboxInvoiceInfo(i)
            if invType == "seller_temp_invoice" then
                local gross = (buyout and buyout > 0) and buyout or (bid or 0)
                local net = math.max(0, gross - (consignment or 0) + (deposit or 0))
                local mQty = (subject and tonumber(string.match(subject, "%((%d+)%)"))) or 1
                local mID = (itemName and ns.Compat and ns.Compat.ResolveItemIDByName and ns.Compat.ResolveItemIDByName(itemName)) or 0
                mailPendingMoney = mailPendingMoney + net
                mailPendingList[#mailPendingList + 1] = {
                    itemID = mID,
                    name = itemName or "Auction Sale",
                    qty = mQty,
                    gross = gross,
                    net = net,
                    house = (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse()) or "H",
                    timeLeft = 3600,
                    ts = now,
                    source = "MAIL",
                }
            end
        end
        if hasItem and hasItem > 0 then
            for attachIdx = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
                local name, itemID, _, count = GetInboxItem(i, attachIdx)
                if itemID and count and count > 0 then
                    mail[itemID] = (mail[itemID] or 0) + count
                    if name then
                        ns.Compat.CacheItemName(itemID, name)
                    end
                elseif name and count and count > 0 then
                    local link = GetInboxItemLink and GetInboxItemLink(i, attachIdx)
                    local parsedID = ns.Compat.GetItemIDFromLink(link)
                    if parsedID then
                        mail[parsedID] = (mail[parsedID] or 0) + count
                        ns.Compat.CacheItemName(parsedID, name)
                    end
                end
            end
        end
    end
    char.mail = mail
    char.mailMoney = mailMoney
    char.mailPendingMoney = mailPendingMoney
    char.mailPendingList = mailPendingList
    char.mailPendingTs = now
    char.marketKey = ns.DB.GetMarketKey()
    char.updated = now
    ns.Emit("INVENTORY_UPDATED")
end

function Inventory.ScanOwnedAuctions()
    if not C_AuctionHouse or not C_AuctionHouse.GetOwnedAuctions then
        return
    end
    local char = ns.DB.GetCharRecord()
    local ah = {}
    local pendingAhMoney = 0
    local pendingAhList = {}
    local now = ns.GetNow()
    local activeStatus = (Enum and Enum.AuctionStatus and Enum.AuctionStatus.Active) or 0
    local soldStatus = (Enum and Enum.AuctionStatus and Enum.AuctionStatus.Sold) or 1
    local physHouse = (ns.HouseDetect and ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse())
        or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse()) or "H"
    local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[physHouse]) or 0.05

    local list = C_AuctionHouse.GetOwnedAuctions() or {}
    for i = 1, #list do
        local a = list[i]
        if a and a.itemKey and a.itemKey.itemID then
            local id = a.itemKey.itemID
            local qty = a.quantity or 1
            if a.status == activeStatus then
                ah[id] = (ah[id] or 0) + qty
            elseif a.status == soldStatus then
                local gross = (a.buyoutAmount and a.buyoutAmount > 0) and a.buyoutAmount or (a.bidAmount or 0)
                local net = math.floor(gross * (1 - fee))
                local sName = (a.itemLink and ns.Compat and ns.Compat.ExtractItemNameFromLink and ns.Compat.ExtractItemNameFromLink(a.itemLink, true))
                    or (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(id))
                    or ("Item #" .. tostring(id))
                pendingAhMoney = pendingAhMoney + net
                pendingAhList[#pendingAhList + 1] = {
                    itemID = id,
                    name = sName,
                    qty = qty,
                    gross = gross,
                    net = net,
                    house = physHouse,
                    timeLeft = tonumber(a.timeLeftSeconds) or 3600,
                    ts = now,
                    source = "AH",
                }
            end
        end
    end
    char.ah = ah
    char.pendingAhMoney = pendingAhMoney
    char.pendingAhList = pendingAhList
    char.pendingAhTs = now
    char.marketKey = ns.DB.GetMarketKey()
    char.updated = now
    ns.Emit("INVENTORY_UPDATED")
end

function Inventory.RequestOwnedAuctions()
    if not ns.HouseDetect or not ns.HouseDetect.IsAtAH or not ns.HouseDetect.IsAtAH() then
        return false
    end
    if not C_AuctionHouse or not C_AuctionHouse.QueryOwnedAuctions then
        return false
    end
    if ns.Scanner and ns.Scanner.IsScanning and ns.Scanner.IsScanning() then
        return false
    end
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        return false
    end
    local nowGt = GetTime and GetTime() or 0
    if (nowGt - lastOwnedQueryAt) < 30 then
        return false
    end
    lastOwnedQueryAt = nowGt
    local ok = pcall(C_AuctionHouse.QueryOwnedAuctions, {})
    return ok == true
end

local function matchesCurrentMarket(char)
    if not char then
        return false
    end
    if not char.marketKey or char.marketKey == "" then
        return true
    end
    local cur = ns.DB and ns.DB.GetMarketKey and ns.DB.GetMarketKey() or "default"
    return char.marketKey == cur
end

function Inventory.GetPendingFunds(charFilter)
    local mailGold = 0
    local ahIncoming = 0
    local pendingList = {}
    if not ns.DB or not ns.DB.raw or not ns.DB.raw.chars then
        return mailGold, ahIncoming, pendingList
    end
    local now = ns.GetNow()
    local filterDisplay = (charFilter and ns.GetCharDisplayName) and ns.GetCharDisplayName(charFilter) or charFilter

    for charKey, char in pairs(ns.DB.raw.chars) do
        local disp = ns.GetCharDisplayName and ns.GetCharDisplayName(charKey) or charKey
        local match = matchesCurrentMarket(char) and ((not charFilter or charFilter == "ALL")
            or (charFilter == "Alliance" and char.faction == "Alliance")
            or (charFilter == "Horde" and char.faction == "Horde")
            or (charFilter == charKey)
            or (filterDisplay and filterDisplay == disp))
        if match then
            mailGold = mailGold + (char.mailMoney or 0)
            local charAhInc = 0
            local ahList = char.pendingAhList
            if type(ahList) == "table" and #ahList > 0 then
                for i = 1, #ahList do
                    local e = ahList[i]
                    local eta = (e.ts or 0) + (e.timeLeft or 3600)
                    if e and (e.net or 0) > 0 and now < eta then
                        charAhInc = charAhInc + e.net
                        pendingList[#pendingList + 1] = {
                            itemID = e.itemID,
                            name = e.name,
                            qty = e.qty,
                            gross = e.gross,
                            net = e.net,
                            house = e.house,
                            timeLeft = e.timeLeft,
                            ts = e.ts,
                            source = e.source,
                            char = disp,
                            eta = eta,
                        }
                    end
                end
            end
            if charAhInc == 0 and (char.mailPendingMoney or 0) > 0 and (now - (char.mailPendingTs or 0)) < 3600 then
                local mList = char.mailPendingList
                if type(mList) == "table" and #mList > 0 then
                    for i = 1, #mList do
                        local e = mList[i]
                        local eta = (e.ts or 0) + (e.timeLeft or 3600)
                        if e and (e.net or 0) > 0 and now < eta then
                            charAhInc = charAhInc + e.net
                            pendingList[#pendingList + 1] = {
                                itemID = e.itemID,
                                name = e.name,
                                qty = e.qty,
                                gross = e.gross,
                                net = e.net,
                                house = e.house,
                                timeLeft = e.timeLeft,
                                ts = e.ts,
                                source = e.source,
                                char = disp,
                                eta = eta,
                            }
                        end
                    end
                else
                    charAhInc = char.mailPendingMoney or 0
                end
            end
            ahIncoming = ahIncoming + charAhInc
        end
    end

    table.sort(pendingList, function(a, b)
        return (a.eta or 0) < (b.eta or 0)
    end)
    return mailGold, ahIncoming, pendingList
end

local function scheduleBagScan()
    if bagTimer then
        bagTimer:Cancel()
    end
    bagTimer = C_Timer.NewTimer(0.35, function()
        bagTimer = nil
        Inventory.ScanBags()
    end)
end

function Inventory.IsUsingSyndicator()
    return Syndicator ~= nil
        and Syndicator.API ~= nil
        and Syndicator.API.GetInventoryInfoByItemID ~= nil
        and SYNDICATOR_DATA ~= nil
        and SYNDICATOR_DATA.Characters ~= nil
end

function Inventory.IsSyndicatorTooltipActive()
    if not Inventory.IsUsingSyndicator() then
        return false
    end
    if SYNDICATOR_CONFIG then
        if SYNDICATOR_CONFIG.show_inventory_tooltips == false then
            return false
        end
        if SYNDICATOR_CONFIG.show_tooltips_on_shift and not (IsShiftKeyDown and IsShiftKeyDown()) then
            return false
        end
    end
    return true
end

local function getSyndicatorAllowedRealms()
    local allowed = {}
    local hasAny = false
    if Syndicator and Syndicator.API and Syndicator.API.GetCurrentCharacter and Syndicator.API.GetCharacter then
        local okCur, curKey = pcall(Syndicator.API.GetCurrentCharacter)
        if okCur and curKey then
            local okChar, curData = pcall(Syndicator.API.GetCharacter, curKey)
            if okChar and curData and curData.details and curData.details.realmNormalized then
                allowed[curData.details.realmNormalized] = true
                hasAny = true
            end
        end
    end
    if GetAutoCompleteRealms then
        local okR, realms = pcall(GetAutoCompleteRealms)
        if okR and type(realms) == "table" then
            for i = 1, #realms do
                if type(realms[i]) == "string" and realms[i] ~= "" then
                    allowed[realms[i]] = true
                    hasAny = true
                end
            end
        end
    end
    return hasAny and allowed or nil
end

local function accumulateSynItems(tbl, field, byItem, charDisplayName)
    if type(tbl) ~= "table" then
        return
    end
    for _, item in pairs(tbl) do
        if type(item) == "table" and (item.itemID or item.itemLink) then
            local itemID = item.itemID or (item.itemLink and ns.Compat.GetItemIDFromLink(item.itemLink))
            local qty = item.itemCount or 1
            if itemID and itemID > 0 and qty > 0 then
                local row = byItem[itemID]
                if not row then
                    row = {
                        itemID = itemID,
                        qty = 0,
                        bags = 0,
                        bank = 0,
                        mail = 0,
                        ah = 0,
                        boundQty = 0,
                        sampleLink = nil,
                        boundChars = {},
                    }
                    byItem[itemID] = row
                end
                row.qty = row.qty + qty
                row[field] = row[field] + qty
                if item.itemLink and not row.sampleLink then
                    row.sampleLink = item.itemLink
                end
                if item.isBound then
                    row.boundQty = row.boundQty + qty
                    if charDisplayName then
                        row.boundChars[charDisplayName] = true
                    end
                end
            end
        end
    end
end

local function resolvePortfolioHouse(charFilter, singleCharFaction)
    if charFilter == "Horde" or singleCharFaction == "Horde" then
        return "H"
    elseif charFilter == "Alliance" or singleCharFaction == "Alliance" then
        return "A"
    elseif ns.HouseDetect then
        if ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode() then
            return "BEST"
        end
        return ns.HouseDetect.GetActiveHouse()
    end
    return "A"
end

local function finalizePortfolioList(byItem, costMap, house)
    local list = {}
    local totalValue = 0

    for itemID, row in pairs(byItem) do
        local _, _, _, _, _, _, _, _, _, _, vendorSell, _, _, bindType = ns.Compat.GetItemInfo(row.sampleLink or itemID)
        if bindType == 1 or bindType == 4 then
            row.boundQty = row.qty
        end
        row.boundQty = math.min(row.qty, row.boundQty or 0)
        row.freeQty = math.max(0, row.qty - row.boundQty)
        row.isAllBound = (row.qty > 0 and row.boundQty >= row.qty)
        row.isPartBound = (row.boundQty > 0 and row.boundQty < row.qty)

        local q, qHouse
        if ns.DB.GetSellQuote then
            q, qHouse = ns.DB.GetSellQuote(itemID, house)
        else
            q = ns.DB.GetQuote(itemID, house)
            qHouse = house
        end
        if not (q and q.p and q.p > 0) then
            q = ns.DB.GetQuote(itemID, "BW")
            qHouse = "BW"
        end
        qHouse = qHouse or house
        local ahUnitVal = (q and q.p and q.p > 0) and q.p or 0
        local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[qHouse]) or 0.05
        local ahNetUnit = (ahUnitVal > 0) and math.floor(ahUnitVal * (1 - fee)) or 0
        local vendorEach = (vendorSell and vendorSell > 0) and vendorSell or 0
        local cb = (costMap and costMap[itemID]) or (ns.DB and ns.DB.raw and ns.DB.raw.costBasis and ns.DB.raw.costBasis[itemID])
        local avgCost = cb and cb.avg or 0

        row.vendorEach = vendorEach
        row.vendorVal = vendorEach * row.qty
        row.ahUnitVal = ahUnitVal
        row.ahVal = ahUnitVal * row.qty
        row.freeAhVal = ahUnitVal * row.freeQty
        row.unitVal = ahUnitVal

        local tradeableUnit = (ahUnitVal > 0) and math.max(ahUnitVal, vendorEach) or vendorEach
        local mktVal = (row.freeQty * tradeableUnit) + (row.boundQty * vendorEach)

        if vendorSell == nil and ns.Compat and ns.Compat.RequestItemLoad then
            ns.Compat.RequestItemLoad(itemID)
        end
        row.name = ns.Compat.GetItemName(itemID, row.sampleLink)
        row.marketVal = mktVal
        row.avgCost = avgCost
        if not row.isAllBound and ahNetUnit > 0 and avgCost > 0 and row.freeQty > 0 then
            row.unrealized = (ahNetUnit - avgCost) * row.freeQty
        else
            row.unrealized = 0
        end

        if row.boundChars then
            local charList = {}
            for ch in pairs(row.boundChars) do
                charList[#charList + 1] = ch
            end
            table.sort(charList)
            row.boundCharList = charList
        end

        totalValue = totalValue + mktVal
        list[#list + 1] = row
    end

    table.sort(list, function(a, b)
        if a.marketVal ~= b.marketVal then
            return a.marketVal > b.marketVal
        end
        if (a.ahVal or 0) ~= (b.ahVal or 0) then
            return (a.ahVal or 0) > (b.ahVal or 0)
        end
        return a.qty > b.qty
    end)

    return list, totalValue
end

function Inventory.GetTotalOwned(itemID)
    if not itemID then
        return 0
    end
    if Inventory.IsUsingSyndicator() then
        local total = Inventory.GetItemHoldings(itemID)
        return total
    end
    if not ns.DB.raw or not ns.DB.raw.chars then
        return 0
    end
    local total = 0
    for _, char in pairs(ns.DB.raw.chars) do
        if matchesCurrentMarket(char) then
            total = total
                + (char.bags and char.bags[itemID] or 0)
                + (char.bank and char.bank[itemID] or 0)
                + (char.mail and char.mail[itemID] or 0)
                + (char.ah and char.ah[itemID] or 0)
        end
    end
    return total
end

function Inventory.GetItemHoldings(itemID)
    local total = 0
    local breakdown = {}
    if not itemID then
        return 0, breakdown
    end

    if Inventory.IsUsingSyndicator() then
        local ok, info = pcall(Syndicator.API.GetInventoryInfoByItemID, itemID, true, false)
        if ok and info and info.characters then
            local defaultFaction = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
            for i = 1, #info.characters do
                local s = info.characters[i]
                local b = s.bags or 0
                local k = s.bank or 0
                local m = s.mail or 0
                local a = s.auctions or 0
                local eq = s.equipped or 0
                local sum = b + k + m + a
                if sum > 0 then
                    local synKey = (s.realmNormalized and s.realmNormalized ~= "")
                        and (s.character .. "-" .. s.realmNormalized)
                        or s.character
                    local faction = defaultFaction
                    if Syndicator.API.GetCharacter and synKey then
                        local okC, charData = pcall(Syndicator.API.GetCharacter, synKey)
                        if okC and charData and charData.details and charData.details.faction then
                            faction = charData.details.faction
                        end
                    end
                    total = total + sum
                    breakdown[#breakdown + 1] = {
                        char = s.character,
                        synKey = synKey,
                        className = s.className,
                        faction = faction,
                        bags = b,
                        bank = k,
                        mail = m,
                        ah = a,
                        equipped = eq,
                        total = sum,
                    }
                end
            end
            table.sort(breakdown, function(x, y)
                if x.total ~= y.total then
                    return x.total > y.total
                end
                return (x.char or "") < (y.char or "")
            end)
            return total, breakdown
        end
    end

    if not ns.DB.raw or not ns.DB.raw.chars then
        return 0, breakdown
    end
    for charKey, char in pairs(ns.DB.raw.chars) do
        if matchesCurrentMarket(char) then
            local b = char.bags and char.bags[itemID] or 0
            local k = char.bank and char.bank[itemID] or 0
            local m = char.mail and char.mail[itemID] or 0
            local a = char.ah and char.ah[itemID] or 0
            local sum = b + k + m + a
            if sum > 0 then
                total = total + sum
                breakdown[#breakdown + 1] = {
                    char = ns.GetCharDisplayName and ns.GetCharDisplayName(charKey) or charKey,
                    charKey = charKey,
                    className = char.class,
                    faction = char.faction or "Alliance",
                    bags = b,
                    bank = k,
                    mail = m,
                    ah = a,
                    total = sum,
                }
            end
        end
    end
    table.sort(breakdown, function(x, y)
        if x.total ~= y.total then
            return x.total > y.total
        end
        return (x.char or "") < (y.char or "")
    end)
    return total, breakdown
end

function Inventory.GetCharList()
    local list = {}
    if Inventory.IsUsingSyndicator() and Syndicator.API.GetAllCharacters and Syndicator.API.GetCharacter then
        local okAll, keys = pcall(Syndicator.API.GetAllCharacters)
        if okAll and type(keys) == "table" then
            local allowedRealms = getSyndicatorAllowedRealms()
            for i = 1, #keys do
                local synKey = keys[i]
                local okC, charData = pcall(Syndicator.API.GetCharacter, synKey)
                local d = okC and charData and charData.details
                local hidden = d and d.show and d.show.inventory == false
                local realmOk = not allowedRealms or not d or d.realmNormalized == nil or allowedRealms[d.realmNormalized] == true
                if d and not hidden and realmOk then
                    list[#list + 1] = {
                        char = d.character or ns.GetCharDisplayName(synKey),
                        fullKey = synKey,
                        faction = d.faction or "Alliance",
                        className = d.className,
                        money = charData.money or 0,
                        updated = 0,
                    }
                end
            end
            table.sort(list, function(a, b)
                return (a.char or "") < (b.char or "")
            end)
            return list
        end
    end

    if not ns.DB.raw or not ns.DB.raw.chars then
        return list
    end
    for charKey, char in pairs(ns.DB.raw.chars) do
        if matchesCurrentMarket(char) then
            list[#list + 1] = {
                char = ns.GetCharDisplayName and ns.GetCharDisplayName(charKey) or charKey,
                charKey = charKey,
                faction = char.faction or "Alliance",
                className = char.class,
                money = char.money or 0,
                updated = char.updated or 0,
            }
        end
    end
    table.sort(list, function(a, b)
        return (a.char or "") < (b.char or "")
    end)
    return list
end

function Inventory.GetCharacterPortfolio(charFilter)
    local byItem = {}
    local totalGold = 0
    local singleCharFaction = nil
    local filterDisplay = (charFilter and ns.GetCharDisplayName) and ns.GetCharDisplayName(charFilter) or charFilter

    if Inventory.IsUsingSyndicator() and Syndicator.API.GetAllCharacters and Syndicator.API.GetCharacter then
        local okAll, keys = pcall(Syndicator.API.GetAllCharacters)
        if okAll and type(keys) == "table" then
            local allowedRealms = getSyndicatorAllowedRealms()
            for i = 1, #keys do
                local synKey = keys[i]
                local okC, charData = pcall(Syndicator.API.GetCharacter, synKey)
                local d = okC and charData and charData.details
                local hidden = d and d.show and d.show.inventory == false
                local realmOk = not allowedRealms or not d or d.realmNormalized == nil or allowedRealms[d.realmNormalized] == true
                if d and not hidden and realmOk then
                    local match = (not charFilter or charFilter == "ALL")
                        or (charFilter == "Alliance" and d.faction == "Alliance")
                        or (charFilter == "Horde" and d.faction == "Horde")
                        or (charFilter == d.character)
                        or (charFilter == synKey)
                        or (filterDisplay and filterDisplay == d.character)
                    if match then
                        if charFilter and charFilter ~= "ALL" and charFilter ~= "Alliance" and charFilter ~= "Horde" then
                            singleCharFaction = d.faction
                        end
                        totalGold = totalGold + (charData.money or 0)
                        local charDisp = d.character or ns.GetCharDisplayName(synKey)
                        if type(charData.bags) == "table" then
                            for _, bag in pairs(charData.bags) do
                                accumulateSynItems(bag, "bags", byItem, charDisp)
                            end
                        end
                        if type(charData.bank) == "table" then
                            for _, bag in pairs(charData.bank) do
                                accumulateSynItems(bag, "bank", byItem, charDisp)
                            end
                        end
                        if type(charData.bankTabs) == "table" then
                            for _, tab in pairs(charData.bankTabs) do
                                if type(tab) == "table" and tab.slots then
                                    accumulateSynItems(tab.slots, "bank", byItem, charDisp)
                                end
                            end
                        end
                        accumulateSynItems(charData.mail, "mail", byItem, charDisp)
                        accumulateSynItems(charData.auctions, "ah", byItem, charDisp)
                    end
                end
            end

            local charCbMap = ns.DB and ns.DB.raw and ns.DB.raw.charCostBasis or {}
            local costMap = (ns.DB and ns.DB.raw and ns.DB.raw.costBasis) or {}
            if charFilter and charFilter ~= "ALL" and charFilter ~= "Alliance" and charFilter ~= "Horde" then
                costMap = charCbMap[charFilter] or (filterDisplay and charCbMap[filterDisplay]) or {}
            end
            local house = resolvePortfolioHouse(charFilter, singleCharFaction)
            local list, totalValue = finalizePortfolioList(byItem, costMap, house)
            return list, totalGold, totalValue
        end
    end

    if not ns.DB.raw or not ns.DB.raw.chars then
        return {}, 0, 0
    end

    for charKey, char in pairs(ns.DB.raw.chars) do
        local disp = ns.GetCharDisplayName and ns.GetCharDisplayName(charKey) or charKey
        local match = matchesCurrentMarket(char) and ((not charFilter or charFilter == "ALL")
            or (charFilter == "Alliance" and char.faction == "Alliance")
            or (charFilter == "Horde" and char.faction == "Horde")
            or (charFilter == charKey)
            or (filterDisplay and filterDisplay == disp))
        if match then
            if charFilter and charFilter ~= "ALL" and charFilter ~= "Alliance" and charFilter ~= "Horde" then
                singleCharFaction = char.faction
            end
            totalGold = totalGold + (char.money or 0)
            local sources = { "bags", "bank", "mail", "ah" }
            for s = 1, #sources do
                local tbl = char[sources[s]]
                if tbl then
                    for itemID, qty in pairs(tbl) do
                        if qty > 0 then
                            local row = byItem[itemID]
                            if not row then
                                row = {
                                    itemID = itemID,
                                    qty = 0,
                                    bags = 0,
                                    bank = 0,
                                    mail = 0,
                                    ah = 0,
                                    boundQty = 0,
                                    sampleLink = nil,
                                    boundChars = {},
                                }
                                byItem[itemID] = row
                            end
                            row.qty = row.qty + qty
                            row[sources[s]] = row[sources[s]] + qty
                            if char.itemLinks and char.itemLinks[itemID] and not row.sampleLink then
                                row.sampleLink = char.itemLinks[itemID]
                            end
                        end
                    end
                end
            end
            local boundTbls = { char.boundBags, char.boundBank }
            for bIdx = 1, #boundTbls do
                local bTbl = boundTbls[bIdx]
                if bTbl then
                    for itemID, bQty in pairs(bTbl) do
                        if bQty > 0 and byItem[itemID] then
                            byItem[itemID].boundQty = byItem[itemID].boundQty + bQty
                            byItem[itemID].boundChars[disp] = true
                        end
                    end
                end
            end
        end
    end

    local costMap = ns.DB.raw.costBasis
    if charFilter and charFilter ~= "ALL" and charFilter ~= "Alliance" and charFilter ~= "Horde" then
        costMap = ns.DB.raw.charCostBasis[charFilter] or (filterDisplay and ns.DB.raw.charCostBasis[filterDisplay]) or {}
    end
    local house = resolvePortfolioHouse(charFilter, singleCharFaction)
    local list, totalValue = finalizePortfolioList(byItem, costMap, house)
    return list, totalGold, totalValue
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("PLAYER_MONEY")
ev:RegisterEvent("BANKFRAME_OPENED")
ev:RegisterEvent("BANKFRAME_CLOSED")
ev:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
ev:RegisterEvent("MAIL_SHOW")
ev:RegisterEvent("MAIL_INBOX_UPDATE")
ev:RegisterEvent("OWNED_AUCTIONS_UPDATED")
pcall(ev.RegisterEvent, ev, "BANK_TABS_CHANGED")

ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" or event == "BAG_UPDATE_DELAYED" or event == "PLAYER_MONEY" then
        scheduleBagScan()
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = true
        Inventory.ScanBank()
    elseif event == "BANKFRAME_CLOSED" then
        bankOpen = false
    elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "BANK_TABS_CHANGED" then
        if bankOpen then
            Inventory.ScanBank()
        end
    elseif event == "MAIL_SHOW" or event == "MAIL_INBOX_UPDATE" then
        Inventory.ScanMail()
    elseif event == "OWNED_AUCTIONS_UPDATED" then
        Inventory.ScanOwnedAuctions()
    end
end)
