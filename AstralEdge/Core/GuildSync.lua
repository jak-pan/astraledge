local _, ns = ...

local GuildSync = {}
ns.GuildSync = GuildSync

local PREFIX = "AstralEdge"
local MAX_MSG_BYTES = 210
local SEND_INTERVAL = 3.0
local MAX_SHARE_ITEMS = 25
local MAX_HISTORY_RESPOND = 40

local sendQueue = {} -- entries: { kind = "GUILD"|"BN", target = gameAccountID|nil, msg = string }
local sendTicker = nil
local pendingAckHouse = nil
local requestedOnLogin = false
local prefixRegistered = false
local ev = nil

local function syncEventRegistrations()
    if not ev then
        return
    end
    local gOn = GuildSync.IsEnabled()
    local bnOn = GuildSync.IsBNetEnabled()
    if (gOn or bnOn) and not prefixRegistered then
        prefixRegistered = true
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
            C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
        elseif RegisterAddonMessagePrefix then
            RegisterAddonMessagePrefix(PREFIX)
        end
    end
    if gOn then
        ev:RegisterEvent("CHAT_MSG_ADDON")
    else
        ev:UnregisterEvent("CHAT_MSG_ADDON")
    end
    if bnOn then
        ev:RegisterEvent("BN_CHAT_MSG_ADDON")
    else
        ev:UnregisterEvent("BN_CHAT_MSG_ADDON")
    end
end

local function isValidHouse(h)
    return h == "A" or h == "H" or h == "BW"
end

function GuildSync.IsEnabled()
    return (ns.DB and ns.DB.settings and ns.DB.settings.guildSync == true) or false
end

function GuildSync.SetEnabled(on)
    if not ns.DB or not ns.DB.settings then
        return
    end
    ns.DB.settings.guildSync = (on == true)
    syncEventRegistrations()
    ns.Emit("GUILDSYNC_CHANGED", ns.DB.settings.guildSync)
end

function GuildSync.IsBNetEnabled()
    return (ns.DB and ns.DB.settings and ns.DB.settings.bnSync == true) or false
end

function GuildSync.SetBNetEnabled(on)
    if not ns.DB or not ns.DB.settings then
        return
    end
    ns.DB.settings.bnSync = (on == true)
    syncEventRegistrations()
    ns.Emit("BNSYNC_CHANGED", ns.DB.settings.bnSync)
end

local function sendRawGuild(msg)
    if not msg or msg == "" or #msg > 250 then
        return
    end
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        C_ChatInfo.SendAddonMessage(PREFIX, msg, "GUILD")
    elseif SendAddonMessage then
        SendAddonMessage(PREFIX, msg, "GUILD")
    end
end

local function sendRawBNet(gameAccountID, msg)
    if not gameAccountID or not msg or msg == "" or #msg > 250 then
        return
    end
    if BNSendGameData then
        BNSendGameData(gameAccountID, PREFIX, msg)
    end
end

local function flushQueue()
    if #sendQueue == 0 then
        if sendTicker then
            sendTicker:Cancel()
            sendTicker = nil
        end
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    local job = table.remove(sendQueue, 1)
    if not job then
        return
    end
    if job.kind == "GUILD" then
        if GuildSync.IsEnabled() and IsInGuild and IsInGuild() then
            sendRawGuild(job.msg)
        end
    elseif job.kind == "BN" then
        if GuildSync.IsBNetEnabled() then
            sendRawBNet(job.target, job.msg)
        end
    end
end

local function enqueue(kind, msg, target)
    if kind == "GUILD" and (not GuildSync.IsEnabled() or not IsInGuild or not IsInGuild()) then
        return
    end
    if kind == "BN" and not GuildSync.IsBNetEnabled() then
        return
    end
    if #sendQueue >= 36 then
        return
    end
    sendQueue[#sendQueue + 1] = { kind = kind, msg = msg, target = target }
    if not sendTicker then
        sendTicker = C_Timer.NewTicker(SEND_INTERVAL, flushQueue)
    end
end

local function getOnlineWowBNetTargets()
    local targets = {}
    if not GuildSync.IsBNetEnabled() or not BNGetNumFriends or not BNSendGameData then
        return targets
    end
    local trusted = ns.DB and ns.DB.settings and ns.DB.settings.bnTrustedTags
    local hasFilter = false
    if trusted then
        for _, v in pairs(trusted) do
            if v then
                hasFilter = true
                break
            end
        end
    end

    local numFriends = BNGetNumFriends() or 0
    for i = 1, numFriends do
        if C_BattleNet and C_BattleNet.GetFriendAccountInfo then
            local acct = C_BattleNet.GetFriendAccountInfo(i)
            if acct and acct.gameAccountInfo then
                local ga = acct.gameAccountInfo
                local tagOk = (not hasFilter) or (acct.battleTag and trusted[acct.battleTag])
                if tagOk and ga.isOnline and ga.clientProgram == (BNET_CLIENT_WOW or "WoW") and ga.gameAccountID then
                    targets[#targets + 1] = ga.gameAccountID
                end
            elseif acct and C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendGameAccountInfo then
                local tagOk = (not hasFilter) or (acct.battleTag and trusted[acct.battleTag])
                if tagOk then
                    local nGa = C_BattleNet.GetFriendNumGameAccounts(i) or 0
                    for j = 1, nGa do
                        local ga = C_BattleNet.GetFriendGameAccountInfo(i, j)
                        if ga and ga.isOnline and ga.clientProgram == (BNET_CLIENT_WOW or "WoW") and ga.gameAccountID then
                            targets[#targets + 1] = ga.gameAccountID
                        end
                    end
                end
            end
        end
    end
    return targets
end

function GuildSync.PackRecordsWithHeader(header, records)
    local packets = {}
    local cur = header
    for i = 1, #records do
        local r = records[i]
        local chunk = string.format("%d:%d:%d:%d", r.id, math.floor(r.p), math.floor(r.q or 0), math.floor(r.t))
        if (#cur + #chunk + 1) > MAX_MSG_BYTES then
            if #cur > #header then
                packets[#packets + 1] = cur
            end
            cur = header .. chunk
        else
            cur = (#cur > #header) and (cur .. ";" .. chunk) or (cur .. chunk)
        end
    end
    if #cur > #header then
        packets[#packets + 1] = cur
    end
    return packets
end

function GuildSync.PackRecords(house, records)
    return GuildSync.PackRecordsWithHeader("P|" .. house .. "|", records)
end

local function parseRecordBody(body)
    local now = ns.GetNow()
    local maxFuture = now + 120
    local out = {}
    for entry in string.gmatch(body, "[^;]+") do
        local idS, pS, qS, tS = string.match(entry, "^(%d+):(%d+):(%d+):(%d+)$")
        local id = tonumber(idS)
        local p = tonumber(pS)
        local q = tonumber(qS)
        local ts = tonumber(tS)
        if id and id > 0 and p and p > 0 and q and q >= 0 and ts and ts > 0 and ts <= maxFuture then
            out[#out + 1] = { id = id, p = p, q = q, t = ts }
        end
    end
    return out
end

function GuildSync.ParsePricePacket(msg)
    local house, body = string.match(msg, "^P|([A-Z]+)|(.+)$")
    if not isValidHouse(house) or not body then
        return nil, {}
    end
    return house, parseRecordBody(body)
end

function GuildSync.ParseBNetPricePacket(msg)
    local mKey, house, body = string.match(msg, "^B|([^|]+)|([A-Z]+)|(.+)$")
    if not mKey or not isValidHouse(house) or not body then
        return nil, nil, {}
    end
    return mKey, house, parseRecordBody(body)
end

function GuildSync.ShareFreshItems(house, itemIDs)
    if not isValidHouse(house) or not itemIDs or #itemIDs == 0 then
        return
    end
    local now = ns.GetNow()
    local recs = {}
    for i = 1, #itemIDs do
        local id = itemIDs[i]
        local q = ns.DB.GetQuote(id, house)
        if q and q.p and q.p > 0 and q.t and (now - q.t) <= 600 then
            recs[#recs + 1] = { id = id, p = q.p, q = q.q or 0, t = q.t }
            if #recs >= MAX_SHARE_ITEMS then
                break
            end
        end
    end
    if #recs == 0 then
        return
    end

    if GuildSync.IsEnabled() and IsInGuild and IsInGuild() then
        local packets = GuildSync.PackRecords(house, recs)
        for i = 1, #packets do
            enqueue("GUILD", packets[i])
        end
    end

    if GuildSync.IsBNetEnabled() then
        local targets = getOnlineWowBNetTargets()
        if #targets > 0 then
            local mKey = ns.DB.GetMarketKey()
            local bnPackets = GuildSync.PackRecordsWithHeader("B|" .. mKey .. "|" .. house .. "|", recs)
            for t = 1, #targets do
                for p = 1, #bnPackets do
                    enqueue("BN", bnPackets[p], targets[t])
                end
            end
        end
    end
end

local function collectHistorySlice(house)
    local bucket = ns.DB.GetMarketBucket()
    local houseTbl = bucket[house]
    if not houseTbl then
        return {}
    end
    local cutoff = ns.GetNow() - (21 * 86400)
    local candidates = {}
    for id, d in pairs(houseTbl) do
        if d and d.p and d.p > 0 and d.t and d.t >= cutoff then
            candidates[#candidates + 1] = { id = id, p = d.p, q = d.q or 0, t = d.t }
        end
    end
    table.sort(candidates, function(a, b)
        return a.t > b.t
    end)
    local slice = {}
    for i = 1, math.min(MAX_HISTORY_RESPOND, #candidates) do
        slice[i] = candidates[i]
    end
    return slice
end

local function respondWithHistory(house)
    if not isValidHouse(house) or not GuildSync.IsEnabled() then
        return
    end
    local slice = collectHistorySlice(house)
    if #slice == 0 then
        return
    end
    enqueue("GUILD", "ACK|" .. house)
    local packets = GuildSync.PackRecords(house, slice)
    for i = 1, #packets do
        enqueue("GUILD", packets[i])
    end
end

local function isSelfSender(sender)
    if not sender then
        return true
    end
    local myName = UnitName and UnitName("player") or ""
    local shortSender = string.match(sender, "^([^%-]+)") or sender
    return myName ~= "" and string.lower(shortSender) == string.lower(myName)
end

local function applyIncomingItems(house, items)
    local updated = 0
    for i = 1, #items do
        local r = items[i]
        local cur = ns.DB.GetQuote(r.id, house)
        if not cur or not cur.t or r.t > cur.t then
            ns.DB.RecordCandleSnapshot(house, r.id, r.t, r.p, r.p, r.p, r.p, r.q)
            updated = updated + 1
        end
    end
    if updated > 0 then
        ns.Emit("MARKET_UPDATED", nil, house)
    end
end

local function handleGuildMessage(prefix, msg, dist, sender)
    if prefix ~= PREFIX or dist ~= "GUILD" or not GuildSync.IsEnabled() then
        return
    end
    if isSelfSender(sender) or not msg or msg == "" then
        return
    end

    if string.sub(msg, 1, 2) == "P|" then
        local house, items = GuildSync.ParsePricePacket(msg)
        if house and #items > 0 then
            applyIncomingItems(house, items)
        end
    elseif string.sub(msg, 1, 4) == "ACK|" then
        local house = string.sub(msg, 5)
        if pendingAckHouse == house then
            pendingAckHouse = nil
        end
    elseif string.sub(msg, 1, 4) == "REQ|" then
        local house = string.sub(msg, 5)
        if not isValidHouse(house) then
            return
        end
        pendingAckHouse = house
        local delay = 2.0 + math.random() * 4.0
        C_Timer.After(delay, function()
            if pendingAckHouse == house then
                pendingAckHouse = nil
                respondWithHistory(house)
            end
        end)
    end
end

local function handleBNetMessage(prefix, msg, _, senderID)
    if prefix ~= PREFIX or not GuildSync.IsBNetEnabled() or not msg or msg == "" then
        return
    end
    local myKey = ns.DB.GetMarketKey()
    if string.sub(msg, 1, 2) == "B|" then
        local mKey, house, items = GuildSync.ParseBNetPricePacket(msg)
        if mKey and mKey == myKey and house and #items > 0 then
            applyIncomingItems(house, items)
        end
    elseif string.sub(msg, 1, 5) == "BREQ|" then
        local mKey, house = string.match(msg, "^BREQ|([^|]+)|([A-Z]+)$")
        if mKey == myKey and isValidHouse(house) and senderID then
            local slice = collectHistorySlice(house)
            if #slice > 0 then
                local packets = GuildSync.PackRecordsWithHeader("B|" .. myKey .. "|" .. house .. "|", slice)
                for i = 1, #packets do
                    enqueue("BN", packets[i], senderID)
                end
            end
        end
    end
end

ns.On("SCAN_COMPLETE", function(house, freshIDs)
    GuildSync.ShareFreshItems(house, freshIDs)
end)

ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    if event == "PLAYER_LOGIN" then
        syncEventRegistrations()
        if not requestedOnLogin then
            requestedOnLogin = true
            local prefHouse = ns.HouseDetect and ns.HouseDetect.GetPreferredHouse() or "A"
            if GuildSync.IsEnabled() and IsInGuild and IsInGuild() and ns.DB.CountHouseItems(prefHouse) < 20 then
                C_Timer.After(8.0, function()
                    if GuildSync.IsEnabled() and IsInGuild and IsInGuild() then
                        enqueue("GUILD", "REQ|" .. prefHouse)
                    end
                end)
            end
            if GuildSync.IsBNetEnabled() then
                C_Timer.After(10.0, function()
                    if not GuildSync.IsBNetEnabled() then
                        return
                    end
                    local targets = getOnlineWowBNetTargets()
                    if #targets > 0 then
                        local mKey = ns.DB.GetMarketKey()
                        for t = 1, #targets do
                            for _, h in ipairs(ns.HOUSES) do
                                enqueue("BN", "BREQ|" .. mKey .. "|" .. h, targets[t])
                            end
                        end
                    end
                end)
            end
        end
    elseif event == "CHAT_MSG_ADDON" then
        handleGuildMessage(arg1, arg2, arg3, arg4)
    elseif event == "BN_CHAT_MSG_ADDON" then
        handleBNetMessage(arg1, arg2, arg3, arg4)
    end
end)
