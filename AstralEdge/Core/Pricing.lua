local _, ns = ...

local Pricing = {}
ns.Pricing = Pricing

local EMPTY_ROUTES = {}
local VEL_HOUSE_ORDER = { "H", "A", "BW" }

local function isRouteAllowed(src, dst, mode)
    if src == dst then
        return false
    end
    if ns.DB and ns.DB.settings then
        if ns.DB.settings.skipSellBW and dst == "BW" then
            return false
        end
        if ns.DB.settings.skipBuyBW and src == "BW" then
            return false
        end
    end
    if mode == "transfer" then
        return true
    end
    -- Single-account mode requires at least one leg on Blackwater (unless cross-faction transfer enabled)
    return src == "BW" or dst == "BW"
end

function Pricing.ComputeRoute(src, dst, srcQuote, dstQuote, mode)
    if not srcQuote or not dstQuote or not srcQuote.p or not dstQuote.p then
        return nil
    end
    if srcQuote.p <= 0 or dstQuote.p <= 0 then
        return nil
    end
    if (srcQuote.q ~= nil and srcQuote.q <= 0) or (dstQuote.q ~= nil and dstQuote.q <= 0) then
        return nil
    end

    local dstFee = ns.HOUSE_FEE[dst] or 0.05
    local extraXfer = 0
    if mode == "transfer" and ((src == "A" and dst == "H") or (src == "H" and dst == "A")) then
        extraXfer = ns.DB.settings.transferFeePct or 0.01
    end

    local netSell = math.floor(dstQuote.p * (1 - dstFee - extraXfer))
    local profit = netSell - srcQuote.p
    local roi = profit / srcQuote.p

    local now = ns.GetNow()
    local maxAge = ns.DB.settings.maxAgeSec or 21600
    local ageSrc = math.max(0, now - (srcQuote.t or 0))
    local ageDst = math.max(0, now - (dstQuote.t or 0))
    local isStale = (ageSrc > maxAge) or (ageDst > maxAge)

    local dstQty = dstQuote.q or 0
    local med = dstQuote.m or srcQuote.m
    local isSpike = (med and med > 0 and dstQuote.p >= med * 2.5) or false
    local isThin = (dstQty <= 2) or isSpike

    return {
        src = src,
        dst = dst,
        srcPrice = srcQuote.p,
        dstPrice = dstQuote.p,
        srcQty = srcQuote.q or 0,
        dstQty = dstQty,
        netSell = netSell,
        profit = profit,
        roi = roi,
        ageSrc = ageSrc,
        ageDst = ageDst,
        maxAgeSeen = math.max(ageSrc, ageDst),
        isStale = isStale,
        isThin = isThin,
        isOutlier = isSpike,
        outlierRatio = isSpike and (dstQuote.p / med) or nil,
        outlierSource = isSpike and "median" or nil,
        baseRefPrice = isSpike and med or nil,
        isXfer = (src ~= "BW" and dst ~= "BW"),
    }
end

local function isSuffixedQuote(q)
    if not q then
        return false
    end
    if q.sfx and q.sfx ~= 0 and q.sfx ~= "" then
        return true
    end
    if q.bySfx and next(q.bySfx) ~= nil then
        return true
    end
    return false
end

local function getSuffixMap(q)
    if not q then
        return nil
    end
    if q.bySfx and next(q.bySfx) ~= nil then
        return q.bySfx
    end
    if q.sfx and q.sfx ~= 0 and q.sfx ~= "" and q.p and q.p > 0 then
        return { [q.sfx] = q }
    end
    return nil
end

local function resolveSuffixDisplayName(itemID, srcSfx, dstSfx)
    if srcSfx and srcSfx.nm and srcSfx.nm ~= "" then
        return srcSfx.nm
    end
    if dstSfx and dstSfx.nm and dstSfx.nm ~= "" then
        return dstSfx.nm
    end
    local lnk = (srcSfx and srcSfx.lnk) or (dstSfx and dstSfx.lnk)
    if lnk and ns.Compat and ns.Compat.ExtractItemNameFromLink then
        local nm = ns.Compat.ExtractItemNameFromLink(lnk, true)
        if nm and nm ~= "" then
            return nm
        end
    end
    return ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(itemID, lnk) or ("Item #" .. tostring(itemID))
end

function Pricing.ComputeArbitrageRoutes(itemID, mode, filterSuffix, filterSuffixName, skipQuotesReturn)
    mode = mode or (ns.DB and ns.DB.settings and ns.DB.settings.arbMode) or "single"
    local qA = ns.DB.GetQuote(itemID, "A")
    local qH = ns.DB.GetQuote(itemID, "H")
    local qBW = ns.DB.GetQuote(itemID, "BW")

    if skipQuotesReturn then
        local presentCount = (qA and 1 or 0) + (qH and 1 or 0) + (qBW and 1 or 0)
        if presentCount < 2 then
            return EMPTY_ROUTES, nil
        end
    end

    local hasFilterSfx = (filterSuffix ~= nil and filterSuffix ~= 0 and filterSuffix ~= "")
    local hasFilterName = (type(filterSuffixName) == "string" and filterSuffixName ~= "")
    local anySuffixed = hasFilterSfx or hasFilterName
        or isSuffixedQuote(qA)
        or isSuffixedQuote(qH)
        or isSuffixedQuote(qBW)
        or (ns.DB and ns.DB.IsSuffixedItem and ns.DB.IsSuffixedItem(itemID))

    local quotes = (not skipQuotesReturn or anySuffixed) and { A = qA, H = qH, BW = qBW } or nil

    if not anySuffixed then
        local bestProfit = 0
        local bestSrc, bestDst, bestSrcQ, bestDstQ = nil, nil, nil, nil
        local houses = ns.HOUSES
        local xferFee = (mode == "transfer" and ns.DB and ns.DB.settings and ns.DB.settings.transferFeePct) or 0.01
        for i = 1, #houses do
            local src = houses[i]
            local srcQ = (src == "A" and qA) or (src == "H" and qH) or qBW
            if srcQ and srcQ.p and srcQ.p > 0 and (srcQ.q == nil or srcQ.q > 0) then
                for j = 1, #houses do
                    local dst = houses[j]
                    if isRouteAllowed(src, dst, mode) then
                        local dstQ = (dst == "A" and qA) or (dst == "H" and qH) or qBW
                        if dstQ and dstQ.p and dstQ.p > 0 and (dstQ.q == nil or dstQ.q > 0) then
                            local dstFee = ns.HOUSE_FEE[dst] or 0.05
                            local extraXfer = (mode == "transfer" and ((src == "A" and dst == "H") or (src == "H" and dst == "A"))) and xferFee or 0
                            local netSell = math.floor(dstQ.p * (1 - dstFee - extraXfer))
                            local prof = netSell - srcQ.p
                            if prof > 0 and prof > bestProfit then
                                bestProfit = prof
                                bestSrc, bestDst, bestSrcQ, bestDstQ = src, dst, srcQ, dstQ
                            end
                        end
                    end
                end
            end
        end
        if not bestSrc then
            return EMPTY_ROUTES, quotes
        end
        local best = Pricing.ComputeRoute(bestSrc, bestDst, bestSrcQ, bestDstQ, mode)
        if not best or best.profit <= 0 then
            return EMPTY_ROUTES, quotes
        end
        return { best }, quotes
    end

    local routes = {}

    -- Apples-to-apples matching for random-enchantment / suffixed items:
    -- match identical suffix IDs or identical normalized suffixed item names across houses.
    local sfxMaps = {
        A = getSuffixMap(quotes.A),
        H = getSuffixMap(quotes.H),
        BW = getSuffixMap(quotes.BW),
    }
    local nameMaps = { A = {}, H = {}, BW = {} }
    local dstAnchorByHouse = {}
    for i = 1, #ns.HOUSES do
        local h = ns.HOUSES[i]
        local m = sfxMaps[h]
        local prices = {}
        if m then
            for sfx, rec in pairs(m) do
                if rec and rec.p and rec.p > 0 then
                    prices[#prices + 1] = rec.p
                end
                if sfx and sfx ~= 0 and sfx ~= "" and rec and rec.p and rec.p > 0 and rec.nm and rec.nm ~= "" then
                    local low = string.lower(rec.nm)
                    local prev = nameMaps[h][low]
                    if not prev or rec.p < prev.q.p then
                        nameMaps[h][low] = { q = rec, sfx = sfx }
                    end
                end
            end
        end
        if #prices >= 3 then
            table.sort(prices)
            dstAnchorByHouse[h] = prices[math.ceil(#prices / 2)]
        else
            local hBase = quotes and quotes[h]
            if hBase and hBase.m and hBase.m > 0 then
                dstAnchorByHouse[h] = hBase.m
            elseif hBase and hBase.p and hBase.p > 0 and (hBase.q or 0) >= 3 then
                dstAnchorByHouse[h] = hBase.p
            end
        end
    end

    local function evalMatchedPerHouse(getHouseRec)
        local bestSfx = nil
        local bestSrcRec, bestDstRec = nil, nil
        local bestSrcKey, bestDstKey = nil, nil
        for i = 1, #ns.HOUSES do
            local src = ns.HOUSES[i]
            local srcQ, srcKey = getHouseRec(src)
            if srcQ then
                for j = 1, #ns.HOUSES do
                    local dst = ns.HOUSES[j]
                    if isRouteAllowed(src, dst, mode) then
                        local dstQ, dstKey = getHouseRec(dst)
                        if dstQ then
                            local r = Pricing.ComputeRoute(src, dst, srcQ, dstQ, mode)
                            if r and r.profit > 0 then
                                if not bestSfx or r.profit > bestSfx.profit then
                                    bestSfx = r
                                    bestSrcRec = srcQ
                                    bestDstRec = dstQ
                                    bestSrcKey = srcKey
                                    bestDstKey = dstKey
                                end
                            end
                        end
                    end
                end
            end
        end
        if not bestSfx then
            return nil
        end
        local pickedSfx = (type(bestSrcKey) == "number" and bestSrcKey ~= 0 and bestSrcKey)
            or (type(bestDstKey) == "number" and bestDstKey ~= 0 and bestDstKey)
            or bestSrcKey or bestDstKey
        bestSfx.itemSuffix = pickedSfx
        bestSfx.itemLink = (bestSrcRec and bestSrcRec.lnk) or (bestDstRec and bestDstRec.lnk) or nil
        bestSfx.itemLevel = (bestSrcRec and bestSrcRec.ilv) or (bestDstRec and bestDstRec.ilv) or 0
        bestSfx.suffixName = resolveSuffixDisplayName(itemID, bestSrcRec, bestDstRec)
        local baseAnchor = dstAnchorByHouse[bestSfx.dst]
        if baseAnchor and baseAnchor > 0 and bestSfx.dstPrice >= baseAnchor * 2.5 then
            bestSfx.isOutlier = true
            bestSfx.outlierRatio = bestSfx.dstPrice / baseAnchor
            bestSfx.outlierSource = "base"
            bestSfx.baseRefPrice = baseAnchor
        end
        return bestSfx
    end

    if hasFilterSfx or hasFilterName then
        local lowFilter = hasFilterName and string.lower(filterSuffixName) or nil
        local bestSfx = evalMatchedPerHouse(function(h)
            if hasFilterSfx and sfxMaps[h] and sfxMaps[h][filterSuffix] then
                return sfxMaps[h][filterSuffix], filterSuffix
            end
            if lowFilter and nameMaps[h][lowFilter] then
                return nameMaps[h][lowFilter].q, nameMaps[h][lowFilter].sfx
            end
            return nil, nil
        end)
        if bestSfx then
            routes[1] = bestSfx
        end
        return routes, quotes
    end

    local matchedNames = {}
    local sfxCounts = {}
    for i = 1, #ns.HOUSES do
        local m = sfxMaps[ns.HOUSES[i]]
        if m then
            for sfx in pairs(m) do
                if sfx and sfx ~= 0 and sfx ~= "" then
                    sfxCounts[sfx] = (sfxCounts[sfx] or 0) + 1
                end
            end
        end
    end

    for sfx, cnt in pairs(sfxCounts) do
        if cnt >= 2 then
            local r = evalMatchedPerHouse(function(h)
                local rec = sfxMaps[h] and sfxMaps[h][sfx] or nil
                return rec, rec and sfx or nil
            end)
            if r then
                if r.suffixName and r.suffixName ~= "" then
                    matchedNames[string.lower(r.suffixName)] = true
                end
                routes[#routes + 1] = r
            end
        end
    end

    local nameCounts = {}
    for i = 1, #ns.HOUSES do
        for low in pairs(nameMaps[ns.HOUSES[i]]) do
            if not matchedNames[low] then
                nameCounts[low] = (nameCounts[low] or 0) + 1
            end
        end
    end

    for low, cnt in pairs(nameCounts) do
        if cnt >= 2 then
            local r = evalMatchedPerHouse(function(h)
                local entry = nameMaps[h][low]
                if entry then
                    return entry.q, entry.sfx
                end
                return nil, nil
            end)
            if r then
                matchedNames[low] = true
                routes[#routes + 1] = r
            end
        end
    end

    return routes, quotes
end

function Pricing.ComputeArbitrage(itemID, mode, filterSuffix, filterSuffixName)
    local routes, quotes = Pricing.ComputeArbitrageRoutes(itemID, mode, filterSuffix, filterSuffixName)
    local best = nil
    for i = 1, #routes do
        local r = routes[i]
        if not best or r.profit > best.profit then
            best = r
        end
    end
    return best, quotes
end

function Pricing.ComputeVelocity(itemID, house, filterSuffix, filterSuffixName)
    local usedHouse = house
    local hasSfx = (filterSuffix ~= nil and filterSuffix ~= 0 and filterSuffix ~= "")
    local hasName = (type(filterSuffixName) == "string" and filterSuffixName ~= "")
    local useSuffix = (hasSfx or hasName) and ns.DB and ns.DB.GetSuffixQuote
    local q = usedHouse and (useSuffix and ns.DB.GetSuffixQuote(itemID, usedHouse, filterSuffix, filterSuffixName) or ns.DB.GetQuote(itemID, usedHouse))
    if not q then
        for i = 1, 3 do
            local h = VEL_HOUSE_ORDER[i]
            local candidate = useSuffix and ns.DB.GetSuffixQuote(itemID, h, filterSuffix, filterSuffixName) or ns.DB.GetQuote(itemID, h)
            if candidate then
                q = candidate
                usedHouse = h
                break
            end
        end
    end

    local score = 0
    if q and q.v then
        score = math.max(score, q.v)
    end

    -- Compute activity from listing depth + observed candle price/supply churn
    local depthScore = 0
    if q and q.q then
        if q.q >= 200 then
            depthScore = 35
        elseif q.q >= 50 then
            depthScore = 24
        elseif q.q >= 10 then
            depthScore = 14
        elseif q.q > 0 then
            depthScore = 6
        end
    end

    local observedScore
    if useSuffix then
        -- Hourly c1 candles track base itemID across all suffixes; keep per-suffix velocity bound to this suffix's depth
        observedScore = depthScore
    else
        local churn = 0
        local numCandles = 0
        if usedHouse and ns.DB and ns.DB.GetCandleVelocityStats then
            numCandles, churn = ns.DB.GetCandleVelocityStats(itemID, usedHouse)
        elseif usedHouse and ns.DB and ns.DB.GetCandles then
            local candles = ns.DB.GetCandles(itemID, usedHouse, "1H")
            numCandles = candles and #candles or 0
            for i = 2, numCandles do
                if candles[i][5] ~= candles[i - 1][5] or candles[i][6] ~= candles[i - 1][6] then
                    churn = churn + 1
                end
            end
        end
        observedScore = math.min(40, churn * 6) + depthScore + math.min(15, numCandles * 2)
    end
    score = math.max(score, observedScore)

    local meta = ns.DemandCatalog and ns.DemandCatalog.GetItemMeta(itemID)
    if meta and meta.boost then
        score = math.min(100, math.floor(score * 0.65 + meta.boost))
    end

    local tier = "LOW"
    if score >= 65 then
        tier = "HIGH"
    elseif score >= 35 then
        tier = "MED"
    end
    return score, tier
end

local arbCacheCfgKey = nil
local arbCacheVer = -1
local arbCacheOpts = nil
local arbCacheRows = nil

local vendArbCacheCfgKey = nil
local vendArbCacheVer = -1
local vendArbCacheOpts = nil
local vendArbCacheRows = nil

local craftVendCacheCfgKey = nil
local craftVendCacheVer = -1
local craftVendCacheRows = nil
local craftVendRelevantIDs = nil

local vendToAhCacheCfgKey = nil
local vendToAhCacheVer = -1
local vendToAhCacheOpts = nil
local vendToAhCacheRows = nil
local vendToAhVendorMap = nil

local combinedCacheKey = nil
local combinedCacheRows = nil
local arbContentRev = 0

function Pricing.GetArbRevision()
    return arbContentRev
end

function Pricing.InvalidateCaches()
    arbCacheCfgKey = nil
    arbCacheVer = -1
    arbCacheOpts = nil
    arbCacheRows = nil
    vendArbCacheCfgKey = nil
    vendArbCacheVer = -1
    vendArbCacheOpts = nil
    vendArbCacheRows = nil
    craftVendCacheCfgKey = nil
    craftVendCacheVer = -1
    craftVendCacheRows = nil
    vendToAhCacheCfgKey = nil
    vendToAhCacheVer = -1
    vendToAhCacheOpts = nil
    vendToAhCacheRows = nil
    vendToAhVendorMap = nil
    combinedCacheKey = nil
    combinedCacheRows = nil
    arbContentRev = arbContentRev + 1
end

local function sortScoreDesc(a, b)
    if (a.score or 0) ~= (b.score or 0) then
        return (a.score or 0) > (b.score or 0)
    end
    return (a.name or "") < (b.name or "")
end

local function filterRowsBySearch(rows, search)
    local qSearch = (search and search ~= "") and string.lower(search) or nil
    if not qSearch then
        return rows
    end
    local out = {}
    for i = 1, #rows do
        local r = rows[i]
        if string.find(string.lower(r.name or ""), qSearch, 1, true) then
            out[#out + 1] = r
        end
    end
    return out
end

local function removeItemRows(rows, itemID)
    if not rows or #rows == 0 then
        return 0
    end
    local w = 0
    local removed = 0
    local n = #rows
    for i = 1, n do
        local r = rows[i]
        if r and r.itemID == itemID then
            removed = removed + 1
        else
            w = w + 1
            rows[w] = r
        end
    end
    for i = w + 1, n do
        rows[i] = nil
    end
    return removed
end

local function evalCrossArbItem(itemID, cfg, targetRows)
    local routes = Pricing.ComputeArbitrageRoutes(itemID, cfg.mode, nil, nil, true)
    local cachedVelScore, cachedVelTier = nil, nil
    local cachedVelSfx = nil
    local added = 0
    for k = 1, #routes do
        local best = routes[k]
        if best and best.profit >= cfg.minProfit and best.roi >= cfg.minRoi then
            if (cfg.showStale or not best.isStale)
                and (not best.isThin or (not cfg.hideThin and not (cfg.hideThinFaction and best.dst ~= "BW")))
                and not (cfg.hideOutliers and best.isOutlier) then
                local velScore, velTier
                local rSfx = best.itemSuffix or 0
                if best.dst == (routes[1] and routes[1].dst) and rSfx == (cachedVelSfx or 0) and cachedVelScore then
                    velScore, velTier = cachedVelScore, cachedVelTier
                else
                    velScore, velTier = Pricing.ComputeVelocity(itemID, best.dst, best.itemSuffix, best.suffixName)
                    if k == 1 then
                        cachedVelScore, cachedVelTier, cachedVelSfx = velScore, velTier, rSfx
                    end
                end
                best.itemID = itemID
                best.name = best.suffixName or ns.Compat.GetItemName(itemID, best.itemLink)
                best.velScore = velScore
                best.velTier = velTier
                best.score = best.profit * (0.4 + velScore / 100)
                targetRows[#targetRows + 1] = best
                added = added + 1
            end
        end
    end
    return added
end

local function evalVendorArbItem(id, house, minProfit, minRoi, now, maxAge, vsTbl, directRec)
    local q = directRec or ns.DB.GetQuote(id, house)
    if not (q and q.p and q.p > 0 and (q.q == nil or q.q > 0)) then
        return nil
    end
    if q.m and q.m >= 500 and q.p < math.floor(q.m * 0.05) then
        return nil
    end
    local vSell = (vsTbl and vsTbl[id]) or (ns.Compat and ns.Compat.GetVendorSell and ns.Compat.GetVendorSell(id)) or 0
    if not vSell or vSell <= q.p then
        return nil
    end
    local profit = vSell - q.p
    local roi = profit / q.p
    local qty = math.max(1, q.q or 1)
    if profit < minProfit or roi < minRoi then
        return nil
    end
    local age = math.max(0, now - (q.t or 0))
    return {
        itemID = id,
        name = ns.Compat.GetItemName(id),
        src = house,
        dst = "Vend",
        srcPrice = q.p,
        dstPrice = vSell,
        srcQty = qty,
        dstQty = qty,
        profit = profit,
        roi = roi,
        velTier = "INST",
        velScore = 100,
        score = profit * math.min(10, qty),
        isVendorFlip = true,
        isStale = (age > maxAge),
        isThin = false,
        isXfer = false,
    }
end

local function evalVendorToAhItem(itemID, vRec, cfg, now, maxAge)
    local vPrice = vRec and vRec.price or 0
    if not (vPrice > 0 and not vRec.bop and (cfg.includeLimited or not vRec.limited)) then
        return nil
    end
    local isSuffixed = (ns.DB.IsSuffixedItem and ns.DB.IsSuffixedItem(itemID)) or false
    if isSuffixed then
        return nil
    end
    if ns.Compat and ns.Compat.GetItemInfo then
        local _, _, _, _, _, _, _, _, _, _, _, _, _, bindType = ns.Compat.GetItemInfo(itemID)
        if bindType == 1 then
            return nil
        end
    end
    local best = nil
    local targets = cfg.targetHouses
    for i = 1, #targets do
        local dst = targets[i]
        local q = ns.DB.GetQuote(itemID, dst)
        if q and q.p and q.p > 0 and (q.q == nil or q.q > 0) then
            local fee = ns.HOUSE_FEE[dst] or 0.05
            local netSell = math.floor(q.p * (1 - fee))
            local profit = netSell - vPrice
            local roi = profit / vPrice
            local age = math.max(0, now - (q.t or 0))
            local isStale = (age > maxAge)
            local dstQty = q.q or 0
            local isOutlier = (q.m and q.m > 0 and q.p >= q.m * 2.5) or false
            local isThin = (dstQty <= 2) or isOutlier
            if profit >= cfg.minProfit and roi >= cfg.minRoi
                and (cfg.showStale or not isStale)
                and (not isThin or (not cfg.hideThin and not (cfg.hideThinFaction and dst ~= "BW")))
                and not (cfg.hideOutliers and isOutlier) then
                if not best or profit > best.profit then
                    best = {
                        dst = dst,
                        dstPrice = q.p,
                        dstQty = dstQty,
                        netSell = netSell,
                        profit = profit,
                        roi = roi,
                        ageDst = age,
                        isStale = isStale,
                        isThin = isThin,
                        isOutlier = isOutlier,
                        outlierRatio = isOutlier and (q.p / q.m) or nil,
                        outlierSource = isOutlier and "median" or nil,
                        baseRefPrice = isOutlier and q.m or nil,
                    }
                end
            end
        end
    end
    if not best then
        return nil
    end
    local velScore, velTier = Pricing.ComputeVelocity(itemID, best.dst)
    return {
        itemID = itemID,
        name = (vRec.name and vRec.name ~= "" and vRec.name) or ns.Compat.GetItemName(itemID),
        src = "Vend",
        dst = best.dst,
        srcPrice = vPrice,
        dstPrice = best.dstPrice,
        srcQty = vRec.limited and 1 or 999,
        dstQty = best.dstQty,
        netSell = best.netSell,
        profit = best.profit,
        roi = best.roi,
        ageSrc = 0,
        ageDst = best.ageDst,
        velScore = velScore,
        velTier = velTier,
        score = best.profit * (0.4 + velScore / 100),
        isVendorToAH = true,
        isLimitedVendor = (vRec.limited == true),
        isStale = best.isStale,
        isThin = best.isThin,
        isOutlier = best.isOutlier,
        outlierRatio = best.outlierRatio,
        outlierSource = best.outlierSource,
        baseRefPrice = best.baseRefPrice,
        isXfer = false,
    }
end

local function ensureCraftVendRelevantIDs()
    if craftVendRelevantIDs then
        return craftVendRelevantIDs
    end
    local ids = {}
    if ns.ProfessionsData then
        for _, list in pairs(ns.ProfessionsData.GOLD_RECIPES or {}) do
            for i = 1, #list do
                local mats = list[i] and list[i].mats
                if mats then
                    for m = 1, #mats do
                        if mats[m].id then
                            ids[mats[m].id] = true
                        end
                    end
                end
            end
        end
        for _, list in pairs(ns.ProfessionsData.BRACKETS or {}) do
            for i = 1, #list do
                local b = list[i]
                if b and b.mats then
                    for m = 1, #b.mats do
                        if b.mats[m].id then
                            ids[b.mats[m].id] = true
                        end
                    end
                end
                if b and b.alt and b.alt.mats then
                    for m = 1, #b.alt.mats do
                        if b.alt.mats[m].id then
                            ids[b.alt.mats[m].id] = true
                        end
                    end
                end
            end
        end
    end
    craftVendRelevantIDs = ids
    return ids
end

function Pricing.PatchItemInCaches(itemID)
    if not itemID then
        Pricing.InvalidateCaches()
        return true
    end
    if not arbCacheRows and not vendArbCacheRows and not craftVendCacheRows and not vendToAhCacheRows then
        return false
    end

    local mVer = (ns.DB and ns.DB.marketVersion) or 0
    local now = (ns.GetNow and ns.GetNow()) or 0
    local maxAge = (ns.DB and ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
    local anyChanged = false

    if arbCacheRows and arbCacheOpts then
        if arbCacheVer == (mVer - 1) then
            local removed = removeItemRows(arbCacheRows, itemID)
            local added = evalCrossArbItem(itemID, arbCacheOpts, arbCacheRows)
            arbCacheVer = mVer
            if removed > 0 or added > 0 then
                table.sort(arbCacheRows, sortScoreDesc)
                anyChanged = true
            end
        elseif arbCacheVer < (mVer - 1) then
            arbCacheCfgKey = nil
            arbCacheRows = nil
            arbCacheVer = -1
            anyChanged = true
        end
    end

    if vendArbCacheRows and vendArbCacheOpts then
        if vendArbCacheVer == (mVer - 1) then
            local removed = removeItemRows(vendArbCacheRows, itemID)
            local vsTbl = ns.DB and ns.DB.raw and ns.DB.raw.vendorSell
            local row = evalVendorArbItem(itemID, vendArbCacheOpts.house, vendArbCacheOpts.minProfit, vendArbCacheOpts.minRoi, now, maxAge, vsTbl, nil)
            if row then
                vendArbCacheRows[#vendArbCacheRows + 1] = row
            end
            vendArbCacheVer = mVer
            if removed > 0 or row ~= nil then
                table.sort(vendArbCacheRows, sortScoreDesc)
                anyChanged = true
            end
        elseif vendArbCacheVer < (mVer - 1) then
            vendArbCacheCfgKey = nil
            vendArbCacheRows = nil
            vendArbCacheVer = -1
            anyChanged = true
        end
    end

    if vendToAhCacheRows and vendToAhCacheOpts then
        if vendToAhCacheVer == (mVer - 1) then
            local vRec = (vendToAhVendorMap and vendToAhVendorMap[itemID])
                or (ns.DB and ns.DB.raw and ns.DB.raw.vendorPrices and ns.DB.raw.vendorPrices.byID and ns.DB.raw.vendorPrices.byID[itemID])
            if not vRec then
                local removed = removeItemRows(vendToAhCacheRows, itemID)
                vendToAhCacheVer = mVer
                if removed > 0 then
                    anyChanged = true
                end
            else
                if vendToAhVendorMap then
                    vendToAhVendorMap[itemID] = vRec
                end
                local removed = removeItemRows(vendToAhCacheRows, itemID)
                local row = evalVendorToAhItem(itemID, vRec, vendToAhCacheOpts, now, maxAge)
                if row then
                    vendToAhCacheRows[#vendToAhCacheRows + 1] = row
                end
                vendToAhCacheVer = mVer
                if removed > 0 or row ~= nil then
                    table.sort(vendToAhCacheRows, sortScoreDesc)
                    anyChanged = true
                end
            end
        elseif vendToAhCacheVer < (mVer - 1) then
            vendToAhCacheCfgKey = nil
            vendToAhCacheRows = nil
            vendToAhCacheVer = -1
            anyChanged = true
        end
    end

    if craftVendCacheRows then
        if craftVendCacheVer == (mVer - 1) then
            local rel = ensureCraftVendRelevantIDs()
            if rel[itemID] then
                craftVendCacheCfgKey = nil
                craftVendCacheRows = nil
                craftVendCacheVer = -1
                anyChanged = true
            else
                craftVendCacheVer = mVer
            end
        elseif craftVendCacheVer < (mVer - 1) then
            craftVendCacheCfgKey = nil
            craftVendCacheRows = nil
            craftVendCacheVer = -1
            anyChanged = true
        end
    end

    if anyChanged then
        combinedCacheKey = nil
        combinedCacheRows = nil
        arbContentRev = arbContentRev + 1
    end
    return anyChanged
end

local function collectIntersectionCandidates(liveTbl, syncTbl, mode)
    local candidates = {}
    local seen = {}

    local function inHouse(h, id)
        return (liveTbl[h] and liveTbl[h][id] ~= nil) or (syncTbl[h] and syncTbl[h][id] ~= nil)
    end

    if mode == "single" then
        for _, tbl in ipairs({ liveTbl.BW, syncTbl.BW }) do
            if tbl then
                for id in pairs(tbl) do
                    if not seen[id] and (inHouse("A", id) or inHouse("H", id)) then
                        seen[id] = true
                        candidates[#candidates + 1] = id
                    end
                end
            end
        end
        return candidates
    end

    for _, h in ipairs(ns.HOUSES) do
        for _, tbl in ipairs({ liveTbl[h], syncTbl[h] }) do
            if tbl then
                for id in pairs(tbl) do
                    if not seen[id] then
                        seen[id] = true
                        local n = (inHouse("A", id) and 1 or 0) + (inHouse("H", id) and 1 or 0) + (inHouse("BW", id) and 1 or 0)
                        if n >= 2 then
                            candidates[#candidates + 1] = id
                        end
                    end
                end
            end
        end
    end
    return candidates
end

function Pricing.GetTopArbitrage(opts)
    opts = opts or {}
    local mode = opts.mode or ns.DB.settings.arbMode
    local minProfit = opts.minProfit or ns.DB.settings.minProfitCopper or 0
    local minRoi = opts.minRoi or ns.DB.settings.minRoi or 0
    local showStale = opts.showStale
    if showStale == nil then
        showStale = ns.DB.settings.showStale
    end
    local hideThin = opts.hideThin
    if hideThin == nil then
        hideThin = ns.DB.settings.hideThin
    end
    local hideThinFaction = opts.hideThinFaction
    if hideThinFaction == nil then
        hideThinFaction = (ns.DB.settings and ns.DB.settings.hideThinFaction == true)
    end
    local hideOutliers = opts.hideOutliers
    if hideOutliers == nil then
        hideOutliers = (ns.DB.settings and ns.DB.settings.hideOutliers == true)
    end
    local search = opts.search and string.lower(opts.search) or nil

    local liveTbl = {}
    local syncTbl = {}
    local hasHouse = {}
    for _, h in ipairs(ns.HOUSES) do
        local l, s = ns.DB.GetHouseTables(h)
        liveTbl[h] = l
        syncTbl[h] = s
        hasHouse[h] = (l ~= nil and next(l) ~= nil) or (s ~= nil and next(s) ~= nil)
    end

    -- O(1) early exit when < 2 required houses have data
    if mode == "single" then
        if not (hasHouse.BW and (hasHouse.A or hasHouse.H)) then
            return {}
        end
    else
        local popCount = (hasHouse.A and 1 or 0) + (hasHouse.H and 1 or 0) + (hasHouse.BW and 1 or 0)
        if popCount < 2 then
            return {}
        end
    end

    local mKey = ns.DB.GetMarketKey and ns.DB.GetMarketKey() or "default"
    local mVer = ns.DB.marketVersion or 0
    local timeBucket = math.floor((ns.GetNow() or 0) / 120)
    local skipSellBW = (ns.DB.settings and ns.DB.settings.skipSellBW == true) and 1 or 0
    local skipBuyBW = (ns.DB.settings and ns.DB.settings.skipBuyBW == true) and 1 or 0
    local cfgKey = string.format("%s|%d|%s|%d|%.3f|%d|%d|%d|%d|%d|%d", mKey, timeBucket, tostring(mode), minProfit, minRoi, showStale and 1 or 0, hideThin and 1 or 0, hideThinFaction and 1 or 0, skipSellBW, skipBuyBW, hideOutliers and 1 or 0)

    if arbCacheCfgKey ~= cfgKey or arbCacheVer ~= mVer or not arbCacheRows then
        local cfg = {
            mode = mode,
            minProfit = minProfit,
            minRoi = minRoi,
            showStale = showStale,
            hideThin = hideThin,
            hideThinFaction = hideThinFaction,
            hideOutliers = hideOutliers,
        }
        local candidates = collectIntersectionCandidates(liveTbl, syncTbl, mode)
        local baseRows = {}
        for i = 1, #candidates do
            evalCrossArbItem(candidates[i], cfg, baseRows)
        end
        table.sort(baseRows, sortScoreDesc)
        arbCacheCfgKey = cfgKey
        arbCacheVer = mVer
        arbCacheOpts = cfg
        arbCacheRows = baseRows
        combinedCacheKey = nil
        combinedCacheRows = nil
        arbContentRev = arbContentRev + 1
    end

    if not search or search == "" then
        return arbCacheRows
    end
    return filterRowsBySearch(arbCacheRows, search)
end

function Pricing.GetVendorArbitrage(house, search, opts)
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H"
    opts = opts or {}
    local minProfit = opts.minProfit or (ns.DB.settings and ns.DB.settings.minProfitCopper) or 0
    local minRoi = opts.minRoi or (ns.DB.settings and ns.DB.settings.minRoi) or 0
    local mKey = ns.DB.GetMarketKey and ns.DB.GetMarketKey() or "default"
    local mVer = ns.DB.marketVersion or 0
    local cfgKey = string.format("%s|%s|%d|%.3f", mKey, house, minProfit, minRoi)

    if vendArbCacheCfgKey ~= cfgKey or vendArbCacheVer ~= mVer or not vendArbCacheRows then
        local liveTbl, syncTbl = ns.DB.GetHouseTables(house)
        local seen = {}
        local base = {}
        local now = ns.GetNow()
        local maxAge = (ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
        local vsTbl = ns.DB and ns.DB.raw and ns.DB.raw.vendorSell
        local useDirectLive = (syncTbl == nil)

        local function scanTbl(tbl, isLive)
            if not tbl then
                return
            end
            for id, rec in pairs(tbl) do
                if not seen[id] then
                    seen[id] = true
                    local row = evalVendorArbItem(id, house, minProfit, minRoi, now, maxAge, vsTbl, (isLive and useDirectLive) and rec or nil)
                    if row then
                        base[#base + 1] = row
                    end
                end
            end
        end

        scanTbl(liveTbl, true)
        scanTbl(syncTbl, false)
        table.sort(base, sortScoreDesc)
        vendArbCacheCfgKey = cfgKey
        vendArbCacheVer = mVer
        vendArbCacheOpts = {
            house = house,
            minProfit = minProfit,
            minRoi = minRoi,
        }
        vendArbCacheRows = base
        combinedCacheKey = nil
        combinedCacheRows = nil
        arbContentRev = arbContentRev + 1
    end

    return filterRowsBySearch(vendArbCacheRows, search)
end

function Pricing.GetCraftVendorArbitrage(house, search, opts)
    house = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H"
    opts = opts or {}
    local minProfit = opts.minProfit or (ns.DB.settings and ns.DB.settings.minProfitCopper) or 0
    local minRoi = opts.minRoi or (ns.DB.settings and ns.DB.settings.minRoi) or 0
    local mKey = ns.DB.GetMarketKey and ns.DB.GetMarketKey() or "default"
    local mVer = ns.DB.marketVersion or 0
    local cfgKey = string.format("%s|%s|%d|%.3f", mKey, house, minProfit, minRoi)

    if craftVendCacheCfgKey ~= cfgKey or craftVendCacheVer ~= mVer or not craftVendCacheRows then
        local seenOut = {}
        local base = {}
        if ns.ProfessionsData then
            local profShortMap = {
                Alchemy = "Alch", Blacksmithing = "BS", Enchanting = "Ench", Engineering = "Eng",
                Leatherworking = "LW", Tailoring = "Tail", Cooking = "Cook", ["First Aid"] = "FA",
            }
            local matPriceCache = {}
            local vsTbl = ns.DB and ns.DB.raw and ns.DB.raw.vendorSell
            local function priceMat(matID)
                local cached = matPriceCache[matID]
                if cached ~= nil then
                    return cached or nil
                end
                local matName = ns.Compat.GetItemName(matID)
                local q = ns.DB.GetQuote(matID, house)
                local ahP = (q and q.p and q.p > 0) and q.p or nil
                if ahP and q.m and q.m >= 500 and ahP < math.floor(q.m * 0.05) then
                    ahP = q.m
                end
                local matVSell = (vsTbl and vsTbl[matID]) or (ns.Compat and ns.Compat.GetVendorSell and ns.Compat.GetVendorSell(matID)) or 0
                if ahP and matVSell > 0 and ahP < matVSell then
                    ahP = matVSell
                end
                local v = ns.VendorItems and ns.VendorItems.GetVendorInfo(matName and string.lower(matName) or nil, matID) or nil
                local res = nil
                if v and not v.limited and v.price and v.price > 0 then
                    if ahP and ahP < v.price then
                        res = ahP
                    else
                        res = v.price
                    end
                elseif ahP then
                    res = ahP
                elseif v and v.price and v.price > 0 then
                    res = v.price
                end
                matPriceCache[matID] = res or false
                return res
            end

            local function evalRecipe(profName, rName, outID, mats, craftsDiv, fallbackVend, yield)
                if not outID or seenOut[outID] or not mats or #mats == 0 then
                    return
                end
                local vSell = (vsTbl and vsTbl[outID]) or (ns.Compat and ns.Compat.GetVendorSell and ns.Compat.GetVendorSell(outID)) or fallbackVend or 0
                if vSell == 0 and fallbackVend and fallbackVend > 0 then
                    vSell = fallbackVend
                end
                if not vSell or vSell <= 0 then
                    return
                end
                local matCost = 0
                local div = math.max(1, craftsDiv or 1)
                for m = 1, #mats do
                    local p = priceMat(mats[m].id)
                    if not p or p <= 0 then
                        return
                    end
                    matCost = matCost + p * (mats[m].qty / div)
                end
                matCost = math.max(1, math.floor(matCost + 0.5))
                local totalVend = vSell * (yield or 1)
                local profit = totalVend - matCost
                local roi = profit / matCost
                if totalVend > matCost and profit >= minProfit and roi >= minRoi then
                    seenOut[outID] = true
                    local pShort = profShortMap[profName] or profName
                    base[#base + 1] = {
                        itemID = outID,
                        name = rName,
                        profName = profName,
                        profShort = pShort,
                        src = "Craft",
                        dst = "Vend",
                        srcPrice = matCost,
                        dstPrice = totalVend,
                        srcQty = 1,
                        dstQty = 1,
                        profit = profit,
                        roi = roi,
                        velTier = "INST",
                        velScore = 100,
                        score = profit * 4,
                        isCraftVendor = true,
                        isStale = false,
                        isThin = false,
                        isXfer = false,
                    }
                end
            end

            for profName, list in pairs(ns.ProfessionsData.GOLD_RECIPES or {}) do
                for i = 1, #list do
                    local r = list[i]
                    evalRecipe(profName, r.recipe, r.outputID, r.mats, 1, nil, r.yield or 1)
                end
            end
            for profName, list in pairs(ns.ProfessionsData.BRACKETS or {}) do
                for i = 1, #list do
                    local b = list[i]
                    evalRecipe(profName, b.recipe, b.outputID, b.mats, b.crafts, b.vendorSell, 1)
                    if b.alt then
                        evalRecipe(profName, b.alt.recipe, b.alt.outputID, b.alt.mats, b.alt.crafts or b.crafts, b.alt.vendorSell, 1)
                    end
                end
            end
        end

        table.sort(base, function(a, b)
            if a.profit ~= b.profit then
                return a.profit > b.profit
            end
            return (a.name or "") < (b.name or "")
        end)
        ensureCraftVendRelevantIDs()
        craftVendCacheCfgKey = cfgKey
        craftVendCacheVer = mVer
        craftVendCacheRows = base
        combinedCacheKey = nil
        combinedCacheRows = nil
        arbContentRev = arbContentRev + 1
    end

    return filterRowsBySearch(craftVendCacheRows, search)
end

function Pricing.GetVendorToAHArbitrage(opts)
    opts = opts or {}
    if not ns.VendorItems or not ns.VendorItems.GetAllKnownVendorItems then
        return {}
    end
    local viewHouse = opts.viewHouse or opts.house or (ns.HouseDetect and ns.HouseDetect.GetViewMode and ns.HouseDetect.GetViewMode()) or "H"
    local minProfit = opts.minProfit or (ns.DB.settings and ns.DB.settings.minProfitCopper) or 0
    local minRoi = opts.minRoi or (ns.DB.settings and ns.DB.settings.minRoi) or 0
    local showStale = opts.showStale
    if showStale == nil then
        showStale = ns.DB.settings and ns.DB.settings.showStale
    end
    local hideThin = opts.hideThin
    if hideThin == nil then
        hideThin = ns.DB.settings and ns.DB.settings.hideThin
    end
    local hideThinFaction = opts.hideThinFaction
    if hideThinFaction == nil then
        hideThinFaction = (ns.DB.settings and ns.DB.settings.hideThinFaction == true)
    end
    local hideOutliers = opts.hideOutliers
    if hideOutliers == nil then
        hideOutliers = (ns.DB.settings and ns.DB.settings.hideOutliers == true)
    end
    local skipSellBW = opts.skipSellBW
    if skipSellBW == nil then
        skipSellBW = (ns.DB.settings and ns.DB.settings.skipSellBW == true)
    end
    local preferFactionSell = not (ns.DB.settings and ns.DB.settings.preferFactionSellInBest == false)
    local includeLimited = opts.includeLimited
    if includeLimited == nil then
        includeLimited = (ns.DB.settings and ns.DB.settings.includeLimitedVendor ~= false)
    end
    local search = opts.search

    local targetHouses = {}
    if viewHouse == "BEST" then
        local accessible = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
        for i = 1, #accessible do
            local h = accessible[i]
            if not (skipSellBW and h == "BW") and not (preferFactionSell and h == "BW") then
                targetHouses[#targetHouses + 1] = h
            end
        end
        if #targetHouses == 0 and not skipSellBW then
            for i = 1, #accessible do
                targetHouses[#targetHouses + 1] = accessible[i]
            end
        end
    else
        if not (skipSellBW and viewHouse == "BW") then
            targetHouses[1] = viewHouse
        end
    end
    if #targetHouses == 0 then
        return {}
    end

    local mKey = ns.DB.GetMarketKey and ns.DB.GetMarketKey() or "default"
    local mVer = ns.DB.marketVersion or 0
    local timeBucket = math.floor((ns.GetNow() or 0) / 120)
    local targetHousesStr = table.concat(targetHouses, ",")
    local cfgKey = string.format(
        "%s|%d|%s|%d|%.3f|%d|%d|%d|%d|%d|%d",
        mKey, timeBucket, targetHousesStr,
        minProfit, minRoi,
        showStale and 1 or 0, hideThin and 1 or 0, hideThinFaction and 1 or 0, includeLimited and 1 or 0, hideOutliers and 1 or 0, preferFactionSell and 1 or 0
    )

    if vendToAhCacheCfgKey ~= cfgKey or vendToAhCacheVer ~= mVer or not vendToAhCacheRows then
        local vendorMap = ns.VendorItems.GetAllKnownVendorItems()
        local now = ns.GetNow()
        local maxAge = (ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
        local cfg = {
            targetHouses = targetHouses,
            minProfit = minProfit,
            minRoi = minRoi,
            showStale = showStale,
            hideThin = hideThin,
            hideThinFaction = hideThinFaction,
            hideOutliers = hideOutliers,
            includeLimited = includeLimited,
        }
        local base = {}

        for itemID, vRec in pairs(vendorMap) do
            local row = evalVendorToAhItem(itemID, vRec, cfg, now, maxAge)
            if row then
                base[#base + 1] = row
            end
        end

        table.sort(base, sortScoreDesc)
        vendToAhVendorMap = vendorMap
        vendToAhCacheCfgKey = cfgKey
        vendToAhCacheVer = mVer
        vendToAhCacheOpts = cfg
        vendToAhCacheRows = base
        combinedCacheKey = nil
        combinedCacheRows = nil
        arbContentRev = arbContentRev + 1
    end

    return filterRowsBySearch(vendToAhCacheRows, search)
end

function Pricing.GetArbitrageList(opts)
    opts = opts or {}
    local arbFilter = opts.arbFilter or "ALL"
    local house = opts.house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H"
    local search = opts.search

    if arbFilter == "CROSS" then
        return Pricing.GetTopArbitrage(opts)
    elseif arbFilter == "VEND_AH" then
        return Pricing.GetVendorToAHArbitrage(opts)
    elseif arbFilter == "VENDOR" then
        return Pricing.GetVendorArbitrage(house, search, opts)
    elseif arbFilter == "CRAFT_VEND" then
        return Pricing.GetCraftVendorArbitrage(house, search, opts)
    end

    local optsNoSearch = {
        house = house,
        viewHouse = opts.viewHouse,
        mode = opts.mode,
        minProfit = opts.minProfit,
        minRoi = opts.minRoi,
        showStale = opts.showStale,
        hideThin = opts.hideThin,
        hideThinFaction = opts.hideThinFaction,
        hideOutliers = opts.hideOutliers,
        skipSellBW = opts.skipSellBW,
        includeLimited = opts.includeLimited,
    }
    local cross = Pricing.GetTopArbitrage(optsNoSearch)
    local vendAh = Pricing.GetVendorToAHArbitrage(optsNoSearch)
    local vend = Pricing.GetVendorArbitrage(house, nil, optsNoSearch)
    local craftV = Pricing.GetCraftVendorArbitrage(house, nil, optsNoSearch)

    local ck = string.format("%s|%s|%d|%s", tostring(house), tostring(opts.viewHouse or ""), arbContentRev, tostring(opts.minProfit or ""))
    if combinedCacheKey ~= ck or not combinedCacheRows then
        local combined = {}
        for i = 1, #cross do combined[#combined + 1] = cross[i] end
        for i = 1, #vendAh do combined[#combined + 1] = vendAh[i] end
        for i = 1, #vend do combined[#combined + 1] = vend[i] end
        for i = 1, #craftV do combined[#combined + 1] = craftV[i] end
        table.sort(combined, sortScoreDesc)
        combinedCacheKey = ck
        combinedCacheRows = combined
    end

    return filterRowsBySearch(combinedCacheRows, search)
end

-- Classic / Era expected Disenchant Value (EV weighted across dust/essence/shard/crystal probabilities)
local NON_DE_EQUIP_LOCS = {
    [""] = true,
    ["INVTYPE_NON_EQUIP"] = true,
    ["INVTYPE_BAG"] = true,
    ["INVTYPE_TABARD"] = true,
    ["INVTYPE_BODY"] = true,
    ["INVTYPE_AMMO"] = true,
    ["INVTYPE_QUIVER"] = true,
    ["INVTYPE_THROWN"] = true,
}

local DE_MAT_NAMES = {
    [10940] = "Strange Dust",
    [11083] = "Soul Dust",
    [11137] = "Vision Dust",
    [11176] = "Dream Dust",
    [16204] = "Illusion Dust",
    [10938] = "Lesser Magic Essence",
    [10939] = "Greater Magic Essence",
    [10998] = "Lesser Astral Essence",
    [11082] = "Greater Astral Essence",
    [11134] = "Lesser Mystic Essence",
    [11135] = "Greater Mystic Essence",
    [11174] = "Lesser Nether Essence",
    [11175] = "Greater Nether Essence",
    [16202] = "Lesser Eternal Essence",
    [16203] = "Greater Eternal Essence",
    [10978] = "Small Glimmering Shard",
    [11084] = "Large Glimmering Shard",
    [11138] = "Small Glowing Shard",
    [11139] = "Large Glowing Shard",
    [11177] = "Small Radiant Shard",
    [11178] = "Large Radiant Shard",
    [14343] = "Small Brilliant Shard",
    [14344] = "Large Brilliant Shard",
    [20725] = "Nexus Crystal",
}

local DE_GREEN_BRACKETS = {
    { min = 5,  max = 15,  dust = { id = 10940, minQ = 1, maxQ = 2, aP = 0.80, wP = 0.20 }, ess = { id = 10938, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.80 } },
    { min = 16, max = 20,  dust = { id = 10940, minQ = 2, maxQ = 3, aP = 0.75, wP = 0.20 }, ess = { id = 10939, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 10978, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 21, max = 25,  dust = { id = 10940, minQ = 4, maxQ = 6, aP = 0.75, wP = 0.20 }, ess = { id = 10998, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 10978, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 26, max = 30,  dust = { id = 11083, minQ = 1, maxQ = 2, aP = 0.75, wP = 0.20 }, ess = { id = 11082, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 11084, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 31, max = 35,  dust = { id = 11083, minQ = 2, maxQ = 5, aP = 0.75, wP = 0.20 }, ess = { id = 11134, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 11138, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 36, max = 40,  dust = { id = 11137, minQ = 1, maxQ = 2, aP = 0.75, wP = 0.20 }, ess = { id = 11135, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 11139, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 41, max = 45,  dust = { id = 11137, minQ = 2, maxQ = 5, aP = 0.75, wP = 0.20 }, ess = { id = 11174, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 11177, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 46, max = 50,  dust = { id = 11176, minQ = 1, maxQ = 2, aP = 0.75, wP = 0.20 }, ess = { id = 11175, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 11178, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 51, max = 55,  dust = { id = 11176, minQ = 2, maxQ = 5, aP = 0.75, wP = 0.20 }, ess = { id = 16202, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 14343, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 56, max = 60,  dust = { id = 16204, minQ = 1, maxQ = 2, aP = 0.75, wP = 0.20 }, ess = { id = 16203, minQ = 1, maxQ = 2, aP = 0.20, wP = 0.75 }, shard = { id = 14344, minQ = 1, maxQ = 1, p = 0.05 } },
    { min = 61, max = 999, dust = { id = 16204, minQ = 2, maxQ = 5, aP = 0.75, wP = 0.20 }, ess = { id = 16203, minQ = 2, maxQ = 3, aP = 0.20, wP = 0.75 }, shard = { id = 14344, minQ = 1, maxQ = 1, p = 0.05 } },
}

local DE_BLUE_BRACKETS = {
    { min = 5,  max = 25,  outcomes = { { id = 10978, minQ = 1, maxQ = 1, prob = 1.00 } } },
    { min = 26, max = 30,  outcomes = { { id = 11084, minQ = 1, maxQ = 1, prob = 1.00 } } },
    { min = 31, max = 35,  outcomes = { { id = 11138, minQ = 1, maxQ = 1, prob = 1.00 } } },
    { min = 36, max = 40,  outcomes = { { id = 11139, minQ = 1, maxQ = 1, prob = 1.00 } } },
    { min = 41, max = 45,  outcomes = { { id = 11177, minQ = 1, maxQ = 1, prob = 1.00 } } },
    { min = 46, max = 50,  outcomes = { { id = 11178, minQ = 1, maxQ = 1, prob = 1.00 } } },
    { min = 51, max = 55,  outcomes = { { id = 14343, minQ = 1, maxQ = 1, prob = 1.00 } } },
    { min = 56, max = 999, outcomes = { { id = 14344, minQ = 1, maxQ = 1, prob = 0.995 }, { id = 20725, minQ = 1, maxQ = 1, prob = 0.005 } } },
}

local DE_EPIC_BRACKETS = {
    { min = 40, max = 45,  outcomes = { { id = 11177, minQ = 2, maxQ = 4, prob = 1.00 } } },
    { min = 46, max = 50,  outcomes = { { id = 11178, minQ = 2, maxQ = 4, prob = 1.00 } } },
    { min = 51, max = 55,  outcomes = { { id = 14343, minQ = 2, maxQ = 4, prob = 1.00 } } },
    { min = 56, max = 999, outcomes = { { id = 20725, minQ = 1, maxQ = 1, prob = 1.00 } } },
}

local function getDeMatQuote(matID, house)
    if not matID or not ns.DB or not ns.DB.GetQuote then
        return 0
    end
    local seen = {}
    local houses = { house, "H", "A", "BW" }
    for i = 1, #houses do
        local h = houses[i]
        if h and not seen[h] then
            seen[h] = true
            local q = ns.DB.GetQuote(matID, h)
            if q then
                local p = (q.p and q.p > 0) and q.p or ((q.m and q.m > 0) and q.m or 0)
                if p > 0 then
                    return p
                end
            end
        end
    end
    return 0
end

local function getDeItemProps(idOrLink, itemID)
    if not ns.Compat or not ns.Compat.GetItemInfo then
        return nil
    end
    local _, _, quality, infoIlvl, _, classStr, _, _, equipLoc, _, _, classID = ns.Compat.GetItemInfo(idOrLink)
    local ilvl = tonumber(infoIlvl) or 0
    if GetDetailedItemLevelInfo then
        local okD, detIlvl = pcall(GetDetailedItemLevelInfo, idOrLink)
        if okD and type(detIlvl) == "number" and detIlvl > 0 then
            ilvl = detIlvl
        end
    end
    if not classID or not equipLoc then
        local instFn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        if instFn then
            local _, _, _, instEquip, _, instClassID = instFn(idOrLink or itemID)
            equipLoc = equipLoc or instEquip
            classID = classID or instClassID
        end
    end
    if not classID and type(classStr) == "string" then
        local low = string.lower(classStr)
        if low == "weapon" then
            classID = 2
        elseif low == "armor" then
            classID = 4
        end
    end
    return quality, ilvl, equipLoc, classID
end

function Pricing.ComputeDisenchantValue(itemID, house, itemLink)
    if not itemID or itemID <= 0 then
        return nil
    end
    local quality, ilvl, equipLoc, classID = getDeItemProps(itemLink or itemID, itemID)
    if (quality ~= 2 and quality ~= 3 and quality ~= 4) then
        return nil
    end
    if classID ~= 2 and classID ~= 4 then
        return nil
    end
    if not equipLoc or NON_DE_EQUIP_LOCS[equipLoc] then
        return nil
    end
    if not ilvl or ilvl < 5 then
        return nil
    end

    local isWeapon = (classID == 2)
    local rawOutcomes = nil
    if quality == 2 then
        for i = 1, #DE_GREEN_BRACKETS do
            local br = DE_GREEN_BRACKETS[i]
            if ilvl >= br.min and ilvl <= br.max then
                rawOutcomes = {
                    { id = br.dust.id, minQ = br.dust.minQ, maxQ = br.dust.maxQ, prob = isWeapon and br.dust.wP or br.dust.aP },
                    { id = br.ess.id,  minQ = br.ess.minQ,  maxQ = br.ess.maxQ,  prob = isWeapon and br.ess.wP  or br.ess.aP  },
                }
                if br.shard then
                    rawOutcomes[#rawOutcomes + 1] = { id = br.shard.id, minQ = br.shard.minQ, maxQ = br.shard.maxQ, prob = br.shard.p }
                end
                break
            end
        end
    elseif quality == 3 then
        for i = 1, #DE_BLUE_BRACKETS do
            local br = DE_BLUE_BRACKETS[i]
            if ilvl >= br.min and ilvl <= br.max then
                rawOutcomes = br.outcomes
                break
            end
        end
    elseif quality == 4 then
        for i = 1, #DE_EPIC_BRACKETS do
            local br = DE_EPIC_BRACKETS[i]
            if ilvl >= br.min and ilvl <= br.max then
                rawOutcomes = br.outcomes
                break
            end
        end
    end
    if not rawOutcomes or #rawOutcomes == 0 then
        return nil
    end

    local evalHouse = house
    if not evalHouse or evalHouse == "BEST" then
        if ns.HouseDetect and ns.HouseDetect.GetBestSellHouse then
            evalHouse = ns.HouseDetect.GetBestSellHouse()
        elseif ns.HouseDetect and ns.HouseDetect.GetPreferredHouse then
            evalHouse = ns.HouseDetect.GetPreferredHouse()
        else
            evalHouse = "H"
        end
    end
    local details = {}
    local evSum = 0
    for i = 1, #rawOutcomes do
        local o = rawOutcomes[i]
        local unitPrice = getDeMatQuote(o.id, evalHouse)
        local avgQ = (o.minQ + o.maxQ) * 0.5
        local contrib = o.prob * avgQ * unitPrice
        evSum = evSum + contrib
        local mName = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(o.id)) or nil
        if not mName or string.find(mName, "^Item #") then
            mName = DE_MAT_NAMES[o.id] or ("Item #" .. tostring(o.id))
        end
        details[#details + 1] = {
            id = o.id,
            name = mName,
            prob = o.prob,
            minQ = o.minQ,
            maxQ = o.maxQ,
            unitPrice = unitPrice,
            ev = math.floor(contrib + 0.5),
        }
    end
    local grossEV = math.floor(evSum + 0.5)
    if grossEV <= 0 then
        return nil
    end
    local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[evalHouse]) or 0.05
    local netEV = math.floor(grossEV * (1 - fee))
    return {
        value = grossEV,
        netValue = netEV,
        house = evalHouse,
        ilvl = ilvl,
        quality = quality,
        isWeapon = isWeapon,
        outcomes = details,
    }
end

if ns.On then
    ns.On("MARKET_UPDATED", function(itemID)
        if itemID ~= nil then
            Pricing.PatchItemInCaches(itemID)
        else
            Pricing.InvalidateCaches()
        end
    end)
    ns.On("SCAN_COMPLETE", function()
        Pricing.InvalidateCaches()
    end)
end
