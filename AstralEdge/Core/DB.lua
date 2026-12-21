local addonName, ns = ...

local DB = {}
ns.DB = DB

local MAX_CANDLES = 48
local MAX_CANDLES_SUFFIXED = 12
local LIVE_CANDLE_BUCKET_SEC = 10
local MAX_LIVE_CANDLE_ITEMS = 12
local MAX_LIVE_CANDLES = 90
local LIVE_CANDLE_TTL_SEC = 1200
local EMPTY_CANDLES = {}
local MAX_LEDGER = 2000
local MAX_SEEN_MAIL = 3000
local HOUSES_DEFAULT = { "H", "BW", "A" }

local isInitialized = false
local cachedAutoMarketKey = nil
local countCache = {}
local countCacheVer = -1
local countCacheKey = nil
local liveMinuteCandles = {} -- session-only 1-minute candles: [mKey][house][itemID]
DB.marketVersion = 0

local DEFAULT_SETTINGS = {
    arbMode = "single", -- "single" | "transfer"
    transferFeePct = 0.01,
    maxSlippagePct = 0.02, -- 2% slippage guard on commodity buys
    liveRefreshSec = 5, -- 5s auto-refresh for selected item at AH
    maxAgeSec = 21600, -- 6 hours
    hardStaleSec = 86400, -- 24 hours
    showStale = false,
    hideThin = false,
    hideThinFaction = false,
    hideOutliers = false,
    skipSellBW = false,
    skipBuyBW = false,
    preferFactionSellInBest = true,
    useOlderPrices = true,
    includeLimitedVendor = true,
    minProfitCopper = 100, -- 1s
    minRoi = 0.10,
    marketKey = "auto",
    customBWHubs = {},
    openOnAH = false,
    showTooltips = true,
    showTooltipArbDE = true,
    showTooltipSources = true,
    showRecipeBreakdown = true,
    useCoinIcons = true,
    dbRetentionDays = 14,
    autoScan = true,
    autoScanInterval = 900,
    guildSync = false,
    bnSync = false,
    bnTrustedTags = {},
    chartTimeframe = "1H",
    chartStyle = "OHLC", -- "OHLC" | "LINE"
    chartHouse = nil,
    chartCompareHouse = "NONE",
    minimapAngle = 215,
    boostSlotOverrides = {},
    tourCompleted = false,
}

local function applyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if target[k] == nil then
            if type(v) == "table" then
                target[k] = {}
            else
                target[k] = v
            end
        end
    end
end

local function safeUInt(val)
    return math.max(0, math.floor(tonumber(val) or 0))
end

function ns.ComputeBookMetricsSorted(asks)
    if not asks or #asks == 0 then
        return 0, 0, 0
    end
    local totalQty = 0
    for i = 1, #asks do
        local row = asks[i]
        local p = row.price or row[1] or 0
        local q = row.qty or row[2] or 0
        if p > 0 and q > 0 then
            totalQty = totalQty + q
        end
    end
    if totalQty <= 0 then
        return 0, 0, 0
    end

    local lowestAsk = 0
    local ask2 = 0
    local loRank = math.floor((totalQty + 1) / 2)
    local hiRank = math.floor(totalQty / 2) + 1
    local cum = 0
    local pLo, pHi = nil, nil
    local depth5 = 0

    for i = 1, #asks do
        local row = asks[i]
        local p = row.price or row[1] or 0
        local q = row.qty or row[2] or 0
        if p > 0 and q > 0 then
            if lowestAsk == 0 then
                lowestAsk = p
            elseif ask2 == 0 and p > lowestAsk then
                ask2 = p
            end

            local cap = math.floor((lowestAsk * 105) / 100)
            if p <= cap then
                depth5 = depth5 + q
            end

            cum = cum + q
            if not pLo and cum >= loRank then
                pLo = p
            end
            if not pHi and cum >= hiRank then
                pHi = p
            end
        end
    end

    local bookMedian = math.floor(((pLo or 0) + (pHi or 0)) / 2)
    return bookMedian, ask2, depth5
end

function ns.ComputeBookMetricsFromMap(levelsMap)
    if not levelsMap then
        return 0, 0, 0
    end
    local sorted = {}
    for p, q in pairs(levelsMap) do
        if p and p > 0 and q and q > 0 then
            sorted[#sorted + 1] = { p, q }
        end
    end
    if #sorted == 0 then
        return 0, 0, 0
    end
    table.sort(sorted, function(a, b) return a[1] < b[1] end)
    return ns.ComputeBookMetricsSorted(sorted)
end

local function packCandle(ts, o, h, l, c, v)
    return string.format(
        "%.0f:%.0f:%.0f:%.0f:%.0f:%.0f",
        safeUInt(ts),
        safeUInt(o),
        safeUInt(h),
        safeUInt(l),
        safeUInt(c),
        safeUInt(v)
    )
end

local function unpackCandle(raw)
    if type(raw) == "table" then
        return tonumber(raw[1]), tonumber(raw[2]), tonumber(raw[3]), tonumber(raw[4]), tonumber(raw[5]), tonumber(raw[6]) or 0
    elseif type(raw) == "string" then
        local ts, o, h, l, c, v = string.match(raw, "^(%d+):(%d+):(%d+):(%d+):(%d+):(%d+)$")
        if ts then
            return tonumber(ts), tonumber(o), tonumber(h), tonumber(l), tonumber(c), tonumber(v) or 0
        end
    end
    return nil
end

local function candleTs(raw)
    if type(raw) == "table" then
        return tonumber(raw[1])
    elseif type(raw) == "string" then
        local ts = string.match(raw, "^(%d+):")
        return ts and tonumber(ts) or nil
    end
    return nil
end

local function ensureInit()
    if isInitialized and AstralEdgeDB and DB.raw == AstralEdgeDB then
        return
    end
    if not AstralEdgeDB then
        AstralEdgeDB = {}
    end
    AstralEdgeDB.settings = AstralEdgeDB.settings or {}
    applyDefaults(AstralEdgeDB.settings, DEFAULT_SETTINGS)
    if not AstralEdgeDB.settings._syncDisabledV1 then
        AstralEdgeDB.settings.guildSync = false
        AstralEdgeDB.settings.bnSync = false
        AstralEdgeDB.settings._syncDisabledV1 = true
    end

    AstralEdgeDB.markets = AstralEdgeDB.markets or {}
    AstralEdgeDB.chars = AstralEdgeDB.chars or {}
    AstralEdgeDB.ledger = AstralEdgeDB.ledger or {}
    AstralEdgeDB.costBasis = AstralEdgeDB.costBasis or {}
    AstralEdgeDB.charCostBasis = AstralEdgeDB.charCostBasis or {}
    AstralEdgeDB.seenMailKeys = AstralEdgeDB.seenMailKeys or {}
    AstralEdgeDB.customWrits = AstralEdgeDB.customWrits or {}
    AstralEdgeDB.waylaidCrates = AstralEdgeDB.waylaidCrates or {}
    AstralEdgeDB.watchlist = AstralEdgeDB.watchlist or {}
    AstralEdgeDB.vendorPrices = AstralEdgeDB.vendorPrices or { byName = {}, byID = {} }
    AstralEdgeDB.vendorPrices.byName = AstralEdgeDB.vendorPrices.byName or {}
    AstralEdgeDB.vendorPrices.byID = AstralEdgeDB.vendorPrices.byID or {}
    AstralEdgeDB.nameIndex = nil
    AstralEdgeDB.itemNames = AstralEdgeDB.itemNames or {}
    AstralEdgeDB.vendorSell = AstralEdgeDB.vendorSell or {}
    AstralEdgeDB.learnedRecipes = AstralEdgeDB.learnedRecipes or {}
    AstralEdgeDB.lastReplicateTs = AstralEdgeDB.lastReplicateTs or {}
    AstralEdgeDB.lastCharReplicateTs = AstralEdgeDB.lastCharReplicateTs or {}
    AstralEdgeDB.shopping = AstralEdgeDB.shopping or {}
    AstralEdgeDB.lastBrowseCount = AstralEdgeDB.lastBrowseCount or {}
    AstralEdgeDB.lastFullScanTs = AstralEdgeDB.lastFullScanTs or {}
    AstralEdgeDB.suffixedItems = AstralEdgeDB.suffixedItems or {}

    DB.raw = AstralEdgeDB
    DB.settings = AstralEdgeDB.settings
    isInitialized = true

    -- One-time cleanup: merge legacy "Name-" character keys (from empty GetRealmName()) into "Name"
    local legacyKeys = {}
    for k in pairs(AstralEdgeDB.chars) do
        if type(k) == "string" and string.sub(k, -1) == "-" then
            legacyKeys[#legacyKeys + 1] = k
        end
    end
    for i = 1, #legacyKeys do
        local k = legacyKeys[i]
        local clean = string.sub(k, 1, -2)
        local oldRec = AstralEdgeDB.chars[k]
        local curRec = AstralEdgeDB.chars[clean]
        if not curRec then
            AstralEdgeDB.chars[clean] = oldRec
        elseif oldRec then
            if (oldRec.updated or 0) > (curRec.updated or 0) then
                -- Preserve any non-empty bank/mail/ah tables from curRec if oldRec lacks them
                for _, tblName in ipairs({ "bags", "bank", "mail", "ah" }) do
                    if (not oldRec[tblName] or not next(oldRec[tblName])) and curRec[tblName] and next(curRec[tblName]) then
                        oldRec[tblName] = curRec[tblName]
                    end
                end
                AstralEdgeDB.chars[clean] = oldRec
            else
                for _, tblName in ipairs({ "bags", "bank", "mail", "ah" }) do
                    if (not curRec[tblName] or not next(curRec[tblName])) and oldRec[tblName] and next(oldRec[tblName]) then
                        curRec[tblName] = oldRec[tblName]
                    end
                end
            end
        end
        AstralEdgeDB.chars[k] = nil
    end

    -- Clean stale surname-less colliding keys on RegionalUniqueNames clients (e.g., old merged "Jp" key)
    if RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() and UnitName then
        local firstName, surname = UnitName("player")
        if firstName and firstName ~= "" and surname and surname ~= "" then
            AstralEdgeDB.chars[firstName] = nil
        end
    end

    local legacyCbKeys = {}
    for k in pairs(AstralEdgeDB.charCostBasis) do
        if type(k) == "string" and string.sub(k, -1) == "-" then
            legacyCbKeys[#legacyCbKeys + 1] = k
        end
    end
    for i = 1, #legacyCbKeys do
        local k = legacyCbKeys[i]
        local clean = string.sub(k, 1, -2)
        local oldCb = AstralEdgeDB.charCostBasis[k]
        local curCb = AstralEdgeDB.charCostBasis[clean]
        if not curCb then
            AstralEdgeDB.charCostBasis[clean] = oldCb
        elseif oldCb then
            for itemID, v in pairs(oldCb) do
                if not curCb[itemID] then
                    curCb[itemID] = v
                end
            end
        end
        AstralEdgeDB.charCostBasis[k] = nil
    end

    -- Normalize legacy "Name-" char names and remove exact back-to-back duplicate ledger entries
    if #AstralEdgeDB.ledger > 0 then
        local cleanedLedger = {}
        local prev = nil
        for i = 1, #AstralEdgeDB.ledger do
            local entry = AstralEdgeDB.ledger[i]
            if type(entry) == "table" then
                if type(entry.char) == "string" and string.sub(entry.char, -1) == "-" then
                    entry.char = string.sub(entry.char, 1, -2)
                end
                local isDup = prev
                    and prev.side == entry.side
                    and prev.name == entry.name
                    and prev.total == entry.total
                    and prev.qty == entry.qty
                    and prev.char == entry.char
                    and math.abs((entry.ts or 0) - (prev.ts or 0)) <= 5
                if not isDup then
                    cleanedLedger[#cleanedLedger + 1] = entry
                    prev = entry
                end
            end
        end
        AstralEdgeDB.ledger = cleanedLedger
    end

    AstralEdgeDB.seenMailKeys = AstralEdgeDB.seenMailKeys or {}
    if not AstralEdgeDB.cleanedSuffixNamesV1 then
        AstralEdgeDB.itemNames = {}
        AstralEdgeDB.cleanedSuffixNamesV1 = true
    end
    if not AstralEdgeDB.fixedBrowseCountV1 then
        AstralEdgeDB.lastBrowseCount = {}
        AstralEdgeDB.fixedBrowseCountV1 = true
    end
    if not AstralEdgeDB.migratedMinProfitV1 then
        if AstralEdgeDB.settings and AstralEdgeDB.settings.minProfitCopper == 2500 and math.abs((AstralEdgeDB.settings.minRoi or 0) - 0.12) < 0.001 then
            AstralEdgeDB.settings.minProfitCopper = 100
            AstralEdgeDB.settings.minRoi = 0.10
        end
        AstralEdgeDB.migratedMinProfitV1 = true
    end
    if not AstralEdgeDB.cleanedGenericSuffixedV1 then
        for _, bucket in pairs(AstralEdgeDB.markets) do
            if type(bucket) == "table" then
                for _, hTbl in pairs(bucket) do
                    if type(hTbl) == "table" then
                        for itemID, rec in pairs(hTbl) do
                            if type(rec) == "table" and ((rec.bySfx and next(rec.bySfx) ~= nil) or (rec.sfx and rec.sfx ~= 0 and rec.sfx ~= "")) then
                                AstralEdgeDB.suffixedItems[itemID] = true
                            end
                        end
                    end
                end
            end
        end
        for _, bucket in pairs(AstralEdgeDB.markets) do
            if type(bucket) == "table" then
                for _, hTbl in pairs(bucket) do
                    if type(hTbl) == "table" then
                        for itemID, rec in pairs(hTbl) do
                            if type(rec) == "table" and AstralEdgeDB.suffixedItems[itemID] then
                                local hasBySfx = (rec.bySfx and next(rec.bySfx) ~= nil)
                                local hasSfx = (rec.sfx and rec.sfx ~= 0 and rec.sfx ~= "")
                                if not hasBySfx and not hasSfx then
                                    rec.p = nil
                                    rec.q = 0
                                    rec.n = 0
                                    rec.lnk = nil
                                    rec.ilv = nil
                                end
                            end
                        end
                    end
                end
            end
        end
        AstralEdgeDB.cleanedGenericSuffixedV1 = true
    end

    -- Repair legacy non-commodity buyout/quantity division dips on real hourly candles (c1) & current quotes
    if not AstralEdgeDB.fixedNonCommDivV2 then
        for _, bucket in pairs(AstralEdgeDB.markets) do
            if type(bucket) == "table" then
                for _, hTbl in pairs(bucket) do
                    if type(hTbl) == "table" then
                        for _, rec in pairs(hTbl) do
                            if type(rec) == "table" then
                                local bestRef = rec.m or 0
                                if type(rec.c1) == "table" then
                                    for i = 1, #rec.c1 do
                                        local c = rec.c1[i]
                                        if type(c) == "table" and (c[3] or 0) > bestRef then
                                            bestRef = c[3]
                                        end
                                    end
                                    for i = 1, #rec.c1 do
                                        local c = rec.c1[i]
                                        if type(c) == "table" then
                                            local ref = math.max(c[3] or 0, rec.m or 0)
                                            local cutoff = math.floor(ref * 0.05)
                                            if ref >= 500 and (c[4] or 0) > 0 and c[4] < cutoff then
                                                local repairVal = ((c[3] or 0) >= cutoff) and c[3] or ref
                                                c[4] = repairVal
                                                if (c[2] or 0) < cutoff then c[2] = repairVal end
                                                if (c[3] or 0) < cutoff then c[3] = repairVal end
                                                if (c[5] or 0) < cutoff then c[5] = repairVal end
                                            end
                                        end
                                    end
                                end
                                if bestRef >= 500 and (not rec.p or rec.p < math.floor(bestRef * 0.05)) then
                                    rec.p = bestRef
                                end
                            end
                        end
                    end
                end
            end
        end
        AstralEdgeDB.fixedNonCommDiv = true
        AstralEdgeDB.fixedNonCommDivV2 = true
    end
end

DB.EnsureInit = ensureInit

function DB.DetectRuleset()
    if C_GameRules and C_GameRules.IsGameRuleActive and Enum and Enum.GameRule then
        local isPvP = Enum.GameRule.PvPRuleset and C_GameRules.IsGameRuleActive(Enum.GameRule.PvPRuleset)
        local isRP = Enum.GameRule.RPRuleset and C_GameRules.IsGameRuleActive(Enum.GameRule.RPRuleset)
        local isHC = Enum.GameRule.HardcoreRuleset and C_GameRules.IsGameRuleActive(Enum.GameRule.HardcoreRuleset)
        if isPvP and isRP then
            return "rppvp"
        elseif isPvP then
            return "pvp"
        elseif isRP then
            return "rp"
        elseif isHC then
            return "hardcore"
        end
        return "normal"
    end
    return "pvp"
end

function DB.DetectRegion()
    if GetCurrentRegionName then
        local r = GetCurrentRegionName()
        if r and r ~= "" then
            return string.lower(r)
        end
    end
    return "eu"
end

function DB.GetMarketKey()
    ensureInit()
    local pref = DB.settings.marketKey
    if pref and pref ~= "auto" and pref ~= "" then
        return pref
    end
    if C_GameRules and C_GameRules.IsGameRuleActive then
        if not cachedAutoMarketKey then
            cachedAutoMarketKey = DB.DetectRegion() .. "_" .. DB.DetectRuleset()
        end
        return cachedAutoMarketKey
    end
    if ns.SyncedMarket and ns.SyncedMarket.marketKey and ns.SyncedMarket.marketKey ~= "" then
        return ns.SyncedMarket.marketKey
    end
    return "default"
end

local function getSyncedHouseTable(house)
    local sm = ns.SyncedMarket
    if not sm or (sm.generatedAt or 0) <= 0 then
        return nil
    end
    local key = DB.GetMarketKey()
    if sm.markets and sm.markets[key] and sm.markets[key][house] then
        return sm.markets[key][house]
    end
    if sm.houses and sm.houses[house] then
        if not sm.marketKey or sm.marketKey == "" or sm.marketKey == "default" or sm.marketKey == key then
            return sm.houses[house]
        end
    end
    return nil
end

function DB.MarkSuffixedItem(itemID)
    if not itemID then
        return
    end
    ensureInit()
    AstralEdgeDB.suffixedItems[itemID] = true
end

function DB.IsSuffixedItem(itemID)
    if not itemID then
        return false
    end
    return (AstralEdgeDB and AstralEdgeDB.suffixedItems and AstralEdgeDB.suffixedItems[itemID] == true) or false
end

function DB.GetMarketBucket()
    ensureInit()
    local key = DB.GetMarketKey()
    if not AstralEdgeDB.markets[key] then
        AstralEdgeDB.markets[key] = { A = {}, H = {}, BW = {} }
    end
    local bucket = AstralEdgeDB.markets[key]
    bucket.A = bucket.A or {}
    bucket.H = bucket.H or {}
    bucket.BW = bucket.BW or {}
    return bucket
end

function DB.GetHouseTables(house)
    local bucket = DB.GetMarketBucket()
    return bucket[house], getSyncedHouseTable(house)
end

local function extractLinkSuffix(link)
    if ns.Compat and ns.Compat.GetItemSuffixFromLink then
        return ns.Compat.GetItemSuffixFromLink(link)
    end
    if type(link) ~= "string" then
        return 0
    end
    local sfx = string.match(link, "item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:|]+)")
    return (sfx and tonumber(sfx)) or 0
end

local function pruneBySfxTable(bySfx, maxEntries)
    if not bySfx or next(bySfx) == nil then
        return nil
    end
    if not maxEntries or maxEntries <= 0 then
        return bySfx
    end
    local count = 0
    for _ in pairs(bySfx) do
        count = count + 1
    end
    while count > maxEntries do
        local oldestKey = nil
        local oldestTs = nil
        for sfx, rec in pairs(bySfx) do
            local rt = rec.t or 0
            if not oldestTs or rt < oldestTs then
                oldestTs = rt
                oldestKey = sfx
            end
        end
        if not oldestKey then
            break
        end
        bySfx[oldestKey] = nil
        count = count - 1
    end
    return bySfx
end

local function findBySfxLinkAndIlv(tbl, targetName)
    if not tbl or type(targetName) ~= "string" or targetName == "" then
        return nil, nil
    end
    local targetLow = string.lower(targetName)
    for _, rec in pairs(tbl) do
        if type(rec) == "table" and rec.nm and string.lower(rec.nm) == targetLow then
            if rec.lnk and rec.lnk ~= "" then
                return rec.lnk, rec.ilv
            end
        end
    end
    return nil, nil
end

local velStatsCache = {}
local fullScanKeyMap = {}
local fullScanKeyMarket = nil

local function invalidateVelStats(house, itemID)
    if not house or not itemID then
        velStatsCache = {}
        return
    end
    local mKey = DB.GetMarketKey()
    local mTbl = velStatsCache[mKey]
    if mTbl and mTbl[house] then
        mTbl[house][itemID] = nil
    end
end

function DB.ClearLiveCandles(house)
    if not house then
        liveMinuteCandles = {}
        return
    end
    for _, mBuckets in pairs(liveMinuteCandles) do
        if type(mBuckets) == "table" and mBuckets[house] then
            mBuckets[house] = {}
        end
    end
end

function DB.RecordLivePrice(house, itemID, minPrice, qty, numListings, ts, itemMeta)
    if not house or not itemID or not minPrice or minPrice <= 0 then
        return
    end
    ts = ts or ns.GetNow()
    qty = ns.SafeNumber(qty, 0)
    numListings = ns.SafeNumber(numListings, 1)

    local bucket = DB.GetMarketBucket()
    local houseTbl = bucket[house]
    if not houseTbl then
        return
    end

    local entry = houseTbl[itemID]
    local isNewEntry = (entry == nil)
    if not entry then
        entry = { c1 = {} }
        houseTbl[itemID] = entry
    end

    local prevP, prevQ, prevT = entry.p, entry.q, entry.t or 0
    local maxAge = (DB.settings and DB.settings.maxAgeSec) or 21600
    local wasStale = (prevT == 0) or ((ts - prevT) > maxAge)
    local sfxChanged = false

    local link, suffix, ilvl = nil, 0, 0
    if type(itemMeta) == "string" then
        link = itemMeta
        suffix = extractLinkSuffix(link)
    elseif type(itemMeta) == "table" then
        link = itemMeta.link
        suffix = itemMeta.suffix or (link and extractLinkSuffix(link) or 0)
        ilvl = itemMeta.ilvl or 0
    end

    local isNewer = (ts >= (entry.t or 0))
    if isNewer then
        entry.p = math.floor(minPrice)
        entry.q = math.floor(qty)
        entry.n = math.floor(numListings)
        entry.t = ts
        if type(itemMeta) == "table" and itemMeta.bookMedian and itemMeta.bookMedian > 0 then
            entry.bm = math.floor(itemMeta.bookMedian)
            entry.a2 = math.floor(itemMeta.ask2 or 0)
            entry.d5 = math.floor(itemMeta.depth5 or 0)
        end
    end

    if isNewer or (not entry.lnk and (not entry.sfx or entry.sfx == 0)) then
        if link and link ~= "" then
            local lSfx = extractLinkSuffix(link)
            if lSfx ~= 0 then
                entry.lnk = link
                entry.sfx = lSfx
            end
        elseif suffix and suffix ~= 0 and suffix ~= "" then
            if entry.lnk and extractLinkSuffix(entry.lnk) ~= suffix then
                entry.lnk = nil
            end
            entry.sfx = suffix
            if ilvl and ilvl > 0 then
                entry.ilv = ilvl
            end
        elseif isNewer and suffix == 0 and itemMeta ~= nil then
            -- Explicit non-suffixed update clears stale metadata only when replacing with full metadata
            if type(itemMeta) == "table" and itemMeta.clearMeta then
                entry.lnk = nil
                entry.sfx = nil
                entry.ilv = nil
            end
        end
    end

    local bySfxMeta = (type(itemMeta) == "table") and itemMeta.bySfx or nil
    local replaceSfx = (type(itemMeta) == "table") and (itemMeta.replaceSfx == true) or false
    local pruneBefore = (type(itemMeta) == "table") and itemMeta.pruneBeforeTs or nil

    if (suffix and suffix ~= 0 and suffix ~= "") or (bySfxMeta and next(bySfxMeta) ~= nil) then
        DB.MarkSuffixedItem(itemID)
    end

    if replaceSfx then
        if bySfxMeta and next(bySfxMeta) ~= nil then
            local sfxMap = entry.bySfx
            if not sfxMap then
                sfxMap = {}
                entry.bySfx = sfxMap
            else
                for oldS in pairs(sfxMap) do
                    local v = bySfxMeta[oldS]
                    if not v or not v.p or v.p <= 0 then
                        sfxMap[oldS] = nil
                        sfxChanged = true
                    end
                end
            end
            for s, v in pairs(bySfxMeta) do
                if s and s ~= 0 and s ~= "" and v and v.p and v.p > 0 then
                    local prev = sfxMap[s]
                    local newP = math.floor(v.p)
                    local newQ = math.floor(v.q or 1)
                    if not prev or prev.p ~= newP or prev.q ~= newQ then
                        sfxChanged = true
                    end
                    local nm = v.nm
                    if (not nm or nm == "") and v.lnk and ns.Compat and ns.Compat.ExtractItemNameFromLink then
                        nm = ns.Compat.ExtractItemNameFromLink(v.lnk, true)
                    end
                    if (not nm or nm == "") and prev then
                        nm = prev.nm
                    end
                    local keepLnk = v.lnk or (prev and prev.lnk) or nil
                    local keepIlv = (v.ilv and v.ilv > 0) and v.ilv or (prev and prev.ilv) or nil
                    if (not keepLnk or keepLnk == "") and nm and nm ~= "" then
                        local nmLnk, nmIlv = findBySfxLinkAndIlv(sfxMap, nm)
                        if nmLnk then keepLnk = nmLnk end
                        if (not keepIlv or keepIlv == 0) and nmIlv and nmIlv > 0 then keepIlv = nmIlv end
                    end
                    if prev then
                        prev.p = newP
                        prev.q = newQ
                        prev.n = math.floor(v.n or 1)
                        prev.t = ts
                        prev.lnk = keepLnk
                        prev.ilv = keepIlv
                        prev.nm = (nm and nm ~= "") and nm or nil
                    else
                        sfxMap[s] = {
                            p = newP,
                            q = newQ,
                            n = math.floor(v.n or 1),
                            t = ts,
                            lnk = keepLnk,
                            ilv = keepIlv,
                            nm = (nm and nm ~= "") and nm or nil,
                        }
                    end
                end
            end
            entry.bySfx = pruneBySfxTable(sfxMap)
        elseif isNewer then
            if entry.bySfx ~= nil then
                sfxChanged = true
            end
            entry.bySfx = nil
        end
    else
        local allowPruneSfx = (bySfxMeta and next(bySfxMeta) ~= nil)
            or (suffix and suffix ~= 0 and suffix ~= "")
            or not DB.IsSuffixedItem(itemID)
        if pruneBefore and entry.bySfx and allowPruneSfx then
            for oldSfx, oldRec in pairs(entry.bySfx) do
                if (oldRec.t or 0) < pruneBefore then
                    entry.bySfx[oldSfx] = nil
                    sfxChanged = true
                end
            end
        end
        if bySfxMeta and next(bySfxMeta) ~= nil then
            entry.bySfx = entry.bySfx or {}
            for s, v in pairs(bySfxMeta) do
                if s and s ~= 0 and s ~= "" and v and v.p and v.p > 0 then
                    local prev = entry.bySfx[s]
                    if ts >= ((prev and prev.t) or 0) then
                        local newP = math.floor(v.p)
                        local newQ = math.floor(v.q or 1)
                        if not prev or prev.p ~= newP or prev.q ~= newQ then
                            sfxChanged = true
                        end
                        local keepLnk = v.lnk or (prev and prev.lnk) or nil
                        local keepNm = v.nm
                        if (not keepNm or keepNm == "") and v.lnk and ns.Compat and ns.Compat.ExtractItemNameFromLink then
                            keepNm = ns.Compat.ExtractItemNameFromLink(v.lnk, true)
                        end
                        if (not keepNm or keepNm == "") and prev then
                            keepNm = prev.nm
                        end
                        local keepIlv = (v.ilv and v.ilv > 0) and v.ilv or (prev and prev.ilv) or nil
                        if (not keepLnk or keepLnk == "") and keepNm and keepNm ~= "" then
                            local nmLnk, nmIlv = findBySfxLinkAndIlv(entry.bySfx, keepNm)
                            if nmLnk then keepLnk = nmLnk end
                            if (not keepIlv or keepIlv == 0) and nmIlv and nmIlv > 0 then keepIlv = nmIlv end
                        end
                        entry.bySfx[s] = {
                            p = newP,
                            q = newQ,
                            n = math.floor(v.n or 1),
                            t = ts,
                            lnk = keepLnk,
                            ilv = keepIlv,
                            nm = (keepNm and keepNm ~= "") and keepNm or nil,
                        }
                        if keepLnk and keepLnk ~= "" and keepNm and keepNm ~= "" then
                            local lowKeep = string.lower(keepNm)
                            for otherSfx, otherRec in pairs(entry.bySfx) do
                                if otherSfx ~= s and type(otherRec) == "table" and otherRec.nm and string.lower(otherRec.nm) == lowKeep then
                                    if not otherRec.lnk or otherRec.lnk == "" then
                                        otherRec.lnk = keepLnk
                                    end
                                    if (not otherRec.ilv or otherRec.ilv == 0) and keepIlv and keepIlv > 0 then
                                        otherRec.ilv = keepIlv
                                    end
                                end
                            end
                        end
                    end
                end
            end
        elseif suffix and suffix ~= 0 and suffix ~= "" then
            entry.bySfx = entry.bySfx or {}
            local prev = entry.bySfx[suffix]
            if ts >= ((prev and prev.t) or 0) then
                local newP = math.floor(minPrice)
                local newQ = math.floor(qty > 0 and qty or 1)
                if not prev or prev.p ~= newP or prev.q ~= newQ then
                    sfxChanged = true
                end
                local keepLnk = link or (prev and prev.lnk) or nil
                local keepNm = (link and ns.Compat and ns.Compat.ExtractItemNameFromLink and ns.Compat.ExtractItemNameFromLink(link, true))
                    or (prev and prev.nm) or nil
                local keepIlv = (ilvl and ilvl > 0) and ilvl or (prev and prev.ilv) or nil
                if (not keepLnk or keepLnk == "") and keepNm and keepNm ~= "" then
                    local nmLnk, nmIlv = findBySfxLinkAndIlv(entry.bySfx, keepNm)
                    if nmLnk then keepLnk = nmLnk end
                    if (not keepIlv or keepIlv == 0) and nmIlv and nmIlv > 0 then keepIlv = nmIlv end
                end
                entry.bySfx[suffix] = {
                    p = newP,
                    q = newQ,
                    n = math.floor(numListings > 0 and numListings or 1),
                    t = ts,
                    lnk = keepLnk,
                    ilv = keepIlv,
                    nm = (keepNm and keepNm ~= "") and keepNm or nil,
                }
                if keepLnk and keepLnk ~= "" and keepNm and keepNm ~= "" then
                    local lowKeep = string.lower(keepNm)
                    for otherSfx, otherRec in pairs(entry.bySfx) do
                        if otherSfx ~= suffix and type(otherRec) == "table" and otherRec.nm and string.lower(otherRec.nm) == lowKeep then
                            if not otherRec.lnk or otherRec.lnk == "" then
                                otherRec.lnk = keepLnk
                            end
                            if (not otherRec.ilv or otherRec.ilv == 0) and keepIlv and keepIlv > 0 then
                                otherRec.ilv = keepIlv
                            end
                        end
                    end
                end
            end
        end
        entry.bySfx = pruneBySfxTable(entry.bySfx)
    end

    if not entry.c1 then
        entry.c1 = {}
    end

    local maxC = ((entry.bySfx ~= nil) or DB.IsSuffixedItem(itemID)) and MAX_CANDLES_SUFFIXED or MAX_CANDLES
    local hourTs = math.floor(ts / 3600) * 3600
    local c1 = entry.c1
    local nC1 = #c1
    local lastRaw = (nC1 > 0) and c1[nC1] or nil
    local lt, lo, lh, ll, _, lv = unpackCandle(lastRaw)
    local c1Changed = false
    if lt and lt == hourTs then
        -- Update current hour OHLCV in-place as packed string
        local nh = (minPrice > (lh or minPrice)) and minPrice or (lh or minPrice)
        local nl = (minPrice < (ll or minPrice)) and minPrice or (ll or minPrice)
        local nv = math.max(lv or 0, qty)
        local packed = packCandle(hourTs, lo or minPrice, nh, nl, minPrice, nv)
        if c1[nC1] ~= packed then
            c1[nC1] = packed
            c1Changed = true
        end
    elseif not lt or hourTs > lt then
        c1[nC1 + 1] = packCandle(hourTs, minPrice, minPrice, minPrice, minPrice, qty)
        while #c1 > maxC do
            table.remove(c1, 1)
        end
        c1Changed = true
    end
    if c1Changed then
        invalidateVelStats(house, itemID)
    end

    -- Record in-memory 10-second candles only for live single-item Order Book queries (bounded LRU)
    if type(itemMeta) == "table" and itemMeta.recordMinute == true then
        local mKey = DB.GetMarketKey()
        local mBuckets = liveMinuteCandles[mKey]
        if not mBuckets then
            mBuckets = { A = {}, H = {}, BW = {} }
            liveMinuteCandles[mKey] = mBuckets
        end
        local hBuckets = mBuckets[house]
        if hBuckets then
            local mList = hBuckets[itemID]
            if not mList then
                local cnt = 0
                local oldestID, oldestTs = nil, nil
                for k, lst in pairs(hBuckets) do
                    cnt = cnt + 1
                    local lLast = lst and lst[#lst]
                    local tLast = (lLast and lLast[1]) or 0
                    if not oldestTs or tLast < oldestTs then
                        oldestTs = tLast
                        oldestID = k
                    end
                end
                if cnt >= MAX_LIVE_CANDLE_ITEMS and oldestID then
                    hBuckets[oldestID] = nil
                end
                mList = {}
                hBuckets[itemID] = mList
            end
            local bucketTs = math.floor(ts / LIVE_CANDLE_BUCKET_SEC) * LIVE_CANDLE_BUCKET_SEC
            local minKeepTs = ts - LIVE_CANDLE_TTL_SEC
            while #mList > 0 and (mList[1][1] or 0) < minKeepTs do
                table.remove(mList, 1)
            end
            local mLast = mList[#mList]
            if mLast and mLast[1] == bucketTs then
                if minPrice > mLast[3] then mLast[3] = minPrice end
                if minPrice < mLast[4] then mLast[4] = minPrice end
                mLast[5] = minPrice
                mLast[6] = qty
            elseif not mLast or bucketTs > mLast[1] then
                mList[#mList + 1] = { bucketTs, minPrice, minPrice, minPrice, minPrice, qty }
                while #mList > MAX_LIVE_CANDLES do
                    table.remove(mList, 1)
                end
            end
        end
    end

    local quoteChanged = isNewEntry or wasStale or sfxChanged or (entry.p ~= prevP) or (entry.q ~= prevQ)
    if quoteChanged then
        DB.marketVersion = (DB.marketVersion or 0) + 1
    end
end

function DB.RecordEmptyItem(house, itemID, ts, suffix)
    if not house or not itemID then
        return
    end
    ts = ts or ns.GetNow()
    local bucket = DB.GetMarketBucket()
    local houseTbl = bucket[house]
    local entry = houseTbl and houseTbl[itemID]
    if not entry then
        return
    end

    local hadData = false
    if suffix and suffix ~= 0 then
        if entry.bySfx then
            if entry.bySfx[suffix] ~= nil then
                hadData = true
            end
            entry.bySfx[suffix] = nil
            entry.bySfx = pruneBySfxTable(entry.bySfx)
        end
        if entry.sfx == suffix then
            hadData = true
            local bestSfx, bestRec = nil, nil
            if entry.bySfx then
                for s, rec in pairs(entry.bySfx) do
                    if rec and rec.p and rec.p > 0 and (not bestRec or rec.p < bestRec.p) then
                        bestSfx, bestRec = s, rec
                    end
                end
            end
            if bestRec then
                entry.p = bestRec.p
                entry.q = bestRec.q or 1
                entry.n = bestRec.n or 1
                entry.sfx = bestSfx
                entry.lnk = bestRec.lnk
                entry.ilv = bestRec.ilv
            else
                entry.p = nil
                entry.q = 0
                entry.n = 0
                entry.sfx = nil
                entry.lnk = nil
                entry.ilv = nil
            end
        end
    else
        hadData = (entry.p ~= nil) or ((entry.q or 0) > 0) or (entry.bySfx ~= nil)
        entry.p = nil
        entry.q = 0
        entry.n = 0
        entry.bySfx = nil
        entry.lnk = nil
        entry.sfx = nil
        entry.ilv = nil
    end
    entry.t = ts
    if hadData then
        DB.marketVersion = (DB.marketVersion or 0) + 1
    end
end

local scanTsCache = {}
local scanTsCacheVer = -1
local scanTsCacheKey = nil

function DB.GetLastFullScanTs(house)
    ensureInit()
    if not house or not AstralEdgeDB or not AstralEdgeDB.lastFullScanTs then
        return 0
    end
    local mKey = DB.GetMarketKey()
    if fullScanKeyMarket ~= mKey then
        fullScanKeyMap = {
            A = mKey .. "_A",
            H = mKey .. "_H",
            BW = mKey .. "_BW",
        }
        fullScanKeyMarket = mKey
    end
    return AstralEdgeDB.lastFullScanTs[fullScanKeyMap[house] or (mKey .. "_" .. house)] or 0
end

function DB.GetHouseLastScanTs(house)
    ensureInit()
    if not house then
        return 0
    end
    local fullTs = DB.GetLastFullScanTs(house)
    if fullTs and fullTs > 0 then
        return fullTs
    end
    local mKey = DB.GetMarketKey()
    local ver = DB.marketVersion or 0
    if scanTsCacheVer ~= ver or scanTsCacheKey ~= mKey then
        scanTsCache = {}
        scanTsCacheVer = ver
        scanTsCacheKey = mKey
    end
    if scanTsCache[house] ~= nil then
        return scanTsCache[house]
    end
    local newest = 0
    local bucket = DB.GetMarketBucket()
    local liveTbl = bucket and bucket[house]
    if type(liveTbl) == "table" then
        for _, entry in pairs(liveTbl) do
            if type(entry) == "table" and entry.t and entry.t > newest then
                newest = entry.t
            end
        end
    end
    local syncedTbl = getSyncedHouseTable(house)
    if type(syncedTbl) == "table" then
        for _, entry in pairs(syncedTbl) do
            if type(entry) == "table" and entry.t and entry.t > newest then
                newest = entry.t
            end
        end
    end
    scanTsCache[house] = newest
    return newest
end

function DB.GetHouseScanAge(house)
    local ts = DB.GetHouseLastScanTs(house)
    if not ts or ts <= 0 then
        return nil
    end
    return math.max(0, (ns.GetNow and ns.GetNow() or time()) - ts)
end

function DB.PruneAbsentAfterFullScan(house, scanStartTs, fullScanTs, skipIDs)
    if not house or not scanStartTs or scanStartTs <= 0 then
        return 0
    end
    fullScanTs = fullScanTs or ns.GetNow()
    ensureInit()
    AstralEdgeDB.lastFullScanTs = AstralEdgeDB.lastFullScanTs or {}
    AstralEdgeDB.lastFullScanTs[DB.GetMarketKey() .. "_" .. house] = fullScanTs

    local bucket = DB.GetMarketBucket()
    local houseTbl = bucket[house]
    if not houseTbl then
        return 0
    end

    local pruned = 0
    for id, entry in pairs(houseTbl) do
        if skipIDs and skipIDs[id] then
            -- Cold uncached item skipped to preserve existing suffix/price entries
        elseif type(entry) == "table" and (entry.t or 0) < scanStartTs then
            if entry.p ~= nil or (entry.q or 0) > 0 or entry.bySfx ~= nil then
                entry.p = nil
                entry.q = 0
                entry.n = 0
                entry.bySfx = nil
                entry.lnk = nil
                entry.sfx = nil
                entry.ilv = nil
                entry.t = fullScanTs
                pruned = pruned + 1
            end
        elseif type(entry) == "table" and entry.bySfx ~= nil then
            local sfxPruned = false
            for sfx, rec in pairs(entry.bySfx) do
                if type(rec) == "table" and (rec.t or 0) < scanStartTs then
                    entry.bySfx[sfx] = nil
                    pruned = pruned + 1
                    sfxPruned = true
                end
            end
            if sfxPruned then
                local bestSfx, bestRec = nil, nil
                local sumQ, sumN = 0, 0
                for sfx, rec in pairs(entry.bySfx) do
                    if type(rec) == "table" and rec.p and rec.p > 0 then
                        sumQ = sumQ + (rec.q or 1)
                        sumN = sumN + (rec.n or 1)
                        if not bestRec or rec.p < bestRec.p then
                            bestSfx, bestRec = sfx, rec
                        end
                    end
                end
                if bestRec then
                    entry.p = bestRec.p
                    entry.q = math.max(1, sumQ)
                    entry.n = math.max(1, sumN)
                    entry.sfx = bestSfx
                    entry.lnk = bestRec.lnk
                    entry.ilv = bestRec.ilv
                    entry.bySfx = pruneBySfxTable(entry.bySfx)
                else
                    entry.bySfx = nil
                    if entry.sfx ~= nil and entry.sfx ~= 0 then
                        entry.p = nil
                        entry.q = 0
                        entry.n = 0
                        entry.sfx = nil
                        entry.lnk = nil
                        entry.ilv = nil
                        entry.t = fullScanTs
                    end
                end
            end
        end
    end

    invalidateVelStats()
    DB.marketVersion = (DB.marketVersion or 0) + 1
    if ns.Pricing and ns.Pricing.InvalidateCaches then
        ns.Pricing.InvalidateCaches()
    end
    return pruned
end

function DB.RecordCandleSnapshot(house, itemID, ts, o, h, l, c, v)
    if not house or not itemID or not ts or not c or c <= 0 then
        return false
    end
    local bucket = DB.GetMarketBucket()
    local houseTbl = bucket[house]
    if not houseTbl then
        return false
    end

    local entry = houseTbl[itemID]
    if not entry then
        entry = { c1 = {} }
        houseTbl[itemID] = entry
    end
    if not entry.c1 then
        entry.c1 = {}
    end

    o = math.floor(o or c)
    h = math.floor(h or math.max(o, c))
    l = math.floor(l or math.min(o, c))
    c = math.floor(c)
    v = math.floor(v or 0)

    local hourTs = math.floor(ts / 3600) * 3600
    local c1 = entry.c1
    local foundIdx = nil
    local fo, fh, fl, fv = nil, nil, nil, nil
    for i = 1, #c1 do
        local ct, co, ch, cl, _, cv = unpackCandle(c1[i])
        if ct == hourTs then
            foundIdx = i
            fo, fh, fl, fv = co, ch, cl, cv
            break
        end
    end

    if foundIdx then
        local nh = (h > (fh or h)) and h or (fh or h)
        local nl = (l < (fl or l)) and l or (fl or l)
        local nv = math.max(fv or 0, v)
        c1[foundIdx] = packCandle(hourTs, fo or o, nh, nl, c, nv)
    else
        c1[#c1 + 1] = packCandle(hourTs, o, h, l, c, v)
        table.sort(c1, function(a, b) return (candleTs(a) or 0) < (candleTs(b) or 0) end)
        while #c1 > MAX_CANDLES do
            table.remove(c1, 1)
        end
    end

    invalidateVelStats(house, itemID)
    if ts > (entry.t or 0) then
        entry.p = c
        entry.q = v
        entry.n = entry.n or 1
        entry.t = ts
        DB.marketVersion = (DB.marketVersion or 0) + 1
        return true
    end
    DB.marketVersion = (DB.marketVersion or 0) + 1
    return false
end

function DB.GetQuote(itemID, house)
    if not itemID or not house then
        return nil
    end
    if house == "BEST" then
        local q = DB.GetBestQuote(itemID, "BEST")
        return q
    end
    local bucket = DB.GetMarketBucket()
    local live = bucket[house] and bucket[house][itemID]
    local syncedTbl = getSyncedHouseTable(house)
    local synced = syncedTbl and syncedTbl[itemID]
    if not synced then
        return live
    end
    local fullTs = DB.GetLastFullScanTs(house)
    local syncedValid = (fullTs == 0 or (synced.t or 0) >= fullTs)

    if live then
        if synced then
            -- Borrow synced median/velocity/turnover if live doesn't have it yet
            if not live.m and synced.m then
                live.m = synced.m
            end
            if not live.v and synced.v then
                live.v = synced.v
            end
            if not live.s24 and synced.s24 then
                live.s24 = synced.s24
            end
            if not live.s7 and synced.s7 then
                live.s7 = synced.s7
            end
            if not live.al7 and synced.al7 then
                live.al7 = synced.al7
            end
            if not live.st and synced.st then
                live.st = synced.st
            end
            if not live.sd and synced.sd then
                live.sd = synced.sd
            end
            if not live.sc and synced.sc then
                live.sc = synced.sc
            end
            if not live.bm and synced.bm and synced.bm > 0 then
                live.bm = synced.bm
            end
            if not live.a2 and synced.a2 and synced.a2 > 0 then
                live.a2 = synced.a2
            end
            if not live.d5 and synced.d5 and synced.d5 > 0 then
                live.d5 = synced.d5
            end
        end
        if syncedValid and (synced.t or 0) > (live.t or 0) then
            return synced
        end
        return live
    end
    if syncedValid then
        return synced
    end
    return nil
end

local function isQuoteFresh(q, now, maxAge, fallbackTs)
    if not q then
        return false
    end
    local t = (q.t and q.t > 0 and q.t) or (fallbackTs and fallbackTs > 0 and fallbackTs) or 0
    return t > 0 and (now - t) <= maxAge
end

function DB.GetSuffixQuote(itemID, house, suffix, suffixName)
    local hasSfx = (suffix ~= nil and suffix ~= 0 and suffix ~= "")
    local hasName = (type(suffixName) == "string" and suffixName ~= "")
    if not itemID or not house or (not hasSfx and not hasName) then
        return nil
    end
    if house == "BEST" then
        local houses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or HOUSES_DEFAULT
        local useOlder = not (DB.settings and DB.settings.useOlderPrices == false)
        local now = (ns.GetNow and ns.GetNow()) or time()
        local maxAge = (DB.settings and DB.settings.maxAgeSec) or 21600
        local bestAnyQ, bestAnyH = nil, nil
        local bestFreshQ, bestFreshH = nil, nil
        for i = 1, #houses do
            local h = houses[i]
            local q = DB.GetSuffixQuote(itemID, h, suffix, suffixName)
            if q and q.p and q.p > 0 then
                if not bestAnyQ or q.p < bestAnyQ.p then
                    bestAnyQ, bestAnyH = q, h
                end
                if not useOlder then
                    local baseQ = (not (q.t and q.t > 0)) and DB.GetQuote(itemID, h) or nil
                    if isQuoteFresh(q, now, maxAge, baseQ and baseQ.t) then
                        if not bestFreshQ or q.p < bestFreshQ.p then
                            bestFreshQ, bestFreshH = q, h
                        end
                    end
                end
            end
        end
        if not useOlder and bestFreshQ then
            return bestFreshQ, bestFreshH
        end
        return bestAnyQ, bestAnyH
    end
    local bucket = DB.GetMarketBucket()
    local live = bucket[house] and bucket[house][itemID]
    if not live then
        return nil
    end
    if hasSfx and live.bySfx and live.bySfx[suffix] and live.bySfx[suffix].p and live.bySfx[suffix].p > 0 then
        return live.bySfx[suffix]
    end
    if hasName and live.bySfx then
        local targetLow = string.lower(suffixName)
        local bestByName = nil
        for _, rec in pairs(live.bySfx) do
            if rec and rec.p and rec.p > 0 and rec.nm and string.lower(rec.nm) == targetLow then
                if not bestByName or rec.p < bestByName.p then
                    bestByName = rec
                end
            end
        end
        if bestByName then
            return bestByName
        end
    end
    if hasSfx and live.sfx == suffix and live.p and live.p > 0 then
        return live
    end
    return nil
end

function DB.GetBestQuote(itemID, house)
    if not itemID then
        return nil, nil
    end
    if house == "BEST" or (not house and ns.HouseDetect and ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode()) then
        local houses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW", "A" }
        local useOlder = not (DB.settings and DB.settings.useOlderPrices == false)
        local now = (ns.GetNow and ns.GetNow()) or time()
        local maxAge = (DB.settings and DB.settings.maxAgeSec) or 21600
        local bestAnyQ, bestAnyH = nil, nil
        local bestFreshQ, bestFreshH = nil, nil
        for i = 1, #houses do
            local h = houses[i]
            local q = DB.GetQuote(itemID, h)
            if q and q.p and q.p > 0 then
                if not bestAnyQ or q.p < bestAnyQ.p then
                    bestAnyQ, bestAnyH = q, h
                end
                if not useOlder and isQuoteFresh(q, now, maxAge) then
                    if not bestFreshQ or q.p < bestFreshQ.p then
                        bestFreshQ, bestFreshH = q, h
                    end
                end
            end
        end
        if not useOlder and bestFreshQ then
            return bestFreshQ, bestFreshH
        end
        if bestAnyQ then
            return bestAnyQ, bestAnyH
        end
        return nil, nil
    end
    local q = DB.GetQuote(itemID, house)
    return q, (q and house or nil)
end

function DB.GetSellQuote(itemID, house)
    if not itemID then
        return nil, nil
    end
    if house == "BEST" or (not house and ns.HouseDetect and ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode()) then
        local preferFaction = not (DB.settings and DB.settings.preferFactionSellInBest == false)
        local useOlder = not (DB.settings and DB.settings.useOlderPrices == false)
        local now = (ns.GetNow and ns.GetNow()) or time()
        local maxAge = (DB.settings and DB.settings.maxAgeSec) or 21600
        local factionH = (ns.HouseDetect and ns.HouseDetect.GetFactionHouse and ns.HouseDetect.GetFactionHouse()) or "H"
        local fq = preferFaction and DB.GetQuote(itemID, factionH) or nil
        if fq and fq.p and fq.p > 0 and (useOlder or isQuoteFresh(fq, now, maxAge)) then
            return fq, factionH
        end
        local houses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
        local bestAnyQ, bestAnyH, bestAnyNet = nil, nil, -1
        local bestFreshQ, bestFreshH, bestFreshNet = nil, nil, -1
        for i = 1, #houses do
            local h = houses[i]
            local q = DB.GetQuote(itemID, h)
            if q and q.p and q.p > 0 then
                local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[h]) or 0.05
                local net = math.floor(q.p * (1 - fee))
                if not bestAnyQ or net > bestAnyNet then
                    bestAnyQ, bestAnyH, bestAnyNet = q, h, net
                end
                if not useOlder and isQuoteFresh(q, now, maxAge) then
                    if not bestFreshQ or net > bestFreshNet then
                        bestFreshQ, bestFreshH, bestFreshNet = q, h, net
                    end
                end
            end
        end
        if not useOlder and bestFreshQ then
            return bestFreshQ, bestFreshH
        end
        if fq and fq.p and fq.p > 0 then
            return fq, factionH
        end
        if bestAnyQ then
            return bestAnyQ, bestAnyH
        end
        return nil, nil
    end
    local q = DB.GetQuote(itemID, house)
    return q, (q and house or nil)
end

function DB.GetItemDisplayMeta(itemID, preferredHouse)
    if not itemID then
        return nil, 0, 0
    end
    local order = {}
    if preferredHouse and preferredHouse ~= "BEST" then
        order[#order + 1] = preferredHouse
    end
    for _, h in ipairs({ "BW", "H", "A" }) do
        if h ~= preferredHouse then
            order[#order + 1] = h
        end
    end
    for i = 1, #order do
        local q = DB.GetQuote(itemID, order[i])
        if q and (q.lnk or (q.sfx and q.sfx ~= 0)) then
            return q.lnk, q.sfx or 0, q.ilv or 0
        end
    end
    return nil, 0, 0
end

local function unpackCandleList(rawList)
    if type(rawList) ~= "table" or #rawList == 0 then
        return EMPTY_CANDLES
    end
    local out = {}
    for i = 1, #rawList do
        local t, o, h, l, c, v = unpackCandle(rawList[i])
        if t then
            out[#out + 1] = { t, o, h, l, c, v }
        end
    end
    return out
end

local function mergeHourlyCandles(syncedEntry, liveEntry)
    local hasSync = syncedEntry and syncedEntry.c1 and #syncedEntry.c1 > 0
    local hasLive = liveEntry and liveEntry.c1 and #liveEntry.c1 > 0
    if not hasSync then
        return hasLive and unpackCandleList(liveEntry.c1) or EMPTY_CANDLES
    end
    if not hasLive then
        return unpackCandleList(syncedEntry.c1)
    end
    local byHour = {}
    if syncedEntry and syncedEntry.c1 then
        local sc = syncedEntry.c1
        for i = 1, #sc do
            local t, o, h, l, c, v = unpackCandle(sc[i])
            if t then
                byHour[t] = { t, o, h, l, c, v }
            end
        end
    end
    if liveEntry and liveEntry.c1 then
        local lc = liveEntry.c1
        for i = 1, #lc do
            local t, o, h, l, c, v = unpackCandle(lc[i])
            if t then
                local existing = byHour[t]
                if not existing then
                    byHour[t] = { t, o, h, l, c, v }
                else
                    existing[3] = math.max(existing[3], h)
                    existing[4] = math.min(existing[4], l)
                    existing[5] = c
                    existing[6] = math.max(existing[6], v)
                end
            end
        end
    end

    local hours = {}
    for hTs in pairs(byHour) do
        hours[#hours + 1] = hTs
    end
    table.sort(hours)

    local out = {}
    local startIdx = math.max(1, #hours - MAX_CANDLES + 1)
    for i = startIdx, #hours do
        out[#out + 1] = byHour[hours[i]]
    end
    return out
end

function DB.GetCandleVelocityStats(itemID, house)
    if not itemID or not house then
        return 0, 0
    end
    local mKey = DB.GetMarketKey()
    local mTbl = velStatsCache[mKey]
    local hTbl = mTbl and mTbl[house]
    local cached = hTbl and hTbl[itemID]
    if cached then
        return cached[1], cached[2]
    end

    local bucket = DB.GetMarketBucket()
    local live = bucket[house] and bucket[house][itemID]
    local c1 = (live and live.c1 and #live.c1 > 0) and live.c1 or nil
    if not c1 then
        local syncedTbl = getSyncedHouseTable(house)
        local synced = syncedTbl and syncedTbl[itemID]
        c1 = (synced and synced.c1 and #synced.c1 > 0) and synced.c1 or nil
    end
    if not c1 then
        if not mTbl then
            mTbl = {}
            velStatsCache[mKey] = mTbl
        end
        if not hTbl then
            hTbl = {}
            mTbl[house] = hTbl
        end
        hTbl[itemID] = { 0, 0 }
        return 0, 0
    end
    local numCandles = #c1
    local churn = 0
    local prevC, prevV = nil, nil
    for i = 1, numCandles do
        local raw = c1[i]
        local c, v
        if type(raw) == "string" then
            c, v = string.match(raw, ":(%d+):(%d+)$")
        elseif type(raw) == "table" then
            c, v = raw[5], raw[6] or 0
        end
        if c ~= nil then
            if prevC ~= nil and (c ~= prevC or v ~= prevV) then
                churn = churn + 1
            end
            prevC, prevV = c, v
        end
    end
    if not mTbl then
        mTbl = {}
        velStatsCache[mKey] = mTbl
    end
    if not hTbl then
        hTbl = {}
        mTbl[house] = hTbl
    end
    hTbl[itemID] = { numCandles, churn }
    return numCandles, churn
end

local function aggregateCandles(candles, bucketSec)
    if #candles == 0 then
        return candles
    end
    local out = {}
    local curBucket = nil
    local cur = nil
    for i = 1, #candles do
        local c = candles[i]
        local bTs = math.floor(c[1] / bucketSec) * bucketSec
        if bTs ~= curBucket then
            curBucket = bTs
            cur = { bTs, c[2], c[3], c[4], c[5], c[6] or 0 }
            out[#out + 1] = cur
        else
            if c[3] > cur[3] then
                cur[3] = c[3]
            end
            if c[4] < cur[4] then
                cur[4] = c[4]
            end
            cur[5] = c[5]
            cur[6] = (cur[6] or 0) + (c[6] or 0)
        end
    end
    return out
end

function DB.GetCandles(itemID, house, timeframe)
    local bucket = DB.GetMarketBucket()
    local live = bucket[house] and bucket[house][itemID]
    local syncedTbl = getSyncedHouseTable(house)
    local synced = syncedTbl and syncedTbl[itemID]
    local c1 = mergeHourlyCandles(synced, live)
    if timeframe == "LIVE" then
        if ns.HouseDetect and ns.HouseDetect.IsAtAH and not ns.HouseDetect.IsAtAH() then
            return {}
        end
        local mKey = DB.GetMarketKey()
        local mList = liveMinuteCandles[mKey] and liveMinuteCandles[mKey][house] and liveMinuteCandles[mKey][house][itemID]
        if mList and #mList > 0 then
            local nowTs = (ns.GetNow and ns.GetNow()) or time()
            local cutoff = nowTs - LIVE_CANDLE_TTL_SEC
            while #mList > 0 and (mList[1][1] or 0) < cutoff do
                table.remove(mList, 1)
            end
            if #mList > 0 then
                return mList
            end
        end
        return {}
    elseif timeframe == "4H" then
        return aggregateCandles(c1, 14400)
    elseif timeframe == "1D" then
        return aggregateCandles(c1, 86400)
    end
    return c1
end

function DB.GetAllKnownItemIDs()
    local seen = {}
    local bucket = DB.GetMarketBucket()
    for _, h in ipairs(ns.HOUSES) do
        if bucket[h] then
            for id in pairs(bucket[h]) do
                seen[id] = true
            end
        end
        local syncedTbl = getSyncedHouseTable(h)
        if syncedTbl then
            for id in pairs(syncedTbl) do
                seen[id] = true
            end
        end
    end
    if ns.DemandCatalog and ns.DemandCatalog.ITEMS then
        for id in pairs(ns.DemandCatalog.ITEMS) do
            seen[id] = true
        end
    end
    if DB.raw and DB.raw.watchlist then
        for id, on in pairs(DB.raw.watchlist) do
            if on then
                seen[id] = true
            end
        end
    end
    local out = {}
    for id in pairs(seen) do
        out[#out + 1] = id
    end
    return out
end

function DB.ToggleWatchlist(itemID)
    ensureInit()
    local wl = AstralEdgeDB.watchlist
    if wl[itemID] then
        wl[itemID] = nil
        return false
    end
    wl[itemID] = true
    return true
end

function DB.IsWatchlisted(itemID)
    ensureInit()
    return AstralEdgeDB.watchlist[itemID] == true
end

function DB.GetCustomWrits()
    ensureInit()
    return AstralEdgeDB.customWrits
end

function DB.SaveCustomWrit(entry)
    ensureInit()
    AstralEdgeDB.customWrits[entry.id] = entry
end

function DB.GetCharRecord(charKey)
    ensureInit()
    charKey = charKey or ns.GetCharKey()
    if not AstralEdgeDB.chars[charKey] then
        AstralEdgeDB.chars[charKey] = {
            faction = UnitFactionGroup and UnitFactionGroup("player") or "Alliance",
            realm = GetRealmName and GetRealmName() or "Forever",
            class = select(2, UnitClass("player")) or "WARRIOR",
            money = 0,
            bags = {},
            bank = {},
            mail = {},
            ah = {},
            profs = {},
            updated = 0,
        }
    else
        AstralEdgeDB.chars[charKey].profs = AstralEdgeDB.chars[charKey].profs or {}
    end
    return AstralEdgeDB.chars[charKey]
end

function DB.AppendLedger(entry)
    ensureInit()
    local ledger = AstralEdgeDB.ledger
    ledger[#ledger + 1] = entry
    if #ledger > MAX_LEDGER then
        table.remove(ledger, 1)
    end
end

function DB.MarkMailSeen(mailKey)
    ensureInit()
    local map = AstralEdgeDB.seenMailKeys
    if map[mailKey] then
        return false
    end
    map[mailKey] = ns.GetNow()
    -- Periodic light trim if huge
    local count = 0
    for _ in pairs(map) do
        count = count + 1
    end
    if count > MAX_SEEN_MAIL then
        local cutoff = ns.GetNow() - (35 * 86400)
        for k, ts in pairs(map) do
            if ts < cutoff then
                map[k] = nil
            end
        end
    end
    return true
end

function DB.CountHouseItems(house)
    local mKey = DB.GetMarketKey()
    local ver = DB.marketVersion or 0
    if countCacheVer ~= ver or countCacheKey ~= mKey then
        countCache = {}
        countCacheVer = ver
        countCacheKey = mKey
    end
    if countCache[house] ~= nil then
        return countCache[house]
    end

    local n = 0
    local seen = {}
    local fullTs = DB.GetLastFullScanTs(house)
    local bucket = DB.GetMarketBucket()
    if bucket[house] then
        for id, rec in pairs(bucket[house]) do
            seen[id] = true
            if rec and rec.p and rec.p > 0 then
                n = n + 1
            end
        end
    end
    local syncedTbl = getSyncedHouseTable(house)
    if syncedTbl then
        for id, rec in pairs(syncedTbl) do
            if not seen[id] and rec and rec.p and rec.p > 0 and (fullTs == 0 or (rec.t or 0) >= fullTs) then
                n = n + 1
            end
        end
    end
    countCache[house] = n
    return n
end

function DB.PruneOldData(maxDays)
    ensureInit()
    DB.ClearLiveCandles()
    maxDays = tonumber(maxDays) or (DB.settings and DB.settings.dbRetentionDays) or 14
    maxDays = math.max(1, math.min(90, maxDays))
    local now = ns.GetNow()
    local cutoff = now - (maxDays * 86400)
    local removedItems, trimmedCandles = 0, 0

    for _, bucket in pairs(AstralEdgeDB.markets or {}) do
        if type(bucket) == "table" then
            for i = 1, #ns.HOUSES do
                local houseTbl = bucket[ns.HOUSES[i]]
                if type(houseTbl) == "table" then
                    for itemID, entry in pairs(houseTbl) do
                        if type(entry) ~= "table" then
                            houseTbl[itemID] = nil
                            removedItems = removedItems + 1
                        else
                            local c1 = entry.c1
                            if type(c1) == "table" and #c1 > 0 then
                                local n = #c1
                                local w = 0
                                for idx = 1, n do
                                    local rawC = c1[idx]
                                    local cts = candleTs(rawC)
                                    if cts and cts >= cutoff then
                                        w = w + 1
                                        c1[w] = rawC
                                    else
                                        trimmedCandles = trimmedCandles + 1
                                    end
                                end
                                for idx = w + 1, n do
                                    c1[idx] = nil
                                end
                                local maxC = (entry.bySfx ~= nil or DB.IsSuffixedItem(itemID)) and MAX_CANDLES_SUFFIXED or MAX_CANDLES
                                if w > maxC then
                                    local drop = w - maxC
                                    for idx = 1, maxC do
                                        c1[idx] = c1[idx + drop]
                                    end
                                    for idx = maxC + 1, w do
                                        c1[idx] = nil
                                    end
                                    trimmedCandles = trimmedCandles + drop
                                end
                                if #c1 == 0 then
                                    entry.c1 = nil
                                end
                            end

                            if entry.bySfx then
                                for sfx, rec in pairs(entry.bySfx) do
                                    if type(rec) ~= "table" or (rec.t or 0) < cutoff then
                                        entry.bySfx[sfx] = nil
                                    end
                                end
                                entry.bySfx = pruneBySfxTable(entry.bySfx)
                                if not entry.bySfx or next(entry.bySfx) == nil then
                                    entry.bySfx = nil
                                end
                            end

                            local hasActiveP = (entry.p and entry.p > 0 and (entry.t or 0) >= cutoff)
                            local hasSfx = (entry.bySfx ~= nil)
                            local hasCandles = (entry.c1 ~= nil and #entry.c1 > 0)
                            if not hasActiveP and not hasSfx and not hasCandles then
                                houseTbl[itemID] = nil
                                removedItems = removedItems + 1
                            end
                        end
                    end
                end
            end
        end
    end

    local mailCutoff = now - (math.max(35, maxDays) * 86400)
    for k, ts in pairs(AstralEdgeDB.seenMailKeys or {}) do
        if (ts or 0) < mailCutoff then
            AstralEdgeDB.seenMailKeys[k] = nil
        end
    end

    -- Collect referenced itemIDs and prune orphaned itemNames / vendorSell entries
    local ref = {}
    for _, bucket in pairs(AstralEdgeDB.markets or {}) do
        if type(bucket) == "table" then
            for i = 1, #ns.HOUSES do
                local hTbl = bucket[ns.HOUSES[i]]
                if type(hTbl) == "table" then
                    for id in pairs(hTbl) do
                        local nid = tonumber(id)
                        if nid and nid > 0 then ref[nid] = true end
                    end
                end
            end
        end
    end
    for _, cr in pairs(AstralEdgeDB.chars or {}) do
        if type(cr) == "table" then
            for _, bagTbl in ipairs({ cr.bags, cr.bank, cr.mail, cr.ah }) do
                if type(bagTbl) == "table" then
                    for id, q in pairs(bagTbl) do
                        local nid = tonumber(id)
                        if nid and nid > 0 and (type(q) ~= "number" or q > 0) then ref[nid] = true end
                    end
                end
            end
        end
    end
    for id, on in pairs(AstralEdgeDB.watchlist or {}) do
        if on then ref[id] = true end
    end
    if type(AstralEdgeDB.shopping) == "table" then
        local lists = AstralEdgeDB.shopping.lists or AstralEdgeDB.shopping
        if type(lists) == "table" then
            for _, listRec in pairs(lists) do
                if type(listRec) == "table" then
                    local items = listRec.items or listRec
                    if type(items) == "table" then
                        for k, it in pairs(items) do
                            local nid = tonumber(k) or (type(it) == "table" and tonumber(it.itemID or it.id))
                            if nid and nid > 0 then ref[nid] = true end
                        end
                    end
                end
            end
        end
    end
    for _, w in pairs(AstralEdgeDB.learnedWrits or {}) do
        if type(w) == "table" then
            if w.writItemID then ref[w.writItemID] = true end
            if w.reqItemID then ref[w.reqItemID] = true end
        end
    end
    for _, w in pairs(AstralEdgeDB.customWrits or {}) do
        if type(w) == "table" then
            if w.writItemID then ref[w.writItemID] = true end
            if w.reqItemID then ref[w.reqItemID] = true end
        end
    end
    for cid, cRec in pairs(AstralEdgeDB.waylaidCrates or {}) do
        local ncid = tonumber(cid)
        if ncid and ncid > 0 then ref[ncid] = true end
        if type(cRec) == "table" and type(cRec.bundles) == "table" then
            for bi = 1, #cRec.bundles do
                local bid = cRec.bundles[bi] and cRec.bundles[bi].itemID
                if bid and bid > 0 then ref[bid] = true end
            end
        end
    end
    if AstralEdgeDB.vendorPrices and AstralEdgeDB.vendorPrices.byID then
        for id in pairs(AstralEdgeDB.vendorPrices.byID) do
            if tonumber(id) then ref[tonumber(id)] = true end
        end
    end
    for id in pairs(AstralEdgeDB.vendorLocations or {}) do
        if tonumber(id) then ref[tonumber(id)] = true end
    end
    for rid, lr in pairs(AstralEdgeDB.learnedRecipes or {}) do
        if tonumber(rid) then ref[tonumber(rid)] = true end
        if type(lr) == "table" then
            if lr.outputID then ref[lr.outputID] = true end
            if type(lr.mats) == "table" then
                for mi = 1, #lr.mats do
                    local mid = lr.mats[mi] and lr.mats[mi].id
                    if mid and mid > 0 then ref[mid] = true end
                end
            end
        end
    end
    for id in pairs(AstralEdgeDB.costBasis or {}) do
        if tonumber(id) then ref[tonumber(id)] = true end
    end
    for _, cc in pairs(AstralEdgeDB.charCostBasis or {}) do
        if type(cc) == "table" then
            for id in pairs(cc) do
                if tonumber(id) then ref[tonumber(id)] = true end
            end
        end
    end
    if ns.DemandCatalog and ns.DemandCatalog.ITEMS then
        for id in pairs(ns.DemandCatalog.ITEMS) do ref[id] = true end
    end
    if ns.VendorItems and ns.VendorItems.BY_ID then
        for id in pairs(ns.VendorItems.BY_ID) do ref[id] = true end
    end
    if ns.WritsData and ns.WritsData.BUILTIN_WRITS then
        for wi = 1, #ns.WritsData.BUILTIN_WRITS do
            local bw = ns.WritsData.BUILTIN_WRITS[wi]
            if bw then
                if bw.w then ref[bw.w] = true end
                if bw.r then ref[bw.r] = true end
            end
        end
    end
    if next(ref) ~= nil then
        for id in pairs(AstralEdgeDB.itemNames or {}) do
            if type(id) == "number" and not ref[id] then
                AstralEdgeDB.itemNames[id] = nil
            end
        end
        for id in pairs(AstralEdgeDB.vendorSell or {}) do
            if type(id) == "number" and not ref[id] then
                AstralEdgeDB.vendorSell[id] = nil
            end
        end
    end

    AstralEdgeDB.lastPruneTs = now
    if removedItems > 0 or trimmedCandles > 0 then
        invalidateVelStats()
        DB.marketVersion = (DB.marketVersion or 0) + 1
        if ns.Pricing and ns.Pricing.InvalidateCaches then
            ns.Pricing.InvalidateCaches()
        end
        ns.Emit("MARKET_UPDATED")
    end
    return removedItems, trimmedCandles
end

function DB.ResetMarketData(houseOrAll)
    ensureInit()
    invalidateVelStats()
    local mKey = DB.GetMarketKey()
    local bucket = DB.GetMarketBucket()
    local targets = (houseOrAll == "A" or houseOrAll == "H" or houseOrAll == "BW") and { houseOrAll } or ns.HOUSES
    for i = 1, #targets do
        local h = targets[i]
        bucket[h] = {}
        local rKey = mKey .. "_" .. h
        if AstralEdgeDB.lastReplicateTs then AstralEdgeDB.lastReplicateTs[rKey] = nil end
        if AstralEdgeDB.lastFullScanTs then AstralEdgeDB.lastFullScanTs[rKey] = nil end
        if AstralEdgeDB.lastBrowseCount then AstralEdgeDB.lastBrowseCount[rKey] = nil end
        if liveMinuteCandles[mKey] and liveMinuteCandles[mKey][h] then
            liveMinuteCandles[mKey][h] = {}
        end
    end
    DB.marketVersion = (DB.marketVersion or 0) + 1
    if ns.Pricing and ns.Pricing.InvalidateCaches then
        ns.Pricing.InvalidateCaches()
    end
    ns.Emit("MARKET_UPDATED")
    return true
end

function DB.GetStats()
    ensureInit()
    local a = DB.CountHouseItems("A")
    local h = DB.CountHouseItems("H")
    local bw = DB.CountHouseItems("BW")
    local bucket = DB.GetMarketBucket()
    local totalRecs, totalCandles, totalSuffixes = 0, 0, 0
    for i = 1, #ns.HOUSES do
        local houseTbl = bucket[ns.HOUSES[i]]
        if type(houseTbl) == "table" then
            for _, entry in pairs(houseTbl) do
                if type(entry) == "table" then
                    totalRecs = totalRecs + 1
                    if type(entry.c1) == "table" then
                        totalCandles = totalCandles + #entry.c1
                    end
                    if type(entry.bySfx) == "table" then
                        for _ in pairs(entry.bySfx) do
                            totalSuffixes = totalSuffixes + 1
                        end
                    end
                end
            end
        end
    end
    local liveMinCount = 0
    for _, mBucket in pairs(liveMinuteCandles) do
        if type(mBucket) == "table" then
            for _, hBucket in pairs(mBucket) do
                if type(hBucket) == "table" then
                    for _ in pairs(hBucket) do
                        liveMinCount = liveMinCount + 1
                    end
                end
            end
        end
    end
    local nameCount = 0
    for _ in pairs(AstralEdgeDB.itemNames or {}) do
        nameCount = nameCount + 1
    end
    local memKb = 0
    if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
        UpdateAddOnMemoryUsage()
        memKb = GetAddOnMemoryUsage(addonName) or 0
    end
    return {
        a = a,
        h = h,
        bw = bw,
        totalRecs = totalRecs,
        totalCandles = totalCandles,
        totalSuffixes = totalSuffixes,
        liveMinCount = liveMinCount,
        nameCount = nameCount,
        ledgerCount = #(AstralEdgeDB.ledger or {}),
        memKb = memKb,
    }
end

local function schedulePackCandlesMigration()
    if not AstralEdgeDB or AstralEdgeDB.packedCandlesV1 then
        return
    end
    local houseTables = {}
    for _, bucket in pairs(AstralEdgeDB.markets or {}) do
        if type(bucket) == "table" then
            for _, hTbl in pairs(bucket) do
                if type(hTbl) == "table" then
                    houseTables[#houseTables + 1] = hTbl
                end
            end
        end
    end
    if #houseTables == 0 then
        AstralEdgeDB.packedCandlesV1 = true
        return
    end

    local hIdx = 1
    local curKey = nil
    local function stepPackChunk()
        if not AstralEdgeDB or AstralEdgeDB.packedCandlesV1 then
            return
        end
        local processed = 0
        while hIdx <= #houseTables and processed < 400 do
            local hTbl = houseTables[hIdx]
            local okNext, nxtKey, rec = pcall(next, hTbl, curKey)
            if not okNext or nxtKey == nil then
                hIdx = hIdx + 1
                curKey = nil
            else
                curKey = nxtKey
                processed = processed + 1
                if type(rec) == "table" and type(rec.c1) == "table" then
                    for i = 1, #rec.c1 do
                        local c = rec.c1[i]
                        if type(c) == "table" then
                            rec.c1[i] = packCandle(c[1], c[2], c[3], c[4], c[5], c[6])
                        end
                    end
                end
            end
        end
        if hIdx <= #houseTables then
            if C_Timer and C_Timer.After then
                C_Timer.After(0.05, stepPackChunk)
            else
                while hIdx <= #houseTables do
                    stepPackChunk()
                end
            end
        else
            AstralEdgeDB.packedCandlesV1 = true
        end
    end

    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, stepPackChunk)
    else
        pcall(stepPackChunk)
    end
end

local CONSUMABLE_CAT_MAP = {
    Flasks = true,
    Elixirs = true,
    Potions = true,
    ["Weapon Oils"] = true,
    Engineering = true,
    Food = true,
}

local function inferPulseCategory(itemID)
    local meta = ns.DemandCatalog and ns.DemandCatalog.GetItemMeta and ns.DemandCatalog.GetItemMeta(itemID) or nil
    if not meta then
        return "Trade Goods"
    end
    local sub = meta.sub or ""
    if sub == "Flask" then
        return "Flasks"
    elseif sub == "Herb" then
        return "Herbs"
    elseif sub == "Engineering" then
        return "Engineering"
    elseif sub == "Oil" or sub == "Stone" then
        return "Weapon Oils"
    elseif sub == "Consumable" then
        local nm = string.lower(meta.name or "")
        if string.find(nm, "elixir", 1, true) then
            return "Elixirs"
        end
        return "Potions"
    elseif sub == "Food" then
        return "Food"
    elseif sub ~= "" then
        return sub
    end
    return meta.cat or "Trade Goods"
end

function DB.GetItemAnalytics(itemID, house)
    ensureInit()
    local effHouse = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse()) or "H"
    local q = nil
    if effHouse == "BEST" then
        q, effHouse = DB.GetBestQuote(itemID, "BEST")
        effHouse = effHouse or "H"
    else
        q = DB.GetQuote(itemID, effHouse)
    end
    if not q or not q.p or q.p <= 0 then
        return nil
    end

    local c1 = DB.GetCandles(itemID, effHouse, "1H")
    local avgListed = q.al7 or 0
    if avgListed <= 0 and c1 and #c1 > 0 then
        local vSum, vCnt = 0, 0
        for i = 1, #c1 do
            local v = c1[i][6] or 0
            if v > 0 then
                vSum = vSum + v
                vCnt = vCnt + 1
            end
        end
        avgListed = (vCnt > 0) and math.max(1, math.floor((vSum / vCnt) + 0.5)) or (q.q or 0)
    end
    if avgListed <= 0 then
        avgListed = q.q or 0
    end

    local listedNow = q.q or 0
    local supplyChangePct = 0
    if q.sd ~= nil then
        supplyChangePct = q.sd / 10
    elseif avgListed > 0 then
        supplyChangePct = math.floor((((listedNow - avgListed) / avgListed) * 1000) + 0.5) / 10
    end

    local priceVs7dPct = 0
    if q.m and q.m > 0 then
        priceVs7dPct = math.floor((((q.p - q.m) / q.m) * 1000) + 0.5) / 10
    end

    local sold7d = q.s7 or 0
    local sellThroughPct = q.st and (q.st / 10) or 0
    local conf = q.sc or "EST"
    if sold7d <= 0 and c1 and #c1 >= 2 then
        -- Local dump fallback: price-supported hourly inventory absorption scaled to 7d
        local absorbed = 0
        for i = 2, #c1 do
            local prevC = c1[i - 1][5] or 0
            local prevV = c1[i - 1][6] or 0
            local curC = c1[i][5] or 0
            local curV = c1[i][6] or 0
            if prevV > curV and prevC > 0 and curC >= (prevC * 0.95) then
                absorbed = absorbed + (prevV - curV)
            end
        end
        local spanSec = math.max(3600, (c1[#c1][1] or 0) - (c1[1][1] or 0))
        local scale = math.min(7, (7 * 86400) / spanSec)
        sold7d = math.floor((absorbed * scale) + 0.5)
        conf = "EST"
    end
    if sellThroughPct <= 0 and (sold7d + avgListed) > 0 then
        sellThroughPct = math.floor(((sold7d / (sold7d + avgListed)) * 1000) + 0.5) / 10
    end

    local refPrice = (q.m and q.m > 0) and q.m or q.p
    local listedValue = q.p * listedNow
    local goldFlow7d = sold7d * refPrice

    local bm = q.bm or 0
    local a2 = q.a2 or 0
    local d5 = q.d5 or 0
    if bm <= 0 and ns.Scanner and ns.Scanner.GetOrderBook and ns.ComputeBookMetricsSorted then
        local book = ns.Scanner.GetOrderBook(itemID)
        if book and book.house == effHouse and book.asks and #book.asks > 0 then
            bm, a2, d5 = ns.ComputeBookMetricsSorted(book.asks)
        end
    end

    return {
        itemID = itemID,
        house = effHouse,
        price = q.p,
        median7d = q.m or q.p,
        listedNow = listedNow,
        avgListed7d = avgListed,
        supplyChangePct = supplyChangePct,
        priceVs7dPct = priceVs7dPct,
        sold24h = q.s24 or 0,
        sold7d = sold7d,
        sellThroughPct = sellThroughPct,
        goldFlow7d = goldFlow7d,
        listedValue = listedValue,
        confidence = conf,
        bookMedian = bm,
        ask2 = a2,
        depth5 = d5,
    }
end

function DB.GetMarketPulseSummary(house)
    ensureInit()
    local sm = ns.SyncedMarket and ns.SyncedMarket.analytics or nil
    local goldFlow7d = (sm and sm.goldFlow7d) or 0
    local unitsSold7d = (sm and sm.unitsSold7d) or 0
    local listedValue = (sm and sm.listedValue) or 0
    local shockCount = (sm and sm.shockCount) or 0
    local dow = {}

    if sm and sm.dow and #sm.dow > 0 then
        for i = 1, #sm.dow do
            dow[#dow + 1] = sm.dow[i]
        end
    end

    if #dow == 0 then
        local effH = (house == "BEST" or not house)
            and ((ns.HouseDetect and ns.HouseDetect.GetPreferredHouse and ns.HouseDetect.GetPreferredHouse()) or "H")
            or house
        local ids = DB.GetAllKnownItemIDs()
        local buckets = {}
        local calcFlow, calcUnits, calcVal, calcShocks = 0, 0, 0, 0

        local function addToBucket(cat, wday, pct)
            local b = buckets[cat]
            if not b then
                b = { sum = { 0, 0, 0, 0, 0, 0, 0 }, cnt = { 0, 0, 0, 0, 0, 0, 0 } }
                buckets[cat] = b
            end
            b.sum[wday] = b.sum[wday] + pct
            b.cnt[wday] = b.cnt[wday] + 1
        end

        for i = 1, #ids do
            local id = ids[i]
            local an = DB.GetItemAnalytics(id, effH)
            if an then
                calcFlow = calcFlow + (an.goldFlow7d or 0)
                calcUnits = calcUnits + (an.sold7d or 0)
                calcVal = calcVal + (an.listedValue or 0)
                if (an.avgListed7d or 0) >= 5 and (an.supplyChangePct or 0) <= -25 then
                    calcShocks = calcShocks + 1
                end
                local c1 = DB.GetCandles(id, effH, "1H")
                if c1 and #c1 > 0 and date then
                    local meanSum, meanCnt = 0, 0
                    for j = 1, #c1 do
                        local cl = c1[j][5] or 0
                        if cl > 0 then
                            meanSum = meanSum + cl
                            meanCnt = meanCnt + 1
                        end
                    end
                    if meanCnt > 0 and meanSum > 0 then
                        local mean = meanSum / meanCnt
                        local cat = inferPulseCategory(id)
                        for j = 1, #c1 do
                            local ts = c1[j][1] or 0
                            local cl = c1[j][5] or 0
                            if ts > 0 and cl > 0 then
                                local okD, dt = pcall(date, "!*t", ts)
                                if okD and dt and dt.wday and dt.wday >= 1 and dt.wday <= 7 then
                                    local pct = ((cl - mean) / mean) * 100
                                    addToBucket(cat, dt.wday, pct)
                                    if CONSUMABLE_CAT_MAP[cat] then
                                        addToBucket("All Consumables", dt.wday, pct)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        if goldFlow7d == 0 then goldFlow7d = calcFlow end
        if unitsSold7d == 0 then unitsSold7d = calcUnits end
        if listedValue == 0 then listedValue = calcVal end
        if shockCount == 0 then shockCount = calcShocks end

        for cat, b in pairs(buckets) do
            local days = {}
            local buyDay, sellDay = 1, 1
            local minV, maxV = 1e9, -1e9
            for d = 1, 7 do
                local v = (b.cnt[d] > 0) and (math.floor(((b.sum[d] / b.cnt[d]) * 10) + 0.5) / 10) or 0
                days[d] = v
                if v < minV then
                    minV = v
                    buyDay = d
                end
                if v > maxV then
                    maxV = v
                    sellDay = d
                end
            end
            dow[#dow + 1] = {
                cat = cat,
                days = days,
                buy = buyDay,
                sell = sellDay,
                swing = math.floor(((maxV - minV) * 10) + 0.5) / 10,
            }
        end
        table.sort(dow, function(a, b)
            local aAll = (a.cat == "All Consumables")
            local bAll = (b.cat == "All Consumables")
            if aAll ~= bAll then
                return aAll
            end
            return (a.swing or 0) > (b.swing or 0)
        end)
    end

    return {
        goldFlow7d = goldFlow7d,
        unitsSold7d = unitsSold7d,
        listedValue = listedValue,
        shockCount = shockCount,
        dow = dow,
    }
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGOUT")
loader:SetScript("OnEvent", function(self, event, loadedName)
    if event == "ADDON_LOADED" and loadedName == addonName then
        pcall(ensureInit)
        if not AstralEdgeDB.dbCompactV1 then
            AstralEdgeDB.dbCompactV1 = true
            pcall(DB.PruneOldData)
        end
        ns.Emit("DB_READY")
        schedulePackCandlesMigration()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGOUT" then
        if isInitialized and AstralEdgeDB and (ns.GetNow() - (AstralEdgeDB.lastPruneTs or 0)) >= 43200 then
            pcall(DB.PruneOldData)
        end
    end
end)

if ns.On then
    ns.On("AH_CLOSED", function()
        DB.ClearLiveCandles()
    end)
end
