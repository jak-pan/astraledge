local _, ns = ...

local Import = {}
ns.Import = Import

-- Auctionator epoch base: 2020-01-01 00:00:00 UTC
local AUCTIONATOR_EPOCH = 1577836800

local function detectHouseFromRealmKey(realmKey)
    local low = string.lower(tostring(realmKey or ""))
    if string.find(low, "alliance", 1, true) then
        return "A"
    elseif string.find(low, "horde", 1, true) then
        return "H"
    elseif string.find(low, "neutral", 1, true) or string.find(low, "blackwater", 1, true) then
        return "BW"
    end
    local f = UnitFactionGroup and UnitFactionGroup("player")
    return (f == "Horde") and "H" or "A"
end

local function extractItemIDFromKey(itemKey)
    if type(itemKey) == "number" then
        return itemKey
    end
    local idStr = string.match(tostring(itemKey), "^[a-zA-Z]+:(%d+)") or string.match(tostring(itemKey), "^(%d+)$") or string.match(tostring(itemKey), ":(%d+):")
    return idStr and tonumber(idStr) or nil
end

local function importDecodedRealmTable(tbl, house)
    local imported = 0
    if type(tbl) ~= "table" then
        return 0
    end
    for k, rec in pairs(tbl) do
        local itemID = extractItemIDFromKey(k)
        if itemID and itemID > 0 and type(rec) == "table" then
            local anyDays = false
            local highs = rec.h or {}
            local lows = rec.l or {}
            local avails = rec.a or {}

            for dayKey, highVal in pairs(highs) do
                local dNum = tonumber(dayKey)
                local hi = tonumber(highVal)
                if dNum and hi and hi > 0 then
                    local lo = tonumber(lows[dayKey]) or hi
                    local av = tonumber(avails[dayKey]) or 1
                    local ts = AUCTIONATOR_EPOCH + (dNum * 86400) + 43200
                    ns.DB.RecordCandleSnapshot(house, itemID, ts, lo, hi, lo, hi, av)
                    anyDays = true
                end
            end

            if rec.m and tonumber(rec.m) and tonumber(rec.m) > 0 then
                local cur = ns.DB.GetQuote(itemID, house)
                if not cur or not cur.p then
                    ns.DB.RecordCandleSnapshot(house, itemID, ns.GetNow() - 3600, rec.m, rec.m, rec.m, rec.m, 1)
                    anyDays = true
                end
            end

            if anyDays then
                imported = imported + 1
            end
        end
    end
    return imported
end

function Import.FromAuctionator()
    -- AUCTIONATOR_VENDOR_PRICE_CACHE stores NPC *sell* prices, not merchant *buy* prices,
    -- so we deliberately do not import it into ns.DB.raw.vendorPrices.
    local vendorCount = 0

    local itemCount = 0
    if type(AUCTIONATOR_PRICE_DATABASE) == "table" then
        for realmKey, realmVal in pairs(AUCTIONATOR_PRICE_DATABASE) do
            if realmKey ~= "__dbversion" and type(realmVal) == "table" then
                local house = detectHouseFromRealmKey(realmKey)
                if realmVal.serialized and C_EncodingUtil and C_EncodingUtil.DeserializeCBOR then
                    for i = 1, #realmVal do
                        local ok, decoded = pcall(C_EncodingUtil.DeserializeCBOR, realmVal[i])
                        if ok and type(decoded) == "table" then
                            itemCount = itemCount + importDecodedRealmTable(decoded, house)
                        end
                    end
                elseif not realmVal.serialized then
                    itemCount = itemCount + importDecodedRealmTable(realmVal, house)
                end
            end
        end
    end

    if itemCount > 0 or vendorCount > 0 then
        ns.Emit("MARKET_UPDATED", nil, nil)
        ns.Print(string.format("Imported %d items and %d vendor prices from Auctionator.", itemCount, vendorCount))
    else
        ns.Print("No in-memory Auctionator data found (Auctionator is disabled). Run: python3 sync/import_auctionator.py")
    end
    return itemCount, vendorCount
end
