local _, ns = ...

local Scanner = {}
ns.Scanner = Scanner

local BATCH_SIZE = 50
local batchQueue = {}
local batchCursor = 0
local batchPendingEnd = 0
local batchTotal = 0
local batchScanning = false
local batchWaiting = false
local batchWaitSince = 0
local batchWaitRetries = 0
local batchTicker = nil
local batchChainFull = false
local batchRecordedCount = 0
local batchScanStartTs = 0

local scanQueue = {}
local scanIndex = 0
local scanTotal = 0
local scanSentCount = 0
local scanInitialTotal = 0
local scanning = false
local chainFullAfterQuick = false
local throttledReady = true
local isSelfCall = false
local userYieldUntil = 0
local isMultiselling = false
local multisellUntil = 0
local lastProgressState = nil
local nextAllowedSendAt = 0
local ahOpenedAt = 0
local scanTicker = nil
local autoScanCheckTicker = nil
local repProcessing = false
local repTicker = nil
local repWaitTicker = nil
local repWaitStartedAt = 0
local waitingForReplicate = false
local repSeq = 0
local lastRepProcessedTs = 0
local replicateChainBrowseIfCold = false
local browseScanning = false
local browseTicker = nil
local browseItemsRecorded = 0
local browseWaitingMore = false
local browseWaitSince = 0
local browseWaitRetries = 0
local browseScanStartTs = 0
local browseEstTotal = 0
local browseNeedInitialSend = false
local browseReceivedFirst = false
local unifiedActive = false
local unifiedQuickTotal = 0
local unifiedFullEst = 0
local scannedIDsThisRun = {}
local watchedItemID = nil
local watchedItemSuffix = 0
local watchedItemLevel = 0
local watchedItemName = nil
local watchTicker = nil
local watchTickerInterval = nil
local liveFastMode = false
local LIVE_FAST_INTERVAL_SEC = 1.5
local pendingWatchQuery = false
local watchPausedForConfirm = false
local waitingKeyInfoID = nil
local waitingKeyInfoSuffix = 0
local waitingKeyInfoLevel = 0
local waitingKeyInfoName = nil
local keyInfoRetryTimer = nil
local keyInfoRetries = 0
local retriedIlvForKey = {}

local latestOrderBook = {}
local latestBrowseResults = {}
local latestBrowseQuery = nil
local latestBrowseHouse = nil
local pendingSearchText = nil
local pendingSearchHouse = nil
local userBrowseSearchActive = false
local visibleScanInFlight = false
local visibleScanStartedAt = 0

local COMMODITY_SORTS = {
    { sortOrder = (Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price) or 0, reverseSort = false },
}

local ITEM_SORTS = {
    { sortOrder = (Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Buyout) or 4, reverseSort = false },
}

local MAX_ORDER_BOOK_CACHE = 16
local gcStepTicker = nil

local function scheduleGentleGC()
    if not collectgarbage or not C_Timer or not C_Timer.NewTicker then
        return
    end
    if gcStepTicker then
        gcStepTicker:Cancel()
        gcStepTicker = nil
    end
    local steps = 0
    gcStepTicker = C_Timer.NewTicker(0.10, function()
        steps = steps + 1
        collectgarbage("step", 400)
        if steps >= 10 and gcStepTicker then
            gcStepTicker:Cancel()
            gcStepTicker = nil
        end
    end)
end

local function storeOrderBook(itemID, book)
    if not itemID or not book then
        return
    end
    if not latestOrderBook[itemID] then
        local cnt = 0
        local oldestID, oldestTs = nil, nil
        for k, b in pairs(latestOrderBook) do
            cnt = cnt + 1
            if k ~= watchedItemID then
                local bTs = (b and b.ts) or 0
                if not oldestTs or bTs < oldestTs then
                    oldestTs = bTs
                    oldestID = k
                end
            end
        end
        if cnt >= MAX_ORDER_BOOK_CACHE and oldestID then
            latestOrderBook[oldestID] = nil
        end
    end
    latestOrderBook[itemID] = book
end

local function getPhysicalHouse()
    if ns.HouseDetect and ns.HouseDetect.GetPhysicalHouse then
        return ns.HouseDetect.GetPhysicalHouse()
    end
    if ns.HouseDetect and ns.HouseDetect.GetActiveHouse then
        return ns.HouseDetect.GetActiveHouse()
    end
    return "H"
end

local function cancelKeyInfoWait()
    waitingKeyInfoID = nil
    waitingKeyInfoSuffix = 0
    waitingKeyInfoLevel = 0
    waitingKeyInfoName = nil
    keyInfoRetries = 0
    if keyInfoRetryTimer then
        keyInfoRetryTimer:Cancel()
        keyInfoRetryTimer = nil
    end
end

local function resolveSearchMeta(itemID, itemSuffix, itemLevel, itemName)
    local sfx = (type(itemSuffix) == "number") and itemSuffix or 0
    local ilv = (type(itemLevel) == "number") and itemLevel or 0
    if not itemID or not ns.DB then
        return sfx, ilv
    end
    local phys = getPhysicalHouse()
    local houses = { phys, "H", "BW", "A" }
    if sfx == 0 and (type(itemSuffix) == "string" or (type(itemName) == "string" and itemName ~= "")) and ns.DB.GetQuote then
        local targetLow = (type(itemName) == "string" and itemName ~= "") and string.lower(itemName) or nil
        local sfxTail = (type(itemSuffix) == "string" and string.sub(itemSuffix, 1, 2) == "n:")
            and string.lower(string.sub(itemSuffix, 3)) or nil
        for i = 1, #houses do
            local q = ns.DB.GetQuote(itemID, houses[i])
            if q and q.bySfx then
                for k, rec in pairs(q.bySfx) do
                    if type(k) == "number" and k ~= 0 and type(rec) == "table" and rec.nm and rec.nm ~= "" then
                        local nmLow = string.lower(rec.nm)
                        local matched = (targetLow and nmLow == targetLow)
                            or (sfxTail and (#nmLow > #sfxTail) and string.sub(nmLow, -#sfxTail - 1) == (" " .. sfxTail))
                        if matched then
                            sfx = k
                            if ilv == 0 and rec.ilv and rec.ilv > 0 then
                                ilv = rec.ilv
                            end
                            break
                        end
                    end
                end
            end
            if sfx ~= 0 then
                break
            end
        end
    end
    if sfx ~= 0 and ilv == 0 and ns.DB.GetSuffixQuote then
        for i = 1, #houses do
            local q = ns.DB.GetSuffixQuote(itemID, houses[i], sfx, itemName)
            if q and q.ilv and q.ilv > 0 then
                ilv = q.ilv
                break
            end
        end
    end
    if sfx ~= 0 and ilv == 0 and ns.Compat and ns.Compat.GetItemInfo then
        local _, _, _, baseIlv = ns.Compat.GetItemInfo(itemID)
        if type(baseIlv) == "number" and baseIlv > 0 then
            ilv = baseIlv
        end
    end
    return sfx, ilv
end

local function isSystemReady()
    if C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady then
        return C_AuctionHouse.IsThrottledMessageSystemReady()
    end
    return throttledReady
end

local function getReplicateKey(house)
    local mKey = ns.DB and ns.DB.GetMarketKey and ns.DB.GetMarketKey() or "default"
    return mKey .. "_" .. (house or "A")
end

local function getCharReplicateKey()
    return (ns.GetCharKey and ns.GetCharKey()) or "player"
end

local autoScanSuppressedUntil = {}

local function getBrowseEstimate(house)
    house = house or getPhysicalHouse()
    local saved = (ns.DB and ns.DB.raw and ns.DB.raw.lastBrowseCount and ns.DB.raw.lastBrowseCount[getReplicateKey(house)]) or 0
    if saved and saved >= 50 then
        return saved
    end
    local known = (ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems(house)) or 0
    if known >= 100 then
        return math.floor(known * 1.15)
    end
    return (house == "BW") and 600 or 2500
end

local function resetUnifiedProgress()
    unifiedActive = false
    unifiedQuickTotal = 0
    unifiedFullEst = 0
end

local function startUnifiedProgress(quickTotal, house)
    unifiedActive = true
    unifiedQuickTotal = math.max(0, quickTotal or 0)
    unifiedFullEst = math.max(100, getBrowseEstimate(house))
end

local function emitScanProgress(phase, cur, total, isYield, uniqueItems)
    local barCur, barMax, label
    if phase == "QUICK" then
        local qCur = math.max(0, cur or 0)
        local qTot = math.max(1, total or 1)
        barMax = unifiedActive and math.max(1, unifiedQuickTotal + unifiedFullEst) or qTot
        barCur = math.min(barMax, qCur)
        label = isYield and "Yield" or string.format("Quick %d/%d", qCur, qTot)
    elseif phase == "FULL" then
        local fCur = math.max(0, cur or 0)
        if browseEstTotal < 100 then
            browseEstTotal = getBrowseEstimate(getPhysicalHouse())
        end
        if fCur > browseEstTotal then
            browseEstTotal = math.max(browseEstTotal + 150, math.floor(fCur * 1.08))
            if unifiedActive then
                unifiedFullEst = browseEstTotal
            end
        end
        local fEst = math.max(100, browseEstTotal)
        if unifiedActive then
            barMax = math.max(1, unifiedQuickTotal + fEst)
            barCur = math.min(barMax - 1, unifiedQuickTotal + fCur)
        else
            barMax = fEst
            barCur = math.min(barMax - 1, fCur)
        end
        label = isYield and "Yield" or string.format("Full %d", fCur)
    elseif phase == "REP" then
        local rCur = math.max(0, cur or 0)
        local rTot = math.max(1, total or 1)
        if unifiedActive then
            barMax = math.max(1, unifiedQuickTotal + unifiedFullEst)
            barCur = math.min(barMax, unifiedQuickTotal + math.floor((math.min(rTot, rCur) / rTot) * unifiedFullEst))
        else
            barMax = rTot
            barCur = math.min(barMax, rCur)
        end
        local uCnt = math.max(0, uniqueItems or 0)
        label = isYield and "Yield" or string.format("Rep %d", uCnt)
    elseif phase == "REP_WAIT" then
        local waitSec = math.max(0, math.floor(cur or 0))
        local waitMax = math.max(1, total or 60)
        if unifiedActive then
            barMax = math.max(1, unifiedQuickTotal + unifiedFullEst)
            barCur = math.min(barMax, unifiedQuickTotal)
        else
            barMax = waitMax
            barCur = math.min(barMax, waitSec)
        end
        label = isYield and "Yield" or (waitSec > 0 and string.format("SnapWait %d", waitSec) or "SnapWait")
    else
        return
    end
    local house = getPhysicalHouse()
    lastProgressState = { cur = barCur, max = barMax, active = true, label = label, house = house }
    ns.Emit("SCAN_PROGRESS", barCur, barMax, true, label, house)
end

local function emitIdleScanProgress()
    resetUnifiedProgress()
    lastProgressState = nil
    ns.Emit("SCAN_PROGRESS", 0, 0, false, nil)
end

local function isNativeSellTabOpen()
    if not AuctionHouseFrame or not AuctionHouseFrame:IsShown() then
        return false
    end
    if AuctionHouseFrame.ItemSellFrame and AuctionHouseFrame.ItemSellFrame:IsShown() then
        return true
    end
    if AuctionHouseFrame.CommoditiesSellFrame and AuctionHouseFrame.CommoditiesSellFrame:IsShown() then
        return true
    end
    return false
end

local function isUserBusyPosting()
    if isNativeSellTabOpen() then
        return true
    end
    if isMultiselling then
        local nowGt = GetTime and GetTime() or 0
        if nowGt < multisellUntil then
            return true
        end
        isMultiselling = false
    end
    return false
end

local function markUserYield(seconds)
    userYieldUntil = math.max(userYieldUntil, (GetTime and GetTime() or 0) + (seconds or 4.0))
    if scanning then
        emitScanProgress("QUICK", scanSentCount, scanInitialTotal, true)
    elseif batchScanning then
        emitScanProgress("QUICK", batchCursor, batchTotal, true)
    elseif browseScanning then
        emitScanProgress("FULL", browseItemsRecorded, browseEstTotal, true)
    end
end

local function sendSearch(itemID, allowColdFallback, itemSuffix, itemLevel, itemName)
    if not ns.Compat.IsModernAH() or not ns.HouseDetect.IsAtAH() then
        return false, "OFFLINE"
    end
    local sfx, ilv = resolveSearchMeta(itemID, itemSuffix, itemLevel, itemName)
    local key = ns.Compat.MakeItemKey(itemID, ilv, sfx)
    local sorts = COMMODITY_SORTS
    local splitOwned = true

    if C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
        local keyInfo = C_AuctionHouse.GetItemKeyInfo(key)
        if not keyInfo then
            -- Cold Blizzard cache: retry asynchronously for watched item, or defer/fallback during scan
            if not scanning or itemID == watchedItemID then
                cancelKeyInfoWait()
                waitingKeyInfoID = itemID
                waitingKeyInfoSuffix = sfx
                waitingKeyInfoLevel = ilv
                waitingKeyInfoName = itemName
                keyInfoRetryTimer = C_Timer.NewTicker(0.15, function()
                    if not ns.HouseDetect.IsAtAH() or waitingKeyInfoID ~= itemID then
                        cancelKeyInfoWait()
                        return
                    end
                    keyInfoRetries = keyInfoRetries + 1
                    local k = ns.Compat.MakeItemKey(itemID, ilv, sfx)
                    if C_AuctionHouse.GetItemKeyInfo(k) then
                        local readyID = itemID
                        local readyName = waitingKeyInfoName
                        cancelKeyInfoWait()
                        Scanner.QueryItem(readyID, sfx, ilv, readyName)
                    elseif keyInfoRetries >= 12 then
                        cancelKeyInfoWait()
                    end
                end)
                return true
            end
            if not allowColdFallback then
                return false, "COLD"
            end
            local _, _, _, _, _, _, _, stackCount = ns.Compat.GetItemInfo(itemID)
            local isComm = (stackCount and stackCount > 1) or false
            if isComm then
                sorts = COMMODITY_SORTS
                splitOwned = false
            else
                sorts = ITEM_SORTS
                splitOwned = true
            end
        else
            if keyInfo.itemName and keyInfo.itemName ~= "" and sfx == 0 then
                ns.Compat.CacheItemName(itemID, keyInfo.itemName)
            end
            if keyInfo.isCommodity then
                sorts = COMMODITY_SORTS
                splitOwned = false
            else
                sorts = ITEM_SORTS
                splitOwned = true
            end
        end
    end

    cancelKeyInfoWait()
    isSelfCall = true
    C_AuctionHouse.SendSearchQuery(key, sorts, splitOwned)
    isSelfCall = false
    throttledReady = false
    return true
end

function Scanner.SetWatchPaused(paused)
    watchPausedForConfirm = (paused == true)
end

function Scanner.QueryItem(itemID, itemSuffix, itemLevel, itemName)
    if not itemID or not ns.Compat.IsModernAH() or not ns.HouseDetect.IsAtAH() then
        return false
    end
    local sfx, ilv = resolveSearchMeta(itemID, itemSuffix, itemLevel, itemName)
    -- Slip AstralEdge UI clicks cleanly between scan ticks without triggering native-AH Yield pauses
    if scanning or batchScanning or browseScanning then
        nextAllowedSendAt = math.max(nextAllowedSendAt, (GetTime and GetTime() or 0) + 0.75)
    end
    if isSystemReady() then
        pendingWatchQuery = false
        return sendSearch(itemID, true, sfx, ilv, itemName)
    end
    watchedItemID = itemID
    watchedItemSuffix = sfx
    watchedItemLevel = ilv
    watchedItemName = itemName
    pendingWatchQuery = true
    return true
end

local function getWatchInterval()
    if liveFastMode then
        return LIVE_FAST_INTERVAL_SEC
    end
    return math.max(3, (ns.DB and ns.DB.settings and ns.DB.settings.liveRefreshSec) or 5)
end

local function armWatchTicker()
    if watchTicker then
        watchTicker:Cancel()
        watchTicker = nil
    end
    local interval = getWatchInterval()
    watchTickerInterval = interval
    if not C_Timer or not C_Timer.NewTicker then
        return
    end
    watchTicker = C_Timer.NewTicker(interval, function()
        if not ns.HouseDetect.IsAtAH() or not watchedItemID then
            Scanner.StopWatching()
            return
        end
        local nowGt = GetTime and GetTime() or 0
        if not watchPausedForConfirm and not repProcessing and not scanning and not batchScanning and not browseScanning and nowGt >= userYieldUntil and not isUserBusyPosting() and isSystemReady() then
            sendSearch(watchedItemID, true, watchedItemSuffix, watchedItemLevel, watchedItemName)
        end
    end)
end

function Scanner.SetLiveFastMode(enabled)
    local want = (enabled == true) and (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH() == true)
    if liveFastMode == want then
        return
    end
    liveFastMode = want
    if watchedItemID and ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH() and ns.Compat and ns.Compat.IsModernAH and ns.Compat.IsModernAH() then
        armWatchTicker()
        if want then
            local nowGt = GetTime and GetTime() or 0
            if not watchPausedForConfirm and not repProcessing and not scanning and not batchScanning and not browseScanning and nowGt >= userYieldUntil and not isUserBusyPosting() and isSystemReady() then
                sendSearch(watchedItemID, true, watchedItemSuffix, watchedItemLevel, watchedItemName)
            end
        end
    end
end

function Scanner.StopWatching()
    liveFastMode = false
    watchedItemID = nil
    watchedItemSuffix = 0
    watchedItemLevel = 0
    watchedItemName = nil
    pendingWatchQuery = false
    watchPausedForConfirm = false
    watchTickerInterval = nil
    cancelKeyInfoWait()
    if watchTicker then
        watchTicker:Cancel()
        watchTicker = nil
    end
end

function Scanner.WatchItem(itemID, itemSuffix, itemLevel, itemName)
    local sfx, ilv = resolveSearchMeta(itemID, itemSuffix, itemLevel, itemName)
    local wantInterval = getWatchInterval()
    if itemID and watchedItemID == itemID and watchedItemSuffix == sfx and watchedItemName == itemName and watchTicker ~= nil and watchTickerInterval == wantInterval and ns.HouseDetect.IsAtAH() then
        return
    end
    if watchTicker then
        watchTicker:Cancel()
        watchTicker = nil
    end
    watchTickerInterval = nil
    watchedItemID = itemID
    watchedItemSuffix = sfx
    watchedItemLevel = ilv
    watchedItemName = itemName
    if not itemID or not ns.HouseDetect.IsAtAH() or not ns.Compat.IsModernAH() then
        return
    end
    Scanner.QueryItem(itemID, sfx, ilv, itemName)
    armWatchTicker()
end

local function sendBrowseSearchNow(text)
    local clean = string.match(text or "", "^%s*(.-)%s*$") or ""
    latestBrowseQuery = string.lower(clean)
    latestBrowseHouse = getPhysicalHouse()
    userBrowseSearchActive = true
    wipe(latestBrowseResults)
    markUserYield(5.0)
    local query = {
        searchString = clean,
        sorts = {},
        filters = {},
    }
    isSelfCall = true
    local ok = pcall(C_AuctionHouse.SendBrowseQuery, query)
    isSelfCall = false
    throttledReady = false
    if not ok then
        userBrowseSearchActive = false
        return false
    end
    return true
end

function Scanner.SearchByName(text)
    local clean = string.match(text or "", "^%s*(.-)%s*$") or ""
    if not ns.Compat.IsModernAH() or not ns.HouseDetect.IsAtAH() then
        pendingSearchText = nil
        pendingSearchHouse = nil
        return false
    end
    if clean == "" then
        pendingSearchText = nil
        pendingSearchHouse = nil
        userBrowseSearchActive = false
        latestBrowseQuery = nil
        latestBrowseHouse = nil
        wipe(latestBrowseResults)
        return false
    end
    latestBrowseQuery = string.lower(clean)
    latestBrowseHouse = getPhysicalHouse()
    wipe(latestBrowseResults)
    markUserYield(5.0)
    if isSystemReady() and not isUserBusyPosting() then
        pendingSearchText = nil
        pendingSearchHouse = nil
        return sendBrowseSearchNow(clean)
    end
    pendingSearchText = clean
    pendingSearchHouse = getPhysicalHouse()
    if C_Timer and C_Timer.After then
        local expected = clean
        C_Timer.After(0.45, function()
            if pendingSearchText == expected and ns.HouseDetect.IsAtAH() and isSystemReady() and not isUserBusyPosting() then
                pendingSearchText = nil
                pendingSearchHouse = nil
                sendBrowseSearchNow(expected)
            end
        end)
    end
    return true
end

function Scanner.ClearBrowseResults()
    pendingSearchText = nil
    pendingSearchHouse = nil
    userBrowseSearchActive = false
    latestBrowseQuery = nil
    latestBrowseHouse = nil
    wipe(latestBrowseResults)
end

function Scanner.RefreshVisibleKeys(keys)
    if not ns.Compat.IsModernAH() or not ns.HouseDetect.IsAtAH() then
        return false
    end
    if not C_AuctionHouse or not C_AuctionHouse.SearchForItemKeys or not keys or #keys == 0 then
        return false
    end
    if Scanner.IsScanning() or userBrowseSearchActive or pendingSearchText or watchPausedForConfirm or isUserBusyPosting() then
        return false
    end
    local nowGt = GetTime and GetTime() or 0
    if nowGt < userYieldUntil or not isSystemReady() then
        return false
    end
    if visibleScanInFlight and (nowGt - visibleScanStartedAt) < 4.0 then
        return false
    end

    local sendKeys = keys
    if #keys > BATCH_SIZE then
        sendKeys = {}
        for i = 1, BATCH_SIZE do
            sendKeys[i] = keys[i]
        end
    end

    visibleScanInFlight = true
    visibleScanStartedAt = nowGt
    nextAllowedSendAt = nowGt + 0.15
    isSelfCall = true
    local ok = pcall(C_AuctionHouse.SearchForItemKeys, sendKeys, {})
    isSelfCall = false
    throttledReady = false
    if not ok then
        visibleScanInFlight = false
        return false
    end
    return true
end

-- Build ordered, deduplicated tiered queue: Tier 1 (personal/level-relevant, fast) -> Tier 2 (market trickle)
function Scanner.BuildPriorityQueue()
    local seen = {}
    local queue = {}

    local function push(id, tier)
        if id and id > 0 and not seen[id] then
            seen[id] = true
            queue[#queue + 1] = { itemID = id, tier = tier }
        end
    end

    -- Tier 1.1: Items currently held by this character (bags, bank, mail, AH)
    if ns.DB and ns.DB.GetCharRecord then
        local char = ns.DB.GetCharRecord()
        for _, tblName in ipairs({ "bags", "bank", "mail", "ah" }) do
            local tbl = char[tblName]
            if tbl then
                for id, qty in pairs(tbl) do
                    if qty and qty > 0 then
                        push(id, 1)
                    end
                end
            end
        end
    end

    -- Tier 1.2: Active Quest Log buyable items
    if ns.DemandCatalog and ns.DemandCatalog.ScanActiveQuestItems then
        local qItems = ns.DemandCatalog.ScanActiveQuestItems()
        for id in pairs(qItems) do
            push(id, 1)
        end
    end

    -- Tier 1.3: Learned profession reagents & outputs within ±60 skill of current rank
    if ns.ProfessionsData and ns.ProfessionsData.GetCurrentCharSkill and ns.ProfessionsData.BRACKETS then
        for _, profName in ipairs(ns.ProfessionsData.NAMES or {}) do
            local rank = ns.ProfessionsData.GetCurrentCharSkill(profName)
            if rank then
                local brackets = ns.ProfessionsData.BRACKETS[profName] or {}
                for b = 1, #brackets do
                    local br = brackets[b]
                    if rank >= (br.startSkill - 60) and rank <= (br.endSkill + 60) then
                        if br.outputID then push(br.outputID, 1) end
                        for m = 1, #(br.mats or {}) do
                            push(br.mats[m].id, 1)
                        end
                    end
                end
            end
        end
    end

    -- Tier 1.4: Player level ± 5 items & universal raid/level staples
    local pLevel = UnitLevel and UnitLevel("player") or 60
    if ns.DemandCatalog and ns.DemandCatalog.ITEMS then
        for id, meta in pairs(ns.DemandCatalog.ITEMS) do
            if (meta.level and math.abs(meta.level - pLevel) <= 5)
                or (pLevel >= 55 and meta.cat == "RAID")
                or (not meta.level and meta.cat == "LEVEL")
            then
                push(id, 1)
            end
        end
    end

    -- Tier 1.5: User watchlist
    if ns.DB and ns.DB.raw and ns.DB.raw.watchlist then
        for id, on in pairs(ns.DB.raw.watchlist) do
            if on then
                push(id, 1)
            end
        end
    end

    -- Tier 2.1: Craftsman's Writs items & mats
    if ns.WritsData and ns.WritsData.GetAllWrits then
        local writs = ns.WritsData.GetAllWrits()
        for i = 1, #writs do
            push(writs[i].reqItemID, 2)
            for m = 1, #(writs[i].craftMats or {}) do
                push(writs[i].craftMats[m].id, 2)
            end
        end
    end

    -- Tier 2.2: Remaining catalog items
    if ns.DemandCatalog and ns.DemandCatalog.ITEMS then
        for id in pairs(ns.DemandCatalog.ITEMS) do
            push(id, 2)
        end
    end

    return queue
end

local function stopSmartTicker()
    if scanTicker then
        scanTicker:Cancel()
        scanTicker = nil
    end
end

local function stopBrowseTicker()
    if browseTicker then
        browseTicker:Cancel()
        browseTicker = nil
    end
end

local function stopBatchTicker()
    if batchTicker then
        batchTicker:Cancel()
        batchTicker = nil
    end
end

local function stopRepWaitTicker()
    if repWaitTicker then
        repWaitTicker:Cancel()
        repWaitTicker = nil
    end
    repWaitStartedAt = 0
end

function Scanner.StopScan()
    local wasActive = scanning or batchScanning or repProcessing or waitingForReplicate or browseScanning
    if wasActive and ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH() then
        autoScanSuppressedUntil[getPhysicalHouse()] = (GetTime and GetTime() or 0) + 120
    end
    scanning = false
    chainFullAfterQuick = false
    visibleScanInFlight = false
    stopSmartTicker()
    stopBatchTicker()
    stopBrowseTicker()
    stopRepWaitTicker()
    batchScanning = false
    batchWaiting = false
    batchWaitSince = 0
    batchWaitRetries = 0
    batchChainFull = false
    batchCursor = 0
    batchPendingEnd = 0
    batchTotal = 0
    batchRecordedCount = 0
    wipe(batchQueue)
    browseScanning = false
    browseNeedInitialSend = false
    browseReceivedFirst = false
    browseItemsRecorded = 0
    browseWaitingMore = false
    browseWaitSince = 0
    browseWaitRetries = 0
    if repTicker then
        repTicker:Cancel()
        repTicker = nil
    end
    repProcessing = false
    waitingForReplicate = false
    replicateChainBrowseIfCold = false
    repSeq = repSeq + 1
    wipe(scanQueue)
    scanIndex = 0
    scanTotal = 0
    scanSentCount = 0
    scanInitialTotal = 0
    browseEstTotal = 0
    emitIdleScanProgress()
end

function Scanner.IsScanning()
    return scanning or batchScanning or repProcessing or waitingForReplicate or browseScanning
end

function Scanner.GetLastProgress()
    return lastProgressState
end

function Scanner.GetProgress()
    return scanSentCount, scanInitialTotal, scanning
end

local function finishBrowseScan(wasInterrupted, isTrulyComplete)
    stopBrowseTicker()
    browseScanning = false
    browseNeedInitialSend = false
    browseReceivedFirst = false
    browseWaitingMore = false
    local house = getPhysicalHouse()
    local recorded = browseItemsRecorded
    local startTs = browseScanStartTs
    browseItemsRecorded = 0
    browseWaitRetries = 0
    browseEstTotal = 0
    if not wasInterrupted and isTrulyComplete and recorded >= 20 and ns.DB and ns.DB.raw then
        ns.DB.raw.lastBrowseCount = ns.DB.raw.lastBrowseCount or {}
        ns.DB.raw.lastBrowseCount[getReplicateKey(house)] = recorded
    end
    local pruned = 0
    if not wasInterrupted and isTrulyComplete and recorded >= 20 and startTs and startTs > 0 and ns.DB and ns.DB.PruneAbsentAfterFullScan then
        pruned = ns.DB.PruneAbsentAfterFullScan(house, startTs, ns.GetNow())
    end
    scheduleGentleGC()
    emitIdleScanProgress()
    ns.Emit("MARKET_UPDATED", nil, house)
    if not wasInterrupted then
        ns.Emit("SCAN_COMPLETE", house, {})
        if isTrulyComplete then
            local pruneBit = (pruned > 0) and string.format(" (%d sold-out cleared)", pruned) or ""
            ns.Print(string.format("Full AH scan complete (%d entries recorded to %s%s).", recorded, ns.HOUSE_NAME[house] or house, pruneBit))
        else
            ns.Print(string.format("Full AH scan ended early (%d entries on %s — stale listings not pruned; click Scan to retry).", recorded, ns.HOUSE_NAME[house] or house))
        end
    end
end

local function stepBrowseFullScan()
    if not browseScanning or not ns.HouseDetect.IsAtAH() then
        finishBrowseScan(true, false)
        return
    end
    local nowGt = GetTime and GetTime() or 0
    if nowGt < userYieldUntil or isUserBusyPosting() then
        if browseWaitingMore then
            browseWaitSince = nowGt
        end
        emitScanProgress("FULL", browseItemsRecorded, browseEstTotal, true)
        return
    end
    if browseWaitingMore then
        if (nowGt - browseWaitSince) >= 5.0 then
            browseWaitingMore = false
            browseWaitRetries = browseWaitRetries + 1
            if browseWaitRetries >= 6 then
                finishBrowseScan(false, false)
                return
            end
            if not browseReceivedFirst then
                browseNeedInitialSend = true
            end
        else
            return
        end
    end
    if browseNeedInitialSend then
        if not isSystemReady() or nowGt < nextAllowedSendAt then
            return
        end
        browseNeedInitialSend = false
        browseWaitingMore = true
        browseWaitSince = nowGt
        nextAllowedSendAt = nowGt + 0.10
        local query = {
            searchString = "",
            sorts = {},
            filters = {},
        }
        isSelfCall = true
        C_AuctionHouse.SendBrowseQuery(query)
        isSelfCall = false
        throttledReady = false
        return
    end
    if browseReceivedFirst and C_AuctionHouse.HasFullBrowseResults and C_AuctionHouse.HasFullBrowseResults() then
        finishBrowseScan(false, true)
        return
    end
    if not isSystemReady() or nowGt < nextAllowedSendAt then
        return
    end
    if C_AuctionHouse.RequestMoreBrowseResults then
        browseWaitingMore = true
        browseWaitSince = nowGt
        nextAllowedSendAt = nowGt + 0.08
        isSelfCall = true
        C_AuctionHouse.RequestMoreBrowseResults()
        isSelfCall = false
        throttledReady = false
    else
        finishBrowseScan(false, false)
    end
end

function Scanner.StartBrowseFullScan(keepUnified)
    if not ns.HouseDetect.IsAtAH() then
        return false
    end
    if not C_AuctionHouse or not C_AuctionHouse.SendBrowseQuery then
        return false
    end
    stopSmartTicker()
    stopBrowseTicker()
    scanning = false
    chainFullAfterQuick = false
    if keepUnified and unifiedActive then
        browseEstTotal = math.max(100, unifiedFullEst)
    else
        resetUnifiedProgress()
        browseEstTotal = getBrowseEstimate(getPhysicalHouse())
    end
    browseScanning = true
    browseNeedInitialSend = true
    browseReceivedFirst = false
    browseItemsRecorded = 0
    browseWaitingMore = false
    browseWaitSince = 0
    browseWaitRetries = 0
    browseScanStartTs = ns.GetNow()
    nextAllowedSendAt = (GetTime and GetTime() or 0) + 0.15

    emitScanProgress("FULL", 0, browseEstTotal, false)
    browseTicker = C_Timer.NewTicker(0.10, stepBrowseFullScan)
    stepBrowseFullScan()
    return true
end

local function finishBatchScan(wasInterrupted)
    stopBatchTicker()
    batchScanning = false
    batchWaiting = false
    local shouldChain = batchChainFull
    batchChainFull = false
    local house = getPhysicalHouse()
    local recorded = batchRecordedCount
    local total = batchTotal
    batchCursor = 0
    batchPendingEnd = 0
    batchTotal = 0
    batchRecordedCount = 0
    batchWaitRetries = 0
    wipe(batchQueue)

    ns.Emit("SCAN_COMPLETE", house, {})
    ns.Emit("MARKET_UPDATED", nil, house)
    if not wasInterrupted and shouldChain and ns.HouseDetect.IsAtAH() then
        ns.Print(string.format("Quick batch scan done (%d/%d priced on %s) — starting full AH scan...", recorded, total, ns.HOUSE_NAME[house] or house))
        if Scanner.CanReplicate(house) then
            Scanner.StartReplicateScan(false, true, true)
        else
            Scanner.StartBrowseFullScan(true)
        end
    else
        emitIdleScanProgress()
        if not wasInterrupted then
            ns.Print(string.format("Batch scan complete (%d items priced on %s).", recorded, ns.HOUSE_NAME[house] or house))
        end
    end
end

local function stepBatchScan()
    if not batchScanning or not ns.HouseDetect.IsAtAH() then
        finishBatchScan(true)
        return
    end
    local nowGt = GetTime and GetTime() or 0
    if nowGt < userYieldUntil or isUserBusyPosting() then
        if batchWaiting then
            batchWaitSince = nowGt
        end
        emitScanProgress("QUICK", batchCursor, batchTotal, true)
        return
    end
    if batchWaiting then
        if (nowGt - batchWaitSince) >= 4.0 then
            batchWaiting = false
            batchWaitRetries = batchWaitRetries + 1
            if batchWaitRetries >= 2 then
                batchCursor = math.max(batchCursor, batchPendingEnd or math.min(batchTotal, batchCursor + BATCH_SIZE))
                batchWaitRetries = 0
            end
        else
            return
        end
    end
    if batchCursor >= batchTotal then
        finishBatchScan(false)
        return
    end
    if not isSystemReady() or nowGt < nextAllowedSendAt then
        return
    end

    local endIdx = math.min(batchTotal, batchCursor + BATCH_SIZE)
    local keys = {}
    for i = batchCursor + 1, endIdx do
        keys[#keys + 1] = ns.Compat.MakeItemKey(batchQueue[i])
    end
    if #keys == 0 then
        finishBatchScan(false)
        return
    end

    batchPendingEnd = endIdx
    batchWaiting = true
    batchWaitSince = nowGt
    nextAllowedSendAt = nowGt + 0.08

    isSelfCall = true
    local ok = pcall(C_AuctionHouse.SearchForItemKeys, keys, {})
    isSelfCall = false
    throttledReady = false

    if not ok then
        local savedChain = batchChainFull
        stopBatchTicker()
        batchScanning = false
        batchWaiting = false
        wipe(batchQueue)
        Scanner.StartSmartScan(nil, { preferReplicate = false, noBatch = true, chainFull = savedChain })
    end
end

function Scanner.StartBatchPriorityScan(idList, chainFull)
    if not ns.HouseDetect.IsAtAH() or not C_AuctionHouse or not C_AuctionHouse.SearchForItemKeys then
        return false
    end
    if not idList or #idList == 0 then
        return false
    end
    stopSmartTicker()
    stopBatchTicker()
    stopBrowseTicker()
    scanning = false
    browseScanning = false
    chainFullAfterQuick = false

    batchQueue = idList
    batchTotal = #idList
    batchCursor = 0
    batchPendingEnd = 0
    batchRecordedCount = 0
    batchScanning = true
    batchWaiting = false
    batchWaitSince = 0
    batchWaitRetries = 0
    batchScanStartTs = ns.GetNow()
    batchChainFull = (chainFull == true)
    nextAllowedSendAt = 0

    if batchChainFull then
        startUnifiedProgress(batchTotal, getPhysicalHouse())
    else
        resetUnifiedProgress()
    end
    emitScanProgress("QUICK", 0, batchTotal, false)
    batchTicker = C_Timer.NewTicker(0.10, stepBatchScan)
    stepBatchScan()
    return true
end

local function startFullAfterQuick()
    local house = getPhysicalHouse()
    local doneIDs = scannedIDsThisRun
    scannedIDsThisRun = {}
    local sentQuick = scanSentCount
    stopSmartTicker()
    scanning = false
    chainFullAfterQuick = false
    wipe(scanQueue)
    scanIndex = 0
    scanTotal = 0
    scanSentCount = 0
    scanInitialTotal = 0

    ns.Emit("SCAN_COMPLETE", house, doneIDs)
    ns.Print(string.format("Quick scan finished (%d items on %s) — starting full AH scan...", sentQuick, ns.HOUSE_NAME[house] or house))

    if not ns.HouseDetect.IsAtAH() then
        emitIdleScanProgress()
        return
    end
    if Scanner.CanReplicate(house) then
        Scanner.StartReplicateScan(false, true, true)
    else
        Scanner.StartBrowseFullScan(true)
    end
end

local function stepSmartScan()
    if not scanning or not ns.HouseDetect.IsAtAH() then
        Scanner.StopScan()
        return
    end
    local nowGt = GetTime and GetTime() or 0
    if nowGt < userYieldUntil or isUserBusyPosting() then
        emitScanProgress("QUICK", scanSentCount, scanInitialTotal, true)
        return
    end
    if not isSystemReady() or nowGt < nextAllowedSendAt then
        return
    end

    scanIndex = scanIndex + 1
    if scanIndex > #scanQueue then
        if chainFullAfterQuick then
            startFullAfterQuick()
        else
            local house = getPhysicalHouse()
            local doneIDs = scannedIDsThisRun
            local countDone = scanSentCount
            scannedIDsThisRun = {}
            Scanner.StopScan()
            ns.Print(string.format("Smart scan complete (%d items recorded to %s).", countDone, ns.HOUSE_NAME[house] or house))
            ns.Emit("SCAN_COMPLETE", house, doneIDs)
        end
        return
    end

    -- Warm Blizzard's item key cache ahead of cursor (zero search throttle cost)
    if C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
        for k = scanIndex, math.min(#scanQueue, scanIndex + 12) do
            C_AuctionHouse.GetItemKeyInfo(ns.Compat.MakeItemKey(scanQueue[k].itemID))
        end
    end

    local entry = scanQueue[scanIndex]
    local sent, reason = sendSearch(entry.itemID, (entry.retries or 0) >= 2)
    if not sent and reason == "COLD" then
        entry.retries = (entry.retries or 0) + 1
        local rePos = math.min(#scanQueue + 1, scanIndex + 8)
        table.insert(scanQueue, rePos, entry)
        scanTotal = #scanQueue
        return
    end

    scanSentCount = scanSentCount + 1
    local spacing = (entry.tier == 1) and 0.05 or 0.12
    nextAllowedSendAt = nowGt + spacing
    scannedIDsThisRun[#scannedIDsThisRun + 1] = entry.itemID

    emitScanProgress("QUICK", scanSentCount, scanInitialTotal, false)
end

function Scanner.StartSmartScan(customIDs, opts)
    if not ns.HouseDetect.IsAtAH() then
        ns.Print("Open an Auction House (Alliance, Horde, or Blackwater) before scanning.")
        return false
    end
    if not ns.Compat.IsModernAH() then
        ns.Print("Modern C_AuctionHouse API not available on this client.")
        return false
    end
    if Scanner.IsScanning() then
        Scanner.StopScan()
        return false
    end

    if not customIDs and (opts == nil or opts.preferReplicate ~= false) and Scanner.CanReplicate(getPhysicalHouse()) then
        if Scanner.StartReplicateScan(false, true) then
            return true
        end
    end

    if not customIDs and C_AuctionHouse and C_AuctionHouse.SendBrowseQuery and (opts == nil or opts.chainFull ~= false) then
        if Scanner.StartBrowseFullScan(false) then
            return true
        end
    end

    if C_AuctionHouse and C_AuctionHouse.SearchForItemKeys and (not opts or not opts.noBatch) then
        local ids = {}
        if customIDs then
            for i = 1, #customIDs do
                ids[#ids + 1] = customIDs[i]
            end
        else
            local fullQ = Scanner.BuildPriorityQueue()
            for i = 1, #fullQ do
                ids[#ids + 1] = fullQ[i].itemID
            end
        end
        if #ids > 0 then
            local chainFull = (not customIDs) and (opts == nil or opts.chainFull ~= false)
            if Scanner.StartBatchPriorityScan(ids, chainFull) then
                return true
            end
        end
    end

    if customIDs then
        scanQueue = {}
        for i = 1, #customIDs do
            scanQueue[#scanQueue + 1] = { itemID = customIDs[i], tier = 1 }
        end
        chainFullAfterQuick = false
    else
        local fullQ = Scanner.BuildPriorityQueue()
        scanQueue = {}
        for i = 1, #fullQ do
            if fullQ[i].tier == 1 then
                scanQueue[#scanQueue + 1] = fullQ[i]
            end
        end
        if #scanQueue == 0 then
            scanQueue = fullQ
        end
        chainFullAfterQuick = (opts == nil or opts.chainFull ~= false)
    end

    scanIndex = 0
    scanSentCount = 0
    scanInitialTotal = #scanQueue
    scanTotal = scanInitialTotal
    if scanTotal == 0 then
        return false
    end
    scannedIDsThisRun = {}
    if C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
        for k = 1, math.min(16, scanTotal) do
            C_AuctionHouse.GetItemKeyInfo(ns.Compat.MakeItemKey(scanQueue[k].itemID))
        end
    end
    scanning = true
    nextAllowedSendAt = 0
    if chainFullAfterQuick then
        startUnifiedProgress(scanInitialTotal, getPhysicalHouse())
    else
        resetUnifiedProgress()
    end
    emitScanProgress("QUICK", 0, scanInitialTotal, false)

    stopSmartTicker()
    scanTicker = C_Timer.NewTicker(0.08, stepSmartScan)
    stepSmartScan()
    return true
end

Scanner.StartTargetedScan = Scanner.StartSmartScan

-- ReplicateItems 15-minute Full Scan + Auto-Scan + Passive Coexistence
function Scanner.GetReplicateRemaining(house)
    local interval = (ns.DB and ns.DB.settings and ns.DB.settings.autoScanInterval) or 900
    local lastTs = (ns.DB and ns.DB.raw and ns.DB.raw.lastCharReplicateTs and ns.DB.raw.lastCharReplicateTs[getCharReplicateKey()]) or 0
    local rem = (lastTs + interval + 5) - ns.GetNow()
    return math.max(0, rem)
end

function Scanner.GetAutoScanRemaining(house)
    house = house or getPhysicalHouse()
    local interval = (ns.DB and ns.DB.settings and ns.DB.settings.autoScanInterval) or 900
    local lastRep = (ns.DB and ns.DB.raw and ns.DB.raw.lastReplicateTs and ns.DB.raw.lastReplicateTs[getReplicateKey(house)]) or 0
    local lastFull = (ns.DB and ns.DB.GetLastFullScanTs and ns.DB.GetLastFullScanTs(house)) or 0
    local lastAny = math.max(lastRep, lastFull)
    local rem = (lastAny + interval + 5) - ns.GetNow()
    return math.max(0, rem)
end

function Scanner.CanReplicate(house)
    if repProcessing or not ns.HouseDetect.IsAtAH() then
        return false
    end
    if not C_AuctionHouse or not C_AuctionHouse.ReplicateItems then
        return false
    end
    return Scanner.GetReplicateRemaining(house) <= 0
end

local function commitReplicateMap(agg, house, ts, unresolvedColdIDs)
    local count = 0
    local freshIDs = {}
    local commitMeta = {}
    for itemID, info in pairs(agg) do
        if info.minP and info.minP > 0 then
            commitMeta.link = info.lnk
            commitMeta.suffix = (type(info.sfx) == "number") and info.sfx or 0
            commitMeta.ilvl = info.ilv or 0
            commitMeta.bySfx = info.bySfx
            commitMeta.replaceSfx = not (unresolvedColdIDs and unresolvedColdIDs[itemID])
            local bm, a2, d5 = 0, 0, 0
            if info.levels and ns.ComputeBookMetricsFromMap then
                bm, a2, d5 = ns.ComputeBookMetricsFromMap(info.levels)
            end
            commitMeta.bookMedian = bm
            commitMeta.ask2 = a2
            commitMeta.depth5 = d5
            info.levels = nil
            ns.DB.RecordLivePrice(house, itemID, info.minP, info.qty, info.num, ts, commitMeta)
            count = count + 1
            if #freshIDs < 25 then
                freshIDs[#freshIDs + 1] = itemID
            end
        end
    end
    return count, freshIDs
end

local function processReplicateList()
    if repProcessing or not C_AuctionHouse or not C_AuctionHouse.GetNumReplicateItems then
        return
    end
    local ts = ns.GetNow()
    if not waitingForReplicate and (ts - lastRepProcessedTs) < 120 then
        return
    end
    local total = C_AuctionHouse.GetNumReplicateItems() or 0
    if total <= 0 then
        stopRepWaitTicker()
        waitingForReplicate = false
        return
    end

    stopRepWaitTicker()
    waitingForReplicate = false
    repSeq = repSeq + 1
    local mySeq = repSeq
    lastRepProcessedTs = ts
    repProcessing = true
    if browseScanning or scanning or batchScanning then
        scanning = false
        batchScanning = false
        browseScanning = false
        chainFullAfterQuick = false
        stopSmartTicker()
        stopBatchTicker()
        stopBrowseTicker()
    end
    local house = getPhysicalHouse()
    if ns.DB and ns.DB.raw then
        ns.DB.raw.lastReplicateTs = ns.DB.raw.lastReplicateTs or {}
        ns.DB.raw.lastReplicateTs[getReplicateKey(house)] = ts
        ns.DB.raw.lastCharReplicateTs = ns.DB.raw.lastCharReplicateTs or {}
        ns.DB.raw.lastCharReplicateTs[getCharReplicateKey()] = ts
    end
    local agg = {}
    local uniqueCount = 0
    local unresolvedColdIDs = {}
    local unresolvedColdCount = 0
    local retryIndices = {}
    local retryPass = 0
    local idx = 0
    local chunkSize = 400
    local getInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local equipClassCache = {}
    local ilvlCache = {}
    local hasDebugProfile = (type(debugprofilestop) == "function")
    local frameBudgetMs = 4.0

    local function markColdID(itemID)
        if not unresolvedColdIDs[itemID] then
            unresolvedColdIDs[itemID] = true
            unresolvedColdCount = unresolvedColdCount + 1
        end
    end

    local function processReplicateIndex(i, isRetry)
        local name, _, count, quality, _, _, _, _, _, buyout, _, _, _, _, _, saleStatus, itemID, hasAllInfo = C_AuctionHouse.GetReplicateItemInfo(i)
        if not (itemID and itemID > 0 and buyout and buyout > 0 and (saleStatus or 0) == 0) then
            return
        end
        local q = (count and count > 0) and count or 1
        local unitP = (buyout >= q) and math.floor(buyout / q) or buyout

        local isEquip = equipClassCache[itemID]
        if isEquip == nil then
            if q > 1 then
                isEquip = false
            elseif getInstant then
                local _, _, _, _, _, classID = getInstant(itemID)
                isEquip = (classID == 2 or classID == 4)
            else
                isEquip = true
            end
            equipClassCache[itemID] = isEquip
        end

        local lnk = (q == 1 and isEquip and C_AuctionHouse.GetReplicateItemLink) and C_AuctionHouse.GetReplicateItemLink(i) or nil
        local sfx = (lnk and ns.Compat and ns.Compat.GetItemSuffixFromLink) and ns.Compat.GetItemSuffixFromLink(lnk) or 0
        local cleanName = (name and name ~= "") and name or nil
        if not cleanName and lnk and ns.Compat and ns.Compat.ExtractItemNameFromLink then
            cleanName = ns.Compat.ExtractItemNameFromLink(lnk, true)
        end
        if sfx == 0 and isEquip and cleanName and ns.Compat and ns.Compat.ExtractSuffixKeyFromName then
            local nameSfx = ns.Compat.ExtractSuffixKeyFromName(itemID, cleanName)
            if nameSfx then
                sfx = nameSfx
            end
        end
        if sfx ~= 0 and ns.DB and ns.DB.MarkSuffixedItem then
            ns.DB.MarkSuffixedItem(itemID)
        end
        local ilv = 0
        local stackCount = nil
        local equipLoc = nil
        if isEquip and q == 1 then
            local cachedIlv = ilvlCache[itemID]
            if cachedIlv and cachedIlv > 0 then
                ilv = cachedIlv
            elseif ns.Compat and ns.Compat.GetItemInfo then
                local _, _, _, itemIlv, _, _, _, sCnt, eqLoc = ns.Compat.GetItemInfo(lnk or itemID)
                if type(itemIlv) == "number" and itemIlv > 0 then
                    ilv = itemIlv
                    ilvlCache[itemID] = ilv
                end
                stackCount = sCnt
                equipLoc = eqLoc
            end
        end

        local isStackable = (not isEquip) or (q > 1) or (type(stackCount) == "number" and stackCount > 1)
        local isColdUnresolved = isEquip and (not isStackable) and (hasAllInfo == false or (not cleanName and not lnk))
        if isColdUnresolved and not isRetry then
            if ns.Compat and ns.Compat.RequestItemLoad then
                ns.Compat.RequestItemLoad(itemID)
            end
            if #retryIndices < 15000 then
                retryIndices[#retryIndices + 1] = i
            end
            return
        end

        local isKnownSuffixed = isEquip and ((ns.DB and ns.DB.IsSuffixedItem and ns.DB.IsSuffixedItem(itemID)) or false)
        if sfx == 0 and ((isColdUnresolved and (not isRetry or isKnownSuffixed)) or isKnownSuffixed) then
            markColdID(itemID)
            return
        end

        if unitP > 0 then
            local rec = agg[itemID]
            if not rec then
                rec = { minP = unitP, qty = q, num = 1, lnk = lnk, sfx = sfx, ilv = ilv, quality = quality, equipLoc = equipLoc, levels = { [unitP] = q } }
                agg[itemID] = rec
                uniqueCount = uniqueCount + 1
            else
                if unitP < rec.minP then
                    rec.minP = unitP
                    rec.lnk = lnk
                    rec.sfx = sfx
                    if ilv > 0 then rec.ilv = ilv end
                elseif ilv > 0 and (not rec.ilv or rec.ilv == 0) then
                    rec.ilv = ilv
                end
                rec.qty = rec.qty + q
                rec.num = rec.num + 1
                rec.levels[unitP] = (rec.levels[unitP] or 0) + q
            end
            if sfx ~= 0 then
                rec.bySfx = rec.bySfx or {}
                local sr = rec.bySfx[sfx]
                if not sr then
                    rec.bySfx[sfx] = { p = unitP, q = q, n = 1, lnk = lnk, ilv = (ilv > 0) and ilv or nil, nm = cleanName }
                else
                    if unitP < sr.p then
                        sr.p = unitP
                        sr.lnk = lnk or sr.lnk
                        if ilv > 0 then sr.ilv = ilv end
                        if cleanName then sr.nm = cleanName end
                    elseif ilv > 0 and (not sr.ilv or sr.ilv == 0) then
                        sr.ilv = ilv
                    end
                    sr.q = sr.q + q
                    sr.n = sr.n + 1
                end
            end
        end
        if cleanName and sfx == 0 and hasAllInfo ~= false and not isKnownSuffixed then
            ns.Compat.CacheItemName(itemID, cleanName)
        end
    end

    local function finish(wasInterrupted)
        if repTicker then
            repTicker:Cancel()
            repTicker = nil
        end
        repProcessing = false
        local shouldChainBrowse = replicateChainBrowseIfCold
        replicateChainBrowseIfCold = false
        local endTs = math.max(ts, ns.GetNow())
        local itemCount, freshIDs = commitReplicateMap(agg, house, endTs, unresolvedColdIDs)
        if not wasInterrupted and itemCount >= 50 and ns.DB and ns.DB.raw then
            ns.DB.raw.lastBrowseCount = ns.DB.raw.lastBrowseCount or {}
            local rKey = getReplicateKey(house)
            if not ns.DB.raw.lastBrowseCount[rKey] then
                ns.DB.raw.lastBrowseCount[rKey] = math.floor(itemCount * 1.15)
            end
        end
        local pruned = 0
        if not wasInterrupted and itemCount >= 20 and ns.DB and ns.DB.PruneAbsentAfterFullScan then
            pruned = ns.DB.PruneAbsentAfterFullScan(house, ts, endTs, unresolvedColdIDs)
        end
        wipe(agg)
        wipe(unresolvedColdIDs)
        wipe(retryIndices)
        wipe(equipClassCache)
        wipe(ilvlCache)
        scheduleGentleGC()
        emitIdleScanProgress()
        ns.Emit("MARKET_UPDATED", nil, house)
        if not wasInterrupted then
            ns.Emit("SCAN_COMPLETE", house, freshIDs)
            local pruneBit = (pruned > 0) and string.format(" (%d sold-out cleared)", pruned) or ""
            ns.Print(string.format("Full AH snapshot: %d items updated on %s%s.", itemCount, ns.HOUSE_NAME[house] or house, pruneBit))
        end
    end

    local function runRetryPass()
        retryPass = retryPass + 1
        local pendingRetry = retryIndices
        retryIndices = {}
        C_Timer.After(0.35, function()
            if not repProcessing or repSeq ~= mySeq then
                return
            end
            if not ns.HouseDetect.IsAtAH() then
                finish(true)
                return
            end
            local finalTry = (retryPass >= 2)
            local rIdx = 1
            local rTot = #pendingRetry
            if rTot == 0 then
                finish(false)
                return
            end
            if repTicker then
                repTicker:Cancel()
                repTicker = nil
            end
            repTicker = C_Timer.NewTicker(0.01, function()
                if not repProcessing or repSeq ~= mySeq then
                    if repTicker then
                        repTicker:Cancel()
                        repTicker = nil
                    end
                    return
                end
                if not ns.HouseDetect.IsAtAH() then
                    finish(true)
                    return
                end
                local deadline = hasDebugProfile and (debugprofilestop() + frameBudgetMs) or nil
                local processed = 0
                while rIdx <= rTot do
                    local stopK = math.min(rTot, rIdx + chunkSize - 1)
                    for k = rIdx, stopK do
                        processReplicateIndex(pendingRetry[k], finalTry)
                    end
                    processed = processed + (stopK - rIdx + 1)
                    rIdx = stopK + 1
                    if not deadline or debugprofilestop() >= deadline or processed >= 2000 then
                        break
                    end
                end
                if rIdx > rTot then
                    if repTicker then
                        repTicker:Cancel()
                        repTicker = nil
                    end
                    if #retryIndices > 0 and retryPass < 2 then
                        runRetryPass()
                    else
                        finish(false)
                    end
                end
            end)
        end)
    end

    repTicker = C_Timer.NewTicker(0.01, function()
        if not ns.HouseDetect.IsAtAH() then
            finish(true)
            return
        end

        local deadline = hasDebugProfile and (debugprofilestop() + frameBudgetMs) or nil
        local maxStop = total - 1
        local processed = 0
        while idx <= maxStop do
            local batchEnd = math.min(maxStop, idx + chunkSize - 1)
            for i = idx, batchEnd do
                processReplicateIndex(i, false)
            end
            processed = processed + (batchEnd - idx + 1)
            idx = batchEnd + 1
            if not deadline or debugprofilestop() >= deadline or processed >= 4000 then
                break
            end
        end
        emitScanProgress("REP", idx, total, false, uniqueCount)

        if idx >= total then
            if #retryIndices > 0 and retryPass < 2 and C_Timer and C_Timer.After then
                if repTicker then
                    repTicker:Cancel()
                    repTicker = nil
                end
                runRetryPass()
            else
                finish(false)
            end
        end
    end)
end

function Scanner.StartReplicateScan(manual, fallbackToBrowse, keepUnified)
    if not ns.HouseDetect.IsAtAH() then
        if manual then
            ns.Print("Open an Auction House first.")
        end
        return false
    end
    if not C_AuctionHouse or not C_AuctionHouse.ReplicateItems then
        if manual then
            ns.Print("ReplicateItems unavailable; running Smart Scan instead.")
            Scanner.StartSmartScan()
        elseif fallbackToBrowse then
            Scanner.StartBrowseFullScan(keepUnified)
        end
        return false
    end
    local house = getPhysicalHouse()
    if not Scanner.CanReplicate(house) then
        if manual then
            local rem = Scanner.GetReplicateRemaining(house)
            ns.Print(string.format("Full scan on 15m cooldown (%s left). Running Smart Scan instead.", ns.FormatAge(rem)))
            Scanner.StartSmartScan()
        elseif fallbackToBrowse then
            Scanner.StartBrowseFullScan(keepUnified)
        end
        return false
    end

    if not keepUnified then
        resetUnifiedProgress()
    end
    local rKey = getReplicateKey(house)
    local cKey = getCharReplicateKey()
    local prevRepTs = (ns.DB and ns.DB.raw and ns.DB.raw.lastReplicateTs) and ns.DB.raw.lastReplicateTs[rKey] or nil
    local prevCharRepTs = (ns.DB and ns.DB.raw and ns.DB.raw.lastCharReplicateTs) and ns.DB.raw.lastCharReplicateTs[cKey] or nil
    if ns.DB and ns.DB.raw then
        ns.DB.raw.lastReplicateTs = ns.DB.raw.lastReplicateTs or {}
        ns.DB.raw.lastReplicateTs[rKey] = ns.GetNow()
        ns.DB.raw.lastCharReplicateTs = ns.DB.raw.lastCharReplicateTs or {}
        ns.DB.raw.lastCharReplicateTs[cKey] = ns.GetNow()
    end
    stopRepWaitTicker()
    waitingForReplicate = true
    repWaitStartedAt = (GetTime and GetTime() or 0)
    replicateChainBrowseIfCold = (fallbackToBrowse == true)
    local REP_WAIT_SEC = 90
    repSeq = repSeq + 1
    local mySeq = repSeq
    emitScanProgress("REP_WAIT", 0, REP_WAIT_SEC, false)
    if C_Timer and C_Timer.NewTicker then
        repWaitTicker = C_Timer.NewTicker(1.0, function()
            if not waitingForReplicate or repSeq ~= mySeq or not ns.HouseDetect.IsAtAH() then
                stopRepWaitTicker()
                return
            end
            local elapsed = math.max(0, math.floor(((GetTime and GetTime() or 0) - repWaitStartedAt) + 0.5))
            emitScanProgress("REP_WAIT", elapsed, REP_WAIT_SEC, false)
        end)
    end
    isSelfCall = true
    C_AuctionHouse.ReplicateItems()
    isSelfCall = false

    if C_Timer and C_Timer.After then
        C_Timer.After(REP_WAIT_SEC, function()
            if waitingForReplicate and repSeq == mySeq then
                stopRepWaitTicker()
                waitingForReplicate = false
                if ns.DB and ns.DB.raw then
                    local interval = (ns.DB.settings and ns.DB.settings.autoScanInterval) or 900
                    local backoffTs = ns.GetNow() - interval + 300
                    if ns.DB.raw.lastCharReplicateTs then
                        ns.DB.raw.lastCharReplicateTs[cKey] = math.max(prevCharRepTs or 0, backoffTs)
                    end
                    if ns.DB.raw.lastReplicateTs then
                        ns.DB.raw.lastReplicateTs[rKey] = prevRepTs
                    end
                end
                if (fallbackToBrowse or manual) and ns.HouseDetect.IsAtAH() then
                    ns.Print("AH snapshot timed out; switching to Full Browse scan...")
                    Scanner.StartBrowseFullScan(keepUnified)
                else
                    emitIdleScanProgress()
                end
            end
        end)
    end
    return true
end

function Scanner.GetOrderBook(itemID)
    return latestOrderBook[itemID]
end

function Scanner.GetOrderBookCount()
    local cnt = 0
    for _ in pairs(latestOrderBook) do
        cnt = cnt + 1
    end
    return cnt
end

function Scanner.GetBrowseResults()
    return latestBrowseResults, latestBrowseQuery, latestBrowseHouse
end

local function handleCommodityResults(itemID)
    if not itemID or not C_AuctionHouse.GetNumCommoditySearchResults then
        return
    end
    local n = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
    if n == 0 and C_AuctionHouse.HasFullCommoditySearchResults and not C_AuctionHouse.HasFullCommoditySearchResults(itemID) then
        if itemID == watchedItemID and ns.HouseDetect.IsAtAH() and C_Timer and C_Timer.After then
            C_Timer.After(0.35, function()
                if watchedItemID == itemID and ns.HouseDetect.IsAtAH() and not watchPausedForConfirm then
                    Scanner.QueryItem(itemID)
                end
            end)
        end
        return
    end
    local house = getPhysicalHouse()
    local ts = ns.GetNow()
    local minPrice = nil
    local totalQty = 0
    local asks = {}
    local priceMap = {}

    for i = 1, n do
        local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
        if info and info.unitPrice and info.unitPrice > 0 then
            local p = info.unitPrice
            local q = info.quantity or 1
            if not minPrice or p < minPrice then minPrice = p end
            totalQty = totalQty + q

            local bucket = priceMap[p]
            if not bucket then
                bucket = { price = p, qty = 0, numAuctions = 0 }
                priceMap[p] = bucket
                asks[#asks + 1] = bucket
            end
            bucket.qty = bucket.qty + q
            bucket.numAuctions = bucket.numAuctions + 1
        end
    end

    table.sort(asks, function(a, b) return a.price < b.price end)
    local cum = 0
    for i = 1, #asks do
        cum = cum + asks[i].qty
        asks[i].cumQty = cum
    end

    storeOrderBook(itemID, {
        itemID = itemID,
        house = house,
        ts = ts,
        isCommodity = true,
        asks = asks,
    })

    if minPrice then
        local bm, a2, d5 = 0, 0, 0
        if ns.ComputeBookMetricsSorted then
            bm, a2, d5 = ns.ComputeBookMetricsSorted(asks)
        end
        ns.DB.RecordLivePrice(house, itemID, minPrice, totalQty, n, ts, {
            recordMinute = true,
            bookMedian = bm,
            ask2 = a2,
            depth5 = d5,
        })
    elseif n == 0 and ns.DB and ns.DB.RecordEmptyItem then
        ns.DB.RecordEmptyItem(house, itemID, ts)
    end
    ns.Emit("ORDERBOOK_UPDATED", itemID, latestOrderBook[itemID])
    ns.Emit("MARKET_UPDATED", itemID, house)
end

local function handleItemResults(itemKey)
    local itemID = itemKey and itemKey.itemID
    if not itemID or not C_AuctionHouse.GetNumItemSearchResults then
        return
    end
    local n = C_AuctionHouse.GetNumItemSearchResults(itemKey) or 0
    if n == 0 and C_AuctionHouse.HasFullItemSearchResults and not C_AuctionHouse.HasFullItemSearchResults(itemKey) then
        if itemID == watchedItemID and ns.HouseDetect.IsAtAH() and C_Timer and C_Timer.After then
            local retrySfx = itemKey and itemKey.itemSuffix or watchedItemSuffix
            local retryIlv = itemKey and itemKey.itemLevel or watchedItemLevel
            C_Timer.After(0.35, function()
                if watchedItemID == itemID and ns.HouseDetect.IsAtAH() and not watchPausedForConfirm then
                    Scanner.QueryItem(itemID, retrySfx, retryIlv)
                end
            end)
        end
        return
    end
    local house = getPhysicalHouse()
    local ts = ns.GetNow()
    local minPrice = nil
    local minLink = nil
    local minSuffix = 0
    local minIlvl = 0
    local totalQty = 0
    local asks = {}
    local bySfx = {}

    for i = 1, n do
        local info = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
        if info then
            local unit = info.buyoutAmount
            if unit and unit > 0 then
                local q = info.quantity or 1
                -- Modern AH GetItemSearchResultInfo.buyoutAmount is per-item buyout (quantity = grouped auction count)
                local perUnit = unit
                local lnk = info.itemLink
                local sfx = (info.itemKey and info.itemKey.itemSuffix) or (itemKey and itemKey.itemSuffix) or 0
                if sfx == 0 and lnk and ns.Compat and ns.Compat.GetItemSuffixFromLink then
                    sfx = ns.Compat.GetItemSuffixFromLink(lnk)
                end
                local linkName = (lnk and ns.Compat and ns.Compat.ExtractItemNameFromLink) and ns.Compat.ExtractItemNameFromLink(lnk, true) or nil
                if sfx == 0 and linkName and ns.Compat and ns.Compat.ExtractSuffixKeyFromName then
                    local nameSfx = ns.Compat.ExtractSuffixKeyFromName(itemID, linkName)
                    if nameSfx then
                        sfx = nameSfx
                    end
                end
                local ilv = (info.itemKey and info.itemKey.itemLevel) or (itemKey and itemKey.itemLevel) or 0
                if not minPrice or perUnit < minPrice then
                    minPrice = perUnit
                    minLink = lnk
                    minSuffix = sfx
                    minIlvl = ilv
                end
                if sfx ~= 0 then
                    local nm = linkName
                    local sr = bySfx[sfx]
                    if not sr then
                        bySfx[sfx] = { p = perUnit, q = q, n = 1, lnk = lnk, ilv = ilv, nm = nm }
                    else
                        if perUnit < sr.p then
                            sr.p = perUnit
                            sr.lnk = lnk or sr.lnk
                            if ilv and ilv > 0 then sr.ilv = ilv end
                            if nm and nm ~= "" then sr.nm = nm end
                        end
                        sr.q = sr.q + q
                        sr.n = sr.n + 1
                    end
                end
                totalQty = totalQty + q
                asks[#asks + 1] = {
                    price = perUnit,
                    buyoutAmount = unit,
                    qty = q,
                    auctionID = info.auctionID,
                    numAuctions = 1,
                    itemLink = lnk,
                    itemSuffix = sfx,
                    itemLevel = ilv,
                    containsOwnerItem = (info.containsOwnerItem == true),
                }
            end
        end
    end

    table.sort(asks, function(a, b) return a.price < b.price end)
    local cum = 0
    for i = 1, #asks do
        cum = cum + asks[i].qty
        asks[i].cumQty = cum
    end

    storeOrderBook(itemID, {
        itemID = itemID,
        itemSuffix = (itemKey and itemKey.itemSuffix) or 0,
        house = house,
        ts = ts,
        isCommodity = false,
        asks = asks,
        minLink = minLink,
        minSuffix = minSuffix,
        minIlvl = minIlvl,
    })

    if minPrice then
        local bm, a2, d5 = 0, 0, 0
        if ns.ComputeBookMetricsSorted then
            bm, a2, d5 = ns.ComputeBookMetricsSorted(asks)
        end
        retriedIlvForKey[tostring(itemID) .. ":" .. tostring((itemKey and itemKey.itemSuffix) or 0)] = nil
        ns.DB.RecordLivePrice(house, itemID, minPrice, totalQty, n, ts, {
            link = minLink,
            suffix = (type(minSuffix) == "number") and minSuffix or 0,
            ilvl = minIlvl,
            bySfx = next(bySfx) and bySfx or nil,
            replaceSfx = ((itemKey and itemKey.itemSuffix or 0) == 0),
            recordMinute = true,
            bookMedian = bm,
            ask2 = a2,
            depth5 = d5,
        })
    elseif n == 0 and ns.DB and ns.DB.RecordEmptyItem then
        local qSfx = (itemKey and itemKey.itemSuffix) or 0
        local qIlv = (itemKey and itemKey.itemLevel) or 0
        local retryKey = tostring(itemID) .. ":" .. tostring(qSfx)
        local skipEmpty = false
        if qSfx == 0 and ns.DB.GetMarketBucket then
            local bucket = ns.DB.GetMarketBucket()
            local existing = bucket and bucket[house] and bucket[house][itemID]
            if existing and existing.bySfx and next(existing.bySfx) ~= nil then
                skipEmpty = true
            end
        elseif qSfx ~= 0 and qIlv == 0 and ns.Compat and ns.Compat.GetItemInfo then
            local _, _, _, realIlv = ns.Compat.GetItemInfo(itemID)
            if type(realIlv) == "number" and realIlv > 0 and not retriedIlvForKey[retryKey] then
                retriedIlvForKey[retryKey] = true
                skipEmpty = true
                if itemID == watchedItemID and ns.HouseDetect.IsAtAH() and C_Timer and C_Timer.After then
                    local rName = watchedItemName
                    C_Timer.After(0.10, function()
                        if watchedItemID == itemID and ns.HouseDetect.IsAtAH() and not watchPausedForConfirm then
                            Scanner.QueryItem(itemID, qSfx, realIlv, rName)
                        end
                    end)
                end
            end
        end
        if not skipEmpty then
            retriedIlvForKey[retryKey] = nil
            ns.DB.RecordEmptyItem(house, itemID, ts, qSfx)
        end
    end
    ns.Emit("ORDERBOOK_UPDATED", itemID, latestOrderBook[itemID])
    ns.Emit("MARKET_UPDATED", itemID, house)
end

local function recordBrowseBatch(results, appendMode)
    if not userBrowseSearchActive and browseScanning and browseNeedInitialSend then
        return
    end
    local house = getPhysicalHouse()
    local ts = ns.GetNow()
    local isUserSearch = userBrowseSearchActive
    local isVisibleScan = (not isUserSearch) and visibleScanInFlight and (not batchScanning) and (not browseScanning)
    local isBgScan = (not isUserSearch) and (batchScanning or browseScanning or isVisibleScan)
    if not appendMode and not isBgScan then
        wipe(latestBrowseResults)
        if not isUserSearch then
            latestBrowseQuery = nil
            latestBrowseHouse = house
        end
    end

    local startIdx = 1
    if browseScanning and not appendMode then
        if browseItemsRecorded >= #results and #results > 0 then
            startIdx = #results + 1
        elseif browseItemsRecorded > 0 and browseItemsRecorded < #results then
            startIdx = browseItemsRecorded + 1
        end
    end

    local batchAgg = {}
    for i = startIdx, #results do
        local r = results[i]
        if r and r.itemKey and r.itemKey.itemID then
            local id = r.itemKey.itemID
            local minP = r.minPrice or 0
            local qty = r.totalQuantity or 0
            local sfx = r.itemKey.itemSuffix or 0
            local ilv = r.itemKey.itemLevel or 0
            local kName = nil
            if C_AuctionHouse.GetItemKeyInfo then
                local kInfo = C_AuctionHouse.GetItemKeyInfo(r.itemKey)
                if kInfo and kInfo.itemName and kInfo.itemName ~= "" then
                    kName = kInfo.itemName
                    if sfx == 0 and ns.Compat and ns.Compat.ExtractSuffixKeyFromName then
                        local nameSfx = ns.Compat.ExtractSuffixKeyFromName(id, kName)
                        if nameSfx then
                            sfx = nameSfx
                        end
                    end
                    if sfx == 0 then
                        ns.Compat.CacheItemName(id, kName)
                    end
                end
            end
            if sfx ~= 0 and ns.DB and ns.DB.MarkSuffixedItem then
                ns.DB.MarkSuffixedItem(id)
            end
            if minP > 0 and qty > 0 then
                local agg = batchAgg[id]
                if not agg then
                    agg = { minP = minP, qty = qty, num = 1, sfx = sfx, ilv = ilv }
                    batchAgg[id] = agg
                else
                    if minP < agg.minP then
                        agg.minP = minP
                        agg.sfx = sfx
                        agg.ilv = ilv
                    end
                    agg.qty = agg.qty + qty
                    agg.num = agg.num + 1
                end
                if sfx ~= 0 then
                    agg.bySfx = agg.bySfx or {}
                    local sr = agg.bySfx[sfx]
                    if not sr then
                        agg.bySfx[sfx] = { p = minP, q = qty, n = 1, ilv = ilv, nm = kName }
                    else
                        if minP < sr.p then
                            sr.p = minP
                            if ilv and ilv > 0 then sr.ilv = ilv end
                            if kName then sr.nm = kName end
                        end
                        sr.q = sr.q + qty
                        sr.n = sr.n + 1
                    end
                end
            end
            if not isBgScan then
                latestBrowseResults[#latestBrowseResults + 1] = {
                    itemID = id,
                    itemKey = r.itemKey,
                    name = kName or ns.Compat.GetItemName(id),
                    minPrice = minP,
                    qty = qty,
                    house = house,
                    itemSuffix = sfx,
                    itemLevel = ilv,
                }
            end
        end
    end

    local pruneTs = browseScanning and browseScanStartTs or nil
    for id, agg in pairs(batchAgg) do
        local skipGenericSuffixed = (not agg.sfx or agg.sfx == 0)
            and (not agg.bySfx or next(agg.bySfx) == nil)
            and ns.DB and ns.DB.IsSuffixedItem and ns.DB.IsSuffixedItem(id)
        if not skipGenericSuffixed then
            ns.DB.RecordLivePrice(house, id, agg.minP, agg.qty, agg.num, ts, {
                suffix = agg.sfx,
                ilvl = agg.ilv,
                bySfx = agg.bySfx,
                replaceSfx = false,
                pruneBeforeTs = (pruneTs and pruneTs > 0) and pruneTs or nil,
            })
        end
    end

    if isUserSearch then
        if not appendMode then
            userBrowseSearchActive = false
        end
        ns.Emit("BROWSE_UPDATED", latestBrowseResults)
        ns.Emit("MARKET_UPDATED", nil, house)
        return
    end

    if isVisibleScan then
        visibleScanInFlight = false
        ns.Emit("MARKET_UPDATED", nil, house)
        return
    end

    if batchScanning then
        batchCursor = math.max(batchCursor, batchPendingEnd or batchCursor)
        batchRecordedCount = batchRecordedCount + #results
        batchWaiting = false
        batchWaitRetries = 0
        emitScanProgress("QUICK", batchCursor, batchTotal, false)
        ns.Emit("MARKET_UPDATED", nil, house)
        return
    end

    if browseScanning then
        browseReceivedFirst = true
        if appendMode then
            browseItemsRecorded = browseItemsRecorded + #results
        else
            browseItemsRecorded = math.max(browseItemsRecorded, #results)
        end
        browseWaitingMore = false
        browseWaitRetries = 0
        if #results == 0 and not appendMode then
            if C_AuctionHouse.HasFullBrowseResults and C_AuctionHouse.HasFullBrowseResults() and browseItemsRecorded >= 20 then
                finishBrowseScan(false, true)
            else
                finishBrowseScan(false, false)
            end
            return
        end
        emitScanProgress("FULL", browseItemsRecorded, browseEstTotal, false)
        ns.Emit("MARKET_UPDATED", nil, house)
        return
    end

    ns.Emit("BROWSE_UPDATED", latestBrowseResults)
    ns.Emit("MARKET_UPDATED", nil, house)
end

-- Install user-priority yield hooks on interactive native C_AuctionHouse calls
ns.On("DB_READY", function()
    if not C_AuctionHouse then
        return
    end
    local userMethods = {
        "SendBrowseQuery",
        "SendSearchQuery",
        "PostCommodity",
        "PostItem",
        "ConfirmPostCommodity",
        "ConfirmPostItem",
        "StartCommoditiesPurchase",
        "ConfirmCommoditiesPurchase",
        "PlaceBid",
        "CancelAuction",
    }
    for i = 1, #userMethods do
        local mName = userMethods[i]
        if C_AuctionHouse[mName] then
            hooksecurefunc(C_AuctionHouse, mName, function(_, _, arg3)
                local nowGt = GetTime and GetTime() or 0
                if not isSelfCall and (nowGt - ahOpenedAt) > 1.5 then
                    local dur = 4.0
                    if mName == "PostItem" or mName == "ConfirmPostItem" then
                        dur = math.max(4.0, math.min(20.0, (tonumber(arg3) or 1) * 0.7 + 2.5))
                    end
                    if Scanner.IsScanning() then
                        markUserYield(dur)
                    else
                        userYieldUntil = math.max(userYieldUntil, nowGt + dur)
                    end
                end
            end)
        end
    end
end)

local function isAutoScanDue(house)
    if Scanner.IsScanning() then
        return false
    end
    if isUserBusyPosting() then
        return false
    end
    local nowGt = GetTime and GetTime() or 0
    if (autoScanSuppressedUntil[house] or 0) > nowGt then
        return false
    end
    return Scanner.GetAutoScanRemaining(house) <= 0
end

local function runAutoScanForHouse(house)
    if Scanner.CanReplicate(house) then
        Scanner.StartReplicateScan(false, true)
    elseif C_AuctionHouse and C_AuctionHouse.SendBrowseQuery then
        Scanner.StartBrowseFullScan(false)
    end
end

-- Auto-scan on AH open + 15-min interval while open
ns.On("AH_OPENED", function(house)
    ahOpenedAt = GetTime and GetTime() or 0
    if autoScanCheckTicker then
        autoScanCheckTicker:Cancel()
        autoScanCheckTicker = nil
    end

    if ns.DB and ns.DB.settings and ns.DB.settings.autoScan then
        C_Timer.After(1.5, function()
            if ns.HouseDetect.IsAtAH() and ns.DB.settings.autoScan then
                local nowGt = GetTime and GetTime() or 0
                local phys = house or getPhysicalHouse()
                if nowGt >= userYieldUntil and isAutoScanDue(phys) then
                    runAutoScanForHouse(phys)
                end
            end
        end)

        autoScanCheckTicker = C_Timer.NewTicker(60, function()
            if not ns.HouseDetect.IsAtAH() then
                if autoScanCheckTicker then
                    autoScanCheckTicker:Cancel()
                    autoScanCheckTicker = nil
                end
                return
            end
            if ns.DB.settings.autoScan then
                local nowGt = GetTime and GetTime() or 0
                local phys = getPhysicalHouse()
                if nowGt >= userYieldUntil and isAutoScanDue(phys) then
                    runAutoScanForHouse(phys)
                end
            end
        end)
    end
end)

ns.On("AH_CLOSED", function()
    if autoScanCheckTicker then
        autoScanCheckTicker:Cancel()
        autoScanCheckTicker = nil
    end
    wipe(autoScanSuppressedUntil)
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
ev:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
ev:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED")
ev:RegisterEvent("COMMODITY_PRICE_UPDATED")
ev:RegisterEvent("COMMODITY_PRICE_UNAVAILABLE")
ev:RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED")
ev:RegisterEvent("COMMODITY_PURCHASE_FAILED")
ev:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
ev:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
ev:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
ev:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
ev:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
ev:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED")
ev:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED")
ev:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
ev:RegisterEvent("AUCTION_HOUSE_BROWSE_FAILURE")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
pcall(ev.RegisterEvent, ev, "AUCTION_HOUSE_SHOW_ERROR")
pcall(ev.RegisterEvent, ev, "AUCTION_MULTISELL_START")
pcall(ev.RegisterEvent, ev, "AUCTION_MULTISELL_UPDATE")
pcall(ev.RegisterEvent, ev, "AUCTION_MULTISELL_FAILURE")

ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        handleCommodityResults(arg1)
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
        handleItemResults(arg1)
    elseif event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
        if waitingKeyInfoID and arg1 == waitingKeyInfoID then
            local readyID = waitingKeyInfoID
            local readySfx = waitingKeyInfoSuffix
            local readyIlv = waitingKeyInfoLevel
            local readyName = waitingKeyInfoName
            cancelKeyInfoWait()
            if ns.HouseDetect.IsAtAH() then
                Scanner.QueryItem(readyID, readySfx, readyIlv, readyName)
            end
        end
        if arg1 and #latestBrowseResults > 0 then
            local updatedBrowse = false
            for i = 1, #latestBrowseResults do
                local e = latestBrowseResults[i]
                if e and e.itemID == arg1 then
                    local resolvedName = nil
                    if e.itemKey and C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
                        local kInfo = C_AuctionHouse.GetItemKeyInfo(e.itemKey)
                        if kInfo and kInfo.itemName and kInfo.itemName ~= "" then
                            resolvedName = kInfo.itemName
                        end
                    end
                    if not resolvedName and ns.Compat and ns.Compat.GetItemName then
                        resolvedName = ns.Compat.GetItemName(arg1)
                    end
                    if resolvedName and resolvedName ~= "" and not string.find(resolvedName, "^Item #") and resolvedName ~= e.name then
                        e.name = resolvedName
                        updatedBrowse = true
                    end
                end
            end
            if updatedBrowse then
                ns.Emit("BROWSE_UPDATED", latestBrowseResults)
            end
        end
        ns.Emit("ITEM_KEY_INFO_UPDATED", arg1)
    elseif event == "COMMODITY_PRICE_UPDATED" then
        ns.Emit("COMMODITY_PRICE_UPDATED", arg1, arg2)
    elseif event == "COMMODITY_PRICE_UNAVAILABLE" then
        ns.Emit("COMMODITY_PRICE_UNAVAILABLE")
    elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
        ns.Emit("COMMODITY_PURCHASE_SUCCEEDED")
    elseif event == "COMMODITY_PURCHASE_FAILED" then
        ns.Emit("COMMODITY_PURCHASE_FAILED")
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
        if C_AuctionHouse.GetBrowseResults then
            recordBrowseBatch(C_AuctionHouse.GetBrowseResults() or {}, false)
            if batchScanning then
                stepBatchScan()
            elseif browseScanning then
                stepBrowseFullScan()
            end
        end
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
        if type(arg1) == "table" then
            recordBrowseBatch(arg1, true)
            if batchScanning then
                stepBatchScan()
            elseif browseScanning then
                stepBrowseFullScan()
            end
        end
    elseif event == "REPLICATE_ITEM_LIST_UPDATE" then
        processReplicateList()
    elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        throttledReady = true
        local nowGt = GetTime and GetTime() or 0
        if pendingSearchText and ns.HouseDetect.IsAtAH() and not isUserBusyPosting() then
            local q = pendingSearchText
            pendingSearchText = nil
            pendingSearchHouse = nil
            sendBrowseSearchNow(q)
        elseif pendingWatchQuery and watchedItemID and ns.HouseDetect.IsAtAH() and not watchPausedForConfirm and not isUserBusyPosting() and nowGt >= userYieldUntil then
            pendingWatchQuery = false
            sendSearch(watchedItemID, true, watchedItemSuffix, watchedItemLevel, watchedItemName)
        elseif scanning then
            stepSmartScan()
        elseif batchScanning then
            stepBatchScan()
        elseif browseScanning then
            stepBrowseFullScan()
        end
    elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_SENT" or event == "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" then
        throttledReady = false
    elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED" then
        throttledReady = isSystemReady()
        if throttledReady then
            local nowGt = GetTime and GetTime() or 0
            if pendingSearchText and ns.HouseDetect.IsAtAH() and not isUserBusyPosting() then
                local q = pendingSearchText
                pendingSearchText = nil
                pendingSearchHouse = nil
                sendBrowseSearchNow(q)
            elseif pendingWatchQuery and watchedItemID and ns.HouseDetect.IsAtAH() and not watchPausedForConfirm and not isUserBusyPosting() and nowGt >= userYieldUntil then
                pendingWatchQuery = false
                sendSearch(watchedItemID, true, watchedItemSuffix, watchedItemLevel, watchedItemName)
            elseif scanning then
                stepSmartScan()
            elseif batchScanning then
                stepBatchScan()
            elseif browseScanning then
                stepBrowseFullScan()
            end
        end
    elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" or event == "AUCTION_HOUSE_BROWSE_FAILURE" then
        throttledReady = false
        visibleScanInFlight = false
        nextAllowedSendAt = (GetTime and GetTime() or 0) + 1.5
        if userBrowseSearchActive and latestBrowseQuery and latestBrowseQuery ~= "" and ns.HouseDetect.IsAtAH() then
            userBrowseSearchActive = false
            pendingSearchText = latestBrowseQuery
            pendingSearchHouse = getPhysicalHouse()
        end
        if batchScanning then
            batchWaiting = false
        end
        if browseScanning then
            browseWaitingMore = false
            if event == "AUCTION_HOUSE_BROWSE_FAILURE" then
                browseWaitRetries = browseWaitRetries + 1
                if not browseReceivedFirst then
                    browseNeedInitialSend = true
                end
                if browseWaitRetries >= 6 then
                    finishBrowseScan(false, false)
                end
            elseif not browseReceivedFirst then
                browseNeedInitialSend = true
            end
        end
        if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then
            ns.Emit("AH_THROTTLED_DROPPED")
        end
    elseif event == "AUCTION_MULTISELL_START" then
        isMultiselling = true
        multisellUntil = (GetTime and GetTime() or 0) + 30
        markUserYield(6.0)
    elseif event == "AUCTION_MULTISELL_UPDATE" then
        local cur = tonumber(arg1)
        local tot = tonumber(arg2)
        if cur and tot and cur >= tot then
            isMultiselling = false
            multisellUntil = 0
        else
            isMultiselling = true
            multisellUntil = (GetTime and GetTime() or 0) + 15
        end
    elseif event == "AUCTION_MULTISELL_FAILURE" then
        isMultiselling = false
        multisellUntil = 0
    elseif event == "AUCTION_HOUSE_SHOW_ERROR" then
        ns.Emit("AH_ERROR", arg1)
    elseif event == "AUCTION_HOUSE_CLOSED" then
        liveFastMode = false
        throttledReady = true
        isMultiselling = false
        multisellUntil = 0
        visibleScanInFlight = false
        Scanner.StopWatching()
        Scanner.ClearBrowseResults()
        if Scanner.IsScanning() then
            Scanner.StopScan()
        end
        wipe(scannedIDsThisRun)
        wipe(retriedIlvForKey)
        wipe(latestOrderBook)
    end
end)
