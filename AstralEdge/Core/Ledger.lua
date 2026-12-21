local _, ns = ...

local Ledger = {}
ns.Ledger = Ledger

local pendingCommodityBuy = nil
local pendingCommodityStart = nil
local verifiedCommodityQuote = nil
local pendingSales = {} -- temporary memory for "Sale Pending" mail invoices
local nameToItemCache = {}

local function updateCostBasisBuy(charKey, itemID, qty, totalPaid)
    if not itemID or qty <= 0 or totalPaid <= 0 then
        return
    end
    local unitCost = math.floor(totalPaid / qty)

    local function apply(map)
        local cb = map[itemID]
        if not cb then
            map[itemID] = { qty = qty, avg = unitCost }
        else
            local newQty = cb.qty + qty
            local newTotal = (cb.qty * cb.avg) + totalPaid
            cb.qty = newQty
            cb.avg = math.floor(newTotal / math.max(1, newQty))
        end
    end

    apply(ns.DB.raw.costBasis)
    if not ns.DB.raw.charCostBasis[charKey] then
        ns.DB.raw.charCostBasis[charKey] = {}
    end
    apply(ns.DB.raw.charCostBasis[charKey])
end

local function consumeCostBasisSell(charKey, itemID, qty, netReceived)
    local cb = (ns.DB.raw.charCostBasis[charKey] and ns.DB.raw.charCostBasis[charKey][itemID]) or ns.DB.raw.costBasis[itemID]
    local profit = 0
    if cb and cb.avg and cb.avg > 0 then
        profit = netReceived - (cb.avg * qty)
        cb.qty = math.max(0, cb.qty - qty)
    end
    local acctCb = ns.DB.raw.costBasis[itemID]
    if acctCb and acctCb ~= cb then
        acctCb.qty = math.max(0, acctCb.qty - qty)
    end
    return profit
end

function Ledger.GetCostBasis(itemID, charKey)
    if not ns.DB.raw then
        return nil
    end
    if charKey and ns.DB.raw.charCostBasis[charKey] and ns.DB.raw.charCostBasis[charKey][itemID] then
        return ns.DB.raw.charCostBasis[charKey][itemID]
    end
    return ns.DB.raw.costBasis[itemID]
end

function Ledger.SetCostBasis(itemID, unitCopper)
    itemID = tonumber(itemID)
    unitCopper = tonumber(unitCopper)
    if not itemID or itemID <= 0 or not unitCopper or unitCopper < 0 or not ns.DB or not ns.DB.raw then
        return false
    end
    ns.DB.raw.costBasis = ns.DB.raw.costBasis or {}
    ns.DB.raw.charCostBasis = ns.DB.raw.charCostBasis or {}
    unitCopper = math.floor(unitCopper + 0.5)
    if unitCopper == 0 then
        ns.DB.raw.costBasis[itemID] = nil
        for _, cMap in pairs(ns.DB.raw.charCostBasis) do
            if type(cMap) == "table" then
                cMap[itemID] = nil
            end
        end
    else
        local owned = (ns.Inventory and ns.Inventory.GetTotalOwned and ns.Inventory.GetTotalOwned(itemID)) or 0
        local existing = ns.DB.raw.costBasis[itemID]
        local qty = (owned > 0) and owned or math.max(1, (existing and existing.qty) or 1)
        ns.DB.raw.costBasis[itemID] = { qty = qty, avg = unitCopper }
        for _, cMap in pairs(ns.DB.raw.charCostBasis) do
            if type(cMap) == "table" and cMap[itemID] then
                cMap[itemID].avg = unitCopper
            end
        end
        local curKey = ns.GetCharKey and ns.GetCharKey()
        if curKey then
            ns.DB.raw.charCostBasis[curKey] = ns.DB.raw.charCostBasis[curKey] or {}
            local curOwned = (ns.DB.raw.chars and ns.DB.raw.chars[curKey] and ns.DB.raw.chars[curKey].bags and ns.DB.raw.chars[curKey].bags[itemID]) or 0
            if curOwned > 0 or ns.DB.raw.charCostBasis[curKey][itemID] then
                ns.DB.raw.charCostBasis[curKey][itemID] = { qty = math.max(1, curOwned > 0 and curOwned or qty), avg = unitCopper }
            end
        end
    end
    ns.Emit("LEDGER_UPDATED")
    return true
end

function Ledger.RecordBuy(itemID, qty, totalPaid, house, itemName, customTs, mailKey)
    if not itemID or qty <= 0 or totalPaid <= 0 then
        return
    end
    local charKey = ns.GetCharKey()
    local char = ns.DB.GetCharRecord(charKey)
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "A"
    itemName = itemName or ns.Compat.GetItemName(itemID)
    nameToItemCache[string.lower(itemName)] = itemID

    local ts = customTs or ns.GetNow()
    local ledger = ns.DB.raw and ns.DB.raw.ledger
    local last = ledger and ledger[#ledger]
    if last and last.side == "BUY" and last.itemID == itemID and last.qty == qty and last.total == totalPaid and math.abs(ts - (last.ts or 0)) <= 3 then
        return
    end

    updateCostBasisBuy(charKey, itemID, qty, totalPaid)

    ns.DB.AppendLedger({
        ts = ts,
        char = charKey,
        faction = char.faction or "Alliance",
        house = house,
        side = "BUY",
        itemID = itemID,
        name = itemName,
        qty = qty,
        unit = math.floor(totalPaid / qty),
        total = totalPaid,
        fee = 0,
        profit = 0,
        mailKey = mailKey,
    })
    ns.Emit("LEDGER_UPDATED")
end

function Ledger.RecordSell(itemID, qty, buyout, consignment, deposit, house, itemName, customTs)
    qty = math.max(1, qty or 1)
    buyout = buyout or 0
    consignment = consignment or 0
    deposit = deposit or 0
    local charKey = ns.GetCharKey()
    local char = ns.DB.GetCharRecord(charKey)

    if not house and buyout > 0 then
        if (consignment / buyout) >= 0.12 then
            house = "BW"
        else
            house = (char.faction == "Horde") and "H" or "A"
        end
    end
    house = house or "A"

    local profit = itemID and consumeCostBasisSell(charKey, itemID, qty, buyout - consignment) or 0
    itemName = itemName or (itemID and ns.Compat.GetItemName(itemID)) or "Auction Item"

    ns.DB.AppendLedger({
        ts = customTs or ns.GetNow(),
        char = charKey,
        faction = char.faction or "Alliance",
        house = house,
        side = "SELL",
        itemID = itemID or 0,
        name = itemName,
        qty = qty,
        unit = math.floor(buyout / qty),
        total = buyout - consignment,
        fee = consignment,
        profit = profit,
    })
    ns.Emit("LEDGER_UPDATED")
end

local function parseQtyFromSubject(subject)
    if not subject then
        return 1
    end
    local q = string.match(subject, "%((%d+)%)")
    return q and tonumber(q) or 1
end

local function resolveItemIDByName(itemName)
    if not itemName then
        return nil
    end
    local low = string.lower(itemName)
    if nameToItemCache[low] then
        return nameToItemCache[low]
    end
    if ns.DemandCatalog and ns.DemandCatalog.ITEMS then
        for id, meta in pairs(ns.DemandCatalog.ITEMS) do
            if meta.name and string.lower(meta.name) == low then
                nameToItemCache[low] = id
                return id
            end
        end
    end
    return nil
end

local function hasLegacySeenMail(prefix, cleanChar, itemName, price)
    local map = ns.DB and ns.DB.raw and ns.DB.raw.seenMailKeys
    if not map then
        return false
    end
    local p1 = prefix .. ":" .. cleanChar .. ":" .. tostring(itemName) .. ":" .. tostring(price) .. ":"
    local p2 = prefix .. ":" .. cleanChar .. "-:" .. tostring(itemName) .. ":" .. tostring(price) .. ":"
    for k in pairs(map) do
        if type(k) == "string" and (string.sub(k, 1, #p1) == p1 or string.sub(k, 1, #p2) == p2) then
            return true
        end
    end
    return false
end

function Ledger.ScanMailboxInvoices()
    if not GetInboxNumItems or not GetInboxInvoiceInfo then
        return
    end
    wipe(pendingSales)
    local num = GetInboxNumItems() or 0
    local charKey = ns.GetCharKey()
    local cleanChar = string.gsub(charKey or "", "%-$", "")
    local now = ns.GetNow()
    local passOccur = {}

    for i = 1, num do
        local invoiceType, itemName, playerName, bid, buyout, deposit, consignment, _, _, _, invCount, commerceAuction = GetInboxInvoiceInfo(i)
        if invoiceType then
            local _, _, _, subject, _, _, daysLeft = GetInboxHeaderInfo(i)
            local qty = parseQtyFromSubject(subject)
            if invoiceType == "seller_temp_invoice" then
                pendingSales[#pendingSales + 1] = {
                    itemName = itemName,
                    buyout = buyout or bid or 0,
                    consignment = consignment or 0,
                    qty = qty,
                    buyer = playerName or "",
                }
            elseif invoiceType == "seller" then
                local price = (buyout and buyout > 0) and buyout or (bid or 0)
                local dLeft = tonumber(daysLeft) or 30
                local expireBucket = math.floor((now + dLeft * 86400 + 3600) / 7200)
                local baseKey = string.format("S:%s:%s:%d:%d:%d", cleanChar, tostring(itemName), qty, price, expireBucket)
                passOccur[baseKey] = (passOccur[baseKey] or 0) + 1
                local key = baseKey .. "#" .. tostring(passOccur[baseKey])
                if not hasLegacySeenMail("S", cleanChar, itemName, price) and ns.DB.MarkMailSeen(key) then
                    local saleTs = (dLeft < 29.98) and math.max(1, math.floor(now - (30 - dLeft) * 86400)) or now
                    local itemID = resolveItemIDByName(itemName)
                    Ledger.RecordSell(itemID, qty, price, consignment or 0, deposit or 0, nil, itemName, saleTs)
                else
                    ns.DB.MarkMailSeen(key)
                end
            elseif invoiceType == "buyer" then
                local link = GetInboxItemLink and GetInboxItemLink(i, 1)
                local itemID = ns.Compat.GetItemIDFromLink(link) or resolveItemIDByName(itemName)
                if type(invCount) == "number" and invCount > 0 then
                    qty = invCount
                elseif GetInboxItem then
                    local itemCount = select(3, GetInboxItem(i, 1))
                    if type(itemCount) == "number" and itemCount > qty then
                        qty = itemCount
                    end
                end
                local price = (buyout and buyout > 0) and buyout or (bid or 0)
                local dLeft = tonumber(daysLeft) or 30
                local expireBucket = math.floor((now + dLeft * 86400 + 3600) / 7200)
                local baseKey = string.format("B:%s:%s:%d:%d:%d", cleanChar, tostring(itemName), qty, price, expireBucket)
                passOccur[baseKey] = (passOccur[baseKey] or 0) + 1
                local key = baseKey .. "#" .. tostring(passOccur[baseKey])
                if itemID and price > 0 and not hasLegacySeenMail("B", cleanChar, itemName, price) and ns.DB.MarkMailSeen(key) then
                    local mailTs = (dLeft < 29.98) and math.max(1, math.floor(now - (30 - dLeft) * 86400)) or now
                    local rawLedger = (ns.DB and ns.DB.raw and ns.DB.raw.ledger) or {}
                    local duplicate = false
                    local unitDiffTol = math.max(10, math.floor(price * 0.20))
                    local totExpect = price * qty
                    local totDiffTol = math.max(qty * 10, math.floor(totExpect * 0.20))
                    local bestMatch = nil
                    local bestDelta = nil
                    for r = #rawLedger, 1, -1 do
                        local t = rawLedger[r]
                        if t and t.side == "BUY" and t.char == charKey and not t.mailKey
                            and t.itemID == itemID and (t.qty or 1) == qty
                            and (t.ts or 0) <= (now + 60) and (now - (t.ts or 0)) <= (31 * 86400) then
                            local maxUnitTol = math.max(unitDiffTol, math.floor((t.unit or 0) * 0.20))
                            if t.total == price
                                or (qty > 1 and math.abs((t.unit or 0) - price) <= maxUnitTol)
                                or (qty > 1 and math.abs((t.total or 0) - totExpect) <= totDiffTol) then
                                local delta = math.abs(mailTs - (t.ts or 0))
                                if not bestDelta or delta < bestDelta then
                                    bestMatch = t
                                    bestDelta = delta
                                end
                            end
                        end
                    end
                    if bestMatch then
                        bestMatch.mailKey = key
                        duplicate = true
                    end
                    if not duplicate then
                        if commerceAuction and qty > 1 and ns.DB and ns.DB.GetQuote then
                            local q = ns.DB.GetQuote(itemID, "BW") or ns.DB.GetQuote(itemID, "H") or ns.DB.GetQuote(itemID, "A")
                            if q and q.p and q.p > 0 and price >= (q.p * 0.25) and price <= (q.p * 4.0) and (price / qty) < (q.p * 0.25) then
                                price = price * qty
                            end
                        end
                        Ledger.RecordBuy(itemID, qty, price, nil, itemName, mailTs, key)
                    end
                else
                    ns.DB.MarkMailSeen(key)
                end
            end
        end
    end
end

function Ledger.GetPendingSales()
    return pendingSales
end

function Ledger.GetRecentTrades(charFilter, limit)
    local out = {}
    if not ns.DB.raw or not ns.DB.raw.ledger then
        return out
    end
    local ledger = ns.DB.raw.ledger
    limit = limit or 200
    for i = #ledger, 1, -1 do
        local t = ledger[i]
        local match = (not charFilter or charFilter == "ALL")
            or (charFilter == "Alliance" and t.faction == "Alliance")
            or (charFilter == "Horde" and t.faction == "Horde")
            or (charFilter == t.char)
        if match then
            out[#out + 1] = t
            if #out >= limit then
                break
            end
        end
    end
    return out
end

function Ledger.GetSummary(charFilter, windowSec)
    local bought, sold, fees, profit, count = 0, 0, 0, 0, 0
    if not ns.DB.raw or not ns.DB.raw.ledger then
        return bought, sold, fees, profit, count
    end
    local cutoff = windowSec and (ns.GetNow() - windowSec) or 0
    local ledger = ns.DB.raw.ledger
    for i = 1, #ledger do
        local t = ledger[i]
        if (t.ts or 0) >= cutoff then
            local match = (not charFilter or charFilter == "ALL")
                or (charFilter == "Alliance" and t.faction == "Alliance")
                or (charFilter == "Horde" and t.faction == "Horde")
                or (charFilter == t.char)
            if match then
                count = count + 1
                if t.side == "BUY" then
                    bought = bought + (t.total or 0)
                elseif t.side == "SELL" then
                    sold = sold + (t.total or 0)
                    fees = fees + (t.fee or 0)
                    profit = profit + (t.profit or 0)
                end
            end
        end
    end
    return bought, sold, fees, profit, count
end

function Ledger.RepairCostBasis(forcePrint)
    if not ns.DB or not ns.DB.raw or type(ns.DB.raw.ledger) ~= "table" then
        return 0, 0
    end
    local rawLedger = ns.DB.raw.ledger
    local kept = {}
    local removed = 0

    for i = 1, #rawLedger do
        local e = rawLedger[i]
        local isDup = false
        if e and e.side == "BUY" and (e.itemID or 0) > 0 and (e.qty or 0) > 0 then
            for j = #kept, math.max(1, #kept - 40), -1 do
                local prev = kept[j]
                if prev and prev.side == "BUY"
                    and prev.char == e.char
                    and prev.itemID == e.itemID
                    and (prev.qty or 0) == (e.qty or 0)
                    and math.abs((e.ts or 0) - (prev.ts or 0)) <= 3600 then
                    local unitTol = math.max(10, math.floor((prev.unit or 0) * 0.20))
                    if e.total == prev.total
                        or ((e.qty or 1) > 1 and math.abs((e.total or 0) - (prev.unit or 0)) <= unitTol) then
                        isDup = true
                        break
                    end
                end
            end
        end
        if isDup then
            removed = removed + 1
        elseif e then
            kept[#kept + 1] = e
        end
    end

    ns.DB.raw.ledger = kept
    ns.DB.raw.costBasis = {}
    ns.DB.raw.charCostBasis = {}

    local replay = {}
    for i = 1, #kept do
        replay[i] = kept[i]
    end
    table.sort(replay, function(a, b)
        if (a.ts or 0) ~= (b.ts or 0) then
            return (a.ts or 0) < (b.ts or 0)
        end
        return (a.side == "BUY" and b.side ~= "BUY")
    end)

    for i = 1, #replay do
        local e = replay[i]
        if e.side == "BUY" and (e.itemID or 0) > 0 and (e.qty or 0) > 0 and (e.total or 0) > 0 then
            updateCostBasisBuy(e.char or "Unknown", e.itemID, e.qty, e.total)
        elseif e.side == "SELL" and (e.itemID or 0) > 0 and (e.qty or 0) > 0 then
            e.profit = consumeCostBasisSell(e.char or "Unknown", e.itemID, e.qty, e.total or 0)
        end
    end

    if removed > 0 then
        ns.Emit("LEDGER_UPDATED")
    end
    if forcePrint then
        ns.Print(string.format("Ledger repaired: removed %d duplicate buy(s), rebuilt cost basis from %d trade(s).", removed, #kept))
    end
    return removed, #kept
end

-- Hook modern C_AuctionHouse purchase confirmations once DB is ready
ns.On("DB_READY", function()
    if ns.DB and ns.DB.raw and not ns.DB.raw.costBasisRepairV1 then
        ns.DB.raw.costBasisRepairV1 = true
        Ledger.RepairCostBasis(false)
    end

    ns.On("COMMODITY_PRICE_UPDATED", function(unitPrice, totalPrice)
        if pendingCommodityStart and (ns.GetNow() - pendingCommodityStart.ts) < 15 then
            verifiedCommodityQuote = {
                itemID = pendingCommodityStart.itemID,
                qty = pendingCommodityStart.qty,
                unitPrice = tonumber(unitPrice) or 0,
                totalPrice = tonumber(totalPrice) or 0,
                ts = ns.GetNow(),
            }
        end
    end)

    ns.On("COMMODITY_PRICE_UNAVAILABLE", function()
        verifiedCommodityQuote = nil
    end)

    if C_AuctionHouse and C_AuctionHouse.StartCommoditiesPurchase then
        hooksecurefunc(C_AuctionHouse, "StartCommoditiesPurchase", function(itemID, quantity)
            verifiedCommodityQuote = nil
            pendingCommodityStart = {
                itemID = itemID,
                qty = quantity or 1,
                ts = ns.GetNow(),
            }
        end)
    end

    if C_AuctionHouse and C_AuctionHouse.ConfirmCommoditiesPurchase then
        hooksecurefunc(C_AuctionHouse, "ConfirmCommoditiesPurchase", function(itemID, quantity)
            local qty = quantity or 1
            local totalCost = 0
            local now = ns.GetNow()
            if verifiedCommodityQuote
                and verifiedCommodityQuote.itemID == itemID
                and verifiedCommodityQuote.qty == qty
                and (now - (verifiedCommodityQuote.ts or 0)) < 60
                and (verifiedCommodityQuote.totalPrice or 0) > 0 then
                totalCost = verifiedCommodityQuote.totalPrice
            elseif C_AuctionHouse.GetCommoditySearchResultInfo then
                local rem = qty
                local n = C_AuctionHouse.GetNumCommoditySearchResults and C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
                local lastUnitPrice = 0
                for idx = 1, n do
                    if rem <= 0 then
                        break
                    end
                    local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, idx)
                    if info and info.unitPrice and info.quantity then
                        lastUnitPrice = info.unitPrice
                        local take = math.min(rem, info.quantity)
                        totalCost = totalCost + (take * info.unitPrice)
                        rem = rem - take
                    end
                end
                if rem > 0 and lastUnitPrice > 0 then
                    totalCost = totalCost + (rem * lastUnitPrice)
                end
            end
            verifiedCommodityQuote = nil
            pendingCommodityStart = nil
            local buyHouse = (ns.HouseDetect and ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse())
                or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse())
                or "A"
            pendingCommodityBuy = {
                itemID = itemID,
                qty = qty,
                total = totalCost,
                house = buyHouse,
                ts = now,
            }
        end)
    end
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("MAIL_INBOX_UPDATE")
ev:RegisterEvent("AUCTION_HOUSE_PURCHASE_COMPLETED")
ev:RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED")
ev:SetScript("OnEvent", function(_, event)
    if event == "MAIL_INBOX_UPDATE" then
        Ledger.ScanMailboxInvoices()
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" or event == "COMMODITY_PURCHASE_SUCCEEDED" then
        if pendingCommodityBuy and (ns.GetNow() - pendingCommodityBuy.ts) < 15 then
            Ledger.RecordBuy(pendingCommodityBuy.itemID, pendingCommodityBuy.qty, pendingCommodityBuy.total, pendingCommodityBuy.house)
            pendingCommodityBuy = nil
        end
    end
end)
