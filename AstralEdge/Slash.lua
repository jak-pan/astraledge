local addonName, ns = ...

local exportFrame = nil
local function showExportPopup(title, text)
    if not exportFrame then
        local tpl = (BackdropTemplateMixin and "BackdropTemplate") or nil
        local f = CreateFrame("Frame", "AstralEdgeExportFrame", UIParent, tpl)
        f:SetSize(640, 440)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        if f.SetBackdrop then
            f:SetBackdrop({
                bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true, tileSize = 16, edgeSize = 14,
                insets = { left = 3, right = 3, top = 3, bottom = 3 },
            })
            f:SetBackdropColor(0.06, 0.08, 0.12, 0.96)
            f:SetBackdropBorderColor(0.85, 0.70, 0.25, 0.9)
        end
        if UISpecialFrames then
            table.insert(UISpecialFrames, "AstralEdgeExportFrame")
        end

        local titleFs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        titleFs:SetPoint("TOPLEFT", 14, -12)
        titleFs:SetPoint("TOPRIGHT", -86, -12)
        titleFs:SetJustifyH("LEFT")
        f._title = titleFs

        local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        closeBtn:SetPoint("TOPRIGHT", -4, -4)

        local selBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        selBtn:SetSize(82, 20)
        selBtn:SetPoint("TOPRIGHT", -34, -9)
        selBtn:SetText("Select All")

        local sf = CreateFrame("ScrollFrame", "AstralEdgeExportScroll", f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 14, -36)
        sf:SetPoint("BOTTOMRIGHT", -32, 14)

        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(true)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(580)
        eb:SetScript("OnEscapePressed", function()
            f:Hide()
        end)
        sf:SetScrollChild(eb)
        f._editBox = eb

        selBtn:SetScript("OnClick", function()
            eb:SetFocus()
            eb:HighlightText()
        end)
        exportFrame = f
    end

    exportFrame._title:SetText(title or "AstralEdge Export")
    exportFrame:Show()
    exportFrame._editBox:SetText(text or "")
    exportFrame._editBox:SetCursorPosition(0)
    exportFrame._editBox:SetFocus()
    exportFrame._editBox:HighlightText()
end

local function handleSlash(msg)
    msg = (msg or ""):match("^%s*(.-)%s*$")
    local cmd, rest = string.match(msg, "^(%S+)%s*(.-)$")
    cmd = cmd and string.lower(cmd) or ""

    if cmd == "" then
        ns.Terminal.Toggle()
    elseif cmd == "scan" then
        ns.Scanner.StartSmartScan()
    elseif cmd == "fullscan" then
        ns.Scanner.StartReplicateScan(true)
    elseif cmd == "autoscan" then
        local sub = string.lower(rest or "")
        if sub == "on" then
            ns.DB.settings.autoScan = true
        elseif sub == "off" then
            ns.DB.settings.autoScan = false
        else
            ns.DB.settings.autoScan = not (ns.DB.settings.autoScan ~= false)
        end
        ns.Terminal.RefreshHeader()
        ns.Print("15m Auto-Scan: " .. (ns.DB.settings.autoScan and "ON" or "OFF"))
    elseif cmd == "sync" then
        local sub = string.lower(rest or "")
        if sub == "on" then
            ns.GuildSync.SetEnabled(true)
        elseif sub == "off" then
            ns.GuildSync.SetEnabled(false)
        else
            ns.GuildSync.SetEnabled(not ns.GuildSync.IsEnabled())
        end
        ns.Print("Guild Sync: " .. (ns.GuildSync.IsEnabled() and "ON" or "OFF"))
    elseif cmd == "bnsync" then
        local sub = string.lower(rest or "")
        if sub == "on" then
            ns.GuildSync.SetBNetEnabled(true)
        elseif sub == "off" then
            ns.GuildSync.SetBNetEnabled(false)
        else
            ns.GuildSync.SetBNetEnabled(not ns.GuildSync.IsBNetEnabled())
        end
        ns.Print("Battle.net Cross-Account Sync: " .. (ns.GuildSync.IsBNetEnabled() and "ON" or "OFF"))
    elseif cmd == "ruleset" then
        local arg = (rest or ""):match("^%s*(.-)%s*$")
        if arg ~= "" then
            ns.DB.settings.marketKey = arg
            ns.Terminal.RefreshHeader()
            ns.Terminal.RefreshList()
        end
        ns.Print("Active Ruleset Key: " .. ns.DB.GetMarketKey() .. " (detected: " .. ns.DB.DetectRegion() .. "_" .. ns.DB.DetectRuleset() .. ")")
    elseif cmd == "import" then
        ns.Import.FromAuctionator()
    elseif cmd == "arb" then
        ns.Terminal.Show("Arb")
        local rows = ns.Pricing.GetTopArbitrage()
        local limit = math.min(5, #rows)
        if limit == 0 then
            ns.Print("No arbitrage deals match your current filters.")
            return
        end
        ns.Print(string.format("Top %d Arbitrage (%s mode):", limit, ns.DB.settings.arbMode))
        for i = 1, limit do
            local r = rows[i]
            ns.Print(string.format(
                "  %d. %s | %s->%s | Buy %s -> Net +%s (%s) [%s]",
                i, r.name, r.src, r.dst,
                ns.FormatMoneyShort(r.srcPrice, false),
                ns.FormatMoneyShort(r.profit, false),
                ns.FormatPct(r.roi),
                r.velTier
            ))
        end
    elseif cmd == "mode" then
        ns.DB.settings.arbMode = (ns.DB.settings.arbMode == "single") and "transfer" or "single"
        ns.Print("Arbitrage mode switched to: " .. ns.DB.settings.arbMode)
        ns.Terminal.RefreshHeader()
        ns.Terminal.RefreshList()
    elseif cmd == "skipbw" then
        local sub = string.lower(rest or "")
        if sub == "on" then
            ns.DB.settings.skipSellBW = true
        elseif sub == "off" then
            ns.DB.settings.skipSellBW = false
        else
            ns.DB.settings.skipSellBW = not (ns.DB.settings.skipSellBW == true)
        end
        if ns.Pricing and ns.Pricing.InvalidateCaches then
            ns.Pricing.InvalidateCaches()
        end
        ns.Terminal.RefreshList(true)
        ns.Print("Skip selling on Blackwater (->BW): " .. (ns.DB.settings.skipSellBW and "ON (buy BW only)" or "OFF"))
    elseif cmd == "config" then
        if ns.Terminal and ns.Terminal.ToggleArbConfig then
            ns.Terminal.ToggleArbConfig()
        end
    elseif cmd == "settings" then
        if ns.Terminal and ns.Terminal.ToggleSettings then
            ns.Terminal.ToggleSettings()
        end
    elseif cmd == "tour" or cmd == "wizard" or cmd == "intro" then
        if ns.Tour and ns.Tour.Start then
            ns.Tour.Start(true)
        end
    elseif cmd == "trim" then
        local days = tonumber(rest)
        local removed, candles = ns.DB.PruneOldData(days)
        ns.Print(string.format("Trimmed %d stale items and %d expired hourly candles (>%dd).", removed or 0, candles or 0, days or (ns.DB.settings and ns.DB.settings.dbRetentionDays) or 14))
        if ns.Terminal and ns.Terminal.RefreshHeader then
            ns.Terminal.RefreshHeader()
            ns.Terminal.RefreshList(true)
        end
    elseif cmd == "fixledger" then
        if ns.Ledger and ns.Ledger.RepairCostBasis then
            ns.Ledger.RepairCostBasis(true)
        end
        if ns.Terminal and ns.Terminal.RefreshList then
            ns.Terminal.RefreshList(true)
        end
    elseif cmd == "resetdb" then
        if string.lower(rest or "") == "confirm" then
            ns.DB.ResetMarketData("ALL")
            if ns.Terminal and ns.Terminal.RefreshHeader then
                ns.Terminal.RefreshHeader()
                ns.Terminal.RefreshList(true)
            end
            ns.Print("Cleared scanned market prices for active ruleset (kept settings, alts, and ledger).")
        else
            ns.Print("Type /ae resetdb confirm to clear scanned market prices (keeps settings, alts, and ledger).")
        end
    elseif cmd == "hidethin" then
        local sub = string.lower(rest or "")
        if sub == "all" then
            ns.DB.settings.hideThin = true
            ns.DB.settings.hideThinFaction = false
        elseif sub == "faction" or sub == "h" or sub == "horde" then
            ns.DB.settings.hideThin = false
            ns.DB.settings.hideThinFaction = true
        elseif sub == "off" then
            ns.DB.settings.hideThin = false
            ns.DB.settings.hideThinFaction = false
        else
            ns.DB.settings.hideThinFaction = not (ns.DB.settings.hideThinFaction == true)
        end
        if ns.Pricing and ns.Pricing.InvalidateCaches then
            ns.Pricing.InvalidateCaches()
        end
        ns.Terminal.RefreshList(true)
        local stateStr = ns.DB.settings.hideThin and "ALL AHs"
            or (ns.DB.settings.hideThinFaction and "Faction AH (H/A)" or "OFF")
        ns.Print("Hide Thin deals: " .. stateStr)
    elseif cmd == "hideoutliers" then
        local sub = string.lower(rest or "")
        if sub == "on" then
            ns.DB.settings.hideOutliers = true
        elseif sub == "off" then
            ns.DB.settings.hideOutliers = false
        else
            ns.DB.settings.hideOutliers = not (ns.DB.settings.hideOutliers == true)
        end
        if ns.Pricing and ns.Pricing.InvalidateCaches then
            ns.Pricing.InvalidateCaches()
        end
        ns.Terminal.RefreshList(true)
        ns.Print("Hide price outliers (>2.5x base): " .. (ns.DB.settings.hideOutliers and "ON" or "OFF"))
    elseif cmd == "writs" or cmd == "events" then
        if ns.Terminal and ns.Terminal.OpenEvents then
            ns.Terminal.OpenEvents("WRITS")
        else
            ns.Terminal.Show("Writs")
        end
    elseif cmd == "crates" or cmd == "waylaid" then
        if ns.Terminal and ns.Terminal.OpenEvents then
            ns.Terminal.OpenEvents("CRATES")
        else
            ns.Terminal.Show("Writs")
        end
    elseif cmd == "darkmoon" or cmd == "dmf" then
        if ns.Terminal and ns.Terminal.OpenEvents then
            ns.Terminal.OpenEvents("DMF")
        else
            ns.Terminal.Show("Writs")
        end
    elseif cmd == "fishing" or cmd == "fish" then
        if ns.Terminal and ns.Terminal.OpenEvents then
            ns.Terminal.OpenEvents("FISHING")
        else
            ns.Terminal.Show("Writs")
        end
    elseif cmd == "winter" or cmd == "xmas" or cmd == "christmas" then
        if ns.Terminal and ns.Terminal.OpenEvents then
            ns.Terminal.OpenEvents("WINTER")
        else
            ns.Terminal.Show("Writs")
        end
    elseif cmd == "setcost" then
        local arg = (rest or ""):match("^%s*(.-)%s*$")
        local itemPart, pricePart = string.match(arg, "^(.-)%s+(%d*%.?%d+%s*[gsc].*)$")
        if not itemPart then
            itemPart, pricePart = string.match(arg, "^(.-)%s+(%S+)$")
        end
        local copper = pricePart and ns.ParseGoldInput and ns.ParseGoldInput(pricePart) or nil
        if itemPart and itemPart ~= "" and copper ~= nil then
            local cleanItem = itemPart:match("^%s*(.-)%s*$")
            local itemID = tonumber(cleanItem)
                or (ns.Compat and ns.Compat.ResolveItemIDByName and ns.Compat.ResolveItemIDByName(cleanItem))
            if itemID and ns.Ledger and ns.Ledger.SetCostBasis then
                ns.Ledger.SetCostBasis(itemID, copper)
                local disp = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(itemID)) or ("Item #" .. tostring(itemID))
                local valStr = (copper == 0) and "Cleared cost basis" or ("Set Avg Cost Basis to " .. ns.FormatMoney(copper, true) .. "/ea")
                ns.Print(disp .. ": " .. valStr .. ".")
                if ns.Terminal and ns.Terminal.RefreshList then
                    ns.Terminal.RefreshList(true)
                end
            else
                ns.Print("Could not resolve item '" .. cleanItem .. "'. Try its itemID (e.g. /ae setcost 6889 6.80s) or exact name.")
            end
        else
            ns.Print("Usage: /ae setcost <Item Name or ID> <Price> (e.g. /ae setcost Small Egg 6.80s, or 0 to clear)")
        end
    elseif cmd == "prof" then
        local arg = (rest or ""):match("^%s*(.-)%s*$")
        local low = string.lower(arg)
        if low == "all" or low == "all8" then
            ns.Terminal.OpenProf("all", "ALL8")
            local house = ns.HouseDetect.GetActiveHouse()
            local rows = ns.ProfessionsData.CompareAllProfessions(house, 300)
            ns.Print(string.format("Easiest 1-300 Profession Costs (%s):", ns.HOUSE_NAME[house] or house))
            for i = 1, #rows do
                local r = rows[i]
                ns.Print(string.format(
                    "  %s (%d->%d): Buy %s | Easy %s | Alts -%s (%d%% ready)",
                    r.profName, r.curSkill, r.targetSkill,
                    ns.FormatMoneyShort(r.totalBuyCost, false),
                    ns.FormatMoneyShort(r.totalGrossCost, false),
                    ns.FormatMoneyShort(r.savedByAlts, false),
                    r.readyPct
                ))
            end
        else
            ns.Terminal.OpenProf(arg, "STEPS")
            local targetProf = ns.ProfessionsData.NAMES[1]
            if arg ~= "" then
                for i = 1, #ns.ProfessionsData.NAMES do
                    if string.find(string.lower(ns.ProfessionsData.NAMES[i]), low, 1, true) then
                        targetProf = ns.ProfessionsData.NAMES[i]
                        break
                    end
                end
            end
            local cur = ns.ProfessionsData.GetCurrentCharSkill(targetProf) or 1
            local house = ns.HouseDetect.GetActiveHouse()
            local plan = ns.ProfessionsData.PlanProfession(targetProf, cur, 300, house)
            ns.Print(string.format(
                "%s (%d->300, %s): Full Easy %s | On You -%s | On Alts -%s | To Buy %s",
                targetProf, cur, ns.HOUSE_SHORT[house] or house,
                ns.FormatMoneyShort(plan.totalGrossCost, false),
                ns.FormatMoneyShort(plan.savedBySelf or 0, false),
                ns.FormatMoneyShort(plan.savedByAlts or 0, false),
                ns.FormatMoneyShort(plan.totalBuyCost, false)
            ))
            local mailList = plan.altMailPlan or {}
            for i = 1, math.min(5, #mailList) do
                local alt = mailList[i]
                local itemParts = {}
                for j = 1, math.min(4, #alt.items) do
                    local it = alt.items[j]
                    local locStr = (it.loc and it.loc ~= "") and (" [" .. it.loc .. "]") or ""
                    itemParts[#itemParts + 1] = string.format("%s x%d%s", it.name, it.qty, locStr)
                end
                if #alt.items > 4 then
                    itemParts[#itemParts + 1] = string.format("+%d more", #alt.items - 4)
                end
                ns.Print(string.format(
                    "  Mail from %s (-%s): %s",
                    alt.char,
                    ns.FormatMoneyShort(alt.totalValue, false),
                    table.concat(itemParts, ", ")
                ))
            end
        end
    elseif cmd == "ledger" then
        ns.Terminal.Show("Ledger")
    elseif cmd == "shop" or cmd == "list" or cmd == "shopping" then
        local arg = (rest or ""):match("^%s*(.-)%s*$")
        local addTarget = string.match(arg, "^[Aa][Dd][Dd]%s+(.+)$")
        if addTarget and ns.Shopping and ns.Shopping.ResolveItemInput then
            local id, nm, lnk = ns.Shopping.ResolveItemInput(addTarget)
            if id and id > 0 then
                ns.Shopping.QuickAdd(id, { name = nm, link = lnk })
            else
                ns.Print("Could not resolve item '" .. addTarget .. "'. Try Item ID or exact name.")
            end
        else
            ns.Terminal.Show("Shopping")
        end
    elseif cmd == "pin" then
        local arg = (rest or ""):match("^%s*(.-)%s*$")
        local itemID = nil
        if arg ~= "" then
            itemID = tonumber(arg) or (ns.Compat and ns.Compat.ResolveItemIDByName and ns.Compat.ResolveItemIDByName(arg))
        else
            itemID = ns.VendorItems and ns.VendorItems.lastHoveredItemID
        end
        if ns.VendorItems and ns.VendorItems.PinClosestVendor then
            ns.VendorItems.PinClosestVendor(itemID)
        end
    elseif cmd == "addbwhub" then
        local added = ns.HouseDetect.AddCustomBWHub(rest)
        if added then
            ns.Print("Registered Blackwater hub subzone: " .. added)
        else
            ns.Print("Could not determine subzone. Usage: /ae addbwhub <subzone name>")
        end
    elseif cmd == "learnwrit" then
        local name, tier, rep, reqID, reqQty = string.match(rest, "^(.-)%s+(%S+)%s+(%d+)%s+(%d+)%s+(%d+)$")
        if name and reqID then
            ns.WritsData.LearnWrit({
                name = name,
                tier = tier,
                rep = tonumber(rep),
                reqItemID = tonumber(reqID),
                reqQty = tonumber(reqQty),
            })
            ns.Print("Learned writ: " .. name)
        else
            ns.Print("Usage: /ae learnwrit <Name> <Tier> <Rep> <ItemID> <Qty>")
        end
    elseif cmd == "exportwrits" then
        if ns.WritsData and ns.WritsData.ExportQuestieWritsLua then
            local luaText, count, src = ns.WritsData.ExportQuestieWritsLua()
            if not count or count <= 0 then
                ns.Print("No writs found to export yet (scan the AH or enable Questie first).")
            else
                showExportPopup(string.format("AstralEdge Writs Export (%d from %s - Ctrl+C to copy)", count, src or "DB"), luaText)
                ns.Print(string.format("Opened Writs Export (%d entries from %s). Press Ctrl+C to copy.", count, src or "DB"))
            end
        end
    elseif cmd == "auditrecipes" then
        if ns.ProfessionsData and ns.ProfessionsData.AuditRecipesAgainstLive then
            local report, diffs, checked = ns.ProfessionsData.AuditRecipesAgainstLive()
            showExportPopup(string.format("AstralEdge Recipe Audit (%d checked, %d diffs - Ctrl+C to copy)", checked or 0, diffs or 0), report)
            ns.Print(string.format("Recipe Audit complete: %d verified against client/scanned DB, %d differences found.", checked or 0, diffs or 0))
        end
    elseif cmd == "buildprofdb" then
        if ns.ProfessionsData and ns.ProfessionsData.BuildClientRecipeDB then
            ns.ProfessionsData.BuildClientRecipeDB(rest)
        end
    elseif cmd == "exportprofdb" then
        if ns.ProfessionsData and ns.ProfessionsData.ExportClientRecipeDB then
            local luaText, total, summary = ns.ProfessionsData.ExportClientRecipeDB()
            showExportPopup(string.format("AstralEdge Client Prof DB (%d recipes - Ctrl+C to copy)", total or 0), luaText)
            ns.Print(string.format("Exported %d captured profession recipes (%s). Press Ctrl+C to copy.", total or 0, summary or ""))
        end
    elseif cmd == "exportvendors" then
        if ns.VendorItems and ns.VendorItems.ExportLearnedVendorsLua then
            local luaText, itemCount, locCount = ns.VendorItems.ExportLearnedVendorsLua()
            showExportPopup(string.format("AstralEdge Vendors Export (%d prices, %d locs - Ctrl+C to copy)", itemCount or 0, locCount or 0), luaText)
            ns.Print(string.format("Exported %d new/updated vendor items and %d vendor locations.", itemCount or 0, locCount or 0))
        end
    elseif cmd == "mem" then
        if string.lower(rest or "") == "gc" and collectgarbage then
            collectgarbage("collect")
        end
        local st = ns.DB and ns.DB.GetStats and ns.DB.GetStats() or {}
        local books = (ns.Scanner and ns.Scanner.GetOrderBookCount) and ns.Scanner.GetOrderBookCount() or 0
        ns.Print(string.format(
            "Mem: %.1f MB | Items: %d | Candles: %d | Suffixes: %d | LiveMin: %d | Books: %d | Names: %d | Ledger: %d",
            (st.memKb or 0) / 1024,
            st.totalRecs or 0,
            st.totalCandles or 0,
            st.totalSuffixes or 0,
            st.liveMinCount or 0,
            books,
            st.nameCount or 0,
            st.ledgerCount or 0
        ))
    elseif cmd == "status" then
        local memKb = 0
        if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
            UpdateAddOnMemoryUsage()
            memKb = GetAddOnMemoryUsage(addonName) or 0
        end
        local aCount = ns.DB.CountHouseItems("A")
        local hCount = ns.DB.CountHouseItems("H")
        local bwCount = ns.DB.CountHouseItems("BW")
        local chars = #ns.Inventory.GetCharList()
        local syncAge = (ns.SyncedMarket and ns.SyncedMarket.generatedAt and ns.SyncedMarket.generatedAt > 0)
            and ns.FormatAge(ns.GetNow() - ns.SyncedMarket.generatedAt)
            or "None"
        ns.Print(string.format(
            "v%s | Key:%s | Mem: %.1f KB | Houses A:%d H:%d BW:%d | Alts:%d | Sync:%s | Mode:%s | Auto:%s | Guild:%s | BNet:%s",
            ns.VERSION, ns.DB.GetMarketKey(), memKb, aCount, hCount, bwCount, chars, syncAge, ns.DB.settings.arbMode,
            (ns.DB.settings.autoScan ~= false) and "ON" or "OFF",
            ns.GuildSync.IsEnabled() and "ON" or "OFF",
            ns.GuildSync.IsBNetEnabled() and "ON" or "OFF"
        ))
    elseif cmd == "bug" or cmd == "support" then
        local memKb = 0
        if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
            UpdateAddOnMemoryUsage()
            memKb = GetAddOnMemoryUsage(addonName) or 0
        end
        local buildVer, buildNum, _, ifaceVer = "", "", nil, 0
        if GetBuildInfo then
            buildVer, buildNum, _, ifaceVer = GetBuildInfo()
        end
        local aCount = ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems("A") or 0
        local hCount = ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems("H") or 0
        local bwCount = ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems("BW") or 0
        local mKey = (ns.DB and ns.DB.GetMarketKey and ns.DB.GetMarketKey()) or "?"
        local arbMode = (ns.DB and ns.DB.settings and ns.DB.settings.arbMode) or "single"
        local autoScan = (ns.DB and ns.DB.settings and ns.DB.settings.autoScan ~= false) and "ON" or "OFF"
        local gSync = (ns.GuildSync and ns.GuildSync.IsEnabled and ns.GuildSync.IsEnabled()) and "ON" or "OFF"
        local bnSync = (ns.GuildSync and ns.GuildSync.IsBNetEnabled and ns.GuildSync.IsBNetEnabled()) and "ON" or "OFF"
        local diagLines = {
            "AstralEdge Version: v" .. tostring(ns.VERSION or "0.1.1"),
            string.format("WoW Build: %s (%s) | Interface: %s", tostring(buildVer or "?"), tostring(buildNum or "?"), tostring(ifaceVer or "?")),
            string.format("Ruleset Key: %s | Arb Mode: %s | AutoScan: %s", tostring(mKey), tostring(arbMode), autoScan),
            string.format("House Counts: A=%d  H=%d  N=%d | Mem: %.1f KB", aCount, hCount, bwCount, memKb),
            string.format("Sync (Beta): Guild=%s  BNet=%s", gSync, bnSync),
            "Discord Support: https://discord.gg/nBbJxP29Hp",
            "GitHub Issues: https://github.com/jak-pan/astraledge/issues",
        }
        showExportPopup("AstralEdge Bug Report Info - Ctrl+C to copy", table.concat(diagLines, "\n"))
        ns.Print("Opened Bug Report diagnostics. Copy (Ctrl+C) and paste in Discord (https://discord.gg/nBbJxP29Hp) or GitHub Issues.")
    elseif cmd == "dev" then
        ns.Print("Maintainer commands: /ae learnwrit <Name> <Tier> <Rep> <ItemID> <Qty> | exportwrits | auditrecipes | buildprofdb [full|stop|start end] | exportprofdb | exportvendors")
    else
        ns.Print("Commands: /ae (/aedge, /astraledge) | scan | fullscan | autoscan [on|off] | sync [on|off] | bnsync [on|off] | ruleset [auto|key] | import | arb | mode | skipbw [on|off] | hidethin [all|faction|off] | hideoutliers [on|off] | config | settings | tour | trim [days] | fixledger | setcost <item> <price> | resetdb | events | crates | dmf | fishing | winter | prof [name|all] | ledger | shop [add <item>] | pin [item] | addbwhub [zone] | mem [gc] | bug | status | dev")
    end
end

SLASH_ASTRALEDGE1 = "/astraledge"
SLASH_ASTRALEDGE2 = "/aedge"
SlashCmdList["ASTRALEDGE"] = handleSlash

-- Claim short /ae on PLAYER_LOGIN only if no other addon already registered it
local slashInit = CreateFrame("Frame")
slashInit:RegisterEvent("PLAYER_LOGIN")
slashInit:SetScript("OnEvent", function(self)
    if not (hash_SlashCmdList and hash_SlashCmdList["/AE"]) then
        SLASH_ASTRALEDGE3 = "/ae"
        if hash_SlashCmdList then
            hash_SlashCmdList["/AE"] = handleSlash
        end
    end
    self:UnregisterEvent("PLAYER_LOGIN")
end)
