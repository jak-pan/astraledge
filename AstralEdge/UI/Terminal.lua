local _, ns = ...

local Terminal = {}
ns.Terminal = Terminal

local MAX_LIST_ROWS = 40
local MAX_LIST_COLS = 6
local ROW_H = 20
local AE_ICON_TEX = "Interface\\AddOns\\AstralEdge\\Media\\icon"

local frame = nil
local chart = nil
local orderBook = nil
local ahCornerBtn = nil
local minimapBtn = nil
local marketRefreshPending = false
local pendingListRefresh = false
local ledgerDirty = false
local ledgerTradesAgeElapsed = 0
local forceClickRefreshItem = nil
local forceClickRefreshAt = 0
local lastRenderedMarketVer = -1
local lastRenderedArbRev = -1

local state = {
    tab = "Ledger", -- Arb | Hot | Writs | Profs | Ledger | Search
    selectedItemID = nil,
    selectedItemSuffix = 0,
    selectedItemLevel = 0,
    selectedItemName = nil,
    scrollOffset = 0,
    rowsData = {},
    sortBy = {},
    arbFilter = "ALL", -- ALL | CROSS | VENDOR | CRAFT_VEND
    hotFilter = "ALL", -- ALL | RAID | QUEST | MYQUEST | LEVEL
    boostClass = nil,
    boostRoleIdx = 1,
    boostLevel = nil,
    boostView = "BEST", -- BEST | ALL
    enchantFocus = "AUTO", -- AUTO | MELEE | TANK | SPIRIT | CASTER | HEALER | PVP
    enchantView = "BEST", -- BEST | ALL
    enchantOpenOnly = false,
    writTier = "ALL", -- ALL | tier | group | OWNED
    writCostMode = "MARKET", -- MARKET (full opportunity cost) | NET (subtract owned)
    writSearch = "",
    eventCat = "WRITS", -- WRITS | CRATES | DMF
    profIndex = 1,
    profCur = 1,
    profTarget = 300,
    profView = "STEPS", -- STEPS | PROFIT | ALL8
    profSpec = "ALL", -- ALL | Gnomish | Goblin | Armorsmith | Weaponsmith | Dragonscale | Elemental | Tribal | GENERAL
    profMinAct = "ALL", -- ALL | MED | HIGH
    profUserPicked = false,
    centerMode = "DETAIL", -- DETAIL | CHART (for non-Market tabs)
    selectedDetailData = nil,
    selectedRowKey = nil,
    selectedSubItemID = nil,
    pinnedArb = nil,
    ledgerChar = "ALL",
    ledgerView = "HOLDINGS", -- HOLDINGS | TRADES
    arbSearch = "",
    hotSearch = "",
    searchText = "",
}

local ui = {
    rows = {},
    bottomTabs = {},
    colHeaders = {},
}

local suppressSkillUserFlag = false

local function getLearnedProfIndices()
    local indices = {}
    if not ns.ProfessionsData or not ns.ProfessionsData.NAMES then
        return indices
    end
    local char = ns.DB and ns.DB.GetCharRecord and ns.DB.GetCharRecord()
    local savedProfs = char and char.profs
    for i = 1, #ns.ProfessionsData.NAMES do
        local name = ns.ProfessionsData.NAMES[i]
        local sk = ns.ProfessionsData.GetCurrentCharSkill and ns.ProfessionsData.GetCurrentCharSkill(name)
        if (not sk or sk <= 0) and savedProfs and savedProfs[name] and savedProfs[name] > 0 then
            sk = savedProfs[name]
        end
        if sk and sk > 0 then
            indices[#indices + 1] = { index = i, name = name, skill = sk }
        end
    end
    return indices
end

local function syncDefaultProfession()
    if state.profUserPicked then
        return
    end
    local learned = getLearnedProfIndices()
    if #learned == 0 then
        return
    end
    local chosen = learned[1]
    state.profIndex = chosen.index
    state.profCur = chosen.skill
    if ui.profBtn then
        ui.profBtn:SetText(chosen.name)
    end
    if ui.curSkillEdit then
        suppressSkillUserFlag = true
        ui.curSkillEdit:SetText(tostring(chosen.skill))
        suppressSkillUserFlag = false
    end
    if ui.syncProfSecureAttrs then
        ui.syncProfSecureAttrs()
    end
end

local function applySecureProfSpell(btn, attrSuffix, profName, isLearned)
    if not btn or not btn.SetAttribute then
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    local isOpen = profName and ns.ProfessionsData and ns.ProfessionsData.IsProfessionWindowOpenFor
        and ns.ProfessionsData.IsProfessionWindowOpenFor(profName)
    if isLearned and profName and not isOpen then
        local sp = (ns.ProfessionsData and ns.ProfessionsData.GetProfessionSpellName and ns.ProfessionsData.GetProfessionSpellName(profName))
            or profName
        btn:SetAttribute("type" .. attrSuffix, "spell")
        btn:SetAttribute("spell" .. attrSuffix, sp)
    else
        btn:SetAttribute("type" .. attrSuffix, nil)
        btn:SetAttribute("spell" .. attrSuffix, nil)
    end
end

local function getVisibleRows()
    local h = ui.listFrame and ui.listFrame:GetHeight()
    if h and h >= ROW_H then
        return math.max(8, math.min(MAX_LIST_ROWS, math.floor(h / ROW_H)))
    end
    return 18
end

local function getViewHouse()
    if ns.HouseDetect and ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode() then
        return "BEST"
    end
    return ns.HouseDetect.GetActiveHouse()
end

local function formatHouseTag(h)
    if not h or not ns.HOUSE_COLOR[h] then
        return ""
    end
    return string.format(" %s[%s]|r", ns.HOUSE_COLOR[h], h)
end

local function isDetailModeTab()
    return (state.tab ~= "Hot") or (state.hotFilter == "MYQUEST") or (state.hotFilter == "RAIDDAYS")
end

local applyColumnLayout
local renderDetailPanel
local updateCenterPaneVisibility
local openShopMoveMenu
local COL_GAP = 0

local TAB_DEFS = {
    { key = "Arb",      label = "Arbitrage",   cols = { "Item", "Route", "Buy", "Net", "ROI", "Act" },               widths = { 180, 46, 52, 54, 44, 40 }, just = { "LEFT", "CENTER", "RIGHT", "RIGHT", "RIGHT", "RIGHT" }, sortDesc = "Sorted by Net Profit" },
    { key = "Hot",      label = "Market",      cols = { "Item", "Category", "Price", "Avail", "Act" },                 widths = { 154, 60, 74, 66, 50 }, sortDesc = "Sorted by Demand" },
    { key = "Boosts",   label = "Consumables", cols = { "Item", "Effect", "Buy AH", "Craft", "" },                widths = { 196, 102, 66, 54, 0 }, just = { "LEFT", "LEFT", "RIGHT", "RIGHT", "RIGHT" }, sortDesc = "Stacking consumables for your class & level" },
    { key = "Enchants", label = "Enchants",    cols = { "Enchant", "Effect", "Cost", "State", "" },                   widths = { 190, 96, 68, 56, 0 },  just = { "LEFT", "LEFT", "RIGHT", "RIGHT", "RIGHT" }, sortDesc = "Permanent enchants, kits, chains & scopes" },
    { key = "Writs",    label = "Events",      cols = { "Writ", "Scroll", "Item", "Cost/Rep", "Verdict" },                 widths = { 134, 66, 72, 64, 70 }, sortDesc = "Sorted by Cost per Reputation" },
    { key = "Profs",    label = "Professions", cols = { "Step / Recipe", "Crafts", "Cost", "Sell", "Net" },            widths = { 182, 42, 60, 58, 62 }, sortDesc = "Easy 1-300 Route" },
    { key = "Ledger",   label = "Ledger",      cols = { "Item", "Qty / Where", "AH Value", "Vendor", "P&L" },          widths = { 158, 100, 62, 50, 42 }, sortDesc = "Sorted by Market Value" },
    { key = "Shopping", label = "Shopping",    cols = { "Item", "Have/Need", "Best Price", "Source", "Total" },        widths = { 166, 66, 70, 52, 62 }, just = { "LEFT", "RIGHT", "RIGHT", "CENTER", "RIGHT" }, sortDesc = "Shopping List" },
    { key = "Search",   label = "Search",      cols = { "Item", "House", "Min Price", "Avail", "" },                   widths = { 210, 50, 76, 62, 0 },  sortDesc = "Top active items (type to filter)" },
}

local PROF_VIEW_DEFS = {
    STEPS  = { cols = { "Step / Recipe", "Crafts", "Cost", "Sell", "Net" },      widths = { 182, 42, 60, 58, 62 }, just = { "LEFT", "RIGHT", "RIGHT", "RIGHT", "RIGHT" }, sortDesc = "Cheapest 1-300 (incl. recipes & resale)" },
    PROFIT = { cols = { "Craft Recipe", "Cost", "Sell", "Profit", "ROI", "Act" }, widths = { 150, 52, 52, 56, 44, 40 }, just = { "LEFT", "RIGHT", "RIGHT", "RIGHT", "RIGHT", "RIGHT" }, sortDesc = "Gold Farm crafts (Profit x Activity)" },
    ALL8   = { cols = { "Profession", "Cost", "Resale", "Net Cost", "Ready" },   widths = { 164, 66, 62, 68, 44 }, just = { "LEFT", "RIGHT", "RIGHT", "RIGHT", "RIGHT" }, sortDesc = "All 8 ranked by lowest net cost" },
}

local LEDGER_VIEW_DEFS = {
    HOLDINGS = { cols = { "Item", "Qty / Where", "AH Value", "Vendor", "P&L" }, widths = { 158, 100, 62, 50, 42 }, sortDesc = "Sorted by Liquid Value" },
    TRADES   = { cols = { "Item", "Side / Qty", "Total", "P&L", "Age" },        widths = { 166, 94, 62, 50, 40 },  sortDesc = "Recent AH Trades" },
}

local EVENT_VIEW_DEFS = {
    WRITS   = { cols = { "Writ", "Scroll", "Item", "Cost/Rep", "Verdict" },               widths = { 134, 66, 72, 64, 70 }, sortDesc = "Sorted by Cost per Reputation" },
    CRATES  = { cols = { "Waylaid Crate", "Crate", "Best Fill", "Cost/Fav", "Status" },   widths = { 130, 80, 82, 64, 52 }, sortDesc = "Sorted by Cost per Merchant's Favor" },
    DMF     = { cols = { "Darkmoon Turn-in", "Tier / Tix", "Cost", "Cost/Tix", "Status" }, widths = { 140, 62, 72, 64, 68 }, sortDesc = "Sorted by Cost per Ticket" },
    FISHING = { cols = { "Fishing Item", "Group", "Unit / Cost", "Total", "Status" },  widths = { 166, 56, 68, 64, 62 }, sortDesc = "Stranglethorn Fishing Extravaganza" },
    WINTER  = { cols = { "Winter Veil Item", "Group", "Unit / Cost", "Total", "Status" }, widths = { 166, 56, 68, 64, 62 }, sortDesc = "Feast of Winter Veil (Christmas)" },
}

local HOT_VIEW_DEFS = {
    DEFAULT  = { cols = { "Item", "Category", "Price", "Avail", "Act" },       widths = { 154, 60, 74, 66, 50 }, sortDesc = "Sorted by Demand" },
    SHOCKS   = { cols = { "Item", "7d Avg", "Now", "Sup d%", "Price d%" },     widths = { 154, 54, 54, 68, 74 }, just = { "LEFT", "RIGHT", "RIGHT", "RIGHT", "RIGHT" }, sortDesc = "Supply Shocks (listed drop vs 7d avg)" },
    TURNOVER = { cols = { "Item", "Sold 7d", "Sell-Thr", "7d Flow", "Conf" },  widths = { 154, 58, 66, 76, 50 }, just = { "LEFT", "RIGHT", "RIGHT", "RIGHT", "CENTER" }, sortDesc = "Sell-Through Leaders: Sold / (Sold + Listed)" },
    RAIDDAYS = { cols = { "Category", "Buy Day", "Sell Day", "Swing", "Today" }, widths = { 150, 62, 62, 66, 64 }, just = { "LEFT", "CENTER", "CENTER", "RIGHT", "RIGHT" }, sortDesc = "Raid Night Effect (Day-of-Week vs rolling avg)" },
}

local COL_HEADER_TIPS = {
    ["Arb:Route"] = { "H = Horde AH (5% cut), A = Alliance AH (5% cut), N = Blackwater Neutral AH (15% cut), V = NPC Vendor (0% cut), Craft = Cheapest mats. Left -> Right = Buy -> Sell." },
    ["Arb:Buy"]   = { "Lowest ask price, NPC vendor price, or craft cost to acquire 1 unit on the source side." },
    ["Arb:Net"]   = {
        "Net gold profit per unit AFTER AH cuts (5% faction, 15% Blackwater, 0% vendor).",
        { "Green: normal spread", 0.15, 0.65, 0.60 },
        { "Yellow: thin supply (<=2 listed on sell AH)", 0.94, 0.73, 0.04 },
        { "Orange: high sell ask (>=2.5x base/7d avg)", 1.0, 0.53, 0.0 },
    },
    ["Arb:ROI"]   = {
        "Return on Investment = (Net Profit / Buy Cost) x 100% after AH fees.",
        { "Green: normal spread", 0.15, 0.65, 0.60 },
        { "Yellow: thin supply (<=2 listed on sell AH)", 0.94, 0.73, 0.04 },
        { "Orange: high sell ask (>=2.5x base/7d avg)", 1.0, 0.53, 0.0 },
    },
    ["Hot:Category"]     = { "Item demand category (Raid, Quests, Staples, Enchants, etc.)." },
    ["Hot:Price"]        = { "Lowest scanned buyout price per unit on the selected AH." },
    ["Hot:Avail"]        = { "Total units currently listed on the selected AH at last scan." },
    ["Hot:SHOCKS:7d Avg"]    = { "7-day rolling average units listed on the selected AH." },
    ["Hot:SHOCKS:Now"]       = { "Current active units listed at latest scan." },
    ["Hot:SHOCKS:Sup d%"]    = { "Percent supply drop vs 7-day average (negative = stock drying up)." },
    ["Hot:SHOCKS:Price d%"]  = { "Current ask vs 7-day median: + green with supply drop = active buyout spike!" },
    ["Hot:TURNOVER:Sold 7d"]  = { "Estimated real units sold over the last 7 days (partial fills + pre-expiry clearing buyouts, minus cancels/expiries)." },
    ["Hot:TURNOVER:Sell-Thr"] = { "Sell-Through Rate = Sold / (Sold + Still Listed). 90%+ means listings clear fast." },
    ["Hot:TURNOVER:7d Flow"]  = { "Estimated 7-day gold traded = Sold (7d) x Median Market Price." },
    ["Hot:TURNOVER:Conf"]     = { "HIGH = confirmed partial fills; MED = clearing buyouts; EST = local scan drawdown estimate." },
    ["Hot:RAIDDAYS:Buy Day"]  = { "Historically cheapest day of the week to accumulate this category." },
    ["Hot:RAIDDAYS:Sell Day"] = { "Peak raid-night day of the week to sell this category for maximum margin." },
    ["Hot:RAIDDAYS:Swing"]    = { "Weekly price spread between cheapest buy day and peak sell day." },
    ["Hot:RAIDDAYS:Today"]    = { "Today's current weekday price deviation vs rolling average." },
    ["Boosts:Buy AH"]    = { "Lowest scanned AH unit price (tagged [H]/[A]/[N] in Best mode)." },
    ["Boosts:Craft"]     = { "Estimated reagent cost to craft 1 unit using cheapest AH or vendor mats." },
    ["Enchants:Cost"]    = { "Estimated total cost: AH mats + suggested enchanter tip (or cheapest of Buy AH vs Craft for BoE kits/scopes/chains)." },
    ["Enchants:State"]   = { "Active = currently equipped; Best = top upgrade for your role/level; Lv X / iLv X+ = locked by character or equipped item level." },
    ["Writs:Scroll"]     = { "Lowest AH price for the Craftsman's Writ scroll." },
    ["Writs:Cost/Rep"]   = {
        "Cost per 1 Reputation point (cheapest Buy or Craft).",
        { "Lower = better gold efficiency for grinding reputation.", 0.15, 0.65, 0.60 },
    },
    ["Writs:Verdict"]    = { "Cheapest completion route: BUY finished item on AH, CRAFT from mats, or OWNED if already on account." },
    ["Writs:CRATES:Crate"]     = { "Lowest AH price for the empty Waylaid Supply Crate." },
    ["Writs:CRATES:Best Fill"] = { "Cheapest item bundle to fill the crate (* = estimated until crate tooltip is inspected)." },
    ["Writs:CRATES:Cost/Fav"]  = {
        "Cost per 1 Merchant's Favor point (Crate + cheapest fill).",
        { "Lower = better efficiency; * = estimated before inspecting crate tooltip.", 0.15, 0.65, 0.60 },
    },
    ["Writs:DMF:Tier / Tix"]   = { "Darkmoon Faire turn-in tier and Prize Tickets rewarded." },
    ["Writs:DMF:Cost/Tix"]     = {
        "Gold cost per 1 Darkmoon Prize Ticket.",
        { "Lower = cheapest way to earn Darkmoon tickets & reputation.", 0.15, 0.65, 0.60 },
    },
    ["Writs:Status"]     = { "BUY / CRAFT / OWNED readiness or Darkmoon rep-cap status." },
    ["Profs:STEPS:Crafts"]   = { "Estimated crafts needed to clear this skill bracket (accounts for yellow/green skill-up decay)." },
    ["Profs:STEPS:Cost"]     = { "Out-of-pocket gold to buy missing mats + unlearned recipes (after subtracting mats owned by you & alts)." },
    ["Profs:STEPS:Sell"]     = { "Expected gold recovered from selling crafted outputs (AH if liquid, otherwise NPC vendor)." },
    ["Profs:STEPS:Net"]      = { "Net leveling cost = Missing Mats + Recipe - Expected Resale (green = profitable step!)." },
    ["Profs:PROFIT:Cost"]    = { "Total reagent cost per craft using cheapest source (AH or NPC vendor)." },
    ["Profs:PROFIT:Sell"]    = { "Net AH payout per craft AFTER the AH cut (5% faction / 15% Blackwater)." },
    ["Profs:PROFIT:Profit"]  = { "Net gold profit per craft (Net Sell - Craft Cost). * = unlearned recipe." },
    ["Profs:PROFIT:ROI"]     = { "Return on Investment = (Net Profit / Craft Cost) x 100% after AH fees." },
    ["Profs:ALL8:Cost"]      = { "Out-of-pocket mats + recipes needed to level from your current skill to target." },
    ["Profs:ALL8:Resale"]    = { "Estimated gold recovered from selling crafted outputs to AH or vendor." },
    ["Profs:ALL8:Net Cost"]  = { "Final net spend = Cost - Resale (green = net profit)." },
    ["Profs:ALL8:Ready"]     = { "Percentage of required 1-300 materials already owned across you and same-faction alts." },
    ["Ledger:HOLDINGS:Qty / Where"] = { "Total units owned across Bags, Bank, Mail, and Active AH auctions." },
    ["Ledger:HOLDINGS:AH Value"]    = { "Market value of tradeable (non-soulbound) units at current AH buyout price." },
    ["Ledger:HOLDINGS:Vendor"]      = { "Total NPC vendor sell value across all units (including soulbound)." },
    ["Ledger:P&L"]                  = { "Profit & Loss: Unrealized (AH Value - Avg Cost Basis) on Holdings, or Realized (Sale Payout - Avg Cost) on Trades." },
    ["Ledger:TRADES:Side / Qty"]    = { "BUY, SELL, or INCOMING (sold auction gold currently in transit via mail)." },
    ["Shopping:Have/Need"]   = { "Units owned across your account vs target quantity wanted." },
    ["Shopping:Best Price"]  = { "Cheapest unit cost across AH, NPC vendor, and Crafting (green = at/below Max cap, red = above)." },
    ["Shopping:Source"]      = { "Cheapest way to acquire: AH, Vend (NPC), Craft, or OK when you already have enough." },
    ["Search:Min Price"]     = { "Lowest scanned buyout price per unit on that AH." },
    ["Search:Avail"]         = { "Total units listed on that AH at last scan." },
    ["Act"] = { "Market Activity (0-100): HIGH (65+), MED (35-64), LOW (<35) based on AH depth & hourly turnover. INST = instant NPC vendor (0% fee)." },
}

local function getColHeaderTip(tabKey, viewKey, title)
    return (viewKey and COL_HEADER_TIPS[viewKey .. ":" .. title])
        or COL_HEADER_TIPS[tabKey .. ":" .. title]
        or COL_HEADER_TIPS[title]
end

local KV_DEFAULT_TIPS = {
    ["Gross Mats Value"]      = { "Gross Material Value", "Total market value of all raw reagents for this step before subtracting mats already in your bags or on alts." },
    ["Saved (You / Alts)"]    = { "Saved from Account Inventory", "Gold saved by using materials already sitting in your bags/bank/mail or on same-faction alts." },
    ["Buy Missing Mats"]      = { "Missing Materials Cost", "Estimated AH/Vendor spend for the remaining materials you do not own yet." },
    ["Net Step Cost"]         = { "Net Leveling Step Cost", "Buy Missing Mats + Unlearned Recipe Cost minus expected AH/Vendor resale of crafted items." },
    ["Inputs / Craft"]        = { "Crafting Cost per Craft", "Sum of cheapest reagent prices (AH or NPC vendor) needed for one craft." },
    ["Net Profit & ROI"]      = { "Net Profit & Return on Investment", "Net gold earned per unit after the AH cut (5% faction / 15% Blackwater), plus ROI = Net Profit / Cost x 100%." },
    ["Recipe Source"]         = { "Recipe Acquisition & Payback", "Where to learn this recipe (Trainer, NPC Vendor, or AH scroll) and how many crafts cover an unlearned recipe cost." },
    ["Gross (Mats + Recipes)"] = { "Total 1-300 Gross Cost", "Full AH/vendor cost of all mats and unlearned recipes if starting from zero inventory." },
    ["Mats + Recipes Buy"]    = { "Out-of-Pocket Purchase Cost", "Gold needed to buy remaining mats + unlearned recipes after subtracting owned account stock." },
    ["Expected Resale"]       = { "Expected Craft Resale", "Estimated gold recovered by selling crafts that are liquid on the AH or vendoring leftovers." },
    ["Total Net Cost"]        = { "Final 1-300 Net Spend", "Total Buy Cost minus Expected Resale (green means this profession pays for itself)." },
    ["High Sell Ask"]         = { "Price Outlier Warning", "Current sell listing is >=2.5x above base price or 7-day median — verify ask depth before buying to flip." },
    ["Thin Supply"]           = { "Low Listing Count", "Only 1-2 units currently listed on the destination AH — price may reflect a small sample." },
    ["7d Med & Supply"]       = { "7-Day Median & Supply", "7-day rolling median price on the destination AH alongside total units currently listed." },
    ["Fair Price Guide"]      = { "Enchanter Tip Guide", "Total AH reagent cost plus a suggested tip for finding a trade enchanter in city/trade chat." },
    ["Total & Cost/Fav"]      = { "Cost per Merchant's Favor", "Total cost (empty crate + cheapest fill) divided by Merchant's Favor awarded. Lower = better efficiency." },
    ["Net Cash / Market"]     = { "Net Cost vs Opportunity Value", "Cash needed after owned items vs total market opportunity cost of the turn-in." },
    ["Cost / Rep"]            = { "Cost per Reputation Point", "Total spend (scroll + item) divided by Reputation gained. Lower = cheaper reputation." },
    ["Cost / Ticket & Rep"]   = { "Cost per Ticket & Reputation", "Gold spent divided by Darkmoon Prize Tickets and reputation awarded." },
    ["Binding Status"]        = { "Soulbound vs Tradeable", "Soulbound items can only be vendored/disenchanted; Tradeable units can be sold on the AH." },
    ["AH Value (Free)"]       = { "Tradeable AH Value", "Total current AH buyout value of your non-soulbound units (excluding soulbound copies)." },
    ["NPC Vendor / DE"]       = { "Vendor vs Disenchant Value", "Guaranteed NPC vendor sell gold compared against expected Disenchanting material value (purple DE)." },
    ["Avg Cost Basis"]        = { "Weighted Average Cost Basis", "Tracked average purchase/craft cost per unit from your Ledger trades (used to compute P&L). Edit via Set Cost." },
    ["Unrealized P&L"]        = { "Unrealized Profit & Loss", "Estimated gain or loss vs your Avg Cost Basis if you sold your tradeable stack at current AH prices." },
    ["Realized Profit"]       = { "Realized Trade Profit", "Actual net gold profit or loss booked when this sale completed (Net Payout minus Avg Cost Basis)." },
    ["Est. Net Payout"]       = { "Incoming Mail Payout", "Gold from a completed AH sale currently in transit (arrives in ~1 hour with AH fee already deducted)." },
    ["Max Buy Limit"]         = { "Shopping Max Price Cap", "Your target ceiling price per unit — AstralEdge flags deals green when below cap and red when above." },
}

local function getKVDefaultTip(key)
    if type(key) ~= "string" then
        return nil
    end
    local hit = KV_DEFAULT_TIPS[key]
    if hit then
        return hit[1], hit[2]
    end
    if string.find(key, "^Buy Route %(") then
        return "Source Acquisition Price", "Lowest buyout, vendor price, or craft cost on the source house (0% fee on NPC vendor; 5%/15% cut applies on resale)."
    elseif string.find(key, "^Sell %(") then
        return "Destination Sale Price", "Lowest current buyout on the destination AH (5% faction fee or 15% Blackwater fee; 0% if NPC vendor)."
    elseif string.find(key, "^AH Sell %(") then
        return "Gross vs Net AH Sale", "Lowest AH buyout price on the left -> net gold you receive after the AH cut on the right."
    elseif string.find(key, "^Total Spend %(") then
        return "Total Event Cost", "Combined gold cost to buy or craft the required quantity for this turn-in."
    end
    return nil
end

local function getTabDef(tabKey)
    if tabKey == "Profs" then
        return PROF_VIEW_DEFS[state.profView] or PROF_VIEW_DEFS.STEPS
    elseif tabKey == "Ledger" then
        return LEDGER_VIEW_DEFS[state.ledgerView] or LEDGER_VIEW_DEFS.HOLDINGS
    elseif tabKey == "Writs" then
        return EVENT_VIEW_DEFS[state.eventCat or "WRITS"] or EVENT_VIEW_DEFS.WRITS
    elseif tabKey == "Hot" then
        if state.hotFilter == "SHOCKS" or state.hotFilter == "TURNOVER" or state.hotFilter == "RAIDDAYS" then
            return HOT_VIEW_DEFS[state.hotFilter]
        end
        return HOT_VIEW_DEFS.DEFAULT
    end
    for i = 1, #TAB_DEFS do
        if TAB_DEFS[i].key == tabKey then
            return TAB_DEFS[i]
        end
    end
    return TAB_DEFS[1]
end

local function getCurrentViewKey()
    if state.tab == "Profs" then
        return "Profs:" .. (state.profView or "STEPS")
    elseif state.tab == "Ledger" then
        return "Ledger:" .. (state.ledgerView or "HOLDINGS")
    elseif state.tab == "Writs" then
        return "Writs:" .. (state.eventCat or "WRITS")
    elseif state.tab == "Hot" then
        if state.hotFilter == "SHOCKS" or state.hotFilter == "TURNOVER" or state.hotFilter == "RAIDDAYS" then
            return "Hot:" .. state.hotFilter
        end
        return "Hot"
    end
    return state.tab or "Arb"
end

local function isListHovered()
    return ui.listFrame ~= nil and ui.listFrame:IsShown() and ui.listFrame:IsMouseOver() == true
end

local function defaultSortAscForCol(tabKey, colIdx)
    if colIdx == 1 then
        return true
    end
    if colIdx == 2 and (tabKey == "Arb" or tabKey == "Hot" or tabKey == "Writs" or tabKey == "Search") then
        return true
    end
    if tabKey == "Profs" then
        if state.profView == "ALL8" and colIdx == 4 then
            return true
        end
    end
    if tabKey == "Writs" and (colIdx == 3 or colIdx == 4) then
        return true
    end
    if tabKey == "Shopping" and colIdx == 4 then
        return true
    end
    return false
end

local function stripWoWCodes(str)
    if type(str) ~= "string" then
        return ""
    end
    local s = string.gsub(str, "|c%x%x%x%x%x%x%x%x", "")
    s = string.gsub(s, "|r", "")
    return string.lower(s)
end

local sortScratch = {}
local sortFallbackCache = {}
local sortCol1Cache = {}
local activeSortCol = nil
local activeSortAsc = false
local activeSortViewKey = nil

local function getFallbackSortVal(row)
    local cached = sortFallbackCache[row]
    if cached ~= nil then
        return cached
    end
    local v = stripWoWCodes(row["col" .. activeSortCol] or "")
    sortFallbackCache[row] = v
    return v
end

local function getCol1SortVal(row)
    local cached = sortCol1Cache[row]
    if cached ~= nil then
        return cached
    end
    local v = stripWoWCodes(row.col1 or "")
    sortCol1Cache[row] = v
    return v
end

local function compareRows(a, b)
    local va = a.sortVals and a.sortVals[activeSortCol]
    local vb = b.sortVals and b.sortVals[activeSortCol]
    if va == nil then
        va = getFallbackSortVal(a)
    end
    if vb == nil then
        vb = getFallbackSortVal(b)
    end
    if type(va) == type(vb) then
        if va ~= vb then
            if activeSortAsc then
                return va < vb
            else
                return va > vb
            end
        end
    else
        local sa, sb = tostring(va), tostring(vb)
        if sa ~= sb then
            if activeSortAsc then
                return sa < sb
            else
                return sa > sb
            end
        end
    end
    if activeSortViewKey == "Arb" and activeSortCol == 2 then
        local pa = (a.sortVals and a.sortVals[4]) or 0
        local pb = (b.sortVals and b.sortVals[4]) or 0
        if pa ~= pb then
            return pa > pb
        end
    end
    return getCol1SortVal(a) < getCol1SortVal(b)
end

local function sortSlice(slice)
    if #slice <= 1 then
        return
    end
    for k in pairs(sortFallbackCache) do sortFallbackCache[k] = nil end
    for k in pairs(sortCol1Cache) do sortCol1Cache[k] = nil end
    table.sort(slice, compareRows)
    for k in pairs(sortFallbackCache) do sortFallbackCache[k] = nil end
    for k in pairs(sortCol1Cache) do sortCol1Cache[k] = nil end
end

local function applyActiveSort(rows)
    if not rows or #rows <= 1 then
        return rows
    end
    local viewKey = getCurrentViewKey()
    local s = state.sortBy and state.sortBy[viewKey]
    if not s or not s.col then
        return rows
    end

    activeSortCol = s.col
    activeSortAsc = s.asc
    activeSortViewKey = viewKey

    local hasHeaders = false
    for i = 1, #rows do
        if rows[i] and rows[i].isHeader then
            hasHeaders = true
            break
        end
    end

    for i = #sortScratch, 1, -1 do
        sortScratch[i] = nil
    end

    if not hasHeaders then
        for i = 1, #rows do
            sortScratch[i] = rows[i]
        end
        sortSlice(sortScratch)
        return sortScratch
    end

    local inGroup = false
    local groupBuf = {}
    for i = 1, #rows do
        local r = rows[i]
        if r and r.isHeader then
            if #groupBuf > 0 then
                sortSlice(groupBuf)
                for j = 1, #groupBuf do
                    sortScratch[#sortScratch + 1] = groupBuf[j]
                    groupBuf[j] = nil
                end
            end
            inGroup = true
            sortScratch[#sortScratch + 1] = r
        elseif inGroup then
            groupBuf[#groupBuf + 1] = r
        else
            sortScratch[#sortScratch + 1] = r
        end
    end
    if #groupBuf > 0 then
        sortSlice(groupBuf)
        for j = 1, #groupBuf do
            sortScratch[#sortScratch + 1] = groupBuf[j]
        end
    end
    return sortScratch
end

local function shortHousePlain(code)
    return (ns.HOUSE_SHORT and ns.HOUSE_SHORT[code]) or code
end

local function formatRouteNode(node)
    if ns.HOUSE_SHORT and ns.HOUSE_SHORT[node] then
        return (ns.FormatHouseShortColored and ns.FormatHouseShortColored(node)) or ns.HOUSE_SHORT[node]
    end
    if node == "Vend" or node == "V" then
        return "|cff26a69aV|r"
    end
    return "|cffc79c6e" .. tostring(node) .. "|r"
end

local function formatRouteTag(r)
    if r.isCraftVendor then
        return string.format("%s->V", r.profShort or "Crft")
    end
    local s = shortHousePlain(r.src)
    local d = shortHousePlain(r.dst)
    if r.isXfer then
        return string.format("%s->%s(x)", s, d)
    end
    return string.format("%s->%s", s, d)
end

local function formatRouteDisplay(r)
    local arr = (ns.FormatArrow and ns.FormatArrow(10)) or ">"
    if r.isCraftVendor then
        return formatRouteNode(r.profShort or "Crft") .. " " .. arr .. " |cff26a69aV|r"
    end
    local s = formatRouteNode(r.src)
    local d = formatRouteNode(r.dst)
    if r.isXfer then
        return s .. " " .. arr .. " " .. d .. "|cff8b949ex|r"
    end
    return s .. " " .. arr .. " " .. d
end

local function formatNetMoney(copper, isDim)
    copper = ns.SafeNumber(copper, 0)
    local col = isDim and "|cff8b949e" or ((copper >= 0) and "|cff26a69a" or "|cffff5c5c")
    return col .. ns.FormatMoneyShort(math.abs(copper), false) .. "|r"
end

local function formatNetProfitRoi(profit, roi, isDim, colorOverride)
    profit = ns.SafeNumber(profit, 0)
    local col = colorOverride or (isDim and "|cff8b949e" or ((profit > 0) and "|cff26a69a" or "|cffff5c5c"))
    return string.format("%s%s %s|r", col, ns.FormatMoneyShort(math.abs(profit), false), ns.FormatPctAbs(roi or 0))
end

local function clearPinnedArb()
    state.pinnedArb = nil
end

local function buildExpiredPinnedArbRow(pinned, house)
    local mode = (ns.DB and ns.DB.settings and ns.DB.settings.arbMode) or "single"
    local r = nil
    local col3, col4, col5, col6 = "--", "--", "--", "--"
    local isCross = (not pinned.isVendorFlip and not pinned.isCraftVendor and not pinned.isVendorToAH)

    if isCross then
        local sfx = pinned.itemSuffix
        local useSfx = (((sfx ~= nil and sfx ~= 0 and sfx ~= "") or (pinned.name and pinned.name ~= "")) and ns.DB and ns.DB.GetSuffixQuote)
        local srcQ = useSfx and ns.DB.GetSuffixQuote(pinned.itemID, pinned.src, sfx, pinned.name) or ns.DB.GetQuote(pinned.itemID, pinned.src)
        local dstQ = useSfx and ns.DB.GetSuffixQuote(pinned.itemID, pinned.dst, sfx, pinned.name) or ns.DB.GetQuote(pinned.itemID, pinned.dst)
        local hasSrc = (srcQ and srcQ.p and srcQ.p > 0 and (srcQ.q or 1) > 0)
        local hasDst = (dstQ and dstQ.p and dstQ.p > 0 and (dstQ.q or 1) > 0)

        if hasSrc and hasDst then
            r = ns.Pricing.ComputeRoute(pinned.src, pinned.dst, srcQ, dstQ, mode)
            r.itemID = pinned.itemID
            r.itemSuffix = sfx
            r.itemLink = srcQ.lnk or dstQ.lnk or pinned.itemLink
            r.itemLevel = srcQ.ilv or dstQ.ilv or pinned.itemLevel or 0
            r.name = pinned.name
            r.velTier = pinned.velTier or "LOW"
            r.velScore = pinned.velScore or 0
            r.isExpired = true
            col3 = ns.FormatMoneyShort(r.srcPrice, false)
            if r.profit <= 0 then
                r.expiredReason = "No longer profitable"
                col4 = formatNetMoney(r.profit, false)
                col5 = "|cffff5c5c" .. ns.FormatPctAbs(r.roi or 0) .. "|r"
                col6 = "|cffff5c5cLOSS|r"
            else
                r.expiredReason = "Filtered out (below threshold / stale / thin)"
                col4 = formatNetMoney(r.profit, true)
                col5 = "|cff8b949e" .. ns.FormatPctAbs(r.roi or 0) .. "|r"
                col6 = "|cff8b949eOFF|r"
            end
        else
            local srcP = hasSrc and srcQ.p or nil
            local dstP = hasDst and dstQ.p or nil
            local missingName = (not hasSrc) and (ns.HOUSE_NAME[pinned.src] or pinned.src) or (ns.HOUSE_NAME[pinned.dst] or pinned.dst)
            r = {
                itemID = pinned.itemID,
                itemSuffix = sfx,
                itemLink = (hasSrc and srcQ.lnk) or (hasDst and dstQ.lnk) or pinned.itemLink,
                itemLevel = (hasSrc and srcQ.ilv) or (hasDst and dstQ.ilv) or pinned.itemLevel or 0,
                name = pinned.name,
                src = pinned.src,
                dst = pinned.dst,
                srcPrice = srcP,
                dstPrice = dstP,
                srcQty = hasSrc and (srcQ.q or 0) or 0,
                dstQty = hasDst and (dstQ.q or 0) or 0,
                profit = nil,
                roi = nil,
                velTier = pinned.velTier or "LOW",
                velScore = pinned.velScore or 0,
                isExpired = true,
                isSoldOut = true,
                expiredReason = "No listing on " .. tostring(missingName),
                isXfer = (pinned.src ~= "BW" and pinned.dst ~= "BW"),
            }
            col3 = srcP and ns.FormatMoneyShort(srcP, false) or "|cffff5c5c--|r"
            col4 = "|cffff5c5cNo list|r"
            col5 = "|cffff5c5c--|r"
            col6 = "|cffff5c5cGONE|r"
        end
    elseif pinned.isVendorFlip then
        local srcQ = ns.DB.GetQuote(pinned.itemID, pinned.src)
        local vSell = (ns.Compat and ns.Compat.GetVendorSell and ns.Compat.GetVendorSell(pinned.itemID)) or (pinned.arb and pinned.arb.dstPrice) or 0
        local hasSrc = (srcQ and srcQ.p and srcQ.p > 0 and (srcQ.q or 1) > 0)
        if hasSrc and vSell > 0 then
            local profit = vSell - srcQ.p
            local roi = profit / srcQ.p
            r = {
                itemID = pinned.itemID,
                name = pinned.name,
                src = pinned.src,
                dst = "Vend",
                srcPrice = srcQ.p,
                dstPrice = vSell,
                srcQty = srcQ.q or 0,
                dstQty = srcQ.q or 0,
                profit = profit,
                roi = roi,
                velTier = "INST",
                velScore = 100,
                isVendorFlip = true,
                isExpired = true,
            }
            col3 = ns.FormatMoneyShort(srcQ.p, false)
            if profit <= 0 then
                r.expiredReason = "No longer profitable"
                col4 = formatNetMoney(profit, false)
                col5 = "|cffff5c5c" .. ns.FormatPctAbs(roi or 0) .. "|r"
                col6 = "|cffff5c5cLOSS|r"
            else
                r.expiredReason = "Filtered out (below threshold / stale)"
                col4 = formatNetMoney(profit, true)
                col5 = "|cff8b949e" .. ns.FormatPctAbs(roi or 0) .. "|r"
                col6 = "|cff8b949eOFF|r"
            end
        else
            r = {
                itemID = pinned.itemID,
                name = pinned.name,
                src = pinned.src,
                dst = "Vend",
                srcPrice = nil,
                dstPrice = (vSell > 0) and vSell or nil,
                srcQty = 0,
                dstQty = 0,
                profit = nil,
                roi = nil,
                velTier = "INST",
                velScore = 100,
                isVendorFlip = true,
                isExpired = true,
                isSoldOut = true,
                expiredReason = "No listing on " .. tostring(ns.HOUSE_NAME[pinned.src] or pinned.src),
            }
            col3 = "|cffff5c5c--|r"
            col4 = "|cffff5c5cNo list|r"
            col5 = "|cffff5c5c--|r"
            col6 = "|cffff5c5cGONE|r"
        end
    elseif pinned.isVendorToAH then
        local dstQ = ns.DB.GetQuote(pinned.itemID, pinned.dst)
        local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo(string.lower(pinned.name or ""), pinned.itemID) or nil
        local vCost = (vInfo and vInfo.price and vInfo.price > 0 and vInfo.price) or (pinned.arb and pinned.arb.srcPrice) or 0
        local hasDst = (dstQ and dstQ.p and dstQ.p > 0 and (dstQ.q == nil or dstQ.q > 0))
        if hasDst and vCost > 0 then
            local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[pinned.dst]) or 0.05
            local netSell = math.floor(dstQ.p * (1 - fee))
            local profit = netSell - vCost
            local roi = profit / vCost
            r = {
                itemID = pinned.itemID,
                name = pinned.name,
                src = "Vend",
                dst = pinned.dst,
                srcPrice = vCost,
                dstPrice = dstQ.p,
                srcQty = pinned.arb and pinned.arb.srcQty or 999,
                dstQty = dstQ.q or 0,
                netSell = netSell,
                profit = profit,
                roi = roi,
                velTier = pinned.velTier or "LOW",
                velScore = pinned.velScore or 0,
                isVendorToAH = true,
                isLimitedVendor = pinned.arb and pinned.arb.isLimitedVendor,
                isExpired = true,
            }
            col3 = ns.FormatMoneyShort(vCost, false)
            if profit <= 0 then
                r.expiredReason = "No longer profitable"
                col4 = formatNetMoney(profit, false)
                col5 = "|cffff5c5c" .. ns.FormatPctAbs(roi or 0) .. "|r"
                col6 = "|cffff5c5cLOSS|r"
            else
                r.expiredReason = "Filtered out (below threshold / stale / thin)"
                col4 = formatNetMoney(profit, true)
                col5 = "|cff8b949e" .. ns.FormatPctAbs(roi or 0) .. "|r"
                col6 = "|cff8b949eOFF|r"
            end
        else
            r = {
                itemID = pinned.itemID,
                name = pinned.name,
                src = "Vend",
                dst = pinned.dst,
                srcPrice = (vCost > 0) and vCost or nil,
                dstPrice = nil,
                srcQty = 999,
                dstQty = 0,
                profit = nil,
                roi = nil,
                velTier = pinned.velTier or "LOW",
                velScore = pinned.velScore or 0,
                isVendorToAH = true,
                isLimitedVendor = pinned.arb and pinned.arb.isLimitedVendor,
                isExpired = true,
                isSoldOut = true,
                expiredReason = "No listing on " .. tostring(ns.HOUSE_NAME[pinned.dst] or pinned.dst),
            }
            col3 = (vCost > 0) and ns.FormatMoneyShort(vCost, false) or "|cffff5c5c--|r"
            col4 = "|cffff5c5cNo list|r"
            col5 = "|cffff5c5c--|r"
            col6 = "|cffff5c5cGONE|r"
        end
    else
        local base = pinned.arb or {}
        r = {
            itemID = pinned.itemID,
            name = pinned.name,
            src = pinned.src or base.src or "Craft",
            dst = "Vend",
            srcPrice = base.srcPrice,
            dstPrice = base.dstPrice,
            srcQty = base.srcQty or 1,
            dstQty = base.dstQty or 1,
            profit = 0,
            roi = 0,
            velTier = "INST",
            velScore = 100,
            isCraftVendor = true,
            isExpired = true,
            expiredReason = "No longer profitable",
        }
        col3 = r.srcPrice and ns.FormatMoneyShort(r.srcPrice, false) or "--"
        col4 = "|cffff5c5cNo prof|r"
        col5 = "|cffff5c5c--|r"
        col6 = "|cffff5c5cLOSS|r"
    end

    return {
        itemID = pinned.itemID,
        itemLink = r.itemLink,
        itemSuffix = r.itemSuffix,
        itemLevel = r.itemLevel,
        rowKey = pinned.rowKey,
        col1 = "|cff8b949e" .. (pinned.name or "Item") .. "|r",
        col2 = "|cff8b949e" .. (pinned.routeTag or "") .. "|r",
        col3 = col3,
        col4 = col4,
        col5 = col5,
        col6 = col6,
        detailData = {
            kind = "ARB",
            arb = r,
            routeTag = pinned.routeTag,
            house = house,
        },
        sortVals = {
            string.lower(pinned.name or ""),
            pinned.routeTag or "",
            (r and r.srcPrice) or 0,
            (r and r.profit) or -999999999,
            (r and r.roi) or -999999999,
            0,
        },
        dim = true,
        isExpiredArb = true,
        srcHouse = isCross and pinned.src or nil,
        dstHouse = (isCross or pinned.isVendorToAH) and pinned.dst or nil,
        tooltipHouse = isCross and pinned.src or (pinned.isVendorToAH and pinned.dst or house),
        isVendorArb = (pinned.isVendorFlip or pinned.isCraftVendor) and true or false,
    }
end

local function buildArbRows()
    local viewHouse = getViewHouse()
    local house = ns.HouseDetect.GetActiveHouse()
    local rows = ns.Pricing.GetArbitrageList({
        arbFilter = state.arbFilter or "ALL",
        house = house,
        viewHouse = viewHouse,
        search = state.arbSearch,
    })
    lastRenderedArbRev = (ns.Pricing and ns.Pricing.GetArbRevision and ns.Pricing.GetArbRevision()) or -1
    local out = {}
    for i = 1, #rows do
        local r = rows[i]
        local isCross = (not r.isVendorFlip and not r.isCraftVendor and not r.isVendorToAH and r.src and r.dst and ns.HOUSE_NAME[r.dst])
        local routeTag = formatRouteTag(r)
        local routeDisp = formatRouteDisplay(r)
        local sfxKey = (r.itemSuffix and r.itemSuffix ~= 0) and (":" .. tostring(r.itemSuffix)) or ""
        local actCol, actSort
        if r.velTier == "INST" then
            actCol = "|cff00d4aaINST|r"
            actSort = 100
        elseif r.velTier == "HIGH" then
            actCol = "|cff26a69aHIGH|r"
            actSort = r.velScore or 70
        elseif r.velTier == "MED" then
            actCol = "|cfff0b90bMED|r"
            actSort = r.velScore or 40
        else
            actCol = "|cff8b949eLOW|r"
            actSort = r.velScore or 0
        end
        local profitColor = r.isStale and "|cff8b949e"
            or (r.isOutlier and "|cffff8800"
            or (r.isThin and "|cfff0b90b" or "|cff26a69a"))
        out[#out + 1] = {
            itemID = r.itemID,
            itemLink = r.itemLink,
            itemSuffix = r.itemSuffix,
            itemLevel = r.itemLevel,
            rowKey = "ARB:" .. tostring(r.itemID) .. sfxKey .. ":" .. tostring(routeTag),
            col1 = r.name or "Item",
            col2 = routeDisp,
            col3 = ns.FormatMoneyShort(r.srcPrice, false),
            col4 = string.format("%s%s|r", profitColor, ns.FormatMoneyShort(math.abs(r.profit or 0), false)),
            col5 = string.format("%s%s|r", profitColor, ns.FormatPctAbs(r.roi or 0)),
            col6 = actCol,
            detailData = {
                kind = "ARB",
                arb = r,
                routeTag = routeTag,
                house = house,
            },
            sortVals = {
                string.lower(r.name or ""),
                routeTag,
                r.srcPrice or 0,
                r.profit or 0,
                r.roi or 0,
                actSort,
            },
            dim = r.isStale,
            srcHouse = isCross and r.src or nil,
            dstHouse = (isCross or r.isVendorToAH) and r.dst or nil,
            tooltipHouse = isCross and r.src or (r.isVendorToAH and r.dst or house),
            isVendorArb = (r.isVendorFlip or r.isCraftVendor) and true or false,
        }
    end
    if state.pinnedArb then
        local foundIdx = nil
        for i = 1, #out do
            if out[i].rowKey == state.pinnedArb.rowKey then
                foundIdx = i
                break
            end
        end
        if foundIdx then
            state.pinnedArb.isExpired = false
            state.pinnedArb.arb = out[foundIdx].detailData.arb
        else
            local expRow = buildExpiredPinnedArbRow(state.pinnedArb, house)
            state.pinnedArb.isExpired = true
            state.pinnedArb.arb = expRow.detailData.arb
            out[#out + 1] = expRow
        end
    end
    return out
end

local function buildHotRows()
    local viewHouse = getViewHouse()
    local house = ns.HouseDetect.GetActiveHouse()
    local isBest = (viewHouse == "BEST")
    local out = {}
    local now = ns.GetNow()
    local qSearch = state.hotSearch ~= "" and string.lower(state.hotSearch) or nil

    if state.hotFilter == "MYQUEST" then
        local profShort = {
            Alchemy = "Alch", Blacksmithing = "BS", Engineering = "Eng",
            Leatherworking = "LW", Tailoring = "Tail", Enchanting = "Ench",
            Cooking = "Cook", ["First Aid"] = "FA",
        }
        local _, questList = ns.DemandCatalog.ScanActiveQuestItems(viewHouse)
        questList = questList or {}
        for i = 1, #questList do
            local e = questList[i]
            local match = true
            if qSearch then
                local hay = string.lower((e.name or "") .. " " .. (e.questTitle or ""))
                match = string.find(hay, qSearch, 1, true) ~= nil
            end
            if match then
                local q, usedHouse = nil, nil
                if e.itemID then
                    if isBest and ns.DB.GetBestQuote then
                        q, usedHouse = ns.DB.GetBestQuote(e.itemID, "BEST")
                    else
                        q = ns.DB.GetQuote(e.itemID, house) or ns.DB.GetQuote(e.itemID, "BW")
                        usedHouse = (ns.DB.GetQuote(e.itemID, house) and house) or "BW"
                    end
                end
                local vInfo = e.vendorInfo or (ns.VendorItems and ns.VendorItems.GetVendorInfo(string.lower(e.name or ""), e.itemID))
                local craftSrc = (e.itemID and ns.VendorItems and ns.VendorItems.FindCraftSource)
                    and ns.VendorItems.FindCraftSource(e.itemID, viewHouse) or nil
                local depGraph = e.depGraph or (e.itemID and ns.DemandCatalog.ResolveQuestItemGraph and ns.DemandCatalog.ResolveQuestItemGraph(e.itemID, e.questID, viewHouse)) or nil
                local owned = (e.itemID and ns.Inventory and ns.Inventory.GetTotalOwned(e.itemID)) or e.have or 0
                local ahPrice = q and q.p and q.p > 0 and q.p or nil
                local vendPrice = vInfo and vInfo.price and vInfo.price > 0 and vInfo.price or nil
                local craftPrice = craftSrc and craftSrc.craftCost and craftSrc.craftCost > 0 and craftSrc.craftCost or nil
                local useVendor = vendPrice and (not ahPrice or vendPrice <= ahPrice) and (not craftPrice or vendPrice <= craftPrice)
                local useCraft = (not useVendor) and craftPrice and (not ahPrice or craftPrice < ahPrice)

                local combineEst = 0
                local hasCombine = (depGraph and depGraph.nodes and #depGraph.nodes > 0 and (depGraph.kind == "SUBQUEST" or depGraph.kind == "SOURCE"))
                if hasCombine then
                    for d = 1, #depGraph.nodes do
                        local nd = depGraph.nodes[d]
                        local np = nd.ahPrice or nd.vendPrice
                        if np and np > 0 then
                            combineEst = combineEst + (np * (nd.qty or 1))
                        end
                    end
                end

                local bestPrice = useVendor and vendPrice or (useCraft and craftPrice or (ahPrice or craftPrice or vendPrice or combineEst or 0))
                local col3 = "--"
                if useVendor then
                    col3 = "|cff26a69aV:" .. ns.FormatMoneyShort(vendPrice, false) .. "|r"
                elseif useCraft then
                    col3 = "|cff55e0c6C:" .. ns.FormatMoneyShort(craftPrice, false) .. "|r"
                elseif ahPrice then
                    col3 = ns.FormatMoneyShort(ahPrice, true) .. (isBest and formatHouseTag(usedHouse) or "")
                elseif hasCombine then
                    col3 = (combineEst > 0) and ("|cffc89bff~" .. ns.FormatMoneyShort(combineEst, false) .. "|r") or "|cffc89bffSub-Q|r"
                end

                local cTag = craftSrc and (profShort[craftSrc.prof or ""] or string.sub(craftSrc.prof or "Craft", 1, 4)) or nil
                local col4 = "Farm/Drop"
                if useVendor then
                    if ahPrice then
                        col4 = vInfo.limited and "Vend*/AH" or "Vend/AH"
                    else
                        col4 = vInfo.limited and "Vendor*" or "Vendor"
                    end
                elseif craftSrc and ahPrice then
                    col4 = "AH/" .. cTag .. (craftSrc.crafter and craftSrc.crafter.ready and "*" or "")
                elseif craftSrc then
                    if craftSrc.crafter and craftSrc.crafter.ready then
                        col4 = cTag .. "(Ready)"
                    else
                        col4 = "Craft:" .. cTag
                    end
                elseif hasCombine then
                    col4 = string.format("|cffc89bffCombine(%d)|r", #depGraph.nodes)
                elseif ahPrice then
                    col4 = "AH (" .. tostring(q.q or 0) .. ")"
                end

                local col5 = "--"
                if owned > 0 then
                    col5 = "Own:" .. tostring(owned)
                elseif e.itemID and q then
                    local _, actTier = ns.Pricing.ComputeVelocity(e.itemID, usedHouse or house)
                    col5 = actTier
                elseif e.questLevel and e.questLevel > 0 then
                    col5 = "Lv" .. tostring(e.questLevel)
                end

                local remaining = math.max(0, (e.need or 1) - (e.have or 0))
                local pricedScore = (bestPrice > 0 or craftSrc or hasCombine) and 100 or 0
                out[#out + 1] = {
                    itemID = e.itemID,
                    rowKey = "MYQUEST:" .. tostring(e.questID or 0) .. ":" .. tostring(e.itemID or e.name),
                    col1 = e.name or "Unknown",
                    col2 = string.format("Q:%d/%d", e.have or 0, e.need or 1),
                    col3 = col3,
                    col4 = col4,
                    col5 = col5,
                    detailData = {
                        kind = "MYQUEST",
                        entry = e,
                        q = q,
                        vInfo = vInfo,
                        craftSrc = craftSrc,
                        depGraph = depGraph,
                        combineEst = combineEst,
                        owned = owned,
                        remaining = remaining,
                        house = usedHouse or house,
                    },
                    sortVals = {
                        string.lower(e.name or ""),
                        remaining,
                        bestPrice,
                        q and q.q or 0,
                        owned,
                    },
                    sortKey = pricedScore + remaining,
                    dim = q and not useVendor and not useCraft and not hasCombine and ((now - (q.t or 0)) > (ns.DB.settings.maxAgeSec or 21600)) or false,
                    questRowInfo = {
                        questTitle = e.questTitle,
                        have = e.have or 0,
                        need = e.need or 1,
                        remaining = remaining,
                        craftSrc = craftSrc,
                        vInfo = vInfo,
                        ahPrice = ahPrice,
                        owned = owned,
                    },
                }
            end
        end
        table.sort(out, function(a, b)
            if a.sortKey ~= b.sortKey then
                return a.sortKey > b.sortKey
            end
            return a.col1 < b.col1
        end)
        return out
    elseif state.hotFilter == "SHOCKS" then
        local seen = {}
        local ids = ns.DB.GetAllKnownItemIDs and ns.DB.GetAllKnownItemIDs() or ns.DemandCatalog.GetAllItemIDs()
        for i = 1, #ids do
            local id = ids[i]
            if not seen[id] then
                seen[id] = true
                local name = ns.Compat.GetItemName(id)
                local match = true
                if qSearch then
                    match = string.find(string.lower(name or ""), qSearch, 1, true) ~= nil
                end
                if match and ns.DB.GetItemAnalytics then
                    local an = ns.DB.GetItemAnalytics(id, isBest and "BEST" or house)
                    if an and an.avgListed7d and an.avgListed7d >= 5 and (an.supplyChangePct or 0) <= -5 then
                        local sup = an.supplyChangePct or 0
                        local prc = an.priceVs7dPct or 0
                        local supCol = (sup <= -25) and "|cffff5c5c" or "|cffffa94d"
                        local prcCol = (prc >= 10) and "|cff26a69a" or ((prc <= -5) and "|cffff5c5c" or "|cffcfd6e3")
                        out[#out + 1] = {
                            itemID = id,
                            col1 = name,
                            col2 = tostring(an.avgListed7d),
                            col3 = tostring(an.listedNow),
                            col4 = string.format("%s%+.1f%%|r", supCol, sup),
                            col5 = string.format("%s%+.1f%%|r", prcCol, prc),
                            sortVals = {
                                string.lower(name or ""),
                                an.avgListed7d,
                                an.listedNow,
                                sup,
                                prc,
                            },
                            sortKey = -sup,
                            tooltipHouse = an.house,
                        }
                    end
                end
            end
        end
        table.sort(out, function(a, b)
            if a.sortKey ~= b.sortKey then
                return a.sortKey > b.sortKey
            end
            return a.col1 < b.col1
        end)
        return out
    elseif state.hotFilter == "TURNOVER" then
        local seen = {}
        local ids = ns.DB.GetAllKnownItemIDs and ns.DB.GetAllKnownItemIDs() or ns.DemandCatalog.GetAllItemIDs()
        for i = 1, #ids do
            local id = ids[i]
            if not seen[id] then
                seen[id] = true
                local name = ns.Compat.GetItemName(id)
                local match = true
                if qSearch then
                    match = string.find(string.lower(name or ""), qSearch, 1, true) ~= nil
                end
                if match and ns.DB.GetItemAnalytics then
                    local an = ns.DB.GetItemAnalytics(id, isBest and "BEST" or house)
                    if an and an.sold7d and an.sold7d > 0 then
                        local st = an.sellThroughPct or 0
                        local stCol = (st >= 90) and "|cff26a69a" or ((st >= 70) and "|cffffd100" or "|cffcfd6e3")
                        local confStr = an.confidence or "EST"
                        local confCol = (confStr == "HIGH") and "|cff26a69a" or ((confStr == "MED") and "|cffffd100" or "|cff8b949e")
                        out[#out + 1] = {
                            itemID = id,
                            col1 = name,
                            col2 = tostring(an.sold7d),
                            col3 = string.format("%s%.1f%%|r", stCol, st),
                            col4 = (an.goldFlow7d > 0) and ns.FormatMoneyShort(an.goldFlow7d, true) or "--",
                            col5 = confCol .. confStr .. "|r",
                            sortVals = {
                                string.lower(name or ""),
                                an.sold7d,
                                st,
                                an.goldFlow7d or 0,
                                (confStr == "HIGH") and 3 or ((confStr == "MED") and 2 or 1),
                            },
                            sortKey = st * 1000000 + (an.goldFlow7d or 0),
                            tooltipHouse = an.house,
                        }
                    end
                end
            end
        end
        table.sort(out, function(a, b)
            if a.sortKey ~= b.sortKey then
                return a.sortKey > b.sortKey
            end
            return a.col1 < b.col1
        end)
        return out
    elseif state.hotFilter == "RAIDDAYS" then
        local DAY_SHORT = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
        local DAY_FULL  = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
        local todayWday = 4
        if date then
            local okD, dt = pcall(date, "!*t", now)
            if okD and dt and dt.wday and dt.wday >= 1 and dt.wday <= 7 then
                todayWday = dt.wday
            end
        end
        local pulse = ns.DB.GetMarketPulseSummary and ns.DB.GetMarketPulseSummary(isBest and "BEST" or house) or nil
        local dowList = (pulse and pulse.dow) or {}
        for i = 1, #dowList do
            local r = dowList[i]
            local match = true
            if qSearch then
                match = string.find(string.lower(r.cat or ""), qSearch, 1, true) ~= nil
            end
            if match then
                local bIdx = r.buy or 1
                local sIdx = r.sell or 1
                local bPct = (r.days and r.days[bIdx]) or 0
                local sPct = (r.days and r.days[sIdx]) or 0
                local tPct = (r.days and r.days[todayWday]) or 0
                local tCol = (tPct >= 5) and "|cff26a69a" or ((tPct <= -5) and "|cffff5c5c" or "|cffcfd6e3")
                out[#out + 1] = {
                    rowKey = "DOW:" .. tostring(r.cat or i),
                    col1 = r.cat or "Consumables",
                    col2 = "|cff26a69a" .. (DAY_SHORT[bIdx] or "?") .. "|r",
                    col3 = "|cffffd100" .. (DAY_SHORT[sIdx] or "?") .. "|r",
                    col4 = string.format("%.1f%%", r.swing or 0),
                    col5 = string.format("%s%+.1f%%|r", tCol, tPct),
                    sortVals = {
                        string.lower(r.cat or ""),
                        bIdx,
                        sIdx,
                        r.swing or 0,
                        tPct,
                    },
                    sortKey = ((r.cat == "All Consumables") and 100000 or 0) + (r.swing or 0),
                    detailData = {
                        kind = "RAIDDAY",
                        cat = r.cat or "Consumables",
                        days = r.days or {},
                        dayNames = DAY_FULL,
                        dayShort = DAY_SHORT,
                        buyIdx = bIdx,
                        sellIdx = sIdx,
                        buyDayName = DAY_FULL[bIdx] or "?",
                        sellDayName = DAY_FULL[sIdx] or "?",
                        buyPct = bPct,
                        sellPct = sPct,
                        todayIdx = todayWday,
                        swing = r.swing or 0,
                        goldFlow7d = pulse and pulse.goldFlow7d or 0,
                        unitsSold7d = pulse and pulse.unitsSold7d or 0,
                        listedValue = pulse and pulse.listedValue or 0,
                        shockCount = pulse and pulse.shockCount or 0,
                    },
                }
            end
        end
        table.sort(out, function(a, b)
            if a.sortKey ~= b.sortKey then
                return a.sortKey > b.sortKey
            end
            return a.col1 < b.col1
        end)
        return out
    end

    local ids = ns.DemandCatalog.GetAllItemIDs()

    for i = 1, #ids do
        local id = ids[i]
        local meta = ns.DemandCatalog.GetItemMeta(id)
        local match = true
        if state.hotFilter == "RAID" then
            match = (meta.cat == "RAID")
        elseif state.hotFilter == "QUEST" then
            match = (meta.cat == "QUEST")
        elseif state.hotFilter == "LEVEL" then
            match = (meta.cat == "LEVEL" or meta.cat == "DUNGEON")
        end

        if match and qSearch then
            match = string.find(string.lower(meta.name or ""), qSearch, 1, true) ~= nil
        end

        if match then
            local q, usedHouse = nil, nil
            if isBest and ns.DB.GetBestQuote then
                q, usedHouse = ns.DB.GetBestQuote(id, "BEST")
            else
                q = ns.DB.GetQuote(id, house)
                usedHouse = q and house or nil
            end
            local velScore, velTier = ns.Pricing.ComputeVelocity(id, usedHouse or house)
            local tag = meta.cat
            if meta.cat == "QUEST" and meta.zone then
                tag = meta.zone
            end
            local priceCol = "--"
            if q and q.p then
                priceCol = ns.FormatMoneyShort(q.p, true) .. (isBest and formatHouseTag(usedHouse) or "")
            end
            out[#out + 1] = {
                itemID = id,
                col1 = meta.name,
                col2 = tag,
                col3 = priceCol,
                col4 = q and ("Qty " .. tostring(q.q or 0)) or "--",
                col5 = velTier,
                sortVals = {
                    string.lower(meta.name or ""),
                    string.lower(tag or ""),
                    q and q.p or 0,
                    q and q.q or 0,
                    velScore or 0,
                },
                sortKey = velScore,
                dim = q and ((now - (q.t or 0)) > (ns.DB.settings.maxAgeSec or 21600)) or false,
            }
        end
    end

    table.sort(out, function(a, b)
        if a.sortKey ~= b.sortKey then
            return a.sortKey > b.sortKey
        end
        return a.col1 < b.col1
    end)
    return out
end

local WRIT_TIER_SHORT = {
    Journeyman = "Jrn",
    Expert = "Exp",
    Artisan = "Art",
}

local function buildWritsRows()
    local viewHouse = getViewHouse()
    local house = ns.HouseDetect.GetActiveHouse()
    local isBest = (viewHouse == "BEST")
    local cat = state.eventCat or "WRITS"
    local isSeasonal = (cat == "FISHING" or cat == "WINTER")
    local isCrates = (cat == "CRATES")
    local costMode = state.writCostMode or "MARKET"
    local isNetMode = (costMode ~= "MARKET")
    local list = (ns.WritsData.EvaluateEvents and ns.WritsData.EvaluateEvents(cat, state.writTier or "ALL", viewHouse, state.writSearch, costMode))
        or ns.WritsData.EvaluateWrits(state.writTier or "ALL", viewHouse, state.writSearch, costMode)
    local totalCatalog, fromQDB = 0, false
    if ns.WritsData.GetCategorySourceInfo then
        totalCatalog, fromQDB = ns.WritsData.GetCategorySourceInfo(cat)
    elseif ns.WritsData.GetSourceInfo then
        totalCatalog, fromQDB = ns.WritsData.GetSourceInfo()
    else
        totalCatalog = #list
    end
    local out = {}
    local readyCount = 0
    local swapCount = 0
    local doneCount = 0
    local cheapest = nil
    for i = 1, #list do
        local e = list[i]
        local w = e.writ
        if e.completedToday then
            doneCount = doneCount + 1
        else
            if e.ready then
                readyCount = readyCount + 1
            end
            if e.shouldSellSwap then
                swapCount = swapCount + 1
            end
            if isCrates then
                if e.hasBundles and e.copperPerFavor and (not cheapest or not cheapest.copperPerFavor or e.copperPerFavor < cheapest.copperPerFavor) then
                    cheapest = e
                elseif not cheapest and e.copperPerFavor then
                    cheapest = e
                end
            elseif e.copperPerRep and (not cheapest or e.copperPerRep < cheapest.copperPerRep) then
                cheapest = e
            elseif not cheapest and e.bestCost then
                cheapest = e
            end
        end

        local col2 = "|cff8b949e--|r"
        if isSeasonal then
            local grp = w.tier or "Event"
            local grpCol = "|cff8b949e"
            if grp == "Lures" or grp == "Quests" then
                grpCol = "|cff55e0c6"
            elseif grp == "Recipes" or grp == "Pets" then
                grpCol = "|cfff0b90b"
            elseif grp == "Mobility" or grp == "Crafts" then
                grpCol = "|cff4da3ff"
            end
            col2 = grpCol .. grp .. "|r"
        elseif cat == "DMF" then
            local shortTier = string.gsub(w.tier or "Tier", "Tier ", "T")
            col2 = ((w.tickets or 0) > 0) and string.format("%s %dtix", shortTier, w.tickets) or "|cffbd8affDeck|r"
        elseif isCrates then
            if isNetMode and (e.writOwned or 0) > 0 then
                col2 = "|cff26a69aOwn|r"
            elseif e.writAhPrice and e.writAhPrice > 0 then
                col2 = ns.FormatMoneyShort(e.writAhPrice, true)
                    .. ((e.writOwned or 0) > 0 and "|cff26a69a*|r" or "")
                    .. (isBest and formatHouseTag(e.writHouse) or "")
            else
                col2 = "|cff8b949e--|r"
            end
        else
            col2 = (cat == "WRITS") and "|cff8b949eNo AH|r" or "|cff8b949e--|r"
            if isNetMode and (e.writOwned or 0) > 0 then
                col2 = "|cff26a69aOwn|r"
            elseif e.writAhPrice and e.writAhPrice > 0 then
                col2 = ns.FormatMoneyShort(e.writAhPrice, true)
                    .. ((e.writOwned or 0) > 0 and "|cff26a69a*|r" or "")
                    .. (isBest and formatHouseTag(e.writHouse) or "")
            elseif not e.writItemID then
                col2 = "|cff8b949e--|r"
            end
        end

        local itemCol = "--"
        if isCrates then
            if not e.hasBundles then
                itemCol = "|cff8b949e--|r"
            elseif isNetMode and (e.missingQty or 0) == 0 then
                itemCol = "|cff26a69aOwn|r"
            else
                local fillShown = isNetMode and e.itemCashCost or e.itemMarketCost
                if fillShown and fillShown > 0 then
                    local partTag = (isNetMode and (e.usedOwned or 0) > 0) and "|cff26a69a*|r" or ""
                    if e.bestMethod == "VEND" then
                        itemCol = "|cff26a69aV:" .. ns.FormatMoneyShort(fillShown, false) .. "|r" .. partTag
                    elseif e.bestMethod == "CRAFT" then
                        itemCol = "|cff55e0c6C:" .. ns.FormatMoneyShort(fillShown, false) .. "|r" .. partTag
                    else
                        itemCol = ns.FormatMoneyShort(fillShown, true) .. partTag .. (isBest and formatHouseTag(e.reqHouse) or "")
                    end
                end
            end
        elseif isSeasonal then
            local itemShown = isNetMode and e.itemCashCost or e.itemMarketCost
            if isNetMode and (e.missingQty or 0) == 0 then
                itemCol = "|cff26a69aOwn|r"
            elseif itemShown and itemShown > 0 then
                local unitP = math.floor(itemShown / math.max(1, e.reqQty or 1))
                if e.bestMethod == "VEND" then
                    itemCol = "|cff26a69aV:" .. ns.FormatMoneyShort(unitP, false) .. "|r"
                elseif e.bestMethod == "CRAFT" then
                    itemCol = "|cff55e0c6C:" .. ns.FormatMoneyShort(unitP, false) .. "|r"
                else
                    itemCol = ns.FormatMoneyShort(unitP, true) .. (isBest and formatHouseTag(e.reqHouse) or "")
                end
            end
        elseif isNetMode and (e.missingQty or 0) == 0 then
            itemCol = "|cff26a69aOwn|r"
        else
            local itemShown = isNetMode and e.itemCashCost or e.itemMarketCost
            if itemShown and itemShown > 0 then
                local partTag = (isNetMode and (e.usedOwned or 0) > 0) and "|cff26a69a*|r" or ""
                if e.bestMethod == "VEND" then
                    itemCol = "|cff26a69aV:" .. ns.FormatMoneyShort(itemShown, false) .. "|r" .. partTag
                elseif e.bestMethod == "CRAFT" then
                    itemCol = "|cff55e0c6C:" .. ns.FormatMoneyShort(itemShown, false) .. "|r" .. partTag
                else
                    itemCol = ns.FormatMoneyShort(itemShown, true) .. partTag .. (isBest and formatHouseTag(e.reqHouse) or "")
                end
            end
        end

        local col4 = "--"
        if isCrates then
            if e.hasBundles and e.copperPerFavor then
                col4 = ns.FormatMoneyShort(e.copperPerFavor, false)
            else
                col4 = "|cff8b949e--|r"
            end
        elseif isSeasonal then
            if e.bestCost and e.bestCost > 0 then
                local qtyTag = ((e.reqQty or 1) > 1) and ("x" .. tostring(e.reqQty) .. " ") or ""
                col4 = "|cff8b949e" .. qtyTag .. "|r" .. ns.FormatMoneyShort(e.bestCost, true)
            end
        elseif cat == "DMF" then
            if e.copperPerTicket then
                col4 = ns.FormatMoneyShort(e.copperPerTicket, false)
            elseif e.copperPerRep then
                col4 = "|cffbd8aff" .. ns.FormatMoneyShort(e.copperPerRep, false) .. "/r|r"
            else
                col4 = "|cff8b949e--|r"
            end
        elseif e.copperPerRep then
            col4 = ns.FormatMoneyShort(e.copperPerRep, false)
        elseif e.bestCost and e.bestCost > 0 then
            col4 = ns.FormatMoneyShort(e.bestCost, false) .. " Fav"
        end

        local verdict = e.bestMethod or "--"
        if isCrates then
            if e.ready then
                verdict = "|cff26a69aREADY|r"
            elseif (e.writOwned or 0) > 0 then
                verdict = string.format("Own:%d", e.writOwned or 0)
            else
                verdict = string.format("|cff00d4aa+%df|r", e.favor or 10)
            end
        elseif e.completedToday then
            verdict = (e.writOwned and e.writOwned > 0) and "|cff8b949eDone*|r" or "|cff8b949eDone|r"
        elseif e.shouldSellSwap then
            verdict = "|cfff0b90bSell +" .. ns.FormatMoneyShort(e.swapSavings or 0, false) .. "|r"
        elseif e.ready then
            verdict = "|cff26a69aREADY|r"
        elseif e.isOnQuest then
            verdict = "|cff4da3ffActive|r"
        elseif (e.writOwned or 0) > 0 or (e.ownedQty or 0) > 0 then
            if cat == "WRITS" then
                verdict = string.format("S:%d I:%d/%d", e.writOwned or 0, e.ownedQty or 0, e.reqQty or 1)
            else
                verdict = string.format("Own:%d/%d", e.ownedQty or 0, e.reqQty or 1)
            end
        elseif isSeasonal then
            if e.bestMethod == "VEND" then
                verdict = "|cff26a69aVend|r"
            elseif e.bestMethod == "CRAFT" then
                verdict = "|cff55e0c6Craft|r"
            elseif e.bestMethod == "BUY" then
                verdict = "|cff4da3ffAH|r"
            end
        end

        local dispName = w.shortName or w.name or "Event"
        local rowDisp = (isCrates and e.isCrafted) and ("|cff1eff00" .. dispName .. "|r") or dispName
        out[#out + 1] = {
            itemID = isCrates and (e.writItemID or e.itemID) or e.itemID,
            rowKey = "WRIT:" .. tostring(w.id or i),
            dim = (e.completedToday == true),
            col1 = rowDisp,
            col2 = col2,
            col3 = itemCol,
            col4 = col4,
            col5 = verdict,
            detailData = {
                kind = "WRIT",
                writEval = e,
                house = house,
            },
            sortVals = {
                string.lower(dispName),
                isSeasonal and string.lower(w.tier or "Event")
                    or ((cat == "DMF") and ((w.tickets or 0) > 0 and w.tickets or 99) or (isNetMode and (e.writCashCost or 999999999) or (e.writMarketCost or 999999999))),
                isNetMode and (e.itemCashCost or 999999999) or (e.itemMarketCost or 999999999),
                isCrates and (e.copperPerFavor or (e.bestCost and (100000000 + e.bestCost) or 999999999))
                    or (cat == "DMF" and (e.copperPerTicket or (e.copperPerRep and (100000000 + e.copperPerRep) or 999999999))
                    or (isSeasonal and (e.bestCost or 999999999) or (e.copperPerRep or (e.bestCost and (100000000 + e.bestCost) or 999999999)))),
                isCrates and (e.ready and 2000000 or ((e.writOwned or 0) > 0 and (1000000 + (e.favor or 0)) or (e.favor or 0)))
                    or (e.completedToday and -1 or (e.shouldSellSwap and 2000000 or (e.ready and 1000000 or (e.ownedQty or 0)))),
            },
        }
    end
    if ui.writsSummary then
        local catLabel = (cat == "DMF") and "Darkmoon"
            or ((cat == "CRATES") and "Crates"
            or ((cat == "FISHING") and "Fishing"
            or ((cat == "WINTER") and "Winter Veil" or "Writs")))
        local modeTxt = isNetMode and "Net Cash" or "Market"
        local cheapTxt = "--"
        if cheapest then
            local valTxt
            if isCrates and cheapest.copperPerFavor then
                valTxt = ns.FormatMoneyShort(cheapest.copperPerFavor, false) .. "/fav" .. (cheapest.hasBundles and "" or "*")
            elseif cat == "DMF" and cheapest.copperPerTicket then
                valTxt = ns.FormatMoneyShort(cheapest.copperPerTicket, false) .. "/tix"
            elseif cheapest.copperPerRep then
                valTxt = ns.FormatMoneyShort(cheapest.copperPerRep, false) .. "/rep"
            elseif cheapest.bestCost then
                valTxt = ns.FormatMoneyShort(cheapest.bestCost, false)
            else
                valTxt = "--"
            end
            cheapTxt = string.format("%s (%s)", cheapest.writ.shortName or cheapest.writ.name or "", valTxt)
        end
        local swapBit = (cat == "WRITS" and swapCount > 0) and string.format("  •  |cfff0b90bSwap: %d|r", swapCount) or ""
        local doneBit = (doneCount > 0) and string.format("  •  Done:%d", doneCount) or ""
        local srcTag = fromQDB and "QDB" or catLabel
        local predBit = (ns.WritsData and ns.WritsData.IsPredictedCategory and ns.WritsData.IsPredictedCategory(cat))
            and "|cfff0b90b[Prediction]|r  " or ""
        ui.writsSummary:SetText(string.format(
            "%s%d/%d %s (%s)  •  Ready:%d%s%s  •  Best: %s",
            predBit, #out, totalCatalog, srcTag, modeTxt, readyCount, swapBit, doneBit, cheapTxt
        ))
    end
    return out
end

local function getBoostOverrideKey()
    local charKey = (ns.DB and ns.DB.GetCharKey and ns.DB.GetCharKey()) or "char"
    return tostring(charKey) .. ":" .. tostring(state.boostClass or "WARRIOR")
end

local function getBoostOverrides(create)
    if not (ns.DB and ns.DB.settings) then
        return nil
    end
    if not ns.DB.settings.boostSlotOverrides then
        if not create then
            return nil
        end
        ns.DB.settings.boostSlotOverrides = {}
    end
    local key = getBoostOverrideKey()
    if create and not ns.DB.settings.boostSlotOverrides[key] then
        ns.DB.settings.boostSlotOverrides[key] = {}
    end
    return ns.DB.settings.boostSlotOverrides[key]
end

local function hasBoostOverrides()
    local ov = getBoostOverrides(false)
    return ov ~= nil and next(ov) ~= nil
end

local BOOST_GROUP_ORDER = {
    "Weapon Buffs",
    "Elixirs & Scrolls",
    "Food, Alcohol & Flasks",
    "Potions & Utility",
    "Other",
}

local BOOST_SLOT_GROUP = {
    WEAPON_BLADE = 1, WEAPON_BLUNT = 1, WEAPON_OIL_DPS = 1, WEAPON_OIL_HEAL = 1, WEAPON_SCOPE = 1,
    ELIXIR_STR = 2, ELIXIR_AGI = 2, ELIXIR_AP = 2, ELIXIR_SPI = 2, ELIXIR_SAGES = 2,
    ELIXIR_REGEN = 2, ELIXIR_DEF = 2, ELIXIR_HP = 2, SCROLL_STA = 2,
    ELIXIR_SPELL_ARC = 2, ELIXIR_SPELL_FIRE = 2, ELIXIR_SPELL_FROST = 2, ELIXIR_SPELL_SHADOW = 2,
    ELIXIR_INT = 2, ELIXIR_MANA = 2,
    FOOD_MELEE = 3, FOOD_AGI = 3, FOOD_CASTER = 3, ALCOHOL = 3, ALCOHOL_SPI = 3,
    FLASK_TANK = 3, FLASK_CASTER = 3, FLASK_HEAL = 3,
    ENGI_BOMB = 4, ENGI_SAPPER = 4, PVP_ACTION = 4, RAGE_POT = 4, HEAL_POT = 4, MANA_POT = 4,
}

local function stripBoostDuration(eff)
    if type(eff) ~= "string" then
        return ""
    end
    return (string.gsub(eff, "%s*%([^%)]*[mh]%)$", ""))
end

local function buildBoostRowEntry(r, i, house, isBest, isAllView)
    local t = r.tier
    local canCraftReady = (r.craftCost and r.craftCost > 0 and r.crafter and r.crafter.ready) == true
    local canCraftCheaper = canCraftReady and (not r.ahPrice or r.ahPrice <= 0 or r.craftCost < r.ahPrice)
    local ahTxt = "|cff8b949e--|r"
    if r.ahPrice and r.ahPrice > 0 then
        local baseAh = ns.FormatMoneyShort(r.ahPrice, true) .. (isBest and formatHouseTag(r.ahHouse) or "")
        ahTxt = canCraftCheaper and ("|cff8b949e" .. baseAh .. "|r") or ("|cffffffff" .. baseAh .. "|r")
    end
    local craftTxt = "|cff8b949e--|r"
    if r.craftCost and r.craftCost > 0 then
        if canCraftCheaper then
            craftTxt = "|cff26a69a" .. ns.FormatMoneyShort(r.craftCost, false) .. "|r"
        elseif canCraftReady then
            craftTxt = "|cffc9d1d9" .. ns.FormatMoneyShort(r.craftCost, false) .. "|r"
        else
            craftTxt = "|cff8b949e" .. ns.FormatMoneyShort(r.craftCost, false) .. "|r"
        end
    end

    local reqLv = r.effectiveReqLv or t.reqLv or 1
    local verdict = "|cff8b949e--|r"
    if r.isLocked then
        verdict = string.format("|cffffd100Lv %d|r", reqLv)
    elseif r.owned and r.owned > 0 then
        verdict = string.format("|cff00d4aaOwn %d|r", r.owned)
    elseif canCraftCheaper then
        verdict = "|cff26a69aCraft|r"
    elseif r.ahPrice and r.ahPrice > 0 then
        verdict = "|cff4da3ffBuy|r"
    elseif t.prof and r.crafter and not r.crafter.ready then
        verdict = string.format("|cfff0b90b+%d %s|r", r.crafter.gap or 0, string.sub(t.prof, 1, 3))
    end

    local namePrefix = ""
    if isAllView then
        namePrefix = string.format("|cff8b949eL%d|r ", reqLv)
    elseif r.handKey == "MH" then
        namePrefix = "|cff8b949e[MH]|r "
    elseif r.handKey == "OH" then
        namePrefix = "|cff8b949e[OH]|r "
    end

    local statusSuffix = ""
    if not isAllView and r.isLocked then
        statusSuffix = string.format(" |cffffd100(Lv %d)|r", reqLv)
    elseif r.owned and r.owned > 0 then
        statusSuffix = string.format(" |cff00d4aa(%d)|r", r.owned)
    end

    return {
        itemID = t.id,
        rowKey = "BOOST:" .. tostring(r.slotKey or i) .. ":" .. tostring(r.handKey or "") .. ":" .. tostring(t.id or i),
        dim = (r.isLocked == true or r.isPast == true),
        detailData = {
            kind = "BOOST",
            boost = r,
            verdictText = verdict,
            house = house,
        },
        boostInfo = {
            slotLabel = r.slotLabel,
            handKey = r.handKey,
            qtyMult = r.qtyMult,
            reqProf = r.reqProf,
            equippedItem = r.equippedItem,
            effect = t.effect,
            reqLv = reqLv,
            nextReqLv = r.nextEffectiveReqLv or (r.nextTier and r.nextTier.reqLv) or 1,
            stackNote = r.stackNote,
            classNote = r.classNote,
            nextTier = r.nextTier,
            nextAhPrice = r.nextAhPrice,
            nextCraftCost = r.nextCraftCost,
            prof = t.prof,
            reqSkill = t.reqSkill,
            crafter = r.crafter,
            matsDetail = r.matsDetail,
            ahPrice = r.ahPrice,
            craftCost = r.craftCost,
            owned = r.owned,
            isLocked = r.isLocked,
            verdictText = verdict,
        },
        col1 = namePrefix .. (t.name or "") .. statusSuffix,
        col2 = stripBoostDuration(t.effect or ""),
        col3 = ahTxt,
        col4 = craftTxt,
        col5 = "",
        sortVals = {
            r.slotOrder or i,
            reqLv,
            r.ahPrice or 0,
            r.craftCost or 0,
            0,
        },
    }
end

local function buildBoostsRows()
    if not ns.BoostsData or not ns.BoostsData.Evaluate then
        return {}
    end
    local viewHouse = getViewHouse()
    local house = ns.HouseDetect.GetActiveHouse()
    local isBest = (viewHouse == "BEST")
    local cls = state.boostClass or (UnitClass and select(2, UnitClass("player"))) or "WARRIOR"
    local lv = state.boostLevel or (UnitLevel and UnitLevel("player")) or 60
    local overrides = getBoostOverrides(false)
    local rows, sum = ns.BoostsData.Evaluate(cls, state.boostRoleIdx, lv, viewHouse, state.boostView, overrides)
    state.boostActiveSlots = (sum and sum.activeSlotKeys) or {}
    state.boostDefaultSlots = (sum and sum.defaultSlotKeys) or {}
    if ui.boostSlotsBtn then
        local custom = hasBoostOverrides()
        ui.boostSlotsBtn:SetText(custom and "Slots*" or "Slots")
        ui.boostSlotsBtn:SetActive(custom, ns.Theme.C.gold)
    end
    if ui.refreshBoostSlotsMenu then
        ui.refreshBoostSlotsMenu()
    end

    if ui.boostsSummary and sum then
        local clsLabel = (ns.BoostsData.CLASS_LABELS and ns.BoostsData.CLASS_LABELS[sum.classFile]) or sum.classFile
        ui.boostsSummary:SetText(string.format(
            "Stack Kit (%s Lv%d): Buy %s | Smart Craft %s | %d stacking slots",
            clsLabel,
            sum.level or lv,
            ns.FormatMoneyShort(sum.totalBuy or 0, true),
            ns.FormatMoneyShort(sum.totalSmart or 0, true),
            sum.activeSlots or 0
        ))
    end

    local isAllView = (state.boostView == "ALL")
    local out = {}
    if isAllView then
        local curKey, curRows, curLabel = nil, {}, nil
        local function flushSlotGroup()
            if curKey and #curRows > 0 then
                out[#out + 1] = {
                    isHeader = true,
                    rowKey = "BOOST_SLOT_HDR:" .. curKey,
                    col1 = "|cffffd100" .. (curLabel or "Slot") .. "|r",
                    col2 = "",
                    col3 = "",
                    col4 = string.format("|cff8b949e%d tiers|r", #curRows),
                    col5 = "",
                }
                for j = 1, #curRows do
                    out[#out + 1] = curRows[j]
                end
            end
        end
        for i = 1, #rows do
            local r = rows[i]
            local sKey = tostring(r.slotKey or i) .. ":" .. tostring(r.handKey or "")
            if sKey ~= curKey then
                flushSlotGroup()
                curKey = sKey
                curLabel = r.slotLabel
                curRows = {}
            end
            curRows[#curRows + 1] = buildBoostRowEntry(r, i, house, isBest, true)
        end
        flushSlotGroup()
        return out
    end

    local buckets = { {}, {}, {}, {}, {} }
    for i = 1, #rows do
        local r = rows[i]
        local gIdx = BOOST_SLOT_GROUP[r.slotKey] or 5
        buckets[gIdx][#buckets[gIdx] + 1] = buildBoostRowEntry(r, i, house, isBest, false)
    end
    for g = 1, #BOOST_GROUP_ORDER do
        local grp = buckets[g]
        if grp and #grp > 0 then
            out[#out + 1] = {
                isHeader = true,
                rowKey = "BOOST_HDR:" .. tostring(g),
                col1 = "|cffffd100" .. BOOST_GROUP_ORDER[g] .. "|r",
                col2 = "",
                col3 = "",
                col4 = string.format("|cff8b949e%d %s|r", #grp, #grp == 1 and "slot" or "slots"),
                col5 = "",
            }
            for j = 1, #grp do
                out[#out + 1] = grp[j]
            end
        end
    end
    return out
end

local ENCH_SLOT_GROUP = {
    MAINHAND = 1,
    OFFHAND  = 1,
    SHIELD   = 1,
    RANGED   = 1,
    CHEST    = 2,
    CLOAK    = 2,
    BRACER   = 2,
    GLOVES   = 2,
    LEGS     = 2,
    BOOTS    = 2,
}

local function buildEnchantRowEntry(r, i, house, isBest, isAllView)
    local e = r.entry
    local totalTxt = "|cff8b949e--|r"
    if e.method == "BOE_ITEM" then
        if r.ahPrice and r.ahPrice > 0 then
            totalTxt = "|cff4da3ff" .. ns.FormatMoneyShort(r.ahPrice, true) .. "|r" .. (isBest and formatHouseTag(r.ahHouse) or "")
        elseif r.fairTotal and r.fairTotal > 0 then
            totalTxt = ns.FormatMoneyShort(r.fairTotal, false)
        end
    elseif r.fairTotal and r.fairTotal > 0 then
        totalTxt = "|cfff0b90b" .. ns.FormatMoneyShort(r.fairTotal, true) .. "|r"
    end

    local statusTxt = "|cff8b949e--|r"
    local sortState = 0
    if r.isLocked then
        if r.lockedByItemLv then
            statusTxt = string.format("|cffffd100iLv %d+|r", r.minItemLv or e.minItemLv or 1)
        else
            statusTxt = string.format("|cffffd100Lv %d|r", r.effectiveReqLv or e.reqLv or 1)
        end
        sortState = 4
    elseif isAllView then
        if r.isEntryActive then
            statusTxt = "|cff00d4aaActive|r"
            sortState = 3
        elseif r.isBest then
            statusTxt = "|cff4da3ffBest|r"
            sortState = 2
        else
            statusTxt = "|cff8b949e--|r"
            sortState = 1
        end
    elseif r.slotState == "BEST" then
        statusTxt = "|cff00d4aaBest|r"
        sortState = 3
    elseif r.slotState == "UPGRADE" then
        statusTxt = "|cff4da3ffUpgrade|r"
        sortState = 2
    elseif r.slotState == "EMPTY" then
        statusTxt = "|cfff0b90bEmpty|r"
        sortState = 1
    else
        statusTxt = "|cff8b949eNo Gear|r"
        sortState = 0
    end

    local prefix = isAllView and "" or ("|cff8b949e[" .. (r.slotShort or r.slotLabel or "") .. "]|r ")
    local displayName = r.shortName or e.name or ""
    local displayEffect = r.shortEffect or e.effect or ""
    if not isAllView and r.slotState == "UPGRADE" then
        displayEffect = "|cff8b949e->|r " .. displayEffect
    end

    return {
        itemID = r.displayItemID,
        spellID = r.spellID,
        customIcon = r.displayIcon,
        enchantSlot = r.slot,
        rowKey = "ENCH:" .. tostring(r.slot or i) .. ":" .. tostring(e.id or i),
        dim = (r.isLocked == true),
        detailData = {
            kind = "ENCHANT",
            enchant = r,
            house = house,
        },
        col1 = prefix .. displayName,
        col2 = displayEffect,
        col3 = totalTxt,
        col4 = statusTxt,
        col5 = "",
        sortVals = {
            r.slotOrder or i,
            string.lower(displayEffect),
            r.fairTotal or r.grossMatsCost or 0,
            sortState,
            0,
        },
    }
end

local function buildEnchantsRows()
    if not ns.EnchantsData or not ns.EnchantsData.Evaluate then
        return {}
    end
    local viewHouse = getViewHouse()
    local house = ns.HouseDetect.GetActiveHouse()
    local isBest = (viewHouse == "BEST")
    local cls = state.boostClass or (UnitClass and select(2, UnitClass("player"))) or "WARRIOR"
    local lv = state.boostLevel or (UnitLevel and UnitLevel("player")) or 60
    local rows, sum = ns.EnchantsData.Evaluate(cls, state.enchantFocus, lv, viewHouse, state.enchantView, state.enchantOpenOnly)

    if ui.enchantsSummary and sum then
        local gainBit = (sum.boostsGainSummary and sum.boostsGainSummary ~= "") and ("  |  Gain: " .. sum.boostsGainSummary) or ""
        ui.enchantsSummary:SetText(string.format(
            "%d empty, %d upgrade, %d best  |  Est %s%s",
            sum.emptyCount or 0,
            sum.upgradeCount or 0,
            sum.bestCount or 0,
            ns.FormatMoneyShort(sum.openFairTotal or 0, true),
            gainBit
        ))
    end

    local isAllView = (state.enchantView == "ALL")
    local out = {}
    if isAllView then
        local curKey, curRows, curLabel, curState = nil, {}, nil, nil
        local function flushEnchSlot()
            if curKey and #curRows > 0 then
                local stTag = "|cff8b949e--|r"
                if curState == "BEST" then stTag = "|cff00d4aaBest|r"
                elseif curState == "UPGRADE" then stTag = "|cff4da3ffUpgrade|r"
                elseif curState == "EMPTY" then stTag = "|cfff0b90bEmpty|r" end
                out[#out + 1] = {
                    isHeader = true,
                    rowKey = "ENCH_SLOT_HDR:" .. curKey,
                    col1 = "|cffffd100" .. (curLabel or curKey) .. "|r",
                    col2 = "",
                    col3 = "",
                    col4 = stTag,
                    col5 = "",
                }
                for j = 1, #curRows do
                    out[#out + 1] = curRows[j]
                end
            end
        end
        for i = 1, #rows do
            local r = rows[i]
            if r.slot ~= curKey then
                flushEnchSlot()
                curKey = r.slot
                curLabel = r.slotLabel
                curState = r.slotState
                curRows = {}
            end
            curRows[#curRows + 1] = buildEnchantRowEntry(r, i, house, isBest, true)
        end
        flushEnchSlot()
        return out
    end

    local groups = { {}, {} }
    local groupTitles = { "Weapons & Shield", "Armor" }
    for i = 1, #rows do
        local r = rows[i]
        local gIdx = ENCH_SLOT_GROUP[r.slot] or 2
        groups[gIdx][#groups[gIdx] + 1] = buildEnchantRowEntry(r, i, house, isBest, false)
    end
    for g = 1, 2 do
        local grp = groups[g]
        if #grp > 0 then
            out[#out + 1] = {
                isHeader = true,
                rowKey = "ENCH_HDR:" .. tostring(g),
                col1 = "|cffffd100" .. groupTitles[g] .. "|r",
                col2 = "",
                col3 = "",
                col4 = string.format("|cff8b949e%d %s|r", #grp, #grp == 1 and "slot" or "slots"),
                col5 = "",
            }
            for j = 1, #grp do
                out[#out + 1] = grp[j]
            end
        end
    end
    return out
end

local function appendProfStepRows(out, st, profName, house)
    if st.isUnlockBook then
        local buyTot = st.totalStepBuy or ((st.buyCost or 0) + (st.recipeCost or 0))
        local buyTxt = (buyTot > 0) and ns.FormatMoneyShort(buyTot, true) or "|cff26a69a0c|r"
        local netTxt = formatNetMoney(-(st.netCost or buyTot), false)
        local rKey = string.format("STEP:BOOK:%d:%s", st.capTo or 225, st.recipe or "")
        out[#out + 1] = {
            itemID = st.primaryItemID,
            rowKey = rKey,
            col1 = string.format("|cfff0b90b[Book %d]|r %s", st.capTo or 225, st.recipe or ""),
            col2 = "Book",
            col3 = buyTxt,
            col4 = "|cff8b949e--|r",
            col5 = netTxt,
            detailData = {
                kind = "STEP",
                key = rKey,
                profName = profName,
                step = st,
                house = house,
            },
            sortVals = {
                st.startSkill or 0,
                1,
                buyTot,
                0,
                st.netCost or buyTot,
            },
        }
        return
    end

    local opts = (st.options and #st.options > 0) and st.options or { st }
    local bStart = st.startSkill or 1
    local bEnd = st.endSkill or 1
    out[#out + 1] = {
        isHeader = true,
        rowKey = string.format("STEP_HDR:%d:%d", bStart, bEnd),
        col1 = string.format("|cfff0b90bLevel %d-%d|r", bStart, bEnd),
        col2 = "",
        col3 = "",
        col4 = "",
        col5 = string.format("|cff8b949e%d %s|r", #opts, (#opts == 1) and "recipe" or "recipes"),
    }

    for k = 1, #opts do
        local opt = opts[k]
        local buyTot = opt.totalStepBuy or ((opt.buyCost or 0) + (opt.recipeCost or 0))
        local buyTxt = (buyTot > 0) and ns.FormatMoneyShort(buyTot, true) or "|cff26a69a0c|r"
        local sellTxt = "|cff8b949e--|r"
        if (opt.resaleValue or 0) > 0 then
            if opt.sellVia == "Sell AH" then
                sellTxt = "|cff26a69a" .. ns.FormatMoneyShort(opt.resaleValue, false) .. "|r"
            else
                sellTxt = ns.FormatMoneyShort(opt.resaleValue, false)
            end
        end
        local netTxt = "--"
        if opt.known ~= false then
            local nc = opt.netCost or (buyTot - (opt.resaleValue or 0))
            netTxt = formatNetMoney(-nc, false)
        end
        local unlearnedTag = (not opt.recipeKnown) and "|cfff0b90b*|r " or ""
        local specBadge = opt.spec and (" |cff4da3ff[" .. opt.spec .. "]|r") or ""
        local rangeSuffix = opt.isPartialRange
            and string.format(" |cff8b949e(%d-%d)|r", opt.effStart or bStart, opt.effEnd or bEnd)
            or ""
        local srcSuffix = ""
        if not opt.recipeKnown then
            local tg = opt.recipeSrcTag
            if tg == "V" or tg == "V/AH" then
                srcSuffix = " |cff26a69a[V]|r"
            elseif tg == "AH" then
                srcSuffix = " |cff4da3ff[AH]|r"
            elseif tg == "TRN" then
                srcSuffix = " |cff8b949e[Trn]|r"
            end
        end
        local rKey = string.format("STEP:%d:%d:%s", bStart, bEnd, opt.recipe or "")
        out[#out + 1] = {
            itemID = opt.primaryItemID,
            rowKey = rKey,
            col1 = "  " .. unlearnedTag .. (opt.recipe or "") .. specBadge .. rangeSuffix .. srcSuffix,
            col2 = "x" .. tostring(opt.craftsNeeded or 1),
            col3 = buyTxt,
            col4 = sellTxt,
            col5 = netTxt,
            detailData = {
                kind = "STEP",
                key = rKey,
                profName = profName,
                step = opt,
                house = house,
            },
            sortVals = {
                string.lower(opt.recipe or ""),
                opt.craftsNeeded or 1,
                buyTot,
                opt.resaleValue or 0,
                opt.netCost or 0,
            },
        }
    end
end

local function buildProfRows()
    syncDefaultProfession()
    local house = ns.HouseDetect.GetActiveHouse()
    local out = {}
    if state.profView == "MATS" then
        state.profView = "STEPS"
    end

    if state.profView == "ALL8" then
        local rows = ns.ProfessionsData.CompareAllProfessions(house, state.profTarget)
        local totalNet = 0
        local totalBuy = 0
        local totalResale = 0
        for i = 1, #rows do
            local r = rows[i]
            local buyTot = (r.totalBuyCost or 0) + (r.totalRecipeCost or 0)
            totalBuy = totalBuy + buyTot
            totalNet = totalNet + (r.totalNetCost or 0)
            totalResale = totalResale + (r.totalResaleValue or 0)
            local resTxt = (r.totalResaleValue > 0) and ("|cff26a69a" .. ns.FormatMoneyShort(r.totalResaleValue, false) .. "|r") or "|cff8b949e--|r"
            local netTxt = formatNetMoney(-(r.totalNetCost or 0), false)
            local profLabel = r.isLearned and ("|cff00d4aa*|r " .. r.profName) or r.profName
            out[#out + 1] = {
                profIndex = r.profIndex,
                rowKey = "ALL8:" .. tostring(r.profName),
                col1 = string.format("%s (%d->%d)", profLabel, r.curSkill, r.targetSkill),
                col2 = ns.FormatMoneyShort(buyTot, true),
                col3 = resTxt,
                col4 = netTxt,
                col5 = string.format("%d%%", r.readyPct),
                detailData = {
                    kind = "ALL8",
                    key = "ALL8:" .. tostring(r.profName),
                    profIndex = r.profIndex,
                    profName = r.profName,
                    curSkill = r.curSkill,
                    targetSkill = r.targetSkill,
                    house = house,
                    totalGrossCost = r.totalGrossCost or 0,
                    totalBuyCost = r.totalBuyCost or 0,
                    totalRecipeCost = r.totalRecipeCost or 0,
                    totalResaleValue = r.totalResaleValue or 0,
                    totalNetCost = r.totalNetCost or 0,
                    savedBySelf = r.savedBySelf or 0,
                    savedByAlts = r.savedByAlts or 0,
                    readyPct = r.readyPct or 0,
                    altMailPlan = r.altMailPlan or {},
                    matsCount = r.matsCount or 0,
                    recipeCount = r.recipeCount or 0,
                    stepsCount = r.stepsCount or 0,
                },
                sortVals = {
                    string.lower(r.profName or ""),
                    buyTot,
                    r.totalResaleValue or 0,
                    r.totalNetCost or 0,
                    r.readyPct or 0,
                },
            }
        end
        if ui.profSummary then
            ui.profSummary:SetText(string.format(
                "All 8 (%s): Net %s  |  Buy %s - Sell %s",
                ns.HOUSE_SHORT[house] or house,
                formatNetMoney(-totalNet, false),
                ns.FormatMoneyShort(totalBuy, false),
                ns.FormatMoneyShort(totalResale, false)
            ))
        end
        return out
    end

    local profName = ns.ProfessionsData.NAMES[state.profIndex] or "Alchemy"

    if state.profView == "PROFIT" then
        local rows, specStats = ns.ProfessionsData.EvaluateGoldFarm(profName, house, state.profCur, state.profTarget, state.profSpec)
        local profitableCount = 0
        for i = 1, #rows do
            local r = rows[i]
            local actScore = r.actScore or 0
            local actOk = (state.profMinAct == "HIGH" and actScore >= 65)
                or (state.profMinAct == "MED" and actScore >= 35)
                or (state.profMinAct ~= "HIGH" and state.profMinAct ~= "MED")
            if actOk then
                if r.profit > 0 then
                    profitableCount = profitableCount + 1
                end
                local rCol = (r.roi >= 0) and "|cff26a69a" or "|cffff5c5c"
                local isLocked = (r.reqSkill ~= nil and r.reqSkill > state.profCur) or false
                local nameTag = (not r.alreadyKnown) and "|cfff0b90b*|r " or ""
                local specTag = r.spec and (" |cff4da3ff[" .. r.spec .. "]|r") or ""
                local cdTag = ""
                if r.cooldown then
                    cdTag = (r.cooldown == "CD") and " |cfff0b90b[CD]|r" or string.format(" |cfff0b90b[%s CD]|r", r.cooldown)
                end
                local actCol
                if r.actTier == "HIGH" then
                    actCol = "|cff26a69aHIGH|r"
                elseif r.actTier == "MED" then
                    actCol = "|cfff0b90bMED|r"
                else
                    actCol = "|cff8b949eLOW|r"
                end
                out[#out + 1] = {
                    itemID = r.outputID,
                    rowKey = "GOLD:" .. tostring(r.recipe),
                    col1 = nameTag .. r.recipe .. specTag .. cdTag,
                    col2 = ns.FormatMoneyShort(r.craftCost, true),
                    col3 = ns.FormatMoneyShort(r.netSell, true),
                    col4 = formatNetMoney(r.profit, false),
                    col5 = string.format("%s%s|r", rCol, ns.FormatPctAbs(r.roi)),
                    col6 = actCol,
                    detailData = {
                        kind = "GOLD",
                        key = "GOLD:" .. tostring(r.recipe),
                        profName = profName,
                        recipe = r.recipe,
                        reqSkill = r.reqSkill,
                        curSkill = state.profCur,
                        outputID = r.outputID,
                        yield = r.yield or 1,
                        house = house,
                        craftCost = r.craftCost or 0,
                        ahSell = r.ahSell or 0,
                        netSell = r.netSell or 0,
                        profit = r.profit or 0,
                        roi = r.roi or 0,
                        actScore = actScore,
                        actTier = r.actTier or "LOW",
                        recipeID = r.recipeID,
                        recipeCost = r.recipeCost or 0,
                        recipeTag = r.recipeTag or "REC",
                        recipeShop = r.recipeShop or "Unlearned Recipe",
                        recipeInfo = r.recipeInfo,
                        spec = r.spec,
                        alreadyKnown = r.alreadyKnown,
                        breakEvenCrafts = r.breakEvenCrafts,
                        matsDetail = r.matsDetail or {},
                    },
                    sortVals = {
                        string.lower(r.recipe or ""),
                        r.craftCost or 0,
                        r.netSell or 0,
                        r.profit or 0,
                        r.roi or 0,
                        actScore,
                    },
                    dim = isLocked,
                }
            end
        end
        if ui.profSummary then
            local specs = ns.ProfessionsData.GetProfessionSpecs and ns.ProfessionsData.GetProfessionSpecs(profName) or nil
            local specBit = ""
            if specs and specStats then
                if state.profSpec and state.profSpec ~= "ALL" then
                    specBit = string.format(" [%s]", state.profSpec == "GENERAL" and "General" or state.profSpec)
                else
                    local parts = {}
                    for si = 1, #specs do
                        local sp = specs[si]
                        parts[#parts + 1] = string.format("%s:%d", sp, specStats[sp] or 0)
                    end
                    specBit = " • " .. table.concat(parts, " ")
                end
            end
            local actBit = (state.profMinAct == "HIGH") and " [Act: High]"
                or ((state.profMinAct == "MED") and " [Act: Med+]" or "")
            ui.profSummary:SetText(string.format(
                "Gold Farm (%s • %s%s%s): %d profitable%s  (* = unlearned)",
                ns.HOUSE_SHORT[house] or house,
                profName,
                (state.profSpec and state.profSpec ~= "ALL") and specBit or "",
                actBit,
                profitableCount,
                (not state.profSpec or state.profSpec == "ALL") and specBit or ""
            ))
        end
        return out
    end

    local plan = ns.ProfessionsData.PlanProfession(profName, state.profCur, state.profTarget, house)
    local planMats = {}
    if plan and plan.matsList then
        for i = 1, #plan.matsList do
            local m = plan.matsList[i]
            if m and m.itemID and (m.totalNeeded or 0) > 0 then
                planMats[#planMats + 1] = { itemID = m.itemID, name = m.name, qty = math.max(1, m.totalNeeded or 1) }
            end
        end
    end
    if plan and plan.recipeShoppingList then
        for i = 1, #plan.recipeShoppingList do
            local r = plan.recipeShoppingList[i]
            if r and r.itemID then
                planMats[#planMats + 1] = { itemID = r.itemID, name = r.name, qty = 1 }
            end
        end
    end
    state.activeProfPlanMats = planMats
    state.activeProfPlanLabel = string.format("%s %d-%d", profName, state.profCur or 1, state.profTarget or 300)

    if ui.profSummary then
        local netStr = (plan.totalNetCost <= 0)
            and ("|cff26a69a" .. ns.FormatMoneyShort(-plan.totalNetCost, false) .. " profit|r")
            or ("|cffff5c5c" .. ns.FormatMoneyShort(plan.totalNetCost, false) .. "|r")
        local dbBadge = (plan.recipeDbCount and plan.recipeDbCount > 0)
            and string.format(" |cff00d4aa(DB:%d)|r", plan.recipeDbCount)
            or " |cff8b949e(Forever)|r"
        ui.profSummary:SetText(string.format(
            "Net (%s): %s  |  Mats %s + Rec %s - Sell %s%s",
            ns.HOUSE_SHORT[house] or house,
            netStr,
            ns.FormatMoneyShort(plan.totalBuyCost or 0, false),
            ns.FormatMoneyShort(plan.totalRecipeCost or 0, false),
            ns.FormatMoneyShort(plan.totalResaleValue or 0, false),
            dbBadge
        ))
    end

    for i = 1, #plan.steps do
        appendProfStepRows(out, plan.steps[i], profName, house)
    end
    return out
end

local function formatHoldWhere(r)
    local parts = {}
    if (r.bags or 0) > 0 then parts[#parts + 1] = r.bags .. " Bag" end
    if (r.bank or 0) > 0 then parts[#parts + 1] = r.bank .. " Bank" end
    if (r.mail or 0) > 0 then parts[#parts + 1] = r.mail .. " Mail" end
    if (r.ah or 0) > 0 then parts[#parts + 1] = r.ah .. " AH" end
    if #parts == 0 then
        return tostring(r.qty or 0)
    end
    return table.concat(parts, ", ")
end

local function buildLedgerRows()
    local out = {}
    if ns.Inventory and ns.Inventory.RequestOwnedAuctions then
        ns.Inventory.RequestOwnedAuctions()
    end
    local mailGold, ahIncoming, pendingList = 0, 0, {}
    if ns.Inventory and ns.Inventory.GetPendingFunds then
        mailGold, ahIncoming, pendingList = ns.Inventory.GetPendingFunds(state.ledgerChar)
    end
    local incBit = (ahIncoming and ahIncoming > 0) and (" | Inc: |cff26a69a" .. ns.FormatMoneyShort(ahIncoming, false) .. "|r") or ""
    local mailBit = (mailGold and mailGold > 0) and (" | Mail: |cffffd100" .. ns.FormatMoneyShort(mailGold, false) .. "|r") or ""

    if state.ledgerView == "HOLDINGS" then
        local list, totalGold, totalVal = ns.Inventory.GetCharacterPortfolio(state.ledgerChar)
        local _, _, _, profit, count = ns.Ledger.GetSummary(state.ledgerChar, 7 * 86400)
        state.ledgerBaseSummary = string.format(
            "Gold: %s%s%s | Inv: %s | 7d: %s (%d)",
            ns.FormatMoneyShort(totalGold, true),
            incBit,
            mailBit,
            ns.FormatMoneyShort(totalVal, true),
            formatNetMoney(profit, false),
            count
        )
        if ui.ledgerSummary then
            ui.ledgerSummary:SetText(state.ledgerBaseSummary)
        end
        for i = 1, #list do
            local r = list[i]
            local whereTxt = formatHoldWhere(r)
            if r.isAllBound then
                whereTxt = whereTxt .. " |cff8b949e[SB]|r"
            elseif r.isPartBound then
                whereTxt = whereTxt .. string.format(" |cff8b949e(%d SB)|r", r.boundQty or 0)
            end

            local ahTxt = "--"
            if r.isAllBound then
                ahTxt = (r.ahVal and r.ahVal > 0)
                    and ("|cff777777" .. ns.FormatMoneyShort(r.ahVal, false) .. "|r")
                    or "|cff777777Bound|r"
            elseif r.isPartBound then
                ahTxt = (r.freeAhVal and r.freeAhVal > 0) and ns.FormatMoneyShort(r.freeAhVal, true) or "--"
            elseif r.ahVal and r.ahVal > 0 then
                ahTxt = ns.FormatMoneyShort(r.ahVal, true)
            end

            local vendTxt = "|cff666666--|r"
            if r.vendorVal and r.vendorVal > 0 then
                if r.isAllBound then
                    vendTxt = ns.FormatMoneyShort(r.vendorVal, true)
                elseif r.ahVal and r.ahVal > 0 and r.vendorVal > math.floor(r.ahVal * 0.95) then
                    vendTxt = "|cff26a69a" .. ns.FormatMoneyShort(r.vendorVal, false) .. "|r"
                else
                    vendTxt = "|cff9aa4b0" .. ns.FormatMoneyShort(r.vendorVal, false) .. "|r"
                end
            end

            local pnl = "|cff8b949e--|r"
            if r.isAllBound then
                pnl = "|cff8b949eSB|r"
            elseif r.unrealized and r.unrealized ~= 0 then
                pnl = formatNetMoney(r.unrealized, false)
            end

            out[#out + 1] = {
                itemID = r.itemID,
                itemLink = r.sampleLink,
                rowKey = "HOLD:" .. tostring(r.itemID),
                holdInfo = {
                    isAllBound = r.isAllBound,
                    isPartBound = r.isPartBound,
                    boundQty = r.boundQty,
                    freeQty = r.freeQty,
                    ahVal = r.ahVal,
                    vendorVal = r.vendorVal,
                    boundChars = r.boundCharList,
                },
                detailData = {
                    kind = "HOLDING",
                    holding = r,
                    house = ns.HouseDetect and ns.HouseDetect.GetActiveHouse() or "H",
                },
                col1 = r.name,
                col2 = whereTxt,
                col3 = ahTxt,
                col4 = vendTxt,
                col5 = pnl,
                sortVals = {
                    string.lower(r.name or ""),
                    r.qty or 0,
                    r.isAllBound and -1 or (r.freeAhVal or r.ahVal or 0),
                    r.vendorVal or 0,
                    r.isAllBound and -999999999 or (r.unrealized or 0),
                },
            }
        end
    else
        local bought, sold, _, profit, count = ns.Ledger.GetSummary(state.ledgerChar, 7 * 86400)
        state.ledgerBaseSummary = string.format(
            "7d Bought: %s | Sold: %s%s%s | Net: %s (%d)",
            ns.FormatMoneyShort(bought, false),
            ns.FormatMoneyShort(sold, false),
            incBit,
            mailBit,
            formatNetMoney(profit, false),
            count
        )
        if ui.ledgerSummary then
            ui.ledgerSummary:SetText(state.ledgerBaseSummary)
        end
        local now = ns.GetNow()
        for i = 1, #(pendingList or {}) do
            local p = pendingList[i]
            local etaSec = math.max(0, (p.eta or ((p.ts or now) + (p.timeLeft or 3600))) - now)
            local pName = (p.name and p.name ~= "") and p.name or ((p.itemID and p.itemID > 0 and ns.Compat.GetItemName(p.itemID)) or "Auction Sale")
            out[#out + 1] = {
                itemID = (p.itemID and p.itemID > 0) and p.itemID or nil,
                rowKey = "PEND:" .. tostring(i) .. ":" .. tostring(p.itemID or 0),
                detailData = {
                    kind = "TRADE",
                    trade = {
                        side = "PEND",
                        itemID = p.itemID or 0,
                        name = pName,
                        qty = p.qty or 1,
                        total = p.net or p.gross or 0,
                        gross = p.gross or 0,
                        profit = 0,
                        house = p.house,
                        char = p.char,
                        ts = p.ts or now,
                        etaSec = etaSec,
                    },
                    house = p.house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H",
                },
                col1 = pName,
                col2 = string.format("|cfff0b90bPEND|r x%d (%s)", p.qty or 1, p.house or "AH"),
                col3 = ns.FormatMoneyShort(p.net or p.gross or 0, true),
                col4 = "|cfff0b90bIncoming|r",
                col5 = (etaSec > 0) and ("~" .. ns.FormatAge(etaSec)) or "Ready",
                sortVals = {
                    string.lower(pName),
                    2000000 + (p.qty or 1),
                    p.net or p.gross or 0,
                    0,
                    now + 86400 + i,
                },
            }
        end
        local trades = ns.Ledger.GetRecentTrades(state.ledgerChar, 200)
        for i = 1, #trades do
            local t = trades[i]
            local tName = t.name
            if (not tName or tName == "" or string.find(tName, "^Item #")) and t.itemID and t.itemID > 0 and ns.Compat and ns.Compat.GetItemName then
                local resolved = ns.Compat.GetItemName(t.itemID)
                if resolved and not string.find(resolved, "^Item #") then
                    t.name = resolved
                    tName = resolved
                end
            end
            tName = tName or "Item"
            local sideCol = (t.side == "BUY") and "|cff4da3ffBUY|r" or "|cff26a69aSELL|r"
            local pStr = (t.side == "SELL" and t.profit ~= 0) and formatNetMoney(t.profit, false) or ""
            out[#out + 1] = {
                itemID = (t.itemID and t.itemID > 0) and t.itemID or nil,
                rowKey = "TRADE:" .. tostring(i) .. ":" .. tostring(t.ts or 0),
                detailData = {
                    kind = "TRADE",
                    trade = t,
                    house = t.house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse()) or "H",
                },
                col1 = tName,
                col2 = string.format("%s x%d (%s)", sideCol, t.qty or 1, t.house or "?"),
                col3 = ns.FormatMoneyShort(t.total or 0, true),
                col4 = pStr,
                col5 = ns.FormatAge(ns.GetNow() - (t.ts or 0)),
                sortVals = {
                    string.lower(tName),
                    (t.side == "SELL" and 1000000 or 0) + (t.qty or 0),
                    t.total or 0,
                    t.profit or 0,
                    t.ts or 0,
                },
            }
        end
    end
    return out
end

local function buildShoppingRows()
    local out = {}
    if not ns.Shopping or not ns.Shopping.EvaluateList then
        return out
    end
    local activeId = ns.Shopping.GetActiveListId and ns.Shopping.GetActiveListId() or "unfiltered"
    local house = (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse()) or "H"
    local entries, meta = ns.Shopping.EvaluateList(activeId, house)

    if ui.shopListBtn then
        ui.shopListBtn:SetText(string.format("%s (%d)", meta.listName or "Unfiltered", meta.itemCount or 0))
    end
    local isUnfiltered = (meta.listId == "unfiltered")
    if ui.shopRenBtn then
        ui.shopRenBtn:SetAlpha(isUnfiltered and 0.45 or 1.0)
    end
    if ui.shopDelBtn then
        ui.shopDelBtn:SetAlpha(isUnfiltered and 0.45 or 1.0)
    end

    state.shopBaseSummary = string.format(
        "%s (%d items, %d done)  |  Est: %s  |  Rem: %s",
        meta.listName or "Unfiltered",
        meta.itemCount or 0,
        meta.doneCount or 0,
        ns.FormatMoneyShort(meta.totalEst or 0, false),
        ns.FormatMoneyShort(meta.remainEst or 0, false)
    )
    if ui.shopSummary then
        ui.shopSummary:SetText(state.shopBaseSummary)
    end

    for i = 1, #entries do
        local r = entries[i]
        local haveCol = (r.need == 0)
            and string.format("|cff26a69a%d/%d|r", r.owned or 0, r.qty or 1)
            or string.format("%d/%d", r.owned or 0, r.qty or 1)

        local priceCol = "|cff8b949e--|r"
        if r.bestUnitPrice and r.bestUnitPrice > 0 then
            local pText = ns.FormatMoneyShort(r.bestUnitPrice, true)
            if r.underMax then
                priceCol = "|cff26a69a" .. pText .. "|r"
            elseif r.overMax then
                priceCol = "|cffff5c5c" .. pText .. "|r"
            else
                priceCol = pText
            end
        end

        local srcCol = r.bestSource or "--"
        if srcCol == "Vend" or srcCol == "Vend*" then
            srcCol = "|cff66c2a5" .. srcCol .. "|r"
        elseif srcCol == "BW" then
            srcCol = "|cfff0b90bBW|r"
        elseif srcCol == "H" then
            srcCol = "|cffff5c5cH|r"
        elseif srcCol == "A" then
            srcCol = "|cff4da3ffA|r"
        end

        local totCol = "|cff8b949e--|r"
        if r.need == 0 then
            totCol = "|cff26a69aDone|r"
        elseif r.bestUnitPrice and r.bestUnitPrice > 0 then
            totCol = ns.FormatMoneyShort(r.remainTotal or 0, true)
        end

        out[#out + 1] = {
            itemID = r.itemID,
            itemLink = r.link,
            itemSuffix = r.suffix or 0,
            rowKey = "SHOP:" .. tostring(meta.listId or "unfiltered") .. ":" .. tostring(r.itemID),
            col1 = r.name or ("Item #" .. tostring(r.itemID)),
            col2 = haveCol,
            col3 = priceCol,
            col4 = srcCol,
            col5 = totCol,
            detailData = {
                kind = "SHOP",
                listId = meta.listId or "unfiltered",
                listName = meta.listName or "Unfiltered",
                entry = r,
                house = house,
            },
            sortVals = {
                string.lower(r.name or ""),
                r.need or 0,
                r.bestUnitPrice or 0,
                r.bestSource or "zz",
                r.remainTotal or 0,
            },
            dim = (r.need == 0),
        }
    end
    return out
end

local emptySearchCacheKey = nil
local emptySearchCacheOut = nil

local function pickLiveQuoteForSearch(id, prefHouse, physHouse)
    local order = { physHouse, prefHouse, "BW", "H", "A" }
    for i = 1, #order do
        local h = order[i]
        if h and h ~= "BEST" then
            local q = ns.DB.GetQuote(id, h)
            if q and q.p and q.p > 0 then
                return q, h
            end
        end
    end
    return nil, nil
end

local function buildSearchRows()
    local out = {}
    local qText = string.lower(string.match(state.searchText or "", "^%s*(.-)%s*$") or "")
    local house = ns.HouseDetect.GetActiveHouse()
    local isAtAH = ns.HouseDetect.IsAtAH()
    local physHouse = (isAtAH and ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or nil
    local seenLiveID = {}

    if isAtAH then
        local browse, browseQuery, browseHouse = ns.Scanner.GetBrowseResults()
        local browseMatches = browse and #browse > 0
            and (not browseHouse or not physHouse or browseHouse == physHouse)
            and ((qText == "" and browseQuery == nil) or (qText ~= "" and browseQuery == qText))
        if browseMatches then
            for i = 1, #browse do
                local r = browse[i]
                local bName = r.name or ns.Compat.GetItemName(r.itemID)
                local bPos = (qText == "") and 1 or string.find(string.lower(bName or ""), qText, 1, true)
                if bPos then
                    seenLiveID[r.itemID] = true
                    out[#out + 1] = {
                        itemID = r.itemID,
                        itemSuffix = r.itemSuffix,
                        itemLevel = r.itemLevel,
                        tooltipHouse = r.house or physHouse,
                        rowKey = string.format("SEARCH:%d:%d", r.itemID, r.itemSuffix or 0),
                        detailData = {
                            kind = "SEARCH",
                            itemID = r.itemID,
                            name = bName,
                            house = r.house or physHouse or house or "H",
                            itemSuffix = r.itemSuffix,
                            itemLevel = r.itemLevel,
                        },
                        col1 = bName,
                        col2 = r.house or physHouse or "--",
                        col3 = (r.minPrice and r.minPrice > 0) and ns.FormatMoneyShort(r.minPrice, true) or "--",
                        col4 = "Qty " .. tostring(r.qty or 0),
                        col5 = "|cff26a69aLive|r",
                        sortVals = {
                            string.lower(bName or ""),
                            r.house or physHouse or "",
                            r.minPrice or 0,
                            r.qty or 0,
                            100000000,
                        },
                    }
                end
            end
            if qText == "" then
                return out
            end
        end
    end

    local mKey = ns.DB.GetMarketKey and ns.DB.GetMarketKey() or "default"
    local mVer = ns.DB.marketVersion or 0
    if qText == "" then
        local cacheKey = mKey .. "|" .. tostring(mVer) .. "|" .. tostring(physHouse or house)
        if emptySearchCacheKey == cacheKey and emptySearchCacheOut then
            return emptySearchCacheOut
        end
    end

    local ids = ns.DB.GetAllKnownItemIDs()
    local scored = {}

    for i = 1, #ids do
        local id = ids[i]
        if not (qText ~= "" and seenLiveID[id]) then
            local q, usedHouse = pickLiveQuoteForSearch(id, house, physHouse)
            if qText ~= "" or (q and q.p and q.p > 0) then
                local name = ns.Compat.GetItemName(id, q and q.lnk)
                local low = string.lower(name or "")
                local matchSfx, matchIlv, matchQ = nil, nil, q

                if qText == "" then
                    local catBoost = (ns.DemandCatalog and ns.DemandCatalog.ITEMS and ns.DemandCatalog.ITEMS[id]) and 250000 or 0
                    local houseBoost = (usedHouse and usedHouse == (physHouse or house)) and 5000 or 0
                    local score = catBoost + houseBoost + (q.v or 0) * 1500 + (q.p or 0) * math.min(50, q.q or 1) * 0.05
                    scored[#scored + 1] = {
                        itemID = id,
                        name = name,
                        house = usedHouse or "--",
                        q = q,
                        score = score,
                    }
                else
                    local pos = string.find(low, qText, 1, true)
                    local dispName = name
                    if not pos and q and type(q.bySfx) == "table" then
                        for sfxKey, sRec in pairs(q.bySfx) do
                            if sRec and sRec.nm and (sRec.p or 0) > 0 then
                                local sPos = string.find(string.lower(sRec.nm), qText, 1, true)
                                if sPos then
                                    pos = sPos
                                    dispName = sRec.nm
                                    low = string.lower(dispName)
                                    matchSfx = sfxKey
                                    matchIlv = sRec.ilv
                                    matchQ = { p = sRec.p, q = sRec.q, lnk = sRec.lnk or q.lnk, ilv = sRec.ilv, sfx = sfxKey }
                                    break
                                end
                            end
                        end
                    end
                    if pos then
                        local rank = (low == qText) and 3 or ((pos == 1) and 2 or 1)
                        local activeBoost = (usedHouse and usedHouse == (physHouse or house)) and 5000 or 0
                        local pricedBoost = (matchQ and matchQ.p and matchQ.p > 0) and 1000 or 0
                        scored[#scored + 1] = {
                            itemID = id,
                            name = dispName,
                            itemSuffix = matchSfx,
                            itemLevel = matchIlv,
                            house = usedHouse or "--",
                            q = matchQ,
                            score = rank * 10000000 + activeBoost + pricedBoost,
                        }
                    end
                end
            end
        end
    end

    table.sort(scored, function(a, b)
        if a.score ~= b.score then
            return a.score > b.score
        end
        return (a.name or "") < (b.name or "")
    end)

    local remainingCap = math.max(0, 200 - #out)
    local limit = math.min(remainingCap, #scored)
    for i = 1, limit do
        local s = scored[i]
        out[#out + 1] = {
            itemID = s.itemID,
            itemSuffix = s.itemSuffix,
            itemLevel = s.itemLevel,
            tooltipHouse = (s.house and s.house ~= "--") and s.house or nil,
            rowKey = string.format("SEARCH:%d:%d", s.itemID, s.itemSuffix or 0),
            detailData = {
                kind = "SEARCH",
                itemID = s.itemID,
                name = s.name,
                house = (s.house and s.house ~= "--") and s.house or (physHouse or house),
                itemSuffix = s.itemSuffix,
                itemLevel = s.itemLevel,
            },
            col1 = s.name,
            col2 = s.q and s.house or "--",
            col3 = (s.q and s.q.p and s.q.p > 0) and ns.FormatMoneyShort(s.q.p, true) or "--",
            col4 = s.q and ("Qty " .. tostring(s.q.q or 0)) or "--",
            col5 = "",
            sortVals = {
                string.lower(s.name or ""),
                s.house or "",
                (s.q and s.q.p) or 0,
                (s.q and s.q.q) or 0,
                s.score or 0,
            },
        }
    end
    if qText == "" then
        emptySearchCacheKey = mKey .. "|" .. tostring(mVer) .. "|" .. tostring(physHouse or house)
        emptySearchCacheOut = out
    end
    return out
end

local AGE_STEPS = { 3600, 7200, 21600, 43200, 86400 }

local function formatAgeThreshold(sec)
    local s = tonumber(sec) or 21600
    if s >= 3600 then
        return tostring(math.floor((s / 3600) + 0.5)) .. "h"
    end
    return tostring(math.max(1, math.floor((s / 60) + 0.5))) .. "m"
end

local function cycleMaxAgeSec()
    local cur = tonumber(ns.DB.settings.maxAgeSec) or 21600
    local idx = 1
    for i = 1, #AGE_STEPS do
        if AGE_STEPS[i] == cur then
            idx = i
            break
        end
    end
    local nxt = AGE_STEPS[(idx % #AGE_STEPS) + 1]
    ns.DB.settings.maxAgeSec = nxt
    return nxt
end

local function getStaleAccessibleSummary()
    local houses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
    local maxAge = (ns.DB and ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
    local staleList = {}
    local freshCount = 0
    for i = 1, #houses do
        local h = houses[i]
        local age = (ns.DB and ns.DB.GetHouseScanAge) and ns.DB.GetHouseScanAge(h) or nil
        if age ~= nil then
            if age > maxAge then
                staleList[#staleList + 1] = { house = h, age = age }
            else
                freshCount = freshCount + 1
            end
        end
    end
    return staleList, freshCount, maxAge
end

local function formatHouseCountAge(tag, count, age, maxAge, isExcluded)
    local lbl = (ns.FormatHouseShortColored and ns.FormatHouseShortColored(tag)) or tag
    if (count or 0) <= 0 or age == nil then
        return string.format("%s: %d (--)", lbl, count or 0)
    end
    local ageStr = ns.FormatAge(age)
    if age > (maxAge or 21600) then
        local suffix = isExcluded and " excl" or "!"
        return string.format("%s: |cfff0b90b%d (%s%s)|r", lbl, count, ageStr, suffix)
    end
    return string.format("%s: %d (%s)", lbl, count, ageStr)
end

local function updateIdleStatusBar()
    if not ui.statusBar or ns.Scanner.IsScanning() then
        return
    end

    local houses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
    local maxAge = (ns.DB and ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
    local useOlder = not (ns.DB and ns.DB.settings and ns.DB.settings.useOlderPrices == false)
    local isBest = ns.HouseDetect and ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode()
    local _, freshCount = getStaleAccessibleSummary()
    local excl = isBest and (not useOlder) and (freshCount > 0)

    local houseParts = {}
    for i = 1, #houses do
        local h = houses[i]
        local cnt = ns.DB.CountHouseItems(h)
        local age = ns.DB.GetHouseScanAge and ns.DB.GetHouseScanAge(h) or nil
        houseParts[#houseParts + 1] = formatHouseCountAge(h, cnt, age, maxAge, excl)
    end

    local nextStr = ""
    if ns.HouseDetect.IsAtAH() and ns.DB.settings.autoScan ~= false then
        local h = (ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or ns.HouseDetect.GetActiveHouse()
        local rem = (ns.Scanner.GetAutoScanRemaining and ns.Scanner.GetAutoScanRemaining(h)) or ns.Scanner.GetReplicateRemaining(h)
        nextStr = (rem > 0) and ("  •  Next Auto-Scan: " .. ns.FormatAge(rem)) or "  •  Auto-Scan ready"
    end
    ui.statusBar:SetMinMaxValues(0, 1)
    ui.statusBar:SetValue(0)
    ui.statusText:SetText(string.format(
        "Ready  •  %s%s",
        table.concat(houseParts, "  |  "),
        nextStr
    ))
    if ui.scanBtn then
        ui.scanBtn:SetText("Rescan")
        ui.scanBtn:SetActive(false)
    end
    if ahCornerBtn then
        ahCornerBtn:SetText("  AstralEdge")
    end
end

local visibleRefreshTimer = nil

local function isVendorSource(src)
    return src == "V" or src == "Vendor"
end

local function collectVisibleRefreshKeys()
    if not frame or not frame:IsShown() or state.tab == "Search" then
        return {}
    end
    if not ns.HouseDetect or not ns.HouseDetect.IsAtAH or not ns.HouseDetect.IsAtAH() then
        return {}
    end
    if not ns.Compat or not ns.Compat.MakeItemKey then
        return {}
    end
    local physHouse = (ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or ns.HouseDetect.GetActiveHouse()
    local now = ns.GetNow()
    local keys = {}
    local seen = {}

    local function addKey(id, ilv, sfx)
        if not id or id <= 0 or #keys >= 45 then
            return
        end
        sfx = sfx or 0
        ilv = ilv or 0
        local dk = tostring(id) .. ":" .. tostring(sfx)
        if seen[dk] then
            return
        end
        seen[dk] = true
        if ns.DB and physHouse then
            local q = (sfx ~= 0 and ns.DB.GetSuffixQuote)
                and ns.DB.GetSuffixQuote(id, physHouse, sfx)
                or (ns.DB.GetQuote and ns.DB.GetQuote(id, physHouse))
            if q and q.p and q.p > 0 and (now - (q.t or 0)) < 15 then
                return
            end
        end
        keys[#keys + 1] = ns.Compat.MakeItemKey(id, ilv, sfx)
    end

    local function addMatsList(list)
        if not list then
            return
        end
        for m = 1, #list do
            if #keys >= 45 then
                break
            end
            local mat = list[m]
            local mid = mat and (mat.itemID or mat.id)
            if mid and not isVendorSource(mat.source) then
                addKey(mid, 0, 0)
            end
        end
    end

    local rowsData = state.rowsData or {}
    local visRows = getVisibleRows()
    local firstIdx = math.max(1, (state.scrollOffset or 0) + 1)
    local lastIdx = math.min(#rowsData, firstIdx + visRows - 1)
    for idx = firstIdx, lastIdx do
        if #keys >= 45 then
            break
        end
        local row = rowsData[idx]
        if row and not (row.holdInfo and row.holdInfo.isAllBound) then
            local dd = row.detailData
            local skipRow = (dd and dd.kind == "MAT" and isVendorSource(dd.source))
            if not skipRow then
                addKey(row.itemID, row.itemLevel, row.itemSuffix)
            end
            if dd then
                if dd.writEval and dd.writEval.writItemID then
                    addKey(dd.writEval.writItemID, 0, 0)
                end
                if dd.kind == "STEP" and dd.step then
                    addKey(dd.step.outputID, 0, 0)
                    addKey(dd.step.recipeID, 0, 0)
                elseif dd.kind == "GOLD" then
                    addKey(dd.outputID, 0, 0)
                    addKey(dd.recipeID, 0, 0)
                end
            end
        end
    end

    local sel = state.selectedDetailData
    if sel then
        if sel.kind == "STEP" and sel.step and sel.step.details then
            addMatsList(sel.step.details)
        end
        if sel.matsDetail then
            addMatsList(sel.matsDetail)
        end
        if sel.craftSrc and sel.craftSrc.matsDetail then
            addMatsList(sel.craftSrc.matsDetail)
        end
        if sel.writEval and sel.writEval.craftSrc and sel.writEval.craftSrc.matsDetail then
            addMatsList(sel.writEval.craftSrc.matsDetail)
        end
    end

    for idx = firstIdx, lastIdx do
        if #keys >= 45 then
            break
        end
        local row = rowsData[idx]
        local dd = row and row.detailData
        if dd then
            if dd.kind == "STEP" and dd.step and dd.step.details then
                addMatsList(dd.step.details)
            end
            if dd.matsDetail then
                addMatsList(dd.matsDetail)
            end
            if dd.writEval and dd.writEval.craftSrc and dd.writEval.craftSrc.matsDetail then
                addMatsList(dd.writEval.craftSrc.matsDetail)
            end
        end
    end

    return keys
end

local function scheduleVisibleRefresh(delay)
    if not ns.HouseDetect or not ns.HouseDetect.IsAtAH or not ns.HouseDetect.IsAtAH() then
        return
    end
    if visibleRefreshTimer then
        visibleRefreshTimer:Cancel()
        visibleRefreshTimer = nil
    end
    if not C_Timer or not C_Timer.NewTimer then
        local keys = collectVisibleRefreshKeys()
        if #keys > 0 and ns.Scanner and ns.Scanner.RefreshVisibleKeys then
            ns.Scanner.RefreshVisibleKeys(keys)
        end
        return
    end
    visibleRefreshTimer = C_Timer.NewTimer(delay or 0.35, function()
        visibleRefreshTimer = nil
        if frame and frame:IsShown() and ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH() then
            local keys = collectVisibleRefreshKeys()
            if #keys > 0 and ns.Scanner and ns.Scanner.RefreshVisibleKeys then
                ns.Scanner.RefreshVisibleKeys(keys)
            end
        end
    end)
end

local function renderRows()
    local rowsData = state.rowsData
    local total = #rowsData
    local visRows = getVisibleRows()
    local maxOffset = math.max(0, total - visRows)
    if state.scrollOffset > maxOffset then
        state.scrollOffset = maxOffset
    end
    if state.scrollOffset < 0 then
        state.scrollOffset = 0
    end

    for i = 1, MAX_LIST_ROWS do
        local row = ui.rows[i]
        local dataIdx = state.scrollOffset + i
        local data = (i <= visRows) and rowsData[dataIdx] or nil
        if data then
            row._data = data
            row._dataIndex = dataIdx
            local baseX1 = row._col1Offset or 6
            local baseW1 = row._col1Width or 168
            if data.isHeader then
                if row.icon then
                    row.icon:Hide()
                end
                row.col1:ClearAllPoints()
                row.col1:SetPoint("LEFT", row, "LEFT", baseX1, 0)
                row.col1:SetWidth(math.max(10, baseW1))
                row.col1:SetText(data.col1 or "")
                row.col2:SetText(data.col2 or "")
                row.col3:SetText(data.col3 or "")
                row.col4:SetText(data.col4 or "")
                row.col5:SetText(data.col5 or "")
                if row.col6 then
                    row.col6:SetText(data.col6 or "")
                end
                row:SetSelected(false)
                if row.bg then
                    row.bg:SetColorTexture(0.14, 0.12, 0.08, 0.72)
                end
                row:SetAlpha(1.0)
                row:Show()
            else
                local hasIcon = false
                if row.icon then
                    local tex = data.customIcon or ((data.itemID and ns.Compat and ns.Compat.GetItemIcon) and ns.Compat.GetItemIcon(data.itemID) or nil)
                    if tex then
                        row.icon:SetTexture(tex)
                        row.icon:Show()
                        hasIcon = true
                    else
                        row.icon:Hide()
                    end
                end
                local pad = hasIcon and 17 or 0
                row.col1:ClearAllPoints()
                row.col1:SetPoint("LEFT", row, "LEFT", baseX1 + pad, 0)
                row.col1:SetWidth(math.max(10, baseW1 - pad))
                row.col1:SetText(data.col1 or "")
                row.col2:SetText(data.col2 or "")
                row.col3:SetText(data.col3 or "")
                row.col4:SetText(data.col4 or "")
                row.col5:SetText(data.col5 or "")
                if row.col6 then
                    row.col6:SetText(data.col6 or "")
                end
                local isSel
                if isDetailModeTab() and state.selectedRowKey ~= nil then
                    isSel = (data.rowKey == state.selectedRowKey)
                else
                    isSel = (state.selectedItemID and data.itemID == state.selectedItemID)
                end
                row:SetSelected(isSel)
                row:SetAlpha(data.isExpiredArb and 0.72 or (data.dim and 0.60 or 1.0))
                row:Show()
            end
        else
            row._data = nil
            row._dataIndex = nil
            if row.icon then
                row.icon:Hide()
            end
            row:Hide()
        end
    end

    if ui.scrollTrack and ui.scrollThumb then
        if total > visRows then
            ui.scrollTrack:Show()
            local trackH = math.max(40, ui.scrollTrack:GetHeight() or 320)
            local thumbH = math.max(20, math.floor((visRows / total) * trackH))
            local avail = math.max(1, trackH - thumbH)
            local topOffset = math.floor((state.scrollOffset / math.max(1, maxOffset)) * avail)
            ui.scrollThumb:SetHeight(thumbH)
            ui.scrollThumb:ClearAllPoints()
            ui.scrollThumb:SetPoint("TOPLEFT", ui.scrollTrack, "TOPLEFT", 1, -topOffset)
            ui.scrollThumb:SetPoint("TOPRIGHT", ui.scrollTrack, "TOPRIGHT", -1, -topOffset)
            ui.scrollThumb:Show()
        else
            ui.scrollTrack:Hide()
        end
    end

    local firstVis = total > 0 and (state.scrollOffset + 1) or 0
    local lastVis = math.min(total, state.scrollOffset + visRows)
    local def = getTabDef(state.tab)

    if ui.listFooter then
        if state.tab ~= "Profs" and state.tab ~= "Ledger" and state.tab ~= "Boosts" and state.tab ~= "Enchants" and state.tab ~= "Writs" and state.tab ~= "Shopping" then
            local sortText = def.sortDesc or ""
            local activeSort = state.sortBy and state.sortBy[getCurrentViewKey()]
            if activeSort and activeSort.col and def.cols and def.cols[activeSort.col] and def.cols[activeSort.col] ~= "" then
                sortText = string.format("Sorted by %s (%s)", def.cols[activeSort.col], activeSort.asc and "Asc" or "Desc")
            end
            if total > 0 then
                ui.listFooter:SetText(string.format("%d-%d of %d  •  %s", firstVis, lastVis, total, sortText))
            else
                ui.listFooter:SetText(string.format("0 items  •  %s", sortText))
            end
            ui.listFooter:Show()
        else
            ui.listFooter:Hide()
        end
    end
    if state.tab == "Ledger" and ui.ledgerSummary then
        local base = state.ledgerBaseSummary or ""
        if total > 0 then
            ui.ledgerSummary:SetText(string.format("%d-%d of %d  •  %s", firstVis, lastVis, total, base))
        else
            ui.ledgerSummary:SetText(base)
        end
    end
    if state.tab == "Shopping" and ui.shopSummary then
        ui.shopSummary:SetText(state.shopBaseSummary or "")
    end

    if ui.emptyListLbl then
        if #rowsData == 0 then
            local msg = "No matching items."
            if state.tab == "Arb" then
                local aN = ns.DB.CountHouseItems("A")
                local hN = ns.DB.CountHouseItems("H")
                local bwN = ns.DB.CountHouseItems("BW")
                if state.arbFilter == "VENDOR" then
                    msg = string.format(
                        "No AH -> Vendor flips on %s right now.\nHover items in Bags/AH or run a Smart Scan to cache vendor sell values.",
                        ns.HOUSE_NAME[ns.HouseDetect.GetActiveHouse()] or "AH"
                    )
                elseif state.arbFilter == "CRAFT_VEND" then
                    msg = string.format(
                        "No Craft -> Vendor flips profitable on %s right now.\nMost recipes are worth more on the AH or need cheaper mats.",
                        ns.HOUSE_NAME[ns.HouseDetect.GetActiveHouse()] or "AH"
                    )
                else
                    if (aN + hN + bwN) == 0 then
                        msg = "Welcome to AstralEdge!\n\nNo AH market data cached yet. Visit Horde, Alliance, or Blackwater AH (Auto-Scan starts automatically) or click Scan to populate live prices & arbitrage."
                    else
                        local trackedFmt = (ns.FormatHouseShortColored)
                            and string.format("%s:%d  %s:%d  %s:%d", ns.FormatHouseShortColored("A"), aN, ns.FormatHouseShortColored("H"), hN, ns.FormatHouseShortColored("BW"), bwN)
                            or string.format("A:%d  H:%d  N:%d", aN, hN, bwN)
                        msg = string.format(
                            "No arbitrage deals found (%s).\nTracked: %s\n\nTry AH->Vend / Craft->V for single-AH flips, or scan Blackwater AH for Cross-AH deals.",
                            state.arbFilter or "ALL", trackedFmt
                        )
                    end
                end
            elseif state.tab == "Hot" then
                if state.hotFilter == "MYQUEST" then
                    msg = "No buyable or gatherable item objectives found in your active Quest Log."
                else
                    msg = "No matching items for this Market filter."
                end
            elseif state.tab == "Search" then
                msg = "Type an item name and click Search (or press Enter)."
            elseif state.tab == "Ledger" then
                msg = "No recorded holdings or trades yet.\n\nOpen your Bags, Bank, or Mail, or visit an Auction House to auto-scan live prices."
            elseif state.tab == "Shopping" then
                msg = "This shopping list is empty.\n\nHover any item (Vendor, AH, Bags, or AstralEdge):\n• Ctrl+Alt = Add item to Unfiltered\n• Ctrl+Shift = Add crafting mats (auto-named list per item)\nOr click + Item above."
            elseif state.tab == "Writs" and state.eventCat == "CRATES" then
                msg = "No Waylaid Crates discovered yet.\n\nScan the Auction House to load Waylaid Crates and their fill bundles automatically."
            elseif state.tab == "Profs" then
                if state.profCur >= state.profTarget then
                    msg = "Already at or above target skill. Raise target skill or switch profession."
                elseif state.profView == "PROFIT" then
                    if (ns.DB.CountHouseItems("A") + ns.DB.CountHouseItems("H") + ns.DB.CountHouseItems("BW")) == 0 then
                        msg = "No AH prices scanned yet. Visit an Auction House or click Scan to evaluate crafting profits.\n\nTip: Click Scan above to import all recipes from your Profession book."
                    else
                        msg = "No profitable AH crafts with current scanned prices.\n\nTip: Click Scan above to import all recipes from your Profession book."
                    end
                else
                    msg = "No profession steps for this range.\n\nTip: Click Scan above to import all recipes from your Profession book."
                end
            end
            ui.emptyListLbl:SetText(msg)
            ui.emptyListLbl:Show()
        else
            ui.emptyListLbl:Hide()
        end
    end
end

local function hasAnyQuote(itemID)
    if not itemID then
        return false
    end
    return ns.DB.GetQuote(itemID, ns.HouseDetect.GetActiveHouse()) ~= nil
        or ns.DB.GetQuote(itemID, "H") ~= nil
        or ns.DB.GetQuote(itemID, "A") ~= nil
        or ns.DB.GetQuote(itemID, "BW") ~= nil
end

local function pickInitialItemID(rowsData)
    local firstWithID = nil
    for i = 1, #rowsData do
        local id = rowsData[i].itemID
        if id then
            if not firstWithID then
                firstWithID = id
            end
            if hasAnyQuote(id) then
                return id
            end
        end
    end
    local staples = { 13444, 14047, 13463, 13468, 2589, 2840 }
    for i = 1, #staples do
        if hasAnyQuote(staples[i]) then
            return staples[i]
        end
    end
    if ns.DemandCatalog and ns.DemandCatalog.GetAllItemIDs then
        local all = ns.DemandCatalog.GetAllItemIDs()
        for i = 1, #all do
            if hasAnyQuote(all[i]) then
                return all[i]
            end
        end
    end
    return firstWithID
end

local function extractRowItemMeta(data)
    if not data then
        return 0, 0, nil, nil
    end
    local arb = data.detailData and data.detailData.arb or nil
    local sfx = data.itemSuffix or (arb and arb.itemSuffix) or 0
    local ilv = data.itemLevel or (arb and arb.itemLevel) or 0
    local lnk = data.itemLink or (arb and arb.itemLink) or nil
    local nm = (arb and (arb.suffixName or arb.name)) or nil
    return sfx, ilv, lnk, nm
end

function Terminal.SelectItem(itemID, itemSuffix, itemLevel, itemLink, itemName)
    if not itemID then
        return
    end
    local sfx = itemSuffix or 0
    local ilv = itemLevel or 0
    state.selectedItemID = itemID
    state.selectedItemSuffix = sfx
    state.selectedItemLevel = ilv
    state.selectedItemName = itemName
    forceClickRefreshItem = itemID
    forceClickRefreshAt = GetTime and GetTime() or 0
    if chart then
        chart:SetItem(itemID)
    end
    if orderBook then
        orderBook:SetItem(itemID, sfx, ilv, itemLink, itemName)
    end
    if ns.HouseDetect.IsAtAH() then
        ns.Scanner.WatchItem(itemID, sfx, ilv, itemName)
    end
    Terminal.RefreshList(true)
end

function Terminal.RefreshList(force)
    if not frame or not frame:IsShown() then
        return
    end
    if not force and isListHovered() then
        pendingListRefresh = true
        return
    end
    pendingListRefresh = false
    lastRenderedMarketVer = (ns.DB and ns.DB.marketVersion) or 0

    local built = {}
    if state.tab == "Arb" then
        built = buildArbRows()
    elseif state.tab == "Hot" then
        built = buildHotRows()
    elseif state.tab == "Boosts" then
        built = buildBoostsRows()
    elseif state.tab == "Enchants" then
        built = buildEnchantsRows()
    elseif state.tab == "Writs" then
        built = buildWritsRows()
    elseif state.tab == "Profs" then
        built = buildProfRows()
    elseif state.tab == "Ledger" then
        ledgerDirty = false
        ledgerTradesAgeElapsed = 0
        built = buildLedgerRows()
    elseif state.tab == "Shopping" then
        built = buildShoppingRows()
    elseif state.tab == "Search" then
        built = buildSearchRows()
    end
    state.rowsData = applyActiveSort(built)

    if state.tab == "Arb" and state.pinnedArb and state.pinnedArb.pinnedIdx and #state.rowsData > 1 then
        local foundPos = nil
        for i = 1, #state.rowsData do
            if state.rowsData[i].rowKey == state.pinnedArb.rowKey then
                foundPos = i
                break
            end
        end
        if foundPos then
            local targetIdx = math.min(math.max(1, state.pinnedArb.pinnedIdx), #state.rowsData)
            if foundPos ~= targetIdx then
                local itemRow = table.remove(state.rowsData, foundPos)
                table.insert(state.rowsData, targetIdx, itemRow)
            end
        end
    end

    if applyColumnLayout then
        applyColumnLayout(getTabDef(state.tab))
    end

    if isDetailModeTab() then
        local chosen = nil
        if state.selectedRowKey then
            for i = 1, #state.rowsData do
                if state.rowsData[i].rowKey == state.selectedRowKey then
                    chosen = state.rowsData[i]
                    break
                end
            end
        end
        if not chosen and #state.rowsData > 0 then
            for i = 1, #state.rowsData do
                if state.rowsData[i] and not state.rowsData[i].isHeader then
                    chosen = state.rowsData[i]
                    break
                end
            end
        end
        state.selectedRowKey = chosen and chosen.rowKey or nil
        state.selectedDetailData = chosen and chosen.detailData or nil
        if chosen and chosen.itemID and not state.selectedSubItemID then
            local selSfx, selIlv, selLnk, selName = extractRowItemMeta(chosen)
            local changed = (chosen.itemID ~= state.selectedItemID) or (selSfx ~= (state.selectedItemSuffix or 0))
            state.selectedItemID = chosen.itemID
            state.selectedItemSuffix = selSfx
            state.selectedItemLevel = selIlv
            state.selectedItemName = selName
            if changed then
                if chart then chart:SetItem(chosen.itemID) end
                if orderBook then orderBook:SetItem(chosen.itemID, selSfx, selIlv, selLnk, selName) end
                if ns.HouseDetect.IsAtAH() then
                    ns.Scanner.WatchItem(chosen.itemID, selSfx, selIlv, selName)
                end
            end
        end
        if renderDetailPanel then
            renderDetailPanel(state.selectedDetailData)
        end
    end

    if not state.selectedItemID then
        local initID = pickInitialItemID(state.rowsData)
        if initID then
            state.selectedItemID = initID
            state.selectedItemSuffix = 0
            state.selectedItemLevel = 0
            state.selectedItemName = nil
            if chart then chart:SetItem(initID) end
            if orderBook then orderBook:SetItem(initID) end
            if ns.HouseDetect.IsAtAH() then
                ns.Scanner.WatchItem(initID)
            end
        end
    end

    if updateCenterPaneVisibility then
        updateCenterPaneVisibility()
    end

    renderRows()
    updateIdleStatusBar()
    if state.tab == "Profs" and ui.syncProfControls then
        ui.syncProfControls()
    end
    if ui.settingsMenu and ui.settingsMenu:IsShown() and ui.syncSettingsUI then
        ui.syncSettingsUI()
    end
end

local function attachTip(widget, title, body)
    if not widget then
        return
    end
    widget:HookScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(title, 1, 0.82, 0)
        if body and body ~= "" then
            GameTooltip:AddLine(body, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    widget:HookScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
end

local layoutHouseBtns

function Terminal.RefreshHeader()
    if not frame or not frame:IsShown() then
        return
    end
    if layoutHouseBtns then
        layoutHouseBtns()
    end
    local atAH = ns.HouseDetect.IsAtAH()
    local house = ns.HouseDetect.GetActiveHouse()
    local viewMode = (ns.HouseDetect.GetViewMode and ns.HouseDetect.GetViewMode()) or house
    local feePct = math.floor((ns.HOUSE_FEE[house] or 0.05) * 100)
    local mKey = ns.DB and ns.DB.GetMarketKey and ns.DB.GetMarketKey() or ""

    if ui.houseBtns then
        for k, btn in pairs(ui.houseBtns) do
            local isSel = (k == viewMode)
            btn:SetActive(isSel, ns.Theme.C.gold)
            if k == "A" or k == "H" or k == "BW" then
                local cnt = (ns.DB and ns.DB.CountHouseItems) and ns.DB.CountHouseItems(k) or 0
                btn:SetAlpha((isSel or cnt > 0) and 1.0 or 0.50)
            else
                btn:SetAlpha(1.0)
            end
        end
    end

    local staleList, freshCount, maxAge = getStaleAccessibleSummary()
    local useOlder = not (ns.DB and ns.DB.settings and ns.DB.settings.useOlderPrices == false)
    local staleNote = ""
    if viewMode == "BEST" and #staleList > 0 then
        local sParts = {}
        for i = 1, #staleList do
            local item = staleList[i]
            sParts[#sParts + 1] = string.format("%s %s", item.house, ns.FormatAge(item.age))
        end
        if not useOlder and freshCount > 0 then
            staleNote = string.format("  |cfff0b90b• %s (excl)|r", table.concat(sParts, ", "))
        else
            staleNote = string.format("  |cfff0b90b• %s old|r", table.concat(sParts, ", "))
        end
    end

    if atAH then
        local physHouse = (ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or house
        local physFee = math.floor((ns.HOUSE_FEE[physHouse] or 0.05) * 100)
        local viewNote = ""
        if viewMode == "BEST" then
            viewNote = " • Best view" .. staleNote
        elseif viewMode ~= physHouse then
            viewNote = " • Viewing " .. (ns.HOUSE_NAME[viewMode] or viewMode)
        end
        ui.statusInfoLbl:SetText(string.format("%sAt %s (%d%%)|r  |cff8b949e•  %s|r%s", ns.HOUSE_COLOR[physHouse] or "", ns.HOUSE_NAME[physHouse] or physHouse, physFee, mKey, viewNote))
    else
        local viewDesc = (viewMode == "BEST") and "|cff00d4aaBest AHs|r" or ((ns.HOUSE_COLOR[house] or "") .. (ns.HOUSE_NAME[house] or house) .. "|r")
        ui.statusInfoLbl:SetText(string.format("%s  |cff8b949e•  %s|r%s", viewDesc, mKey, staleNote))
    end

    if ui.modeBtn then
        local mode = ns.DB.settings.arbMode
        ui.modeBtn:SetText(mode == "transfer" and "Mode: 2-Acct" or "Mode: Single")
        ui.modeBtn:SetActive(mode == "transfer", ns.Theme.C.gold)
    end

    if ui.olderBtn then
        if useOlder then
            ui.olderBtn:SetText("Older: ON")
            ui.olderBtn:SetActive(#staleList > 0, ns.Theme.C.gold)
        else
            ui.olderBtn:SetText("Fresh <=" .. formatAgeThreshold(maxAge))
            ui.olderBtn:SetActive(true, ns.Theme.C.gold)
        end
    end

    if ui.autoCheck then
        ui.autoCheck:SetChecked(ns.DB.settings.autoScan ~= false)
    end

    local showNative = (atAH and AuctionHouseFrame ~= nil)
    ui.nativeAhBtn:SetShown(showNative)
    if ui.scanBtn and ui.topBar then
        ui.scanBtn:ClearAllPoints()
        if showNative then
            ui.scanBtn:SetPoint("RIGHT", ui.nativeAhBtn, "LEFT", -6, 0)
        else
            ui.scanBtn:SetPoint("RIGHT", ui.topBar, "RIGHT", 0, 0)
        end
    end
    updateIdleStatusBar()
    if ui.settingsMenu and ui.settingsMenu:IsShown() and ui.syncSettingsUI then
        ui.syncSettingsUI()
    end
end

applyColumnLayout = function(tabDef)
    if not tabDef then
        tabDef = getTabDef(state.tab)
    end
    local widths = tabDef.widths or { 168, 56, 76, 76, 30, 0 }
    local justs = tabDef.just or { "LEFT", "LEFT", "RIGHT", "RIGHT", "RIGHT", "RIGHT" }
    local leftW = (ui.leftPane and ui.leftPane:GetWidth()) or 456
    local availW = math.max(360, math.floor(leftW - 28))

    local fixedSum = 0
    local visCount = 0
    for c = 1, MAX_LIST_COLS do
        if (tabDef.cols[c] or "") ~= "" then
            visCount = visCount + 1
            if c > 1 then
                fixedSum = fixedSum + (widths[c] or 50)
            end
        end
    end
    local gapTotal = math.max(0, visCount - 1) * COL_GAP
    local w1 = math.max(120, availW - fixedSum - gapTotal)
    local colWidths = { w1, widths[2] or 0, widths[3] or 0, widths[4] or 0, widths[5] or 0, widths[6] or 0 }
    local colOffsets = { 0, 0, 0, 0, 0, 0 }
    local xPos = 0
    for c = 1, MAX_LIST_COLS do
        if (tabDef.cols[c] or "") ~= "" then
            colOffsets[c] = xPos
            xPos = xPos + colWidths[c] + COL_GAP
        end
    end

    local activeSort = state.sortBy and state.sortBy[getCurrentViewKey()]
    for c = 1, MAX_LIST_COLS do
        local hdr = ui.colHeaders[c]
        if hdr then
            local baseTitle = tabDef.cols[c] or ""
            hdr._baseTitle = baseTitle
            if baseTitle == "" then
                hdr:Hide()
            else
                hdr:Show()
                if ui.colBar then
                    hdr:ClearAllPoints()
                    hdr:SetPoint("LEFT", ui.colBar, "LEFT", colOffsets[c], 0)
                end
                local j = justs[c] or (c <= 2 and "LEFT" or "RIGHT")
                if hdr.label and hdr.label.SetJustifyH then
                    hdr.label:SetJustifyH(j)
                end
                local sortDir = (activeSort and activeSort.col == c) and (activeSort.asc and "ASC" or "DESC") or nil
                if sortDir and not hdr.hasNativeArrow then
                    hdr:SetText(baseTitle .. (activeSort.asc and " ^" or " v"))
                else
                    hdr:SetText(baseTitle)
                end
                if hdr.SetSortState then
                    hdr:SetSortState(sortDir)
                end
                hdr:SetWidth(colWidths[c])
            end
        end
    end
    for i = 1, MAX_LIST_ROWS do
        local row = ui.rows[i]
        if row then
            for c = 1, MAX_LIST_COLS do
                local lbl = row["col" .. c]
                if lbl then
                    if (tabDef.cols[c] or "") == "" then
                        lbl:Hide()
                    else
                        lbl:Show()
                        lbl:ClearAllPoints()
                        if c == 1 then
                            row._col1Offset = colOffsets[c] + 6
                            row._col1Width = math.max(10, colWidths[c] - 12)
                            local pad = (row.icon and row.icon:IsShown()) and 17 or 0
                            lbl:SetPoint("LEFT", row, "LEFT", row._col1Offset + pad, 0)
                            lbl:SetWidth(math.max(10, row._col1Width - pad))
                        else
                            lbl:SetPoint("LEFT", row, "LEFT", colOffsets[c] + 6, 0)
                            lbl:SetWidth(math.max(10, colWidths[c] - 12))
                        end
                        if lbl.SetJustifyH then
                            lbl:SetJustifyH(justs[c] or (c <= 2 and "LEFT" or "RIGHT"))
                        end
                    end
                end
            end
        end
    end
end

local function switchTab(tabName)
    clearPinnedArb()
    state.tab = tabName
    state.scrollOffset = 0
    state.selectedRowKey = nil
    state.selectedSubItemID = nil
    if isDetailModeTab() then
        state.centerMode = "DETAIL"
    end
    for i = 1, #TAB_DEFS do
        local def = TAB_DEFS[i]
        local tabBtn = ui.bottomTabs[def.key]
        if tabBtn then
            tabBtn:SetSelected(def.key == tabName)
        end
    end
    applyColumnLayout(getTabDef(tabName))
    if ui.arbBar then ui.arbBar:SetShown(tabName == "Arb") end
    if ui.hotBar then ui.hotBar:SetShown(tabName == "Hot") end
    if ui.boostsBar then ui.boostsBar:SetShown(tabName == "Boosts") end
    if ui.enchantsBar then ui.enchantsBar:SetShown(tabName == "Enchants") end
    if ui.boostSlotsMenu and tabName ~= "Boosts" then ui.boostSlotsMenu:Hide() end
    if ui.arbCfgMenu and tabName ~= "Arb" then ui.arbCfgMenu:Hide() end
    if ui.hotWatchMenu and tabName ~= "Hot" then ui.hotWatchMenu:Hide() end
    if ui.eventCatMenu and tabName ~= "Writs" then ui.eventCatMenu:Hide() end
    if ui.profMenu and tabName ~= "Profs" then ui.profMenu:Hide() end
    if tabName == "Enchants" and ui.syncEnchantControls then ui.syncEnchantControls() end
    if tabName == "Boosts" and ui.syncBoostControls then ui.syncBoostControls() end
    if ui.writsBar then ui.writsBar:SetShown(tabName == "Writs") end
    if ui.profsBar then ui.profsBar:SetShown(tabName == "Profs") end
    if tabName == "Profs" then
        syncDefaultProfession()
        if ui.syncProfControls then ui.syncProfControls() end
        if ui.syncProfSecureAttrs then ui.syncProfSecureAttrs() end
    end
    if ui.ledgerBar then ui.ledgerBar:SetShown(tabName == "Ledger") end
    if ui.shopBar then ui.shopBar:SetShown(tabName == "Shopping") end
    if ui.searchBar then ui.searchBar:SetShown(tabName == "Search") end
    if ui.shopListMenu and tabName ~= "Shopping" then ui.shopListMenu:Hide() end
    if ui.shopMoveMenu then ui.shopMoveMenu:Hide() end
    if ui.profSummary then ui.profSummary:SetShown(tabName == "Profs") end
    if ui.ledgerSummary then ui.ledgerSummary:SetShown(tabName == "Ledger") end
    if ui.shopSummary then ui.shopSummary:SetShown(tabName == "Shopping") end
    if ui.boostsSummary then ui.boostsSummary:SetShown(tabName == "Boosts") end
    if ui.enchantsSummary then ui.enchantsSummary:SetShown(tabName == "Enchants") end
    if ui.writsSummary then ui.writsSummary:SetShown(tabName == "Writs") end
    if ui.listFooter then ui.listFooter:SetShown(tabName ~= "Profs" and tabName ~= "Ledger" and tabName ~= "Boosts" and tabName ~= "Enchants" and tabName ~= "Writs" and tabName ~= "Shopping") end
    if updateCenterPaneVisibility then
        updateCenterPaneVisibility()
    end
    Terminal.RefreshList(true)
    scheduleVisibleRefresh(0.35)
end

local function createMinimapButton()
    if minimapBtn or not Minimap then
        return
    end
    local btn = CreateFrame("Button", "AstralEdgeMinimapBtn", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("CENTER", btn, "CENTER", 0, 0)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
    if SetPortraitToTexture then
        SetPortraitToTexture(icon, AE_ICON_TEX)
    else
        icon:SetTexture(AE_ICON_TEX)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    icon:SetAlpha(1.0)

    local border = btn:CreateTexture(nil, "OVERLAY")
    border:SetSize(52, 52)
    border:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local function updatePos(angleDeg)
        local rad = math.rad(angleDeg or 215)
        local w = ((Minimap:GetWidth() or 198) / 2) + 5
        local h = ((Minimap:GetHeight() or 198) / 2) + 5
        local cosA, sinA = math.cos(rad), math.sin(rad)
        local x, y = cosA * w, sinA * h
        if GetMinimapShape and GetMinimapShape() == "SQUARE" then
            local dw = math.sqrt(2 * w * w) - 10
            local dh = math.sqrt(2 * h * h) - 10
            x = math.max(-w, math.min(cosA * dw, w))
            y = math.max(-h, math.min(sinA * dh, h))
        end
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end
    updatePos((ns.DB and ns.DB.settings and ns.DB.settings.minimapAngle) or 215)
    if Minimap.HookScript then
        Minimap:HookScript("OnSizeChanged", function()
            updatePos((ns.DB and ns.DB.settings and ns.DB.settings.minimapAngle) or 215)
        end)
    end

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale() or 1
            local cx, cy = Minimap:GetCenter()
            if cx and cy then
                local ang = math.deg(math.atan2((my / scale) - cy, (mx / scale) - cx))
                if ns.DB and ns.DB.settings then
                    ns.DB.settings.minimapAngle = ang
                end
                updatePos(ang)
            end
        end)
    end)
    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)
    btn:SetScript("OnClick", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            Terminal.OpenProf()
        else
            Terminal.Toggle()
        end
    end)
    btn:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("|cff00d4aaAstralEdge|r")
        local aN = ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems("A") or 0
        local hN = ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems("H") or 0
        local bwN = ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems("BW") or 0
        local trackedFmt = (ns.FormatHouseShortColored)
            and string.format("%s:%d  %s:%d  %s:%d", ns.FormatHouseShortColored("A"), aN, ns.FormatHouseShortColored("H"), hN, ns.FormatHouseShortColored("BW"), bwN)
            or string.format("A:%d  H:%d  N:%d", aN, hN, bwN)
        GameTooltip:AddLine("Tracked: " .. trackedFmt, 1, 1, 1)
        GameTooltip:AddLine("Left-Click: Toggle Terminal (/ae)", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Right-Click: Professions Planner", 0.8, 0.8, 0.8)
        GameTooltip:AddLine("Drag: Move icon around minimap", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    minimapBtn = btn
end

local function ensureSetCostPopup()
    if not StaticPopupDialogs or StaticPopupDialogs["ASTRALEDGE_SET_COST"] then
        return
    end
    local function fmtDefaultPrice(copper)
        if not copper or copper <= 0 then
            return ""
        end
        if copper >= 10000 then
            return string.format("%.2fg", copper / 10000)
        elseif copper >= 100 then
            return string.format("%.2fs", copper / 100)
        end
        return string.format("%dc", copper)
    end
    local function applyCost(editBox, data)
        local txt = editBox and editBox:GetText() or ""
        local copper = ns.ParseGoldInput and ns.ParseGoldInput(txt)
        if copper == nil then
            ns.Print("Invalid price. Examples: 6.80s, 1.5g, 680c, or 0")
            return false
        end
        if data and data.itemID and ns.Ledger and ns.Ledger.SetCostBasis then
            ns.Ledger.SetCostBasis(data.itemID, copper)
            local desc = (copper == 0)
                and "Cleared cost basis"
                or ("Set Avg Cost Basis to " .. ns.FormatMoney(copper, true) .. "/ea")
            ns.Print(string.format("%s: %s.", data.itemName or ("Item #" .. tostring(data.itemID)), desc))
            if Terminal and Terminal.RefreshList then
                Terminal.RefreshList(true)
            end
            if orderBook and orderBook.Refresh then
                orderBook:Refresh()
            end
        end
        return true
    end
    StaticPopupDialogs["ASTRALEDGE_SET_COST"] = {
        text = "Set Avg Cost Basis per unit for %s:\n(e.g. 6.80s, 1.5g, 680c, or 0 to clear)",
        button1 = "Save",
        button2 = "Cancel",
        hasEditBox = true,
        maxLetters = 32,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
        OnShow = function(self, data)
            local eb = self.editBox or (self:GetName() and _G[self:GetName() .. "EditBox"])
            if eb then
                eb:SetText(fmtDefaultPrice(data and data.curAvg))
                eb:SetFocus()
                eb:HighlightText()
            end
        end,
        OnAccept = function(self, data)
            local eb = self.editBox or (self:GetName() and _G[self:GetName() .. "EditBox"])
            applyCost(eb, data)
        end,
        EditBoxOnEnterPressed = function(self, data)
            local parent = self:GetParent()
            if applyCost(self, data or (parent and parent.data)) then
                if parent and parent.Hide then parent:Hide() end
            end
        end,
        EditBoxOnEscapePressed = function(self)
            local parent = self:GetParent()
            if parent and parent.Hide then parent:Hide() end
        end,
    }
end

local function ensureShoppingPopups()
    if not StaticPopupDialogs or StaticPopupDialogs["ASTRALEDGE_SHOP_NEW_LIST"] then
        return
    end
    local function getBox(popup)
        return popup and (popup.editBox or (popup:GetName() and _G[popup:GetName() .. "EditBox"]))
    end

    StaticPopupDialogs["ASTRALEDGE_SHOP_NEW_LIST"] = {
        text = "Create new Shopping List:",
        button1 = "Create",
        button2 = "Cancel",
        hasEditBox = true,
        maxLetters = 40,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
        OnShow = function(self)
            local eb = getBox(self)
            if eb then
                eb:SetText("")
                eb:SetFocus()
            end
        end,
        OnAccept = function(self, data)
            local eb = getBox(self)
            local txt = eb and eb:GetText() or ""
            if ns.Shopping and ns.Shopping.CreateList then
                local created, err = ns.Shopping.CreateList(txt)
                if not created then
                    if err then ns.Print(err) end
                elseif data and data.moveItemID then
                    ns.Shopping.MoveItem(data.fromListId or "unfiltered", created.id, data.moveItemID)
                elseif data and data.addItemID then
                    ns.Shopping.AddItem(created.id, data.addItemID, { name = data.addItemName, link = data.addItemLink, suffix = data.addItemSuffix, qty = data.addItemQty or 1 })
                elseif data and data.addMats then
                    ns.Shopping.AddMats(created.id, data.addMats, data.addMatsLabel)
                end
            end
        end,
        EditBoxOnEnterPressed = function(self, data)
            local parent = self:GetParent()
            local d = data or (parent and parent.data)
            if StaticPopupDialogs["ASTRALEDGE_SHOP_NEW_LIST"].OnAccept(parent, d) ~= false then
                if parent and parent.Hide then parent:Hide() end
            end
        end,
        EditBoxOnEscapePressed = function(self)
            local parent = self:GetParent()
            if parent and parent.Hide then parent:Hide() end
        end,
    }

    StaticPopupDialogs["ASTRALEDGE_SHOP_RENAME_LIST"] = {
        text = "Rename Shopping List '%s':",
        button1 = "Save",
        button2 = "Cancel",
        hasEditBox = true,
        maxLetters = 40,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
        OnShow = function(self, data)
            local eb = getBox(self)
            if eb then
                eb:SetText((data and data.curName) or "")
                eb:SetFocus()
                eb:HighlightText()
            end
        end,
        OnAccept = function(self, data)
            local eb = getBox(self)
            local txt = eb and eb:GetText() or ""
            if data and data.listId and ns.Shopping and ns.Shopping.RenameList then
                local ok, err = ns.Shopping.RenameList(data.listId, txt)
                if not ok and err then
                    ns.Print(err)
                end
            end
        end,
        EditBoxOnEnterPressed = function(self, data)
            local parent = self:GetParent()
            StaticPopupDialogs["ASTRALEDGE_SHOP_RENAME_LIST"].OnAccept(parent, data or (parent and parent.data))
            if parent and parent.Hide then parent:Hide() end
        end,
        EditBoxOnEscapePressed = function(self)
            local parent = self:GetParent()
            if parent and parent.Hide then parent:Hide() end
        end,
    }

    StaticPopupDialogs["ASTRALEDGE_SHOP_DELETE_LIST"] = {
        text = "Delete Shopping List '%s' and all its items?",
        button1 = "Delete",
        button2 = "Cancel",
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
        OnAccept = function(_, data)
            if data and data.listId and ns.Shopping and ns.Shopping.DeleteList then
                ns.Shopping.DeleteList(data.listId)
            end
        end,
    }

    StaticPopupDialogs["ASTRALEDGE_SHOP_ADD_ITEM"] = {
        text = "Add item to '%s':\n(Exact item name, Item ID, or Shift-click item link)",
        button1 = "Add",
        button2 = "Cancel",
        hasEditBox = true,
        maxLetters = 128,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
        OnShow = function(self)
            local eb = getBox(self)
            if eb then
                eb:SetText("")
                eb:SetFocus()
            end
        end,
        OnAccept = function(self, data)
            local eb = getBox(self)
            local txt = eb and eb:GetText() or ""
            if not (ns.Shopping and ns.Shopping.ResolveItemInput) then
                return
            end
            local id, nm, lnk = ns.Shopping.ResolveItemInput(txt)
            if id and id > 0 then
                ns.Shopping.AddItem((data and data.listId) or "unfiltered", id, { name = nm, link = lnk })
            else
                ns.Print("Could not resolve item '" .. txt .. "'. Try an Item ID (e.g. 6889), exact cached name, or Shift-click an item link.")
            end
        end,
        EditBoxOnEnterPressed = function(self, data)
            local parent = self:GetParent()
            StaticPopupDialogs["ASTRALEDGE_SHOP_ADD_ITEM"].OnAccept(parent, data or (parent and parent.data))
            if parent and parent.Hide then parent:Hide() end
        end,
        EditBoxOnEscapePressed = function(self)
            local parent = self:GetParent()
            if parent and parent.Hide then parent:Hide() end
        end,
    }

    StaticPopupDialogs["ASTRALEDGE_SHOP_SET_QTY"] = {
        text = "Set target quantity for %s:",
        button1 = "Save",
        button2 = "Cancel",
        hasEditBox = true,
        maxLetters = 12,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
        OnShow = function(self, data)
            local eb = getBox(self)
            if eb then
                eb:SetText(tostring((data and data.curQty) or 1))
                eb:SetFocus()
                eb:HighlightText()
            end
        end,
        OnAccept = function(self, data)
            local eb = getBox(self)
            local qty = tonumber(eb and eb:GetText() or "")
            if data and data.itemID and qty and qty > 0 and ns.Shopping and ns.Shopping.SetQty then
                ns.Shopping.SetQty(data.listId, data.itemID, qty)
            end
        end,
        EditBoxOnEnterPressed = function(self, data)
            local parent = self:GetParent()
            StaticPopupDialogs["ASTRALEDGE_SHOP_SET_QTY"].OnAccept(parent, data or (parent and parent.data))
            if parent and parent.Hide then parent:Hide() end
        end,
        EditBoxOnEscapePressed = function(self)
            local parent = self:GetParent()
            if parent and parent.Hide then parent:Hide() end
        end,
    }

    StaticPopupDialogs["ASTRALEDGE_SHOP_SET_MAX"] = {
        text = "Set Max Buy Price per unit for %s:\n(e.g. 5s, 1.2g, 500c, or 0 for any price)",
        button1 = "Save",
        button2 = "Cancel",
        hasEditBox = true,
        maxLetters = 32,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
        OnShow = function(self, data)
            local eb = getBox(self)
            if eb then
                local curMax = data and data.curMax or 0
                local defTxt = ""
                if curMax and curMax > 0 then
                    if curMax >= 10000 then
                        defTxt = string.format("%.2fg", curMax / 10000)
                    elseif curMax >= 100 then
                        defTxt = string.format("%.2fs", curMax / 100)
                    else
                        defTxt = tostring(curMax) .. "c"
                    end
                end
                eb:SetText(defTxt)
                eb:SetFocus()
                eb:HighlightText()
            end
        end,
        OnAccept = function(self, data)
            local eb = getBox(self)
            local txt = eb and eb:GetText() or ""
            local copper = ns.ParseGoldInput and ns.ParseGoldInput(txt) or nil
            if data and data.itemID and copper ~= nil and ns.Shopping and ns.Shopping.SetMaxPrice then
                ns.Shopping.SetMaxPrice(data.listId, data.itemID, copper)
            elseif txt ~= "" then
                ns.Print("Invalid price format. Try 5s, 1.2g, 500c, or 0.")
            end
        end,
        EditBoxOnEnterPressed = function(self, data)
            local parent = self:GetParent()
            StaticPopupDialogs["ASTRALEDGE_SHOP_SET_MAX"].OnAccept(parent, data or (parent and parent.data))
            if parent and parent.Hide then parent:Hide() end
        end,
        EditBoxOnEscapePressed = function(self)
            local parent = self:GetParent()
            if parent and parent.Hide then parent:Hide() end
        end,
    }
end

local function buildUI()
    if ns.DB and ns.DB.EnsureInit then
        ns.DB.EnsureInit()
    end
    ensureSetCostPopup()
    ensureShoppingPopups()
    local T = ns.Theme
    local C = T.C

    local ok, created = pcall(CreateFrame, "Frame", "AstralEdgeFrame", UIParent, "ButtonFrameTemplate")
    if ok and created then
        frame = created
        if ButtonFrameTemplate_HideButtonBar then
            ButtonFrameTemplate_HideButtonBar(frame)
        end
        if frame.Inset then
            frame.Inset:Hide()
        end
        if frame.portrait and SetPortraitToTexture then
            SetPortraitToTexture(frame.portrait, AE_ICON_TEX)
        elseif frame.SetPortraitToAsset then
            frame:SetPortraitToAsset(AE_ICON_TEX)
        end
        if frame.SetTitle then
            frame:SetTitle("AstralEdge")
        elseif frame.TitleText then
            frame.TitleText:SetText("AstralEdge")
        end
    else
        frame = CreateFrame("Frame", "AstralEdgeFrame", UIParent)
        T.PaintPanel(frame, C.bg, C.border)
    end

    frame:SetSize(1040, 560)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    frame:SetFrameStrata("MEDIUM")
    if frame.SetToplevel then
        frame:SetToplevel(true)
    end
    frame:SetMovable(true)
    frame:SetResizable(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(980, 550, 1600, 1000)
    elseif frame.SetMinResize then
        frame:SetMinResize(980, 550)
    end
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    if UISpecialFrames then
        tinsert(UISpecialFrames, "AstralEdgeFrame")
    end
    if frame.HookScript then
        frame:HookScript("OnHide", function()
            clearPinnedArb()
            if ui.profMenu then ui.profMenu:Hide() end
            if ui.hotWatchMenu then ui.hotWatchMenu:Hide() end
        end)
    end

    -- Top Toolbar Row (shifted right of portrait ring + clean status text + actions)
    local top = CreateFrame("Frame", nil, frame)
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", 58, -28)
    top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -28)
    top:SetHeight(24)
    ui.topBar = top

    local houseOpts = {
        { k = "H",    l = (ns.FormatHouseTag and ns.FormatHouseTag("H", false, 11)) or "H",    title = "Horde AH View",               w = 40, tip = "View Horde AH prices (5% fee)." },
        { k = "BW",   l = (ns.FormatHouseTag and ns.FormatHouseTag("BW", false, 11)) or "N",  title = "Neutral (Blackwater) AH View", w = 40, tip = "View Neutral (Blackwater) AH prices (15% fee)." },
        { k = "A",    l = (ns.FormatHouseTag and ns.FormatHouseTag("A", false, 11)) or "A",    title = "Alliance AH View",            w = 40, tip = "View Alliance AH prices (5% fee)." },
        { k = "BEST", l = "|cff00d4aaBest|r",                                                  title = "Best AH View",                w = 44, tip = "Best across accessible AHs: buys use the cheapest price across your faction AH + Neutral ([H]/[N]/[A]). Selling & valuations prefer your main faction AH by default (configurable in Settings)." },
    }
    ui.houseBtns = {}
    local hpx = 0
    local lastHouseBtn = nil
    for i = 1, #houseOpts do
        local o = houseOpts[i]
        local hb = T.CreatePill(top, o.w, 21, o.l, function()
            clearPinnedArb()
            ns.HouseDetect.SetOverrideHouse(o.k)
            if chart then
                if o.k == "BEST" then
                    chart:SetHouse(ns.HouseDetect.GetBestSellHouse and ns.HouseDetect.GetBestSellHouse() or ns.HouseDetect.GetPreferredHouse())
                    if ns.DB and ns.DB.CountHouseItems and ns.DB.CountHouseItems("BW") > 0 and chart.SetCompareHouse then
                        chart:SetCompareHouse("BW")
                    end
                else
                    chart:SetHouse(o.k)
                    if chart.SetCompareHouse then
                        chart:SetCompareHouse("NONE")
                    end
                end
            end
            Terminal.RefreshHeader()
            Terminal.RefreshList(true)
            if orderBook then orderBook:Refresh() end
        end)
        hb:SetPoint("LEFT", top, "LEFT", hpx, 0)
        attachTip(hb, o.title or (o.l .. " AH View"), o.tip)
        hpx = hpx + o.w + 2
        ui.houseBtns[o.k] = hb
        lastHouseBtn = hb
    end

    local statusInfoLbl = T.CreateLabel(top, 10, C.text, "LEFT")
    statusInfoLbl:SetPoint("LEFT", lastHouseBtn, "RIGHT", 8, 0)
    ui.statusInfoLbl = statusInfoLbl

    layoutHouseBtns = function()
        if not ui.houseBtns then
            return
        end
        local acc = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
        local accSet = {}
        for i = 1, #acc do
            accSet[acc[i]] = true
        end
        local x = 0
        local lastVis = nil
        for i = 1, #houseOpts do
            local o = houseOpts[i]
            local hb = ui.houseBtns[o.k]
            if hb then
                local visible = (o.k == "BEST") or (accSet[o.k] == true)
                if visible then
                    hb:ClearAllPoints()
                    hb:SetPoint("LEFT", top, "LEFT", x, 0)
                    hb:Show()
                    x = x + o.w + 2
                    lastVis = hb
                else
                    hb:Hide()
                end
            end
        end
        if lastVis and ui.statusInfoLbl then
            ui.statusInfoLbl:ClearAllPoints()
            ui.statusInfoLbl:SetPoint("LEFT", lastVis, "RIGHT", 8, 0)
            if ui.olderBtn then
                ui.statusInfoLbl:SetPoint("RIGHT", ui.olderBtn, "LEFT", -8, 0)
            end
        end
    end
    layoutHouseBtns()

    local settingsBtn = T.CreateIconButton(frame, 22, "Interface\\Buttons\\UI-OptionsButton", function()
        if Terminal.ToggleSettings then
            Terminal.ToggleSettings()
        end
    end)
    if frame.CloseButton then
        settingsBtn:SetPoint("RIGHT", frame.CloseButton, "LEFT", -2, 0)
        settingsBtn:SetFrameLevel((frame.CloseButton:GetFrameLevel() or 10) + 1)
    else
        settingsBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, -4)
    end
    attachTip(settingsBtn, "Settings", "Configure auto-scan, tooltips, sync, and database retention.")
    ui.settingsBtn = settingsBtn

    local settingsMenu = CreateFrame("Frame", nil, frame)
    settingsMenu:SetFrameStrata("DIALOG")
    settingsMenu:SetFrameLevel(200)
    settingsMenu:EnableMouse(true)
    settingsMenu:SetSize(304, 446)
    settingsMenu:SetPoint("TOPRIGHT", settingsBtn, "BOTTOMRIGHT", 0, -4)
    T.PaintPanel(settingsMenu, C.panel, C.gold)
    settingsMenu:Hide()
    ui.settingsMenu = settingsMenu

    local sTitle = T.CreateLabel(settingsMenu, 10, C.gold, "LEFT")
    sTitle:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -10)
    sTitle:SetText("AstralEdge v" .. tostring(ns.VERSION or "0.1.1") .. " Settings")
    local sSub = T.CreateLabel(settingsMenu, 9, C.muted, "LEFT")
    sSub:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -24)
    sSub:SetText("Scanning, sync, tooltip sections & database retention")

    local sSec1 = T.CreateLabel(settingsMenu, 9, C.gold, "LEFT")
    sSec1:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -44)
    sSec1:SetText("Scanning & Sync")

    local settingSyncFns = {}
    local function addSettingCb(lblTxt, yOff, getter, setter)
        local cb = T.CreateCheckBox(settingsMenu, lblTxt, getter(), function(checked)
            setter(checked)
            if ui.syncSettingsUI then
                ui.syncSettingsUI()
            end
        end)
        cb:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 10, yOff)
        settingSyncFns[#settingSyncFns + 1] = function()
            cb:SetChecked(getter() == true)
        end
        return cb
    end

    addSettingCb("Auto-Scan every 15m at AH", -58,
        function() return ns.DB.settings.autoScan ~= false end,
        function(v)
            ns.DB.settings.autoScan = v
            Terminal.RefreshHeader()
        end)
    addSettingCb("Auto-open AstralEdge at AH", -80,
        function() return ns.DB.settings.openOnAH == true end,
        function(v) ns.DB.settings.openOnAH = v end)
    addSettingCb("Guild Price Sync (Beta)", -102,
        function() return (ns.GuildSync and ns.GuildSync.IsEnabled and ns.GuildSync.IsEnabled()) == true end,
        function(v)
            if ns.GuildSync and ns.GuildSync.SetEnabled then
                ns.GuildSync.SetEnabled(v)
            end
        end)
    addSettingCb("Battle.net Cross-Account Sync (Beta)", -124,
        function() return (ns.GuildSync and ns.GuildSync.IsBNetEnabled and ns.GuildSync.IsBNetEnabled()) == true end,
        function(v)
            if ns.GuildSync and ns.GuildSync.SetBNetEnabled then
                ns.GuildSync.SetBNetEnabled(v)
            end
        end)
    addSettingCb("Prefer faction AH for selling in Best mode", -146,
        function() return ns.DB.settings.preferFactionSellInBest ~= false end,
        function(v)
            ns.DB.settings.preferFactionSellInBest = v
            Terminal.RefreshHeader()
            Terminal.RefreshList(true)
            if orderBook then orderBook:Refresh() end
            if chart then
                if ns.HouseDetect and ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode() then
                    chart:SetHouse(ns.HouseDetect.GetBestSellHouse and ns.HouseDetect.GetBestSellHouse() or ns.HouseDetect.GetPreferredHouse())
                else
                    chart:Refresh()
                end
            end
        end)
    local olderCb = addSettingCb("Use older AH prices", -168,
        function() return ns.DB.settings.useOlderPrices ~= false end,
        function(v)
            ns.DB.settings.useOlderPrices = v
            Terminal.RefreshHeader()
            Terminal.RefreshList(true)
            if orderBook then orderBook:Refresh() end
            if chart then chart:Refresh() end
        end)
    attachTip(olderCb, "Use Older AH Prices", "When checked (default), Best mode includes older scanned AH prices when cheaper.\nWhen unchecked, fresh scans (within the Fresh threshold) are preferred over stale AH scans when at least one AH is fresh.")

    local freshAgeBtn = T.CreatePill(settingsMenu, 66, 19, "Fresh: 6h", function()
        local nxt = cycleMaxAgeSec()
        ns.Print("AH freshness threshold set to " .. formatAgeThreshold(nxt) .. ".")
        Terminal.RefreshHeader()
        Terminal.RefreshList(true)
        if ui.syncSettingsUI then
            ui.syncSettingsUI()
        end
    end)
    freshAgeBtn:SetPoint("TOPRIGHT", settingsMenu, "TOPRIGHT", -12, -168)
    attachTip(freshAgeBtn, "Freshness Window", "Click to cycle how recent a scan must be to count as Fresh (1h / 2h / 6h / 12h / 24h).")

    local sModeLbl = T.CreateLabel(settingsMenu, 10, C.text, "LEFT")
    sModeLbl:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -193)
    sModeLbl:SetText("Arbitrage Mode")

    local modeBtn = T.CreatePill(settingsMenu, 104, 20, "Mode: Single", function()
        clearPinnedArb()
        local nxtMode = (ns.DB.settings.arbMode == "single") and "transfer" or "single"
        ns.DB.settings.arbMode = nxtMode
        if nxtMode == "single" and ns.HouseDetect then
            local viewM = ns.HouseDetect.GetViewMode and ns.HouseDetect.GetViewMode()
            local facH = ns.HouseDetect.GetFactionHouse and ns.HouseDetect.GetFactionHouse()
            if viewM and facH and (viewM == "A" or viewM == "H") and viewM ~= facH then
                ns.HouseDetect.SetOverrideHouse("BEST")
            end
        end
        Terminal.RefreshHeader()
        Terminal.RefreshList(true)
        if chart then chart:Refresh() end
        if ui.syncSettingsUI then
            ui.syncSettingsUI()
        end
    end)
    modeBtn:SetPoint("TOPRIGHT", settingsMenu, "TOPRIGHT", -12, -190)
    attachTip(modeBtn, "Arbitrage Mode", "Single: flip items on one AH (5% fee) or move Horde <-> Alliance via Blackwater neutral AH (15% + 5%).\n2-Acct: cross-account transfer arbitrage via neutral AH.")
    ui.modeBtn = modeBtn

    local sSec2 = T.CreateLabel(settingsMenu, 9, C.gold, "LEFT")
    sSec2:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -220)
    sSec2:SetText("Tooltips")

    addSettingCb("Show AstralEdge tooltips", -234,
        function() return ns.DB.settings.showTooltips ~= false end,
        function(v) ns.DB.settings.showTooltips = v end)
    addSettingCb("Show Arbitrage & Disenchant lines", -256,
        function() return ns.DB.settings.showTooltipArbDE ~= false end,
        function(v) ns.DB.settings.showTooltipArbDE = v end)
    addSettingCb("Show Vendor & Craft source lines", -278,
        function() return ns.DB.settings.showTooltipSources ~= false end,
        function(v) ns.DB.settings.showTooltipSources = v end)
    addSettingCb("Show Recipe reagent breakdown", -300,
        function() return ns.DB.settings.showRecipeBreakdown ~= false end,
        function(v) ns.DB.settings.showRecipeBreakdown = v end)
    addSettingCb("Show coin icons for prices", -322,
        function() return ns.DB.settings.useCoinIcons == true end,
        function(v)
            ns.DB.settings.useCoinIcons = v
            Terminal.RefreshHeader()
            Terminal.RefreshList(true)
            if orderBook then orderBook:Refresh() end
            if chart then chart:Refresh() end
        end)

    local sSec3 = T.CreateLabel(settingsMenu, 9, C.gold, "LEFT")
    sSec3:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -350)
    sSec3:SetText("Database & Retention")

    local dbStatsLbl = T.CreateLabel(settingsMenu, 9, C.muted, "LEFT")
    dbStatsLbl:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -364)
    dbStatsLbl:SetText("A:0 | H:0 | N:0")

    local resetArmed = false
    local resetBtn
    local retBtn = T.CreatePill(settingsMenu, 100, 21, "Retention: 14d", function()
        local cur = tonumber(ns.DB.settings.dbRetentionDays) or 14
        local nxt = (cur == 7) and 14 or ((cur == 14) and 30 or 7)
        ns.DB.settings.dbRetentionDays = nxt
        if ui.syncSettingsUI then
            ui.syncSettingsUI()
        end
    end)
    retBtn:SetPoint("TOPLEFT", settingsMenu, "TOPLEFT", 12, -382)
    attachTip(retBtn, "History Retention", "Cycle how many days of price/candle history to keep before auto-trimming (7d / 14d / 30d).")

    local trimBtn = T.CreatePill(settingsMenu, 68, 21, "Trim Old", function()
        local days = ns.DB.settings.dbRetentionDays or 14
        local removed, candles = ns.DB.PruneOldData(days)
        ns.Print(string.format("Trimmed %d stale items and %d expired candles (>%dd).", removed or 0, candles or 0, days))
        Terminal.RefreshHeader()
        Terminal.RefreshList(true)
        if ui.syncSettingsUI then
            ui.syncSettingsUI()
        end
    end)
    trimBtn:SetPoint("LEFT", retBtn, "RIGHT", 6, 0)
    attachTip(trimBtn, "Trim Old History", "Immediately prune expired prices and candles older than the retention window.")

    resetBtn = T.CreatePill(settingsMenu, 100, 21, "Reset Market", function()
        if not resetArmed then
            resetArmed = true
            resetBtn:SetText("Confirm Reset?")
            resetBtn:SetActive(true, C.gold)
            if C_Timer and C_Timer.After then
                C_Timer.After(5.0, function()
                    if resetArmed then
                        resetArmed = false
                        if ui.syncSettingsUI then
                            ui.syncSettingsUI()
                        end
                    end
                end)
            end
            return
        end
        resetArmed = false
        ns.DB.ResetMarketData("ALL")
        ns.Print("Cleared scanned market prices (kept settings, alts, and ledger).")
        Terminal.RefreshHeader()
        Terminal.RefreshList(true)
        if ui.syncSettingsUI then
            ui.syncSettingsUI()
        end
    end)
    resetBtn:SetPoint("LEFT", trimBtn, "RIGHT", 6, 0)
    attachTip(resetBtn, "Reset Market DB", "Click twice to clear scanned AH prices & candles for the active ruleset (preserves settings, alts, and trade ledger).")

    local reloadBtn = T.CreatePill(settingsMenu, 84, 21, "Reload UI", function()
        if ReloadUI then
            ReloadUI()
        end
    end)
    reloadBtn:SetPoint("BOTTOMLEFT", settingsMenu, "BOTTOMLEFT", 12, 10)
    attachTip(reloadBtn, "Reload UI", "Shortcut for /reload to pick up addon changes.")
    ui.reloadBtn = reloadBtn

    local tourBtn = T.CreatePill(settingsMenu, 76, 21, "Intro Tour", function()
        resetArmed = false
        settingsMenu:Hide()
        if ns.Tour and ns.Tour.Start then
            ns.Tour.Start(true)
        end
    end)
    tourBtn:SetPoint("LEFT", reloadBtn, "RIGHT", 6, 0)
    attachTip(tourBtn, "Replay Intro Tour", "Walk through the Auction House setup, 3-pane layout, and each AstralEdge screen.")

    local sDoneBtn = T.CreatePill(settingsMenu, 68, 21, "Done", function()
        resetArmed = false
        settingsMenu:Hide()
    end)
    sDoneBtn:SetPoint("BOTTOMRIGHT", settingsMenu, "BOTTOMRIGHT", -12, 10)
    sDoneBtn:SetActive(true, C.gold)

    settingsMenu:HookScript("OnHide", function()
        resetArmed = false
    end)

    ui.syncSettingsUI = function()
        for i = 1, #settingSyncFns do
            settingSyncFns[i]()
        end
        local days = tonumber(ns.DB.settings.dbRetentionDays) or 14
        retBtn:SetText(string.format("Retention: %dd", days))
        freshAgeBtn:SetText("Fresh: " .. formatAgeThreshold(ns.DB.settings.maxAgeSec or 21600))
        local mode = (ns.DB and ns.DB.settings and ns.DB.settings.arbMode) or "single"
        modeBtn:SetText(mode == "transfer" and "Mode: 2-Acct" or "Mode: Single")
        modeBtn:SetActive(mode == "transfer", C.gold)
        if ns.DB and ns.DB.GetStats then
            local st = ns.DB.GetStats()
            local acc = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
            local parts = {}
            for i = 1, #acc do
                local h = acc[i]
                local hDisp = (ns.FormatHouseShortColored and ns.FormatHouseShortColored(h)) or ((ns.HOUSE_SHORT and ns.HOUSE_SHORT[h]) or h)
                parts[#parts + 1] = string.format("%s:%d", hDisp, st[string.lower(h)] or 0)
            end
            dbStatsLbl:SetText(string.format("%s • %d candles • %.1f MB", table.concat(parts, " | "), st.totalCandles, (st.memKb or 0) / 1024))
        end
        if not resetArmed then
            resetBtn:SetText("Reset Market")
            resetBtn:SetActive(false)
        end
    end

    local nativeAhBtn = T.CreateButton(top, 76, 22, "Native AH", function()
        frame:Hide()
        if AuctionHouseFrame then
            AuctionHouseFrame:Show()
        end
    end)
    nativeAhBtn:SetPoint("RIGHT", top, "RIGHT", 0, 0)
    attachTip(nativeAhBtn, "Native Auction House", "Hide AstralEdge and switch back to Blizzard's standard Auction House window.")
    ui.nativeAhBtn = nativeAhBtn

    local scanBtn = T.CreateButton(top, 84, 22, "Rescan", function()
        if ns.Scanner.IsScanning() then
            ns.Scanner.StopScan()
        else
            ns.Scanner.StartSmartScan()
        end
    end)
    scanBtn:SetPoint("RIGHT", nativeAhBtn, "LEFT", -6, 0)
    scanBtn:HookScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Manual Rescan (Usually Not Needed)", 1, 0.82, 0)
        if ns.Scanner and ns.Scanner.IsScanning and ns.Scanner.IsScanning() then
            GameTooltip:AddLine("Click to stop the active scan.", 1, 0.82, 0.2, true)
        elseif not (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH()) then
            GameTooltip:AddLine("Visit an Auction House to run a scan.", 0.65, 0.70, 0.78, true)
        else
            local physHouse = ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()
            local canRep = ns.Scanner and ns.Scanner.CanReplicate and ns.Scanner.CanReplicate(physHouse)
            if canRep then
                GameTooltip:AddLine("Snapshot ready: clicking now grabs a fast 1-shot full AH snapshot (~5-10s).", 0.15, 0.85, 0.65, true)
            else
                local rem = math.max(0, math.floor((ns.Scanner and ns.Scanner.GetReplicateRemaining and ns.Scanner.GetReplicateRemaining(physHouse)) or 0))
                local remStr = (rem >= 60) and string.format("%dm %ds", math.floor(rem / 60), rem % 60) or string.format("%ds", rem)
                GameTooltip:AddLine("Snapshot on Blizzard 15m cooldown (" .. remStr .. " left): clicking now runs a slower throttled Full Browse (~1-3 min).", 1, 0.65, 0.25, true)
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Automatic updates already keep your prices current:", 0.9, 0.9, 0.9, true)
        GameTooltip:AddLine("• Auto 15m: fast full-AH Snapshot on open & every 15 min.", 0.78, 0.82, 0.88, true)
        GameTooltip:AddLine("• Live Page (20s): visible rows & crafting mats on your current tab (including Professions & Ledger) refresh silently every 20s.", 0.78, 0.82, 0.88, true)
        GameTooltip:AddLine("Only click Rescan if you want to force a full-AH refresh before the 15m Snapshot timer resets.", 0.60, 0.66, 0.74, true)
        GameTooltip:Show()
    end)
    scanBtn:HookScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    ui.scanBtn = scanBtn

    local autoCheck = T.CreateCheckBox(top, "Auto 15m", ns.DB.settings.autoScan ~= false, function(checked)
        ns.DB.settings.autoScan = checked
        Terminal.RefreshHeader()
        ns.Print("15m Auto-Scan: " .. (checked and "ON" or "OFF"))
    end)
    autoCheck:SetPoint("RIGHT", scanBtn, "LEFT", -64, 0)
    attachTip(autoCheck, "Auto-Scan Every 15 Minutes", "Automatically runs a fast full-AH Snapshot on open and every 15 minutes while at the AH (Blizzard cooldown). Visible items & mats on your current tab also refresh silently every 20s.")
    ui.autoCheck = autoCheck

    local olderBtn = T.CreatePill(top, 82, 22, "Older: ON", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            local nxt = cycleMaxAgeSec()
            ns.Print("AH freshness threshold: " .. formatAgeThreshold(nxt) .. " (scans older than this are flagged).")
        else
            local cur = not (ns.DB.settings.useOlderPrices == false)
            ns.DB.settings.useOlderPrices = not cur
            local thr = formatAgeThreshold(ns.DB.settings.maxAgeSec or 21600)
            if ns.DB.settings.useOlderPrices == false then
                ns.Print("Older AH prices (>" .. thr .. "): EXCLUDED when fresh scans exist.")
            else
                ns.Print("Older AH prices (>" .. thr .. "): INCLUDED in Best view.")
            end
        end
        Terminal.RefreshHeader()
        Terminal.RefreshList(true)
        if orderBook then orderBook:Refresh() end
        if chart then chart:Refresh() end
    end)
    if olderBtn.RegisterForClicks then
        olderBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    olderBtn:SetPoint("RIGHT", autoCheck, "LEFT", -10, 0)
    olderBtn:HookScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        local useOlder = not (ns.DB.settings.useOlderPrices == false)
        local maxAge = ns.DB.settings.maxAgeSec or 21600
        local thr = formatAgeThreshold(maxAge)
        GameTooltip:SetText("Older AH Price Policy", 1, 0.82, 0)
        if useOlder then
            GameTooltip:AddLine("Currently: INCLUDING scans older than " .. thr .. " in Best mode.", 0.15, 0.85, 0.65, true)
        else
            GameTooltip:AddLine("Currently: EXCLUDING scans older than " .. thr .. " whenever a fresher AH has a price.", 0.94, 0.73, 0.04, true)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Last AH Scan Ages:", 1, 0.82, 0)
        local accHouses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
        for _, h in ipairs(accHouses) do
            local cnt = ns.DB.CountHouseItems and ns.DB.CountHouseItems(h) or 0
            local age = ns.DB.GetHouseScanAge and ns.DB.GetHouseScanAge(h) or nil
            local hName = (ns.HOUSE_NAME and ns.HOUSE_NAME[h]) or h
            if cnt > 0 and age ~= nil then
                local isStale = (age > maxAge)
                local txt = string.format("• %s: %s ago (%d items)%s", hName, ns.FormatAge(age), cnt, isStale and " [STALE]" or "")
                if isStale then
                    GameTooltip:AddLine(txt, 0.94, 0.73, 0.04, true)
                else
                    GameTooltip:AddLine(txt, 0.82, 0.86, 0.92, true)
                end
            else
                GameTooltip:AddLine(string.format("• %s: no scan yet", hName), 0.55, 0.60, 0.66, true)
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-Click: Toggle include vs exclude older scans.", 0.65, 0.72, 0.80, true)
        GameTooltip:AddLine("Right-Click: Cycle freshness threshold (1h / 2h / 6h / 12h / 24h).", 0.65, 0.72, 0.80, true)
        GameTooltip:Show()
    end)
    olderBtn:HookScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    ui.olderBtn = olderBtn

    statusInfoLbl:SetPoint("RIGHT", olderBtn, "LEFT", -8, 0)
    statusInfoLbl:SetWordWrap(false)

    if not frame.CloseButton then
        local closeBtn = T.CreateButton(frame, 20, 20, "X", function()
            frame:Hide()
        end)
        closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    end

    -- Bottom Native Scan Progress StatusBar
    local barContainer = CreateFrame("Frame", nil, frame)
    barContainer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 8)
    barContainer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -24, 8)
    barContainer:SetHeight(18)
    T.PaintPanel(barContainer, C.bg, C.border)

    local statusBar = CreateFrame("StatusBar", nil, barContainer)
    statusBar:SetPoint("TOPLEFT", barContainer, "TOPLEFT", 2, -2)
    statusBar:SetPoint("BOTTOMRIGHT", barContainer, "BOTTOMRIGHT", -2, 2)
    statusBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    statusBar:SetStatusBarColor(0.85, 0.68, 0.10, 0.85)
    statusBar:SetMinMaxValues(0, 1)
    statusBar:SetValue(0)
    statusBar:EnableMouse(true)
    statusBar:HookScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("AH Scan & Live Refresh Status", 1, 0.82, 0)
        local maxAge = (ns.DB and ns.DB.settings and ns.DB.settings.maxAgeSec) or 21600
        local useOlder = not (ns.DB and ns.DB.settings and ns.DB.settings.useOlderPrices == false)
        local accHouses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
        for _, h in ipairs(accHouses) do
            local cnt = ns.DB.CountHouseItems and ns.DB.CountHouseItems(h) or 0
            local age = ns.DB.GetHouseScanAge and ns.DB.GetHouseScanAge(h) or nil
            local hName = (ns.HOUSE_NAME and ns.HOUSE_NAME[h]) or h
            if cnt > 0 and age ~= nil then
                local isStale = (age > maxAge)
                local line = string.format("• %s (%d items): last scan %s ago%s", hName, cnt, ns.FormatAge(age), isStale and (" [stale >" .. formatAgeThreshold(maxAge) .. "]") or "")
                if isStale then
                    GameTooltip:AddLine(line, 0.94, 0.73, 0.04, true)
                else
                    GameTooltip:AddLine(line, 0.85, 0.92, 0.90, true)
                end
            else
                GameTooltip:AddLine(string.format("• %s: not scanned yet", hName), 0.55, 0.60, 0.66, true)
            end
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Older AH prices policy: " .. (useOlder and ("INCLUDED (Best uses >" .. formatAgeThreshold(maxAge) .. " scans)") or ("EXCLUDED when a fresher <=" .. formatAgeThreshold(maxAge) .. " scan exists")), 0.90, 0.90, 0.90, true)
        GameTooltip:AddLine("• Snapshot (Auto 15m): fast 1-shot download of all listings (15m Blizzard cooldown).", 0.82, 0.86, 0.92, true)
        GameTooltip:AddLine("• Live Page (20s): visible rows & mats on your open tab (including Professions & Ledger) refresh automatically every 20s.", 0.82, 0.86, 0.92, true)
        GameTooltip:AddLine("• Rescan: slower throttled browse fallback if clicked during Snapshot cooldown.", 0.82, 0.86, 0.92, true)
        GameTooltip:Show()
    end)
    statusBar:HookScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    ui.statusBar = statusBar

    local statusText = T.CreateLabel(statusBar, 10, C.text, "CENTER")
    statusText:SetPoint("CENTER", statusBar, "CENTER", 0, 0)
    statusText:SetText("Ready")
    ui.statusText = statusText

    -- Left Watchlist Pane (Native Inset, wider to fit full names + values)
    local leftPane = T.CreateInset(frame, 0.78)
    leftPane:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -58)
    leftPane:SetPoint("BOTTOMLEFT", barContainer, "TOPLEFT", 0, 4)
    leftPane:SetWidth(456)
    ui.leftPane = leftPane

    -- Sub-bar filter area at top of Left Pane
    local subArea = CreateFrame("Frame", nil, leftPane)
    subArea:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 8, -8)
    subArea:SetPoint("TOPRIGHT", leftPane, "TOPRIGHT", -8, -8)
    subArea:SetHeight(24)
    ui.subArea = subArea

    -- Arb sub-bar (All | Cross | V->AH | AH->V | Craft + Filter + Fresh + Cfg)
    local arbBar = CreateFrame("Frame", nil, subArea)
    arbBar:SetAllPoints(subArea)
    ui.arbBar = arbBar

    local arbArr = (ns.FormatArrow and ns.FormatArrow(10)) or ">"
    local arbOpts = {
        { k = "ALL",        l = "All",                   tipTitle = "All Arbitrage",         w = 28, tip = "All arbitrage: Cross-AH + Vendor to AH + AH to Vendor + Craft to Vendor" },
        { k = "CROSS",      l = "Cross",                 tipTitle = "Cross-AH Arbitrage",    w = 42, tip = "Show only AH-to-AH flips (Alliance, Horde & Neutral/Blackwater) — hides Vendor & Craft flips" },
        { k = "VEND_AH",    l = "V " .. arbArr .. " AH", tipTitle = "Vendor to AH Flips",    w = 48, tip = "Buy items from NPC vendors and sell on the Auction House for profit" },
        { k = "VENDOR",     l = "AH " .. arbArr .. " V", tipTitle = "AH to Vendor Flips",    w = 48, tip = "Buy items listed below NPC vendor sell price for instant risk-free profit" },
        { k = "CRAFT_VEND", l = "Craft",                 tipTitle = "Craft to Vendor Flips", w = 42, tip = "Buy mats on AH, craft item, sell straight to an NPC vendor for profit" },
    }
    local arbBtns = {}
    local ax = 0
    for i = 1, #arbOpts do
        local o = arbOpts[i]
        local b = T.CreatePill(arbBar, o.w, 21, o.l, function()
            clearPinnedArb()
            state.arbFilter = o.k
            for k, btn in pairs(arbBtns) do btn:SetActive(k == o.k, C.gold) end
            Terminal.RefreshList(true)
        end)
        b:SetPoint("LEFT", arbBar, "LEFT", ax, 0)
        attachTip(b, o.tipTitle, o.tip)
        ax = ax + o.w + 3
        arbBtns[o.k] = b
    end
    arbBtns["ALL"]:SetActive(true, C.gold)

    local arbFilter = T.CreateEditBox(arbBar, 100, 20, "Filter...")
    arbFilter:SetPoint("LEFT", arbBar, "LEFT", ax + 3, 0)
    arbFilter:SetScript("OnTextChanged", function(self)
        clearPinnedArb()
        state.arbSearch = self:GetText() or ""
        if self._placeholder then self._placeholder:SetShown(state.arbSearch == "") end
        Terminal.RefreshList(true)
    end)

    local arbCfgMenu
    local arbCfgBtn
    local staleCheck
    local syncArbCfgUI

    staleCheck = T.CreateCheckBox(arbBar, "Fresh", not ns.DB.settings.showStale, function(checked)
        clearPinnedArb()
        ns.DB.settings.showStale = not checked
        if syncArbCfgUI then syncArbCfgUI() end
        Terminal.RefreshList(true)
    end)
    staleCheck:SetPoint("LEFT", arbFilter, "RIGHT", 6, 0)
    attachTip(staleCheck, "Fresh Prices Only", "Hide deals using older cached scans.")

    arbCfgMenu = CreateFrame("Frame", nil, frame)
    arbCfgMenu:SetFrameStrata("DIALOG")
    arbCfgMenu:SetFrameLevel(200)
    arbCfgMenu:EnableMouse(true)
    arbCfgMenu:SetSize(286, 300)
    arbCfgMenu:SetPoint("TOPRIGHT", subArea, "BOTTOMRIGHT", 0, -4)
    T.PaintPanel(arbCfgMenu, C.panel, C.gold)
    arbCfgMenu:Hide()
    ui.arbCfgMenu = arbCfgMenu

    local cfgTitle = T.CreateLabel(arbCfgMenu, 10, C.gold, "LEFT")
    cfgTitle:SetPoint("TOPLEFT", arbCfgMenu, "TOPLEFT", 12, -10)
    cfgTitle:SetText("Arbitrage Config")

    local cfgSub = T.CreateLabel(arbCfgMenu, 9, C.muted, "LEFT")
    cfgSub:SetPoint("TOPLEFT", cfgTitle, "BOTTOMLEFT", 0, -2)
    cfgSub:SetText("Route direction, quality filters & thresholds")

    local function applyArbCfgChange()
        clearPinnedArb()
        if ns.Pricing and ns.Pricing.InvalidateCaches then
            ns.Pricing.InvalidateCaches()
        end
        if syncArbCfgUI then syncArbCfgUI() end
        Terminal.RefreshList(true)
    end

    local skipSellBwCb = T.CreateCheckBox(arbCfgMenu, "Skip selling on Blackwater (->BW)", ns.DB.settings.skipSellBW == true, function(checked)
        ns.DB.settings.skipSellBW = checked
        applyArbCfgChange()
    end)
    skipSellBwCb:SetPoint("TOPLEFT", arbCfgMenu, "TOPLEFT", 10, -42)
    attachTip(skipSellBwCb, "Skip Selling on Blackwater", "Hide deals where you sell on Blackwater Neutral AH (e.g. H->BW or Vend->BW); only consider buying on Blackwater.")

    local skipBuyBwCb = T.CreateCheckBox(arbCfgMenu, "Skip buying on Blackwater (BW->)", ns.DB.settings.skipBuyBW == true, function(checked)
        ns.DB.settings.skipBuyBW = checked
        applyArbCfgChange()
    end)
    skipBuyBwCb:SetPoint("TOPLEFT", skipSellBwCb, "BOTTOMLEFT", 0, -2)
    attachTip(skipBuyBwCb, "Skip Buying on Blackwater", "Hide deals where you buy from Blackwater Neutral AH.")

    local hideThinCb = T.CreateCheckBox(arbCfgMenu, "Hide Thin / Spike deals (All)", ns.DB.settings.hideThin == true, function(checked)
        ns.DB.settings.hideThin = checked
        applyArbCfgChange()
    end)
    hideThinCb:SetPoint("TOPLEFT", skipBuyBwCb, "BOTTOMLEFT", 0, -2)
    attachTip(hideThinCb, "Hide Thin Deals (All AHs)", "Hide thin/spike deals (<=2 listed or >2.5x median) on all Auction Houses including Blackwater.")

    local hideThinFactionCb = T.CreateCheckBox(arbCfgMenu, "Hide Thin on Faction AH (H/A)", ns.DB.settings.hideThinFaction == true, function(checked)
        ns.DB.settings.hideThinFaction = checked
        applyArbCfgChange()
    end)
    hideThinFactionCb:SetPoint("TOPLEFT", hideThinCb, "BOTTOMLEFT", 0, -2)
    attachTip(hideThinFactionCb, "Hide Thin on Faction AH", "Hide thin/spike deals (<=2 listed or >2.5x median) when selling on Horde or Alliance AH, while still allowing Blackwater listings.")

    local hideOutliersCb = T.CreateCheckBox(arbCfgMenu, "Hide price outliers (>2.5x base)", ns.DB.settings.hideOutliers == true, function(checked)
        ns.DB.settings.hideOutliers = checked
        applyArbCfgChange()
    end)
    hideOutliersCb:SetPoint("TOPLEFT", hideThinFactionCb, "BOTTOMLEFT", 0, -2)
    attachTip(hideOutliersCb, "Hide Price Outliers", "Hide extreme spike listings (>=2.5x 7d median or suffix median on the destination AH).")

    local freshCfgCb = T.CreateCheckBox(arbCfgMenu, "Fresh prices only", not ns.DB.settings.showStale, function(checked)
        ns.DB.settings.showStale = not checked
        applyArbCfgChange()
    end)
    freshCfgCb:SetPoint("TOPLEFT", hideOutliersCb, "BOTTOMLEFT", 0, -2)

    local limVendCb = T.CreateCheckBox(arbCfgMenu, "Include limited vendors (V->AH)", ns.DB.settings.includeLimitedVendor ~= false, function(checked)
        ns.DB.settings.includeLimitedVendor = checked
        applyArbCfgChange()
    end)
    limVendCb:SetPoint("TOPLEFT", freshCfgCb, "BOTTOMLEFT", 0, -2)
    attachTip(limVendCb, "Limited-Stock Vendors", "Include NPC vendor items with finite respawn stock in Vendor -> AH arbitrage.")

    local minProfLbl = T.CreateLabel(arbCfgMenu, 9, C.text, "LEFT")
    minProfLbl:SetPoint("TOPLEFT", limVendCb, "BOTTOMLEFT", 4, -10)
    minProfLbl:SetText("Min Profit (s):")

    local minProfEdit = T.CreateEditBox(arbCfgMenu, 56, 20)
    minProfEdit:SetPoint("LEFT", minProfLbl, "RIGHT", 6, 0)
    minProfEdit:SetJustifyH("CENTER")
    minProfEdit:SetNumeric(true)
    minProfEdit:SetText(tostring(math.floor((ns.DB.settings.minProfitCopper or 100) / 100)))
    attachTip(minProfEdit, "Minimum Profit (Silver)", "Hide arbitrage deals making less net profit than this (in silver; 0 = no min). Both Min Profit and Min ROI must be met.")
    minProfEdit:SetScript("OnTextChanged", function(self, userInput)
        if not userInput then
            return
        end
        local s = math.max(0, tonumber(self:GetText()) or 0)
        ns.DB.settings.minProfitCopper = math.floor(s * 100)
        applyArbCfgChange()
    end)
    minProfEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    minProfEdit:SetScript("OnEditFocusLost", function(self)
        local s = math.max(0, tonumber(self:GetText()) or 0)
        ns.DB.settings.minProfitCopper = math.floor(s * 100)
        applyArbCfgChange()
    end)

    local minRoiLbl = T.CreateLabel(arbCfgMenu, 9, C.text, "LEFT")
    minRoiLbl:SetPoint("LEFT", minProfEdit, "RIGHT", 12, 0)
    minRoiLbl:SetText("Min ROI (%):")

    local minRoiEdit = T.CreateEditBox(arbCfgMenu, 44, 20)
    minRoiEdit:SetPoint("LEFT", minRoiLbl, "RIGHT", 6, 0)
    minRoiEdit:SetJustifyH("CENTER")
    minRoiEdit:SetNumeric(true)
    minRoiEdit:SetText(tostring(math.floor((ns.DB.settings.minRoi or 0.10) * 100 + 0.5)))
    attachTip(minRoiEdit, "Minimum ROI (%)", "Hide arbitrage deals below this net return % (0 = no min). Both Min Profit and Min ROI must be met.")
    minRoiEdit:SetScript("OnTextChanged", function(self, userInput)
        if not userInput then
            return
        end
        local pct = math.max(0, tonumber(self:GetText()) or 0)
        ns.DB.settings.minRoi = pct / 100
        applyArbCfgChange()
    end)
    minRoiEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    minRoiEdit:SetScript("OnEditFocusLost", function(self)
        local pct = math.max(0, tonumber(self:GetText()) or 0)
        ns.DB.settings.minRoi = pct / 100
        applyArbCfgChange()
    end)

    syncArbCfgUI = function()
        local cfg = ns.DB.settings
        skipSellBwCb:SetChecked(cfg.skipSellBW == true)
        skipBuyBwCb:SetChecked(cfg.skipBuyBW == true)
        hideThinCb:SetChecked(cfg.hideThin == true)
        hideThinFactionCb:SetChecked(cfg.hideThinFaction == true)
        hideOutliersCb:SetChecked(cfg.hideOutliers == true)
        freshCfgCb:SetChecked(not cfg.showStale)
        staleCheck:SetChecked(not cfg.showStale)
        limVendCb:SetChecked(cfg.includeLimitedVendor ~= false)
        if not minProfEdit:HasFocus() then
            minProfEdit:SetText(tostring(math.floor((cfg.minProfitCopper or 0) / 100)))
        end
        if not minRoiEdit:HasFocus() then
            minRoiEdit:SetText(tostring(math.floor((cfg.minRoi or 0) * 100 + 0.5)))
        end
        local isCustom = (cfg.skipSellBW == true)
            or (cfg.skipBuyBW == true)
            or (cfg.hideThin == true)
            or (cfg.hideThinFaction == true)
            or (cfg.hideOutliers == true)
            or (cfg.showStale == true)
            or (cfg.includeLimitedVendor == false)
            or ((cfg.minProfitCopper or 100) ~= 100)
            or (math.abs((cfg.minRoi or 0.10) - 0.10) > 0.001)
        if arbCfgBtn then
            arbCfgBtn:SetText(isCustom and "Cfg*" or "Cfg")
            arbCfgBtn:SetActive(isCustom or arbCfgMenu:IsShown(), C.gold)
        end
    end
    ui.syncArbCfgUI = syncArbCfgUI

    local cfgResetBtn = T.CreatePill(arbCfgMenu, 74, 21, "Reset", function()
        local cfg = ns.DB.settings
        cfg.skipSellBW = false
        cfg.skipBuyBW = false
        cfg.hideThin = false
        cfg.hideThinFaction = false
        cfg.hideOutliers = false
        cfg.showStale = false
        cfg.includeLimitedVendor = true
        cfg.minProfitCopper = 100
        cfg.minRoi = 0.10
        minProfEdit:ClearFocus()
        minRoiEdit:ClearFocus()
        applyArbCfgChange()
    end)
    cfgResetBtn:SetPoint("BOTTOMLEFT", arbCfgMenu, "BOTTOMLEFT", 12, 10)

    local cfgDoneBtn = T.CreatePill(arbCfgMenu, 68, 21, "Done", function()
        minProfEdit:ClearFocus()
        minRoiEdit:ClearFocus()
        arbCfgMenu:Hide()
        syncArbCfgUI()
    end)
    cfgDoneBtn:SetPoint("BOTTOMRIGHT", arbCfgMenu, "BOTTOMRIGHT", -12, 10)
    cfgDoneBtn:SetActive(true, C.gold)

    arbCfgBtn = T.CreatePill(arbBar, 42, 21, "Cfg", function()
        if ui.settingsMenu then
            ui.settingsMenu:Hide()
        end
        if arbCfgMenu:IsShown() then
            arbCfgMenu:Hide()
        else
            syncArbCfgUI()
            arbCfgMenu:Show()
        end
        syncArbCfgUI()
    end)
    arbCfgBtn:SetPoint("RIGHT", arbBar, "RIGHT", 0, 0)
    attachTip(arbCfgBtn, "Arbitrage Config", "Configure Blackwater buy/sell direction filters (e.g. skip selling on BW), thin/fresh toggles, limited vendors, and min profit/ROI.")
    ui.arbCfgBtn = arbCfgBtn
    syncArbCfgUI()

    -- Hot (Market) sub-bar using native pills + live filter box
    local hotBar = CreateFrame("Frame", nil, subArea)
    hotBar:SetAllPoints(subArea)
    ui.hotBar = hotBar
    local watchOpts = {
        { k = "ALL",     l = "All",       short = "Watch: All", tip = "Curated watchlist of high-turnover Raid, Quest & Staple items. Use Search tab to browse all items." },
        { k = "RAID",    l = "Raid",      short = "Raid",       tip = "Endgame herbs, flasks, elixirs, protection potions & raid consumables." },
        { k = "QUEST",   l = "Quests",    short = "Quests",     tip = "Popular buyable Classic/Forever quest turn-in items across leveling zones." },
        { k = "MYQUEST", l = "My Quests", short = "My Quests",  tip = "Live scan of your active Quest Log: AH, craftable, vendor & sub-quest combine items." },
        { k = "LEVEL",   l = "Staples",   short = "Staples",    tip = "Leveling & Dungeon trade staples: cloth, metal bars, bags, enchanting mats & oils." },
    }
    local hotAnalysisBtns = {}
    local hotWatchBtn

    local hotWatchMenu = CreateFrame("Frame", "AstralEdgeHotWatchMenu", frame)
    hotWatchMenu:SetFrameStrata("DIALOG")
    hotWatchMenu:SetSize(166, 12 + #watchOpts * 22)
    T.PaintPanel(hotWatchMenu, C.panelAlt, C.gold)
    hotWatchMenu:Hide()
    hotWatchMenu._rows = {}
    ui.hotWatchMenu = hotWatchMenu

    local function syncHotBar()
        local f = state.hotFilter or "ALL"
        local isWatch = true
        local watchLbl = "Watch: All"
        for i = 1, #watchOpts do
            if watchOpts[i].k == f then
                watchLbl = watchOpts[i].short
            end
        end
        if f == "SHOCKS" or f == "TURNOVER" or f == "RAIDDAYS" then
            isWatch = false
        end
        if hotWatchBtn then
            hotWatchBtn:SetText(watchLbl)
            hotWatchBtn:SetActive(isWatch, C.gold)
        end
        for i = 1, #watchOpts do
            local rb = hotWatchMenu._rows[i]
            if rb then
                rb:SetActive(watchOpts[i].k == f, C.gold)
            end
        end
        for k, btn in pairs(hotAnalysisBtns) do
            btn:SetActive(k == f, (k == "SHOCKS") and C.bear or ((k == "TURNOVER") and C.accent or C.gold))
        end
    end
    ui.syncHotBar = syncHotBar

    local function selectHotFilter(key)
        state.hotFilter = key
        state.scrollOffset = 0
        state.selectedRowKey = nil
        state.selectedSubItemID = nil
        if isDetailModeTab() then
            state.centerMode = "DETAIL"
        end
        syncHotBar()
        if state.tab == "Hot" then
            applyColumnLayout(getTabDef("Hot"))
        end
        if updateCenterPaneVisibility then
            updateCenterPaneVisibility()
        end
        Terminal.RefreshList(true)
    end

    for i = 1, #watchOpts do
        local o = watchOpts[i]
        local rb = T.CreatePill(hotWatchMenu, 154, 20, o.l, function()
            hotWatchMenu:Hide()
            selectHotFilter(o.k)
        end)
        rb:SetPoint("TOPLEFT", hotWatchMenu, "TOPLEFT", 6, -6 - (i - 1) * 22)
        attachTip(rb, "Watchlist: " .. o.l, o.tip)
        hotWatchMenu._rows[i] = rb
    end

    hotWatchBtn = T.CreatePill(hotBar, 78, 21, "Watch: All", function(_, mouseBtn)
        if mouseBtn == "RightButton" then
            hotWatchMenu:Hide()
            local idx = 0
            for i = 1, #watchOpts do
                if watchOpts[i].k == state.hotFilter then
                    idx = i
                    break
                end
            end
            local nxt = watchOpts[(idx % #watchOpts) + 1]
            selectHotFilter(nxt.k)
            return
        end
        if hotWatchMenu:IsShown() then
            hotWatchMenu:Hide()
        else
            hotWatchMenu:ClearAllPoints()
            hotWatchMenu:SetPoint("TOPLEFT", hotWatchBtn, "BOTTOMLEFT", 0, -2)
            hotWatchMenu:SetFrameLevel(frame:GetFrameLevel() + 80)
            hotWatchMenu:Show()
        end
    end)
    hotWatchBtn:SetPoint("LEFT", hotBar, "LEFT", 0, 0)
    attachTip(hotWatchBtn, "Market Watchlist", "Choose curated watchlist views (All, Raid, Quests, My Quests, Staples).\nLeft-Click: open menu • Right-Click: cycle.")

    local hotModeSpecs = {
        { k = "SHOCKS",   l = "Shocks",    w = 52, tip = "Supply Shocks: items where active AH listings dropped sharply vs their 7-day average (spot buyout spikes early)." },
        { k = "TURNOVER", l = "Turnover",  w = 62, tip = "Sell-Through Leaders: items ranked by Sold / (Sold + Still Listed) and 7-day gold flow." },
        { k = "RAIDDAYS", l = "Raid Days", w = 64, tip = "Raid Night Effect: day-of-week price curve vs rolling baseline (shows cheapest buy day & peak sell day)." },
    }
    local hx = 81
    local lastHotBtn = hotWatchBtn
    for i = 1, #hotModeSpecs do
        local o = hotModeSpecs[i]
        local b = T.CreatePill(hotBar, o.w, 21, o.l, function()
            hotWatchMenu:Hide()
            selectHotFilter(o.k)
        end)
        b:SetPoint("LEFT", hotBar, "LEFT", hx, 0)
        attachTip(b, "Market Pulse: " .. o.l, o.tip)
        hx = hx + o.w + 3
        hotAnalysisBtns[o.k] = b
        lastHotBtn = b
    end
    syncHotBar()

    local hotFilterEdit = T.CreateEditBox(hotBar, 148, 20, "Filter market...")
    hotFilterEdit:SetPoint("LEFT", lastHotBtn, "RIGHT", 4, 0)
    hotFilterEdit:SetPoint("RIGHT", hotBar, "RIGHT", 0, 0)
    hotFilterEdit:SetScript("OnTextChanged", function(self)
        local txt = self:GetText() or ""
        if self._placeholder then self._placeholder:SetShown(txt == "") end
        if state.tab == "Hot" then
            state.hotSearch = txt
            state.scrollOffset = 0
            Terminal.RefreshList(true)
        end
    end)
    ui.hotFilterEdit = hotFilterEdit

    -- Boosts sub-bar (Class | Lv | Role/Weapon | Best Stack / All Tiers)
    local boostsBar = CreateFrame("Frame", nil, subArea)
    boostsBar:SetAllPoints(subArea)
    ui.boostsBar = boostsBar

    local initCls = state.boostClass or (UnitClass and select(2, UnitClass("player"))) or "WARRIOR"
    if not (ns.BoostsData and ns.BoostsData.CLASS_ROLES and ns.BoostsData.CLASS_ROLES[initCls]) then
        initCls = "WARRIOR"
    end
    state.boostClass = initCls
    state.boostLevel = state.boostLevel or (UnitLevel and UnitLevel("player")) or 60
    state.boostRoleIdx = state.boostRoleIdx or 1

    local boostRoleBtn
    local boostLvEdit
    local boostClassBtn
    local boostSlotsBtn
    local boostSlotsMenu
    local refreshBoostSlotsMenu
    local syncEnchantControls

    local function syncBoostControls()
        local cls = state.boostClass or "WARRIOR"
        local clsName = (ns.BoostsData and ns.BoostsData.CLASS_LABELS and ns.BoostsData.CLASS_LABELS[cls]) or cls
        if boostClassBtn then
            boostClassBtn:SetText(clsName)
        end
        local roles = (ns.BoostsData and ns.BoostsData.CLASS_ROLES and ns.BoostsData.CLASS_ROLES[cls]) or {}
        if state.boostRoleIdx > #roles or state.boostRoleIdx < 1 then
            state.boostRoleIdx = 1
        end
        if boostRoleBtn and roles[state.boostRoleIdx] then
            boostRoleBtn:SetText(roles[state.boostRoleIdx].label or "Build")
        end
        if boostLvEdit then
            boostLvEdit:SetText(tostring(state.boostLevel or 60))
        end
        if boostSlotsBtn then
            local custom = hasBoostOverrides()
            boostSlotsBtn:SetText(custom and "Slots*" or "Slots")
            boostSlotsBtn:SetActive(custom or (boostSlotsMenu and boostSlotsMenu:IsShown()), C.gold)
        end
        if boostSlotsMenu and boostSlotsMenu:IsShown() and refreshBoostSlotsMenu then
            refreshBoostSlotsMenu()
        end
    end
    ui.syncBoostControls = syncBoostControls

    boostClassBtn = T.CreatePill(boostsBar, 66, 21, "Class", function(_, mouseBtn)
        local order = (ns.BoostsData and ns.BoostsData.CLASS_ORDER) or { "WARRIOR" }
        if mouseBtn == "RightButton" then
            local liveCls = (UnitClass and select(2, UnitClass("player"))) or "WARRIOR"
            state.boostClass = (ns.BoostsData and ns.BoostsData.CLASS_ROLES and ns.BoostsData.CLASS_ROLES[liveCls]) and liveCls or "WARRIOR"
            state.boostLevel = (UnitLevel and UnitLevel("player")) or 60
            state.boostRoleIdx = 1
        else
            local idx = 1
            for i = 1, #order do
                if order[i] == state.boostClass then idx = i break end
            end
            state.boostClass = order[(idx % #order) + 1]
            state.boostRoleIdx = 1
        end
        syncBoostControls()
        Terminal.RefreshList(true)
    end)
    boostClassBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    boostClassBtn:SetPoint("LEFT", boostsBar, "LEFT", 0, 0)
    boostClassBtn:SetActive(true, C.gold)
    attachTip(boostClassBtn, "Class Selection", "Left-Click: Cycle classes\nRight-Click: Reset to your current character's class & level")

    local lvLbl = T.CreateLabel(boostsBar, 10, C.muted, "LEFT")
    lvLbl:SetPoint("LEFT", boostClassBtn, "RIGHT", 4, 0)
    lvLbl:SetText("Lv")

    boostLvEdit = T.CreateEditBox(boostsBar, 36, 20)
    boostLvEdit:SetPoint("LEFT", lvLbl, "RIGHT", 4, 0)
    boostLvEdit:SetTextInsets(4, 4, 0, 0)
    boostLvEdit:SetJustifyH("CENTER")
    boostLvEdit:SetNumeric(true)
    boostLvEdit:SetScript("OnTextChanged", function(self)
        local n = tonumber(self:GetText())
        if n and n >= 1 then
            state.boostLevel = math.min(60, math.floor(n))
            if state.tab == "Boosts" then
                Terminal.RefreshList(true)
            end
        end
    end)

    boostRoleBtn = T.CreatePill(boostsBar, 106, 21, "Build", function()
        local roles = (ns.BoostsData and ns.BoostsData.CLASS_ROLES and ns.BoostsData.CLASS_ROLES[state.boostClass]) or {}
        if #roles > 1 then
            state.boostRoleIdx = (state.boostRoleIdx % #roles) + 1
            syncBoostControls()
            Terminal.RefreshList(true)
        end
    end)
    boostRoleBtn:SetPoint("LEFT", boostLvEdit, "RIGHT", 4, 0)
    attachTip(boostRoleBtn, "Spec / Equipped Weapons", "Auto (Equipped) detects your main-hand, off-hand, ranged weapons & Troll Spirit regen racial, or click to choose a build manually.")

    local boostBestBtn = T.CreatePill(boostsBar, 52, 21, "Best", nil)
    boostBestBtn:SetPoint("LEFT", boostRoleBtn, "RIGHT", 4, 0)
    local boostAllBtn = T.CreatePill(boostsBar, 46, 21, "Tiers", nil)
    boostAllBtn:SetPoint("LEFT", boostBestBtn, "RIGHT", 2, 0)
    boostBestBtn:SetScript("OnClick", function()
        state.boostView = "BEST"
        boostBestBtn:SetActive(true, C.gold)
        boostAllBtn:SetActive(false)
        Terminal.RefreshList(true)
    end)
    boostAllBtn:SetScript("OnClick", function()
        state.boostView = "ALL"
        boostBestBtn:SetActive(false)
        boostAllBtn:SetActive(true, C.gold)
        Terminal.RefreshList(true)
    end)
    boostBestBtn:SetActive(true, C.gold)

    boostSlotsMenu = CreateFrame("Frame", nil, frame)
    boostSlotsMenu:SetFrameStrata("DIALOG")
    boostSlotsMenu:SetFrameLevel(200)
    boostSlotsMenu:EnableMouse(true)
    boostSlotsMenu:SetSize(344, 384)
    boostSlotsMenu:SetPoint("TOPRIGHT", subArea, "BOTTOMRIGHT", 0, -4)
    T.PaintPanel(boostSlotsMenu, C.panel, C.gold)
    boostSlotsMenu:Hide()
    ui.boostSlotsMenu = boostSlotsMenu

    local slotMenuTitle = T.CreateLabel(boostSlotsMenu, 10, C.gold, "LEFT")
    slotMenuTitle:SetPoint("TOPLEFT", boostSlotsMenu, "TOPLEFT", 12, -10)
    slotMenuTitle:SetText("Customize Boost Slots")

    local slotMenuSub = T.CreateLabel(boostSlotsMenu, 9, C.muted, "LEFT")
    slotMenuSub:SetPoint("TOPLEFT", slotMenuTitle, "BOTTOMLEFT", 0, -2)
    slotMenuSub:SetText("Check any stat/buff to include, uncheck to hide (saved per char)")

    local slotCheckboxes = {}
    local slotOrder = (ns.BoostsData and ns.BoostsData.SLOT_ORDER) or {}
    local slotsMap = (ns.BoostsData and ns.BoostsData.SLOTS) or {}
    local rowsPerCol = math.max(1, math.ceil(#slotOrder / 2))
    boostSlotsMenu:SetSize(344, math.max(300, 44 + rowsPerCol * 20 + 40))
    for i = 1, #slotOrder do
        local slotKey = slotOrder[i]
        local slot = slotsMap[slotKey]
        if slot then
            local colIdx = (i <= rowsPerCol) and 0 or 1
            local rowIdx = (i <= rowsPerCol) and (i - 1) or (i - rowsPerCol - 1)
            local cbX = (colIdx == 0) and 10 or 174
            local cbY = -44 - rowIdx * 20
            local cb = T.CreateCheckBox(boostSlotsMenu, slot.label or slotKey, false, function(checked)
                local overrides = getBoostOverrides(true)
                local defaultSlots = state.boostDefaultSlots or {}
                if checked then
                    if defaultSlots[slotKey] then
                        overrides[slotKey] = nil
                    else
                        overrides[slotKey] = true
                    end
                else
                    if defaultSlots[slotKey] then
                        overrides[slotKey] = false
                    else
                        overrides[slotKey] = nil
                    end
                end
                syncBoostControls()
                Terminal.RefreshList(true)
                if refreshBoostSlotsMenu then
                    refreshBoostSlotsMenu()
                end
            end)
            cb:SetPoint("TOPLEFT", boostSlotsMenu, "TOPLEFT", cbX, cbY)
            slotCheckboxes[slotKey] = cb
        end
    end

    refreshBoostSlotsMenu = function()
        local active = state.boostActiveSlots or {}
        local defaults = state.boostDefaultSlots or {}
        for slotKey, cb in pairs(slotCheckboxes) do
            cb:SetChecked(active[slotKey] == true)
            if cb.label then
                if active[slotKey] then
                    cb.label:SetTextColor(defaults[slotKey] and C.text[1] or C.gold[1], defaults[slotKey] and C.text[2] or C.gold[2], defaults[slotKey] and C.text[3] or C.gold[3], 1)
                else
                    cb.label:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
                end
            end
        end
    end
    ui.refreshBoostSlotsMenu = refreshBoostSlotsMenu

    local slotResetBtn = T.CreatePill(boostSlotsMenu, 92, 21, "Reset Auto", function()
        if ns.DB and ns.DB.settings and ns.DB.settings.boostSlotOverrides then
            ns.DB.settings.boostSlotOverrides[getBoostOverrideKey()] = nil
        end
        syncBoostControls()
        Terminal.RefreshList(true)
        refreshBoostSlotsMenu()
    end)
    slotResetBtn:SetPoint("BOTTOMLEFT", boostSlotsMenu, "BOTTOMLEFT", 12, 10)

    local slotDoneBtn = T.CreatePill(boostSlotsMenu, 68, 21, "Done", function()
        boostSlotsMenu:Hide()
        syncBoostControls()
    end)
    slotDoneBtn:SetPoint("BOTTOMRIGHT", boostSlotsMenu, "BOTTOMRIGHT", -12, 10)
    slotDoneBtn:SetActive(true, C.gold)

    boostSlotsBtn = T.CreatePill(boostsBar, 62, 21, "Slots", function()
        if boostSlotsMenu:IsShown() then
            boostSlotsMenu:Hide()
        else
            refreshBoostSlotsMenu()
            boostSlotsMenu:Show()
        end
        syncBoostControls()
    end)
    boostSlotsBtn:SetPoint("LEFT", boostAllBtn, "RIGHT", 4, 0)
    attachTip(boostSlotsBtn, "Customize Boost Slots", "Toggle individual buff slots on or off for this character (e.g. add Spirit / Spirit+Int / Kreeg's Stout Beatdown / Stamina scrolls).")
    ui.boostSlotsBtn = boostSlotsBtn
    syncBoostControls()

    local boostsSummary = T.CreateLabel(leftPane, 9, C.gold, "LEFT")
    boostsSummary:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 10, 8)
    boostsSummary:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -10, 8)
    boostsSummary:SetWordWrap(false)
    boostsSummary:Hide()
    ui.boostsSummary = boostsSummary

    -- Enchants sub-bar (Class | Lv | Focus | Best / All | Open Only)
    local enchantsBar = CreateFrame("Frame", nil, subArea)
    enchantsBar:SetAllPoints(subArea)
    enchantsBar:Hide()
    ui.enchantsBar = enchantsBar

    local enchClassBtn
    local enchLvEdit
    local enchFocusBtn

    syncEnchantControls = function()
        local cls = state.boostClass or "WARRIOR"
        local clsName = (ns.BoostsData and ns.BoostsData.CLASS_LABELS and ns.BoostsData.CLASS_LABELS[cls]) or cls
        if enchClassBtn then
            enchClassBtn:SetText(clsName)
        end
        if enchLvEdit then
            enchLvEdit:SetText(tostring(state.boostLevel or 60))
        end
        if enchFocusBtn then
            local fl = (ns.EnchantsData and ns.EnchantsData.FOCUS_LABELS and ns.EnchantsData.FOCUS_LABELS[state.enchantFocus]) or state.enchantFocus or "Auto"
            enchFocusBtn:SetText(fl)
        end
    end
    ui.syncEnchantControls = syncEnchantControls

    enchClassBtn = T.CreatePill(enchantsBar, 66, 21, "Class", function(_, mouseBtn)
        local order = (ns.BoostsData and ns.BoostsData.CLASS_ORDER) or { "WARRIOR" }
        if mouseBtn == "RightButton" then
            local liveCls = (UnitClass and select(2, UnitClass("player"))) or "WARRIOR"
            state.boostClass = (ns.BoostsData and ns.BoostsData.CLASS_ROLES and ns.BoostsData.CLASS_ROLES[liveCls]) and liveCls or "WARRIOR"
            state.boostLevel = (UnitLevel and UnitLevel("player")) or 60
        else
            local idx = 1
            for i = 1, #order do
                if order[i] == state.boostClass then idx = i break end
            end
            state.boostClass = order[(idx % #order) + 1]
        end
        syncBoostControls()
        syncEnchantControls()
        Terminal.RefreshList(true)
    end)
    enchClassBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    enchClassBtn:SetPoint("LEFT", enchantsBar, "LEFT", 0, 0)
    enchClassBtn:SetActive(true, C.gold)
    attachTip(enchClassBtn, "Class Selection", "Left-Click: Cycle classes\nRight-Click: Reset to your character's class & level")

    local eLvLbl = T.CreateLabel(enchantsBar, 10, C.muted, "LEFT")
    eLvLbl:SetPoint("LEFT", enchClassBtn, "RIGHT", 4, 0)
    eLvLbl:SetText("Lv")

    enchLvEdit = T.CreateEditBox(enchantsBar, 36, 20)
    enchLvEdit:SetPoint("LEFT", eLvLbl, "RIGHT", 4, 0)
    enchLvEdit:SetTextInsets(4, 4, 0, 0)
    enchLvEdit:SetJustifyH("CENTER")
    enchLvEdit:SetNumeric(true)
    enchLvEdit:SetScript("OnTextChanged", function(self)
        local n = tonumber(self:GetText())
        if n and n >= 1 then
            state.boostLevel = math.min(60, math.floor(n))
            if state.tab == "Enchants" then
                Terminal.RefreshList(true)
            end
        end
    end)

    enchFocusBtn = T.CreatePill(enchantsBar, 98, 21, "Auto (Equipped)", function()
        local fOrder = (ns.EnchantsData and ns.EnchantsData.FOCUS_ORDER) or { "AUTO" }
        local idx = 1
        for i = 1, #fOrder do
            if fOrder[i] == state.enchantFocus then idx = i break end
        end
        state.enchantFocus = fOrder[(idx % #fOrder) + 1]
        syncEnchantControls()
        Terminal.RefreshList(true)
    end)
    enchFocusBtn:SetPoint("LEFT", enchLvEdit, "RIGHT", 4, 0)
    attachTip(enchFocusBtn, "Enchant Priority Focus", "Cycle between Auto (Equipped), Melee DPS, Tank, Spirit / Regen, Caster DPS, Healer & PvP / Utility.")

    local enchBestBtn = T.CreatePill(enchantsBar, 44, 21, "Best", nil)
    enchBestBtn:SetPoint("LEFT", enchFocusBtn, "RIGHT", 4, 0)
    local enchAllBtn = T.CreatePill(enchantsBar, 38, 21, "All", nil)
    enchAllBtn:SetPoint("LEFT", enchBestBtn, "RIGHT", 2, 0)
    enchBestBtn:SetScript("OnClick", function()
        state.enchantView = "BEST"
        enchBestBtn:SetActive(true, C.gold)
        enchAllBtn:SetActive(false)
        Terminal.RefreshList(true)
    end)
    enchAllBtn:SetScript("OnClick", function()
        state.enchantView = "ALL"
        enchBestBtn:SetActive(false)
        enchAllBtn:SetActive(true, C.gold)
        Terminal.RefreshList(true)
    end)
    enchBestBtn:SetActive(true, C.gold)

    local enchOpenBtn = T.CreatePill(enchantsBar, 64, 21, "Upgrades", function(self)
        state.enchantOpenOnly = not state.enchantOpenOnly
        self:SetActive(state.enchantOpenOnly, C.gold)
        Terminal.RefreshList(true)
    end)
    enchOpenBtn:SetPoint("LEFT", enchAllBtn, "RIGHT", 4, 0)
    attachTip(enchOpenBtn, "Show Needs Upgrade", "Show only equipped gear slots that are Empty or can be Upgraded (hides slots already at Best).")
    syncEnchantControls()

    local enchantsSummary = T.CreateLabel(leftPane, 9, C.gold, "LEFT")
    enchantsSummary:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 10, 8)
    enchantsSummary:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -10, 8)
    enchantsSummary:SetWordWrap(false)
    enchantsSummary:Hide()
    ui.enchantsSummary = enchantsSummary

    -- Events sub-bar (Writs / Waylaid Crates / Darkmoon Faire + Cycling Filter + Market/Net + Search)
    local writsBar = CreateFrame("Frame", nil, subArea)
    writsBar:SetAllPoints(subArea)
    ui.writsBar = writsBar

    local eventCats = {
        { k = "WRITS",   l = "Writs",       full = "Craftsman's Writs",    tip = "Craftsman's Writs (ACA / DSL rep & 1x/day swaps)" },
        { k = "CRATES",  l = "Crates",      full = "Waylaid Crates",       tip = "Waylaid Crates & Supply Shipments (c/Rep & Favor)" },
        { k = "DMF",     l = "Darkmoon",    full = "Darkmoon Faire",       tip = "Darkmoon Faire turn-ins & Card Decks (c/Rep & c/Ticket)" },
        { k = "FISHING", l = "Fishing",     full = "Fishing Extravaganza", tip = "Stranglethorn Fishing Extravaganza lures, pots, poles & line (Sundays 14:00)" },
        { k = "WINTER",  l = "Winter Veil", full = "Winter Veil (Xmas)",   predicted = true, tip = "Feast of Winter Veil quests, recipes, frost elixirs & holiday pets (Dec 15 - Jan 2)" },
    }
    local eventFilterOpts = {
        WRITS = {
            { k = "ALL",        l = "All" },
            { k = "OWNED",      l = "Owned" },
            { k = "Journeyman", l = "Jrn" },
            { k = "Expert",     l = "Exp" },
            { k = "Artisan",    l = "Art" },
        },
        CRATES = {
            { k = "ALL",        l = "All" },
            { k = "OWNED",      l = "Owned" },
            { k = "Apprentice", l = "App" },
            { k = "Journeyman", l = "Jrn" },
            { k = "Expert",     l = "Exp" },
            { k = "Artisan",    l = "Art" },
        },
        DMF = {
            { k = "ALL",    l = "All" },
            { k = "OWNED",  l = "Owned" },
            { k = "Tier 5", l = "Tier 5" },
            { k = "Decks",  l = "Decks" },
            { k = "Beast",  l = "Beast" },
            { k = "Craft",  l = "Craft" },
        },
        FISHING = {
            { k = "ALL",      l = "All" },
            { k = "OWNED",    l = "Owned" },
            { k = "Lures",    l = "Lures" },
            { k = "Mobility", l = "Mobility" },
            { k = "Gear",     l = "Gear" },
            { k = "Event",    l = "Event" },
        },
        WINTER = {
            { k = "ALL",     l = "All" },
            { k = "OWNED",   l = "Owned" },
            { k = "Quests",  l = "Quests" },
            { k = "Recipes", l = "Recipes" },
            { k = "Crafts",  l = "Crafts" },
            { k = "Pets",    l = "Pets" },
        },
    }

    local eventCatMenu = CreateFrame("Frame", "AstralEdgeEventCatMenu", frame)
    eventCatMenu:SetFrameStrata("DIALOG")
    eventCatMenu:SetSize(220, 12 + #eventCats * 22)
    T.PaintPanel(eventCatMenu, C.panelAlt, C.gold)
    eventCatMenu:Hide()
    eventCatMenu._rows = {}
    ui.eventCatMenu = eventCatMenu

    local eventCatBtn
    local evFilterBtn
    local function syncEventBar()
        local cat = state.eventCat or "WRITS"
        if eventCatBtn then
            local catLbl = "Writs"
            local isPred = false
            for i = 1, #eventCats do
                if eventCats[i].k == cat then
                    catLbl = eventCats[i].l
                    isPred = (eventCats[i].predicted == true)
                    break
                end
            end
            eventCatBtn:SetText((isPred and "|cfff0b90b!|r " or "") .. catLbl)
            eventCatBtn:SetActive(true, C.gold)
        end
        for i = 1, #eventCats do
            local rb = eventCatMenu._rows[i]
            if rb then
                rb:SetActive(eventCats[i].k == cat, C.gold)
            end
        end
        local opts = eventFilterOpts[cat] or eventFilterOpts.WRITS
        local lbl = "All"
        for i = 1, #opts do
            if opts[i].k == state.writTier then
                lbl = opts[i].l
                break
            end
        end
        if evFilterBtn then
            evFilterBtn:SetText(lbl)
            evFilterBtn:SetActive((state.writTier or "ALL") ~= "ALL", C.gold)
        end
    end
    ui.syncEventBar = syncEventBar

    for i = 1, #eventCats do
        local o = eventCats[i]
        local rowText = (o.full or o.l) .. (o.predicted and "  |cfff0b90b[Pred]|r" or "")
        local rowTip = o.tip or ""
        if o.predicted then
            rowTip = rowTip .. "\n\n|cfff0b90bWarning: Predicted Classic item list — exact WoW: Forever event items/quests are not yet confirmed.|r"
        end
        local rb = T.CreatePill(eventCatMenu, 208, 20, rowText, function()
            eventCatMenu:Hide()
            state.eventCat = o.k
            state.writTier = "ALL"
            state.scrollOffset = 0
            state.selectedRowKey = nil
            syncEventBar()
            applyColumnLayout(getTabDef("Writs"))
            Terminal.RefreshList(true)
        end)
        rb:SetPoint("TOPLEFT", eventCatMenu, "TOPLEFT", 6, -6 - (i - 1) * 22)
        attachTip(rb, o.full or o.l, rowTip)
        eventCatMenu._rows[i] = rb
    end

    eventCatBtn = T.CreatePill(writsBar, 128, 21, "Writs", function(self, mouseBtn)
        if mouseBtn == "RightButton" then
            eventCatMenu:Hide()
            local idx = 1
            for i = 1, #eventCats do
                if eventCats[i].k == state.eventCat then
                    idx = i
                    break
                end
            end
            local nxt = eventCats[(idx % #eventCats) + 1]
            state.eventCat = nxt.k
            state.writTier = "ALL"
            state.scrollOffset = 0
            state.selectedRowKey = nil
            syncEventBar()
            applyColumnLayout(getTabDef("Writs"))
            Terminal.RefreshList(true)
            return
        end
        if eventCatMenu:IsShown() then
            eventCatMenu:Hide()
        else
            eventCatMenu:ClearAllPoints()
            eventCatMenu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -4)
            syncEventBar()
            eventCatMenu:Show()
        end
    end)
    eventCatBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    eventCatBtn:SetPoint("LEFT", writsBar, "LEFT", 0, 0)
    attachTip(eventCatBtn, "Select Event Catalog", "Left-Click: Choose Writs, Waylaid Crates, Darkmoon Faire, Fishing Extravaganza, or Winter Veil (Christmas).\nRight-Click: Cycle next event.")
    eventCatBtn:HookScript("OnEnter", function()
        local warn = ns.WritsData and ns.WritsData.GetCategoryWarning and ns.WritsData.GetCategoryWarning(state.eventCat or "WRITS")
        if warn and GameTooltip and GameTooltip:IsShown() then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(warn, 0.94, 0.73, 0.04, true)
            GameTooltip:Show()
        end
    end)
    local wx = 132

    evFilterBtn = T.CreatePill(writsBar, 54, 21, "All", function(_, mouseBtn)
        local cat = state.eventCat or "WRITS"
        local opts = eventFilterOpts[cat] or eventFilterOpts.WRITS
        if mouseBtn == "RightButton" then
            state.writTier = "ALL"
        else
            local idx = 1
            for i = 1, #opts do
                if opts[i].k == state.writTier then
                    idx = i
                    break
                end
            end
            state.writTier = opts[(idx % #opts) + 1].k
        end
        state.scrollOffset = 0
        state.selectedRowKey = nil
        syncEventBar()
        Terminal.RefreshList(true)
    end)
    evFilterBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    evFilterBtn:SetPoint("LEFT", writsBar, "LEFT", wx + 2, 0)
    attachTip(evFilterBtn, "Tier / Source Filter", "Left-Click: Cycle Tier / Owned / Group filter\nRight-Click: Reset to All")
    wx = wx + 58

    local writModeBtn = T.CreatePill(writsBar, 62, 21, "Market", function(self)
        if state.writCostMode == "MARKET" then
            state.writCostMode = "NET"
            self:SetText("Net Cash")
            self:SetActive(false)
        else
            state.writCostMode = "MARKET"
            self:SetText("Market")
            self:SetActive(true, C.gold)
        end
        state.scrollOffset = 0
        Terminal.RefreshList(true)
    end)
    writModeBtn:SetPoint("LEFT", writsBar, "LEFT", wx + 1, 0)
    writModeBtn:SetActive(true, C.gold)
    attachTip(writModeBtn, "Event Cost Mode", "Market (Default): ranks turn-ins by true AH/Craft opportunity cost per Rep so expensive owned items aren't mistaken for cheap turn-ins.\nNet Cash: subtracts scrolls/items you already own to show out-of-pocket copper.")
    wx = wx + 66

    local writSearchEdit = T.CreateEditBox(writsBar, 122, 20, "Filter...")
    writSearchEdit:SetPoint("LEFT", writsBar, "LEFT", wx + 2, 0)
    writSearchEdit:SetScript("OnTextChanged", function(self)
        state.writSearch = self:GetText() or ""
        if self._placeholder then self._placeholder:SetShown(state.writSearch == "") end
        if state.tab == "Writs" then
            state.scrollOffset = 0
            Terminal.RefreshList(true)
        end
    end)
    syncEventBar()

    local writsSummary = T.CreateLabel(leftPane, 9, C.gold, "LEFT")
    writsSummary:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 10, 8)
    writsSummary:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -10, 8)
    writsSummary:SetWordWrap(false)
    writsSummary:Hide()
    ui.writsSummary = writsSummary

    -- Profs sub-bar
    local profsBar = CreateFrame("Frame", nil, subArea)
    profsBar:SetAllPoints(subArea)
    ui.profsBar = profsBar

    local curSkillEdit
    local profBtn = T.CreatePill(profsBar, 96, 21, (ns.ProfessionsData.NAMES[state.profIndex] or ns.ProfessionsData.NAMES[1]), function(self, button)
        state.profUserPicked = true
        if button == "RightButton" then
            if ui.profMenu then ui.profMenu:Hide() end
            local learned = getLearnedProfIndices()
            local nextIdx = nil
            if #learned > 0 then
                nextIdx = learned[1].index
                for i = 1, #learned do
                    if learned[i].index == state.profIndex then
                        nextIdx = learned[(i % #learned) + 1].index
                        break
                    end
                end
            else
                nextIdx = (state.profIndex % #ns.ProfessionsData.NAMES) + 1
            end
            if ui.selectProfByIndex then
                ui.selectProfByIndex(nextIdx, false)
            end
            return
        end
        if ui.profMenu then
            if ui.profMenu:IsShown() then
                ui.profMenu:Hide()
            else
                if ui.refreshProfMenu then ui.refreshProfMenu() end
                ui.profMenu:ClearAllPoints()
                ui.profMenu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -4)
                ui.profMenu:Show()
            end
        end
    end, true)
    if profBtn.RegisterForClicks then
        profBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    if profBtn.SetScript then
        profBtn:SetScript("PreClick", function(_, button)
            if button == "RightButton" and ns.ProfessionsData and ns.ProfessionsData.MarkKeepBgWindow then
                ns.ProfessionsData.MarkKeepBgWindow()
            end
        end)
    end
    profBtn:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
            GameTooltip:SetText("Profession Selector", 1, 0.82, 0)
            local learned = getLearnedProfIndices()
            if #learned > 0 then
                local lp = {}
                for i = 1, #learned do
                    lp[#lp + 1] = string.format("%s (%d)", learned[i].name, learned[i].skill)
                end
                GameTooltip:AddLine("Your professions: " .. table.concat(lp, ", "), 0.15, 0.85, 0.65, true)
            end
            GameTooltip:AddLine("Left-Click: open dropdown (your professions listed first).", 0.82, 0.85, 0.88, true)
            GameTooltip:AddLine("Right-Click: quick-cycle your professions.", 0.82, 0.85, 0.88, true)
            GameTooltip:Show()
        end
    end)
    profBtn:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    profBtn:SetPoint("LEFT", profsBar, "LEFT", 0, 0)
    profBtn:SetActive(true, C.gold)
    ui.profBtn = profBtn

    ui.profMenu = CreateFrame("Frame", "AstralEdgeProfMenu", frame)
    ui.profMenu:SetFrameStrata("DIALOG")
    ui.profMenu:SetFrameLevel(200)
    ui.profMenu:SetSize(188, 12 + #ns.ProfessionsData.NAMES * 22)
    T.PaintPanel(ui.profMenu, C.panelAlt, C.gold)
    ui.profMenu:Hide()
    ui.profMenu._rows = {}

    ui.selectProfByIndex = function(idx, triggerBgScan)
        state.profUserPicked = true
        state.profIndex = idx or 1
        local pName = ns.ProfessionsData.NAMES[state.profIndex] or ns.ProfessionsData.NAMES[1]
        profBtn:SetText(pName)
        local liveSkill = ns.ProfessionsData.GetCurrentCharSkill(pName)
        local skill = liveSkill or 1
        if curSkillEdit then
            state.profCur = skill
            suppressSkillUserFlag = true
            curSkillEdit:SetText(tostring(skill))
            suppressSkillUserFlag = false
        end
        state.profSpec = "ALL"
        if state.profView == "ALL8" then
            state.profView = "STEPS"
            if ui.profViewBtns then
                for k, btn in pairs(ui.profViewBtns) do btn:SetActive(k == "STEPS", C.gold) end
            end
        end
        state.scrollOffset = 0
        state.selectedRowKey = nil
        if ui.profMenu then ui.profMenu:Hide() end
        Terminal.RefreshList(true)
        if ui.syncProfControls then
            ui.syncProfControls()
        end
        if ui.syncProfSecureAttrs then
            ui.syncProfSecureAttrs()
        end
    end

    for ri = 1, #ns.ProfessionsData.NAMES do
        local rb = T.CreatePill(ui.profMenu, 176, 20, ns.ProfessionsData.NAMES[ri], function(self)
            if self._profIdx and ui.selectProfByIndex then
                ui.selectProfByIndex(self._profIdx, false)
            end
        end, true)
        if rb.SetScript then
            rb:SetScript("PreClick", function(_, button)
                if (not button or button == "LeftButton") and ns.ProfessionsData and ns.ProfessionsData.MarkKeepBgWindow then
                    ns.ProfessionsData.MarkKeepBgWindow()
                end
            end)
        end
        rb:SetPoint("TOPLEFT", ui.profMenu, "TOPLEFT", 6, -6 - (ri - 1) * 22)
        ui.profMenu._rows[ri] = rb
    end

    ui.syncProfSecureAttrs = function()
        if InCombatLockdown and InCombatLockdown() then
            return
        end
        local curName = ns.ProfessionsData and ns.ProfessionsData.NAMES and ns.ProfessionsData.NAMES[state.profIndex]
        local curSkill = curName and ns.ProfessionsData.GetCurrentCharSkill and ns.ProfessionsData.GetCurrentCharSkill(curName)
        local curLearned = (curSkill ~= nil and curSkill > 0)
        if ui.bottomTabs and ui.bottomTabs["Profs"] then
            applySecureProfSpell(ui.bottomTabs["Profs"], "1", curName, curLearned)
        end
        if ui.profBtn then
            applySecureProfSpell(ui.profBtn, "1", nil, false)
            local learned = getLearnedProfIndices()
            local nextName = nil
            if #learned > 0 then
                nextName = learned[1].name
                for i = 1, #learned do
                    if learned[i].index == state.profIndex then
                        nextName = learned[(i % #learned) + 1].name
                        break
                    end
                end
            end
            applySecureProfSpell(ui.profBtn, "2", nextName, nextName ~= nil)
        end
        if ui.profMenu and ui.profMenu._rows then
            for i = 1, #ui.profMenu._rows do
                local rb = ui.profMenu._rows[i]
                if rb and rb._profName then
                    applySecureProfSpell(rb, "1", rb._profName, rb._profLearned == true)
                end
            end
        end
    end

    ui.refreshProfMenu = function()
        local ordered = {}
        local learned = getLearnedProfIndices()
        local seenIdx = {}
        for i = 1, #learned do
            seenIdx[learned[i].index] = true
            ordered[#ordered + 1] = {
                index = learned[i].index,
                name = learned[i].name,
                skill = learned[i].skill,
                learned = true,
            }
        end
        for i = 1, #ns.ProfessionsData.NAMES do
            if not seenIdx[i] then
                ordered[#ordered + 1] = {
                    index = i,
                    name = ns.ProfessionsData.NAMES[i],
                    learned = false,
                }
            end
        end
        for i = 1, #ordered do
            local rb = ui.profMenu._rows[i]
            local item = ordered[i]
            if rb and item then
                rb._profIdx = item.index
                rb._profName = item.name
                rb._profLearned = item.learned
                if item.learned then
                    rb:SetText(string.format("|cff00d4aa%s|r |cff8b949e(%d)|r", item.name, item.skill or 1))
                else
                    rb:SetText(item.name)
                end
                rb:SetActive(item.index == state.profIndex, C.gold)
            end
        end
        if ui.syncProfSecureAttrs then
            ui.syncProfSecureAttrs()
        end
    end
    ui.refreshProfMenu()

    curSkillEdit = T.CreateEditBox(profsBar, 42, 20)
    curSkillEdit:SetPoint("LEFT", profBtn, "RIGHT", 12, 0)
    curSkillEdit:SetTextInsets(0, 5, 0, 0)
    curSkillEdit:SetJustifyH("CENTER")
    curSkillEdit:SetNumeric(true)
    curSkillEdit:SetText(tostring(state.profCur or 1))
    curSkillEdit:SetScript("OnTextChanged", function(self, userInput)
        state.profCur = tonumber(self:GetText()) or 1
        if userInput and not suppressSkillUserFlag then
            state.profUserPicked = true
        end
        Terminal.RefreshList(true)
    end)
    ui.curSkillEdit = curSkillEdit
    syncDefaultProfession()

    local toLbl = T.CreateLabel(profsBar, 12, C.muted, "CENTER")
    toLbl:SetWidth(12)
    toLbl:SetPoint("LEFT", curSkillEdit, "RIGHT", 2, 0)
    toLbl:SetText("-")

    local tgtSkillEdit = T.CreateEditBox(profsBar, 42, 20)
    tgtSkillEdit:SetPoint("LEFT", toLbl, "RIGHT", 7, 0)
    tgtSkillEdit:SetTextInsets(0, 5, 0, 0)
    tgtSkillEdit:SetJustifyH("CENTER")
    tgtSkillEdit:SetNumeric(true)
    tgtSkillEdit:SetText("300")
    tgtSkillEdit:SetScript("OnTextChanged", function(self)
        state.profTarget = tonumber(self:GetText()) or 300
        Terminal.RefreshList(true)
    end)
    ui.tgtSkillEdit = tgtSkillEdit
    ui.profToLbl = toLbl

    ui.profSpecBtn = T.CreatePill(profsBar, 111, 21, "Spec: All", function(self, button)
        if button == "RightButton" then
            state.profSpec = "ALL"
        else
            local pName = ns.ProfessionsData and ns.ProfessionsData.NAMES and ns.ProfessionsData.NAMES[state.profIndex]
            local specs = (pName and ns.ProfessionsData.GetProfessionSpecs) and ns.ProfessionsData.GetProfessionSpecs(pName) or nil
            if not specs or #specs == 0 then
                state.profSpec = "ALL"
            else
                local opts = { "ALL" }
                for i = 1, #specs do opts[#opts + 1] = specs[i] end
                opts[#opts + 1] = "GENERAL"
                local idx = 1
                for i = 1, #opts do
                    if opts[i] == state.profSpec then idx = i break end
                end
                state.profSpec = opts[(idx % #opts) + 1]
            end
        end
        if ui.syncProfControls then ui.syncProfControls() end
        state.scrollOffset = 0
        state.selectedRowKey = nil
        Terminal.RefreshList(true)
    end)
    if ui.profSpecBtn.RegisterForClicks then
        ui.profSpecBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    ui.profSpecBtn:SetPoint("LEFT", profBtn, "RIGHT", 7, 0)
    attachTip(ui.profSpecBtn, "Profession Specialization Filter", "Compare exclusive mastery crafts (e.g. Gnomish vs Goblin Engineering, Armorsmith vs Weaponsmith, Dragonscale/Elemental/Tribal Leatherworking).\nLeft-Click: cycle masteries • Right-Click: show All.")
    ui.profSpecBtn:Hide()

    ui.profActBtn = T.CreatePill(profsBar, 52, 21, "Act: All", function(self, button)
        if button == "RightButton" then
            state.profMinAct = "ALL"
        else
            if state.profMinAct == "ALL" then
                state.profMinAct = "MED"
            elseif state.profMinAct == "MED" then
                state.profMinAct = "HIGH"
            else
                state.profMinAct = "ALL"
            end
        end
        if ui.syncProfControls then ui.syncProfControls() end
        state.scrollOffset = 0
        state.selectedRowKey = nil
        Terminal.RefreshList(true)
    end)
    if ui.profActBtn.RegisterForClicks then
        ui.profActBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    ui.profActBtn:SetPoint("LEFT", profBtn, "RIGHT", 7, 0)
    attachTip(ui.profActBtn, "Filter by Market Activity", "Show all profitable crafts (default, keeps rare/epic low-volume crafts), or filter to MED+ (35+) / HIGH (65+) AH turnover.\nLeft-Click: cycle • Right-Click: show All.")
    ui.profActBtn:Hide()

    local pvOpts = {
        { k = "STEPS",  l = "Leveling",  w = 64, tip = "Cheapest leveling route (Mats + Unlearned Recipes - Vendor/AH Resale)" },
        { k = "PROFIT", l = "Gold Farm", w = 72, tip = "Profitable AH crafts ranked by Profit x Market Activity" },
        { k = "ALL8",   l = "All 8",     w = 46, tip = "Compare all 8 professions ranked by lowest net leveling cost" },
    }
    local pvBtns = {}
    local prevPvBtn = nil
    for i = 1, #pvOpts do
        local o = pvOpts[i]
        local b = T.CreatePill(profsBar, o.w, 21, o.l, function()
            state.profView = o.k
            state.scrollOffset = 0
            state.selectedRowKey = nil
            for k, btn in pairs(pvBtns) do btn:SetActive(k == o.k, C.gold) end
            if ui.syncProfControls then ui.syncProfControls() end
            Terminal.RefreshList(true)
        end)
        if i == 1 then
            b:SetPoint("LEFT", profBtn, "RIGHT", 125, 0)
        else
            b:SetPoint("LEFT", prevPvBtn, "RIGHT", 6, 0)
        end
        attachTip(b, o.l .. " Mode", o.tip)
        prevPvBtn = b
        pvBtns[o.k] = b
    end
    pvBtns["STEPS"]:SetActive(true, C.gold)
    ui.profViewBtns = pvBtns

    ui.syncProfControls = function()
        if not ns.ProfessionsData then
            return
        end
        local pName = ns.ProfessionsData.NAMES and ns.ProfessionsData.NAMES[state.profIndex]
        local specs = (pName and ns.ProfessionsData.GetProfessionSpecs) and ns.ProfessionsData.GetProfessionSpecs(pName) or nil
        local isProfit = (state.profView == "PROFIT")
        local showSpec = isProfit and (specs ~= nil and #specs > 0)
        if ui.profSpecBtn then
            if showSpec then
                local lbl = (state.profSpec == "ALL" or not state.profSpec) and "Spec"
                    or (state.profSpec == "GENERAL" and "Gen" or string.sub(state.profSpec, 1, 7))
                ui.profSpecBtn:SetWidth(60)
                ui.profSpecBtn:SetText(lbl)
                ui.profSpecBtn:SetActive(state.profSpec ~= nil and state.profSpec ~= "ALL", C.gold)
                ui.profSpecBtn:Show()
            else
                ui.profSpecBtn:Hide()
            end
        end
        if ui.profActBtn then
            if isProfit then
                ui.profActBtn:ClearAllPoints()
                if showSpec and ui.profSpecBtn then
                    ui.profActBtn:SetPoint("LEFT", ui.profSpecBtn, "RIGHT", 4, 0)
                    ui.profActBtn:SetWidth(49)
                    local aLbl = (state.profMinAct == "HIGH") and "High"
                        or ((state.profMinAct == "MED") and "Med+" or "Act:All")
                    ui.profActBtn:SetText(aLbl)
                else
                    ui.profActBtn:SetPoint("LEFT", profBtn, "RIGHT", 7, 0)
                    ui.profActBtn:SetWidth(111)
                    local aLbl = (state.profMinAct == "HIGH") and "Activity: High"
                        or ((state.profMinAct == "MED") and "Activity: Med+" or "Activity: All")
                    ui.profActBtn:SetText(aLbl)
                end
                ui.profActBtn:SetActive(state.profMinAct == "MED" or state.profMinAct == "HIGH", C.gold)
                ui.profActBtn:Show()
            else
                ui.profActBtn:Hide()
            end
        end
        if ui.curSkillEdit then ui.curSkillEdit:SetShown(not isProfit) end
        if ui.profToLbl then ui.profToLbl:SetShown(not isProfit) end
        if ui.tgtSkillEdit then ui.tgtSkillEdit:SetShown(not isProfit) end
    end
    ui.syncProfControls()

    local profSummary = T.CreateLabel(leftPane, 9, C.gold, "LEFT")
    profSummary:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 10, 8)
    profSummary:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -10, 8)
    profSummary:SetWordWrap(false)
    profSummary:Hide()
    ui.profSummary = profSummary

    -- Ledger sub-bar
    local ledgerBar = CreateFrame("Frame", nil, subArea)
    ledgerBar:SetAllPoints(subArea)
    ui.ledgerBar = ledgerBar
    local charCycleBtn = T.CreatePill(ledgerBar, 138, 21, "All Alts", function(self, mouseBtn)
        if mouseBtn == "RightButton" then
            local selfDisp = ns.GetCharDisplayName and ns.GetCharDisplayName(ns.GetCharKey()) or ns.GetCharKey()
            local nxt = (state.ledgerChar == selfDisp) and "ALL" or selfDisp
            state.ledgerChar = nxt
            self:SetText(nxt == "ALL" and "All Alts" or nxt)
            Terminal.RefreshList(true)
            return
        end
        local opts = { "ALL", "Alliance", "Horde" }
        local chars = ns.Inventory.GetCharList()
        for i = 1, #chars do opts[#opts + 1] = chars[i].char end
        local idx = 1
        for i = 1, #opts do
            if opts[i] == state.ledgerChar then idx = i break end
        end
        local nxt = opts[(idx % #opts) + 1]
        state.ledgerChar = nxt
        self:SetText(nxt == "ALL" and "All Alts" or (ns.GetCharDisplayName and ns.GetCharDisplayName(nxt) or nxt))
        Terminal.RefreshList(true)
    end)
    charCycleBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    charCycleBtn:SetPoint("LEFT", ledgerBar, "LEFT", 0, 0)
    charCycleBtn:SetActive(true, C.gold)
    attachTip(charCycleBtn, "Character Filter", "Currently showing all characters when set to All Alts.\nLeft-Click: Cycle All Alts / Factions / Individual Characters\nRight-Click: Toggle current character vs All Alts")

    local holdBtn = T.CreatePill(ledgerBar, 68, 21, "Holdings", nil)
    holdBtn:SetPoint("LEFT", charCycleBtn, "RIGHT", 6, 0)
    local tradesBtn = T.CreatePill(ledgerBar, 62, 21, "Trades", nil)
    tradesBtn:SetPoint("LEFT", holdBtn, "RIGHT", 4, 0)
    holdBtn:SetScript("OnClick", function()
        state.ledgerView = "HOLDINGS"
        holdBtn:SetActive(true, C.gold)
        tradesBtn:SetActive(false)
        applyColumnLayout(getTabDef("Ledger"))
        Terminal.RefreshList(true)
    end)
    tradesBtn:SetScript("OnClick", function()
        state.ledgerView = "TRADES"
        holdBtn:SetActive(false)
        tradesBtn:SetActive(true, C.gold)
        applyColumnLayout(getTabDef("Ledger"))
        Terminal.RefreshList(true)
    end)
    holdBtn:SetActive(true, C.gold)

    local ledgerSummary = T.CreateLabel(leftPane, 9, C.text, "LEFT")
    ledgerSummary:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 10, 8)
    ledgerSummary:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -10, 8)
    ledgerSummary:SetWordWrap(false)
    ui.ledgerSummary = ledgerSummary

    local listFooter = T.CreateLabel(leftPane, 9, C.muted, "LEFT")
    listFooter:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 10, 8)
    listFooter:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -10, 8)
    listFooter:SetWordWrap(false)
    ui.listFooter = listFooter

    -- Shopping sub-bar & list menus
    local shopSummary = T.CreateLabel(leftPane, 9, C.text, "LEFT")
    shopSummary:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 10, 8)
    shopSummary:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -10, 8)
    shopSummary:SetWordWrap(false)
    ui.shopSummary = shopSummary

    local shopBar = CreateFrame("Frame", nil, subArea)
    shopBar:SetAllPoints(subArea)
    ui.shopBar = shopBar

    local shopListMenu = CreateFrame("Frame", "AstralEdgeShopListMenu", frame)
    shopListMenu:SetFrameStrata("DIALOG")
    shopListMenu:SetSize(196, 120)
    T.PaintPanel(shopListMenu, C.panelAlt, C.gold)
    shopListMenu:Hide()
    shopListMenu._rows = {}
    ui.shopListMenu = shopListMenu

    local shopMoveMenu = CreateFrame("Frame", "AstralEdgeShopMoveMenu", frame)
    shopMoveMenu:SetFrameStrata("DIALOG")
    shopMoveMenu:SetSize(210, 120)
    T.PaintPanel(shopMoveMenu, C.panelAlt, C.gold)
    shopMoveMenu:Hide()
    shopMoveMenu._rows = {}
    ui.shopMoveMenu = shopMoveMenu

    local function populateShopMenu(menu, rowsSpec, anchorBtn)
        local n = #rowsSpec
        menu:SetSize(menu == shopListMenu and 204 or 214, math.max(32, 12 + n * 22))
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", anchorBtn, "BOTTOMLEFT", 0, -4)
        for i = 1, math.max(#menu._rows, n) do
            local rb = menu._rows[i]
            local spec = rowsSpec[i]
            if spec then
                if not rb then
                    rb = T.CreatePill(menu, (menu:GetWidth() or 200) - 12, 20, "", nil)
                    menu._rows[i] = rb
                end
                rb:SetWidth((menu:GetWidth() or 200) - 12)
                rb:ClearAllPoints()
                rb:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 22)
                rb:SetText(spec.label or "")
                rb:SetActive(spec.active == true, C.gold)
                rb:SetScript("OnClick", function()
                    menu:Hide()
                    if spec.onClick then
                        spec.onClick()
                    end
                end)
                rb:Show()
            elseif rb then
                rb:Hide()
            end
        end
        menu:Show()
    end

    openShopMoveMenu = function(anchor, opts)
        if not anchor or not opts or (not opts.itemID and not opts.mats) or not ns.Shopping then
            return
        end
        if shopListMenu and shopListMenu:IsShown() then
            shopListMenu:Hide()
        end
        if shopMoveMenu:IsShown() and shopMoveMenu._anchor == anchor then
            shopMoveMenu:Hide()
            return
        end
        shopMoveMenu._anchor = anchor
        local specs = {}
        local lists = ns.Shopping.GetLists and ns.Shopping.GetLists() or {}
        local mode = opts.mode or "MOVE"

        if mode == "ADD_MATS" then
            for i = 1, #lists do
                local l = lists[i]
                if l then
                    local cnt = ns.Shopping.GetListCount and ns.Shopping.GetListCount(l.id) or 0
                    specs[#specs + 1] = {
                        label = string.format("+ Mats -> %s (%d)", l.name or "List", cnt),
                        active = false,
                        onClick = function()
                            ns.Shopping.AddMats(l.id, opts.mats, opts.matsLabel)
                        end,
                    }
                end
            end
            if opts.matsLabel and opts.matsLabel ~= "" then
                local existingByName = nil
                local lowLbl = string.lower(opts.matsLabel)
                for i = 1, #lists do
                    local l = lists[i]
                    if l and l.name and string.lower(l.name) == lowLbl then
                        existingByName = l
                        break
                    end
                end
                if not existingByName then
                    local dispLbl = (#opts.matsLabel > 18) and (string.sub(opts.matsLabel, 1, 16) .. "..") or opts.matsLabel
                    specs[#specs + 1] = {
                        label = string.format('+ New List: "%s"', dispLbl),
                        active = false,
                        onClick = function()
                            local created = ns.Shopping.CreateList(opts.matsLabel)
                            if created then
                                ns.Shopping.AddMats(created.id, opts.mats, opts.matsLabel)
                            end
                        end,
                    }
                end
            end
        else
            for i = 1, #lists do
                local l = lists[i]
                if l then
                    local inThis = l.items and l.items[opts.itemID] ~= nil
                    local cnt = ns.Shopping.GetListCount and ns.Shopping.GetListCount(l.id) or 0
                    if mode == "MOVE" then
                        if l.id ~= opts.fromListId then
                            specs[#specs + 1] = {
                                label = string.format("-> %s (%d)", l.name or "List", cnt),
                                active = false,
                                onClick = function()
                                    ns.Shopping.MoveItem(opts.fromListId, l.id, opts.itemID)
                                end,
                            }
                        end
                    else
                        local prefix = inThis and "x Remove: " or "+ Add: "
                        specs[#specs + 1] = {
                            label = string.format("%s%s (%d)", prefix, l.name or "List", cnt),
                            active = inThis,
                            onClick = function()
                                if inThis then
                                    ns.Shopping.RemoveItem(l.id, opts.itemID)
                                else
                                    ns.Shopping.AddItem(l.id, opts.itemID, {
                                        name = opts.itemName,
                                        link = opts.itemLink,
                                        suffix = opts.itemSuffix or 0,
                                        qty = opts.itemQty or 1,
                                    })
                                end
                            end,
                        }
                    end
                end
            end
        end

        specs[#specs + 1] = {
            label = (mode == "ADD_MATS") and "+ Create Custom List..." or "+ Create New List...",
            active = false,
            onClick = function()
                if StaticPopup_Show then
                    if mode == "MOVE" then
                        StaticPopup_Show("ASTRALEDGE_SHOP_NEW_LIST", nil, nil, {
                            moveItemID = opts.itemID,
                            fromListId = opts.fromListId,
                        })
                    elseif mode == "ADD_MATS" then
                        StaticPopup_Show("ASTRALEDGE_SHOP_NEW_LIST", nil, nil, {
                            addMats = opts.mats,
                            addMatsLabel = opts.matsLabel,
                        })
                    else
                        StaticPopup_Show("ASTRALEDGE_SHOP_NEW_LIST", nil, nil, {
                            addItemID = opts.itemID,
                            addItemName = opts.itemName,
                            addItemLink = opts.itemLink,
                            addItemSuffix = opts.itemSuffix or 0,
                            addItemQty = opts.itemQty or 1,
                        })
                    end
                end
            end,
        }
        if mode ~= "MOVE" then
            specs[#specs + 1] = {
                label = "Open Shopping Tab ->",
                active = true,
                onClick = function()
                    switchTab("Shopping")
                end,
            }
        end
        populateShopMenu(shopMoveMenu, specs, anchor)
    end

    local shopListBtn = T.CreatePill(shopBar, 146, 21, "Unfiltered (0)", function(self)
        if shopMoveMenu and shopMoveMenu:IsShown() then
            shopMoveMenu:Hide()
        end
        if shopListMenu:IsShown() then
            shopListMenu:Hide()
            return
        end
        local lists = ns.Shopping and ns.Shopping.GetLists and ns.Shopping.GetLists() or {}
        local activeId = ns.Shopping and ns.Shopping.GetActiveListId and ns.Shopping.GetActiveListId() or "unfiltered"
        local specs = {}
        for i = 1, #lists do
            local l = lists[i]
            if l then
                local cnt = ns.Shopping.GetListCount and ns.Shopping.GetListCount(l.id) or 0
                specs[#specs + 1] = {
                    label = string.format("%s (%d)", l.name or "List", cnt),
                    active = (l.id == activeId),
                    onClick = function()
                        ns.Shopping.SetActiveListId(l.id)
                        state.scrollOffset = 0
                        state.selectedRowKey = nil
                        Terminal.RefreshList(true)
                    end,
                }
            end
        end
        populateShopMenu(shopListMenu, specs, self)
    end)
    shopListBtn:SetPoint("LEFT", shopBar, "LEFT", 0, 0)
    shopListBtn:SetActive(true, C.gold)
    attachTip(shopListBtn, "Select Shopping List", "Switch between Unfiltered (quick-added items) and your custom shopping lists.")
    ui.shopListBtn = shopListBtn

    local shopNewBtn = T.CreatePill(shopBar, 54, 21, "+ New", function()
        if shopListMenu then shopListMenu:Hide() end
        if StaticPopup_Show then
            StaticPopup_Show("ASTRALEDGE_SHOP_NEW_LIST")
        end
    end)
    shopNewBtn:SetPoint("LEFT", shopListBtn, "RIGHT", 4, 0)
    attachTip(shopNewBtn, "New Shopping List", "Create a new named shopping list to organize items (e.g. Raid Consumables, Alt Gear, Crafting).")

    local shopRenBtn = T.CreatePill(shopBar, 44, 21, "Ren", function()
        if shopListMenu then shopListMenu:Hide() end
        local cur = ns.Shopping and ns.Shopping.GetList and ns.Shopping.GetList()
        if not cur or cur.id == "unfiltered" then
            ns.Print("Unfiltered cannot be renamed.")
            return
        end
        if StaticPopup_Show then
            StaticPopup_Show("ASTRALEDGE_SHOP_RENAME_LIST", cur.name, nil, { listId = cur.id, curName = cur.name })
        end
    end)
    shopRenBtn:SetPoint("LEFT", shopNewBtn, "RIGHT", 4, 0)
    attachTip(shopRenBtn, "Rename List", "Rename the selected custom shopping list (Unfiltered cannot be renamed).")
    ui.shopRenBtn = shopRenBtn

    local shopDelBtn = T.CreatePill(shopBar, 42, 21, "Del", function()
        if shopListMenu then shopListMenu:Hide() end
        local cur = ns.Shopping and ns.Shopping.GetList and ns.Shopping.GetList()
        if not cur or cur.id == "unfiltered" then
            ns.Print("Unfiltered cannot be deleted.")
            return
        end
        if StaticPopup_Show then
            StaticPopup_Show("ASTRALEDGE_SHOP_DELETE_LIST", cur.name, nil, { listId = cur.id })
        end
    end)
    shopDelBtn:SetPoint("LEFT", shopRenBtn, "RIGHT", 4, 0)
    attachTip(shopDelBtn, "Delete List", "Delete the selected custom shopping list (Unfiltered cannot be deleted).")
    ui.shopDelBtn = shopDelBtn

    local shopAddBtn = T.CreatePill(shopBar, 58, 21, "+ Item", function()
        if shopListMenu then shopListMenu:Hide() end
        local cur = ns.Shopping and ns.Shopping.GetList and ns.Shopping.GetList()
        if StaticPopup_Show then
            StaticPopup_Show("ASTRALEDGE_SHOP_ADD_ITEM", (cur and cur.name) or "Unfiltered", nil, { listId = cur and cur.id or "unfiltered" })
        end
    end)
    shopAddBtn:SetPoint("LEFT", shopDelBtn, "RIGHT", 4, 0)
    shopAddBtn:SetActive(true, C.gold)
    attachTip(shopAddBtn, "Add Item", "Add an item to this list by Item ID, exact name, or Shift-clicked item link. You can also hover any item and press Ctrl+Alt.")

    -- Search sub-bar
    local searchBar = CreateFrame("Frame", nil, subArea)
    searchBar:SetAllPoints(subArea)
    ui.searchBar = searchBar
    local searchBox = T.CreateEditBox(searchBar, 330, 20, "Search AH or local cache...")
    searchBox:SetPoint("LEFT", searchBar, "LEFT", 4, 0)
    local searchDebounceTimer = nil
    local function doSearch()
        if searchDebounceTimer then
            searchDebounceTimer:Cancel()
            searchDebounceTimer = nil
        end
        state.searchText = string.match(searchBox:GetText() or "", "^%s*(.-)%s*$") or ""
        state.scrollOffset = 0
        if state.searchText == "" and ns.Scanner and ns.Scanner.ClearBrowseResults then
            ns.Scanner.ClearBrowseResults()
        end
        Terminal.RefreshList(true)
        if ns.HouseDetect.IsAtAH() and state.searchText ~= "" then
            ns.Scanner.SearchByName(state.searchText)
        end
    end
    searchBox:HookScript("OnTextChanged", function(self, userInput)
        local txt = string.match(self:GetText() or "", "^%s*(.-)%s*$") or ""
        state.searchText = txt
        if txt == "" and ns.Scanner and ns.Scanner.ClearBrowseResults then
            ns.Scanner.ClearBrowseResults()
        end
        if userInput then
            state.scrollOffset = 0
            if searchDebounceTimer then
                searchDebounceTimer:Cancel()
            end
            if C_Timer and C_Timer.NewTimer then
                searchDebounceTimer = C_Timer.NewTimer(0.15, function()
                    searchDebounceTimer = nil
                    if frame and frame:IsShown() and state.tab == "Search" then
                        Terminal.RefreshList(true)
                    end
                end)
            else
                Terminal.RefreshList(true)
            end
        end
    end)
    searchBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        doSearch()
    end)
    local goBtn = T.CreateButton(searchBar, 74, 20, "Search", doSearch)
    goBtn:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)

    -- Native Blizzard AH Column Header Tabs (ColumnDisplayButtonShortTemplate)
    local colBar = CreateFrame("Frame", nil, leftPane)
    colBar:SetPoint("TOPLEFT", subArea, "BOTTOMLEFT", 0, -4)
    colBar:SetPoint("TOPRIGHT", subArea, "BOTTOMRIGHT", 0, -4)
    colBar:SetHeight(20)
    ui.colBar = colBar

    local colBarDiv = colBar:CreateTexture(nil, "OVERLAY")
    colBarDiv:SetPoint("BOTTOMLEFT", colBar, "BOTTOMLEFT", 0, 0)
    colBarDiv:SetPoint("BOTTOMRIGHT", colBar, "BOTTOMRIGHT", -12, 0)
    colBarDiv:SetHeight(1)
    colBarDiv:SetColorTexture(C.border[1], C.border[2], C.border[3], 0.55)

    local colSpecs = {
        { w = 168, j = "LEFT" },
        { w = 58,  j = "LEFT" },
        { w = 76,  j = "RIGHT" },
        { w = 82,  j = "RIGHT" },
        { w = 44,  j = "RIGHT" },
        { w = 40,  j = "RIGHT" },
    }
    local prevCol = nil
    for c = 1, MAX_LIST_COLS do
        local colIdx = c
        local hBtn = T.CreateColumnHeader(colBar, colSpecs[c].w, 20, "", colSpecs[c].j, function(self)
            local title = self._baseTitle or ""
            if title == "" then
                return
            end
            local vKey = getCurrentViewKey()
            clearPinnedArb()
            local cur = state.sortBy[vKey]
            if cur and cur.col == colIdx then
                cur.asc = not cur.asc
            else
                state.sortBy[vKey] = {
                    col = colIdx,
                    asc = defaultSortAscForCol(state.tab, colIdx),
                }
            end
            state.scrollOffset = 0
            applyColumnLayout(getTabDef(state.tab))
            Terminal.RefreshList(true)
        end)
        if c == 1 then
            hBtn:SetPoint("LEFT", colBar, "LEFT", 2, 0)
        else
            hBtn:SetPoint("LEFT", prevCol, "RIGHT", 2, 0)
        end
        hBtn._baseTitle = ""

        hBtn:SetScript("OnEnter", function(self)
            local title = self._baseTitle or ""
            if title == "" or not GameTooltip then
                return
            end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Sort by " .. title, 1, 0.82, 0)
            local tipSpec = getColHeaderTip(state.tab, getCurrentViewKey(), title)
            if tipSpec then
                if tipSpec[1] then
                    GameTooltip:AddLine(tipSpec[1], 0.78, 0.80, 0.85, true)
                end
                for ti = 2, #tipSpec do
                    local ln = tipSpec[ti]
                    GameTooltip:AddLine(ln[1], ln[2], ln[3], ln[4], true)
                end
            end
            GameTooltip:AddLine("Click to sort (click again to reverse order).", 1, 1, 1)
            GameTooltip:Show()
        end)
        hBtn:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)

        ui.colHeaders[c] = hBtn
        prevCol = hBtn
    end

    -- Virtual-scrolled 18-row list container + visible scrollbar track/thumb
    local listFrame = CreateFrame("Frame", nil, leftPane)
    listFrame:SetPoint("TOPLEFT", colBar, "BOTTOMLEFT", 0, -2)
    listFrame:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -8, 22)
    ui.listFrame = listFrame
    listFrame:EnableMouseWheel(true)
    listFrame:SetScript("OnMouseWheel", function(_, delta)
        state.scrollOffset = state.scrollOffset - (delta * 3)
        renderRows()
        scheduleVisibleRefresh(0.45)
    end)

    local scrollTrack = CreateFrame("Frame", nil, listFrame)
    scrollTrack:SetPoint("TOPRIGHT", listFrame, "TOPRIGHT", 0, 0)
    scrollTrack:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT", 0, 0)
    scrollTrack:SetWidth(10)
    scrollTrack:EnableMouse(true)
    T.PaintPanel(scrollTrack, { 0.04, 0.05, 0.07, 0.90 }, C.border)
    scrollTrack:Hide()
    ui.scrollTrack = scrollTrack

    local scrollThumb = CreateFrame("Button", nil, scrollTrack)
    scrollThumb:SetPoint("TOPLEFT", scrollTrack, "TOPLEFT", 1, 0)
    scrollThumb:SetPoint("TOPRIGHT", scrollTrack, "TOPRIGHT", -1, 0)
    scrollThumb:SetHeight(40)
    local thumbTex = scrollThumb:CreateTexture(nil, "OVERLAY")
    thumbTex:SetAllPoints(scrollThumb)
    thumbTex:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.55)
    scrollThumb:RegisterForDrag("LeftButton")
    scrollThumb:SetScript("OnDragStart", function(self)
        self._dragging = true
        self:SetScript("OnUpdate", function()
            local total = #state.rowsData
            local maxOff = math.max(1, total - getVisibleRows())
            local trackTop = scrollTrack:GetTop()
            local trackH = math.max(1, scrollTrack:GetHeight() - self:GetHeight())
            local scale = scrollTrack:GetEffectiveScale() or 1
            local _, my = GetCursorPosition()
            local rel = math.max(0, math.min(trackH, (trackTop - (my / scale)) - (self:GetHeight() * 0.5)))
            state.scrollOffset = math.floor((rel / trackH) * maxOff + 0.5)
            renderRows()
        end)
    end)
    scrollThumb:SetScript("OnDragStop", function(self)
        self._dragging = false
        self:SetScript("OnUpdate", nil)
        scheduleVisibleRefresh(0.45)
    end)
    scrollTrack:SetScript("OnMouseDown", function()
        local total = #state.rowsData
        local maxOff = math.max(1, total - getVisibleRows())
        local trackTop = scrollTrack:GetTop()
        local trackH = math.max(1, scrollTrack:GetHeight())
        local scale = scrollTrack:GetEffectiveScale() or 1
        local _, my = GetCursorPosition()
        local frac = math.max(0, math.min(1, (trackTop - (my / scale)) / trackH))
        state.scrollOffset = math.floor(frac * maxOff + 0.5)
        renderRows()
        scheduleVisibleRefresh(0.45)
    end)
    ui.scrollThumb = scrollThumb

    local emptyListLbl = T.CreateLabel(listFrame, 11, C.muted, "CENTER")
    emptyListLbl:SetPoint("LEFT", listFrame, "LEFT", 14, 0)
    emptyListLbl:SetPoint("RIGHT", listFrame, "RIGHT", -18, 0)
    emptyListLbl:SetWordWrap(true)
    emptyListLbl:Hide()
    ui.emptyListLbl = emptyListLbl

    for i = 1, MAX_LIST_ROWS do
        local row = CreateFrame("Button", nil, listFrame)
        row:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 0, -(i - 1) * ROW_H)
        row:SetPoint("TOPRIGHT", listFrame, "TOPRIGHT", -12, -(i - 1) * ROW_H)
        row:SetHeight(ROW_H)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(row)
        bg:SetColorTexture(0, 0, 0, 0)
        row.bg = bg
        row._isEven = (i % 2 == 0)

        local selAccent = row:CreateTexture(nil, "ARTWORK")
        selAccent:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
        selAccent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1)
        selAccent:SetWidth(2)
        selAccent:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
        selAccent:Hide()
        row.selAccent = selAccent

        local rIcon = row:CreateTexture(nil, "ARTWORK")
        rIcon:SetSize(14, 14)
        rIcon:SetPoint("LEFT", row, "LEFT", 5, 0)
        rIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        rIcon:Hide()
        row.icon = rIcon
        row._col1Offset = 6
        row._col1Width = 168

        row.col1 = T.CreateLabel(row, 10, C.text, "LEFT")
        row.col1:SetPoint("LEFT", row, "LEFT", 6, 0)
        row.col1:SetWidth(168)
        row.col1:SetWordWrap(false)

        row.col2 = T.CreateLabel(row, 9, C.muted, "LEFT")
        row.col2:SetPoint("LEFT", row.col1, "RIGHT", 4, 0)
        row.col2:SetWidth(58)
        row.col2:SetWordWrap(false)

        row.col3 = T.CreateLabel(row, 9, C.text, "RIGHT")
        row.col3:SetPoint("LEFT", row.col2, "RIGHT", 4, 0)
        row.col3:SetWidth(76)
        row.col3:SetWordWrap(false)

        row.col4 = T.CreateLabel(row, 9, C.bull, "RIGHT")
        row.col4:SetPoint("LEFT", row.col3, "RIGHT", 4, 0)
        row.col4:SetWidth(82)
        row.col4:SetWordWrap(false)

        row.col5 = T.CreateLabel(row, 9, C.gold, "RIGHT")
        row.col5:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row.col5:SetWidth(28)
        row.col5:SetWordWrap(false)

        row.col6 = T.CreateLabel(row, 9, C.gold, "RIGHT")
        row.col6:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row.col6:SetWidth(40)
        row.col6:SetWordWrap(false)
        row.col6:Hide()

        function row:SetSelected(sel)
            self._selected = sel
            if sel then
                self.bg:SetColorTexture(C.rowSelect[1], C.rowSelect[2], C.rowSelect[3], C.rowSelect[4])
                if self.selAccent then
                    self.selAccent:Show()
                end
            else
                if self._isEven and C.rowZebra then
                    self.bg:SetColorTexture(C.rowZebra[1], C.rowZebra[2], C.rowZebra[3], C.rowZebra[4])
                else
                    self.bg:SetColorTexture(0, 0, 0, 0)
                end
                if self.selAccent then
                    self.selAccent:Hide()
                end
            end
        end

        function row:_showTooltip()
            if GameTooltip and self._data and (self._data.itemID or self._data.spellID) then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if self._data.itemID then
                    if ns.Compat and ns.Compat.SetTooltipItem then
                        local tipHouse = self._data.tooltipHouse or ns.HouseDetect.GetActiveHouse()
                        local tipName = (self._data.detailData and self._data.detailData.arb and self._data.detailData.arb.name) or nil
                        ns.Compat.SetTooltipItem(GameTooltip, self._data.itemID, tipHouse, self._data.itemLink, self._data.itemSuffix, self._data.itemLevel, tipName)
                    else
                        pcall(GameTooltip.SetItemByID, GameTooltip, self._data.itemID)
                    end
                elseif self._data.spellID then
                    pcall(GameTooltip.SetSpellByID, GameTooltip, self._data.spellID)
                    local ed = self._data.detailData and self._data.detailData.kind == "ENCHANT" and self._data.detailData.enchant or nil
                    if ed and ed.fairTotal and ed.fairTotal > 0 then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddDoubleLine("Est. Enchant Cost", string.format("Mats %s + ~%s tip = %s", ns.FormatMoneyShort(ed.grossMatsCost or 0, false), ns.FormatMoneyShort(ed.fairTip or 0, false), ns.FormatMoneyShort(ed.fairTotal, true)), 0.72, 0.75, 0.80, 1, 0.82, 0)
                    end
                end
                local hi = self._data.holdInfo
                if hi then
                    if hi.isAllBound then
                        local who = (hi.boundChars and #hi.boundChars > 0) and (" (" .. table.concat(hi.boundChars, ", ") .. ")") or ""
                        GameTooltip:AddDoubleLine("Binding", "|cff8b949eSoulbound" .. who .. " — Vendor only|r", 0.72, 0.75, 0.80, 0.75, 0.75, 0.75)
                    elseif hi.isPartBound then
                        GameTooltip:AddDoubleLine("Binding", string.format("|cfff0b90b%d Soulbound • %d Tradeable|r", hi.boundQty or 0, hi.freeQty or 0), 0.72, 0.75, 0.80, 1, 1, 1)
                    end
                    if (hi.ahVal or 0) > 0 and (hi.vendorVal or 0) > 0 then
                        local ahSide = hi.isAllBound
                            and ("|cff777777" .. ns.FormatMoneyShort(hi.ahVal, false) .. " (SB)|r")
                            or (ns.FormatMoneyShort(hi.ahVal, true) .. " |cff8b949eAH|r")
                        local vendSide = ns.FormatMoneyShort(hi.vendorVal, true) .. " |cff8b949eVend|r"
                        GameTooltip:AddDoubleLine("Holdings Value", ahSide .. "  |cff666666•|r  " .. vendSide, 0.72, 0.75, 0.80, 1, 1, 1)
                    end
                end
                local bi = self._data.boostInfo
                if bi then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddDoubleLine("Boost (" .. (bi.slotLabel or "Buff") .. ")", "|cffffffff" .. (bi.effect or "") .. "|r", 1, 0.82, 0, 1, 1, 1)
                    if bi.stackNote and bi.stackNote ~= "" then
                        GameTooltip:AddLine("Stacking: " .. bi.stackNote, 0.55, 0.88, 0.78, true)
                    end
                    if bi.classNote and bi.classNote ~= "" then
                        GameTooltip:AddLine(bi.classNote, 1, 0.65, 0.30, true)
                    end
                    if bi.nextTier then
                        local nxtPrice = (bi.nextAhPrice and bi.nextAhPrice > 0) and ns.FormatMoneyShort(bi.nextAhPrice, true) or "--"
                        GameTooltip:AddDoubleLine(
                            string.format("Next Upgrade (Lv %d)", bi.nextReqLv or bi.nextTier.reqLv or 1),
                            string.format("%s (%s) • AH %s", bi.nextTier.name or "", bi.nextTier.effect or "", nxtPrice),
                            1, 0.82, 0, 0.90, 0.90, 0.90
                        )
                    end
                    if bi.craftCost and bi.ahPrice and bi.ahPrice > 0 then
                        local diff = bi.ahPrice - bi.craftCost
                        if diff > 0 then
                            GameTooltip:AddDoubleLine("Craft vs Buy AH", "|cff26a69aCraft saves " .. ns.FormatMoneyShort(diff, false) .. "/ea|r", 0.72, 0.75, 0.80, 1, 1, 1)
                        else
                            GameTooltip:AddDoubleLine("Craft vs Buy AH", "|cff4da3ffBuy AH saves " .. ns.FormatMoneyShort(-diff, false) .. "/ea|r", 0.72, 0.75, 0.80, 1, 1, 1)
                        end
                    end
                end
                local qi = self._data.questRowInfo
                if qi then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddDoubleLine("Quest", "|cffffd100" .. (qi.questTitle or "Active Quest") .. "|r", 0.90, 0.78, 0.35, 1, 0.82, 0)
                    GameTooltip:AddDoubleLine("Progress", string.format("%d / %d (need %d)", qi.have or 0, qi.need or 1, qi.remaining or 0), 0.72, 0.75, 0.80, 1, 1, 1)
                    if (qi.remaining or 0) > 0 then
                        local rem = qi.remaining
                        local parts = {}
                        if qi.ahPrice and qi.ahPrice > 0 then
                            parts[#parts + 1] = "Buy AH: " .. ns.FormatMoneyShort(qi.ahPrice * rem, false)
                        end
                        if qi.craftSrc and qi.craftSrc.craftCost and qi.craftSrc.craftCost > 0 then
                            parts[#parts + 1] = string.format("Craft (%s): %s", qi.craftSrc.prof or "Craft", ns.FormatMoneyShort(qi.craftSrc.craftCost * rem, false))
                        end
                        if qi.vInfo and qi.vInfo.price and qi.vInfo.price > 0 then
                            parts[#parts + 1] = "Vendor: " .. ns.FormatMoneyShort(qi.vInfo.price * rem, false)
                        end
                        if #parts > 0 then
                            GameTooltip:AddLine("  Total x" .. rem .. ": " .. table.concat(parts, "  |cff666666•|r  "), 0.55, 0.88, 0.78, true)
                        end
                    end
                end
                GameTooltip:Show()
                local d = self._data.detailData
                if d and ns.TooltipHover and ns.TooltipHover.itemID == self._data.itemID then
                    if d.kind == "STEP" and d.step and d.step.details and #d.step.details > 0 then
                        local stepMats = {}
                        for i = 1, #d.step.details do
                            local det = d.step.details[i]
                            if det and det.itemID then
                                stepMats[#stepMats + 1] = { itemID = det.itemID, name = det.name, qty = math.max(1, det.qty or 1) }
                            end
                        end
                        if d.step.needRecipeBuy and d.step.recipeID then
                            stepMats[#stepMats + 1] = { itemID = d.step.recipeID, name = "Recipe: " .. (d.step.recipe or ""), qty = 1 }
                        end
                        if #stepMats > 0 then
                            ns.TooltipHover.mats = stepMats
                            ns.TooltipHover.matsLabel = d.step.recipe
                        end
                    elseif d.kind == "GOLD" and d.matsDetail and #d.matsDetail > 0 then
                        ns.TooltipHover.mats = d.matsDetail
                        ns.TooltipHover.matsLabel = d.recipe
                    end
                end
            end
        end

        row:SetScript("OnEnter", function(self)
            if self._data and self._data.isHeader then
                return
            end
            if not self._selected then
                self.bg:SetColorTexture(C.rowHover[1], C.rowHover[2], C.rowHover[3], 0.5)
            end
            self:_showTooltip()
        end)
        row:SetScript("OnLeave", function(self)
            if self._data and self._data.isHeader then
                return
            end
            self:SetSelected(self._selected)
            if GameTooltip then
                GameTooltip:Hide()
            end
            if pendingListRefresh and C_Timer and C_Timer.After then
                C_Timer.After(0.06, function()
                    if pendingListRefresh and not isListHovered() then
                        Terminal.RefreshList(false)
                    end
                end)
            end
        end)
        row:SetScript("OnClick", function(self, mouseBtn)
            if not self._data or self._data.isHeader then
                return
            end
            if mouseBtn == "RightButton" and IsShiftKeyDown and IsShiftKeyDown() and self._data.itemID then
                if ns.VendorItems and ns.VendorItems.PinClosestVendor then
                    ns.VendorItems.PinClosestVendor(self._data.itemID)
                end
                return
            end
            if isDetailModeTab() and self._data.detailData then
                local prevExpired = (state.pinnedArb and state.pinnedArb.isExpired and state.pinnedArb.rowKey ~= self._data.rowKey) and true or false
                local prevExpiredIdx = prevExpired and state.pinnedArb.pinnedIdx or nil

                if state.tab == "Arb" and self._data.detailData.arb then
                    if not state.pinnedArb or state.pinnedArb.rowKey ~= self._data.rowKey then
                        local clickedIdx = self._dataIndex or 1
                        if prevExpiredIdx and prevExpiredIdx < clickedIdx then
                            clickedIdx = math.max(1, clickedIdx - 1)
                        end
                        local arbRec = self._data.detailData.arb
                        state.pinnedArb = {
                            rowKey = self._data.rowKey,
                            itemID = self._data.itemID,
                            itemSuffix = self._data.itemSuffix or arbRec.itemSuffix,
                            itemLink = self._data.itemLink or arbRec.itemLink,
                            itemLevel = self._data.itemLevel or arbRec.itemLevel,
                            name = arbRec.name or ns.Compat.GetItemName(self._data.itemID, arbRec.itemLink),
                            src = arbRec.src,
                            dst = arbRec.dst,
                            routeTag = self._data.detailData.routeTag,
                            isVendorFlip = arbRec.isVendorFlip,
                            isCraftVendor = arbRec.isCraftVendor,
                            isVendorToAH = arbRec.isVendorToAH,
                            velTier = arbRec.velTier,
                            velScore = arbRec.velScore,
                            arb = arbRec,
                            isExpired = (self._data.isExpiredArb == true),
                            pinnedIdx = clickedIdx,
                        }
                    end
                else
                    clearPinnedArb()
                end

                if self._data.itemID then
                    forceClickRefreshItem = self._data.itemID
                    forceClickRefreshAt = GetTime and GetTime() or 0
                end

                state.selectedRowKey = self._data.rowKey
                state.selectedDetailData = self._data.detailData
                state.selectedSubItemID = nil
                if self._data.srcHouse and self._data.dstHouse and chart then
                    chart:SetHouse(self._data.srcHouse)
                    chart:SetCompareHouse(self._data.dstHouse)
                elseif self._data.dstHouse and chart then
                    chart:SetHouse(self._data.dstHouse)
                    if chart.SetCompareHouse then chart:SetCompareHouse("NONE") end
                elseif self._data.isVendorArb and chart then
                    chart:SetHouse(ns.HouseDetect.GetActiveHouse())
                end
                if self._data.itemID then
                    local selSfx, selIlv, selLnk, selName = extractRowItemMeta(self._data)
                    state.selectedItemID = self._data.itemID
                    state.selectedItemSuffix = selSfx
                    state.selectedItemLevel = selIlv
                    state.selectedItemName = selName
                    if chart then chart:SetItem(self._data.itemID) end
                    if orderBook then orderBook:SetItem(self._data.itemID, selSfx, selIlv, selLnk, selName) end
                    if ns.HouseDetect.IsAtAH() then
                        ns.Scanner.WatchItem(self._data.itemID, selSfx, selIlv, selName)
                    end
                end
                if prevExpired then
                    Terminal.RefreshList(true)
                else
                    if renderDetailPanel then
                        renderDetailPanel(state.selectedDetailData)
                    end
                    renderRows()
                end
                return
            end
            if self._data.srcHouse and self._data.dstHouse and chart then
                chart:SetHouse(self._data.srcHouse)
                chart:SetCompareHouse(self._data.dstHouse)
            elseif self._data.isVendorArb and chart then
                chart:SetHouse(ns.HouseDetect.GetActiveHouse())
            end
            if self._data.itemID then
                Terminal.SelectItem(self._data.itemID)
            end
        end)
        row:SetScript("OnDoubleClick", function(self)
            if state.tab == "Profs" and self._data and self._data.profIndex then
                state.profIndex = self._data.profIndex
                state.profView = "STEPS"
                state.scrollOffset = 0
                state.selectedRowKey = nil
                state.selectedSubItemID = nil
                local pName = ns.ProfessionsData.NAMES[state.profIndex]
                if ui.profBtn then ui.profBtn:SetText(pName) end
                local skill = ns.ProfessionsData.GetCurrentCharSkill(pName) or 1
                if ui.curSkillEdit then
                    state.profCur = skill
                    ui.curSkillEdit:SetText(tostring(skill))
                end
                if ui.profViewBtns then
                    for k, btn in pairs(ui.profViewBtns) do btn:SetActive(k == "STEPS", C.gold) end
                end
                Terminal.RefreshList(true)
            end
        end)

        row:Hide()
        ui.rows[i] = row
    end

    -- Right Order Book Pane (compact 214px width)
    orderBook = ns.OrderBook.Create(frame)
    orderBook.frame:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -58)
    orderBook.frame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 30)
    orderBook.frame:SetWidth(214)

    -- Center Candlestick Chart Pane
    chart = ns.Chart.Create(frame)
    chart.frame:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 5, 0)
    chart.frame:SetPoint("BOTTOMRIGHT", orderBook.frame, "BOTTOMLEFT", -5, 0)

    local backToDetailsBtn = T.CreatePill(frame, 74, 19, "<- Details", function()
        state.centerMode = "DETAIL"
        if updateCenterPaneVisibility then
            updateCenterPaneVisibility()
        end
    end)
    backToDetailsBtn:SetPoint("TOPRIGHT", chart.frame, "TOPRIGHT", -8, -5)
    backToDetailsBtn:SetFrameLevel((chart.frame:GetFrameLevel() or 5) + 5)
    backToDetailsBtn:Hide()
    ui.backToDetailsBtn = backToDetailsBtn

    -- Center Detailed Breakdown & Order-Book Link Pane (all non-Market tabs)
    local profDetailPanel = T.CreateInset(frame, 0.85)
    profDetailPanel:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 5, 0)
    profDetailPanel:SetPoint("BOTTOMRIGHT", orderBook.frame, "BOTTOMLEFT", -5, 0)
    profDetailPanel:Hide()
    ui.profDetailPanel = profDetailPanel

    local pd = {}
    pd.pdHeader = CreateFrame("Frame", nil, profDetailPanel)
    pd.pdHeader:SetPoint("TOPLEFT", profDetailPanel, "TOPLEFT", 10, -10)
    pd.pdHeader:SetPoint("TOPRIGHT", profDetailPanel, "TOPRIGHT", -10, -10)
    pd.pdHeader:SetHeight(36)

    local viewChartBtn = T.CreatePill(pd.pdHeader, 74, 18, "View Chart", function()
        state.centerMode = "CHART"
        if updateCenterPaneVisibility then
            updateCenterPaneVisibility()
        end
        if chart then chart:Refresh() end
    end)
    viewChartBtn:SetPoint("TOPRIGHT", pd.pdHeader, "TOPRIGHT", 0, 1)
    attachTip(viewChartBtn, "Switch to Price Chart", "Show the price history chart for the currently inspected item.")

    pd.pdTitle = T.CreateLabel(pd.pdHeader, 12, C.gold, "LEFT")
    pd.pdTitle:SetPoint("TOPLEFT", pd.pdHeader, "TOPLEFT", 0, 0)
    pd.pdTitle:SetPoint("RIGHT", viewChartBtn, "LEFT", -8, 0)
    pd.pdTitle:SetWordWrap(false)
    pd.pdTitle:SetText("Select a row")

    pd.pdSub = T.CreateLabel(pd.pdHeader, 10, C.muted, "LEFT")
    pd.pdSub:SetPoint("TOPLEFT", pd.pdHeader, "TOPLEFT", 0, -21)
    pd.pdSub:SetPoint("RIGHT", pd.pdHeader, "RIGHT", 0, 0)
    pd.pdSub:SetWordWrap(false)
    pd.pdSub:SetText("")

    pd.pdOutputBar = CreateFrame("Button", nil, profDetailPanel)
    pd.pdOutputBar:SetPoint("TOPLEFT", pd.pdHeader, "BOTTOMLEFT", 0, -4)
    pd.pdOutputBar:SetPoint("TOPRIGHT", pd.pdHeader, "BOTTOMRIGHT", 0, -4)
    pd.pdOutputBar:SetHeight(24)
    T.PaintPanel(pd.pdOutputBar, C.panelAlt, C.border)
    pd.pdOutputBar:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    pd.outIcon = pd.pdOutputBar:CreateTexture(nil, "ARTWORK")
    pd.outIcon:SetSize(16, 16)
    pd.outIcon:SetPoint("LEFT", pd.pdOutputBar, "LEFT", 6, 0)
    pd.outIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    pd.outNameLbl = T.CreateLabel(pd.pdOutputBar, 10, C.text, "LEFT")
    pd.outNameLbl:SetPoint("LEFT", pd.outIcon, "RIGHT", 6, 0)
    pd.outNameLbl:SetWidth(134)
    pd.outNameLbl:SetWordWrap(false)

    pd.outPriceLbl = T.CreateLabel(pd.pdOutputBar, 10, C.gold, "RIGHT")
    pd.outPriceLbl:SetPoint("LEFT", pd.outNameLbl, "RIGHT", 4, 0)
    pd.outPriceLbl:SetPoint("RIGHT", pd.pdOutputBar, "RIGHT", -6, 0)
    pd.outPriceLbl:SetWordWrap(false)

    pd.pdKvBox = CreateFrame("Frame", nil, profDetailPanel)
    pd.pdKvBox:SetPoint("TOPLEFT", pd.pdOutputBar, "BOTTOMLEFT", 0, -5)
    pd.pdKvBox:SetPoint("TOPRIGHT", pd.pdOutputBar, "BOTTOMRIGHT", 0, -5)
    pd.pdKvBox:SetHeight(94)
    T.PaintPanel(pd.pdKvBox, C.bg, C.border)

    pd.pdKvRows = {}
    for k = 1, 5 do
        local kr = CreateFrame("Frame", nil, pd.pdKvBox)
        kr:SetPoint("TOPLEFT", pd.pdKvBox, "TOPLEFT", 8, -5 - (k - 1) * 17)
        kr:SetPoint("TOPRIGHT", pd.pdKvBox, "TOPRIGHT", -8, -5 - (k - 1) * 17)
        kr:SetHeight(16)
        kr:EnableMouse(true)
        local kl = T.CreateLabel(kr, 10, C.muted, "LEFT")
        kl:SetPoint("LEFT", kr, "LEFT", 0, 0)
        kl:SetWidth(104)
        kl:SetWordWrap(false)
        local vl = T.CreateLabel(kr, 10, C.text, "RIGHT")
        vl:SetPoint("LEFT", kl, "RIGHT", 6, 0)
        vl:SetPoint("RIGHT", kr, "RIGHT", 0, 0)
        vl:SetWordWrap(false)
        kr:SetScript("OnEnter", function(self)
            if self._tipTitle and GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self._tipTitle, 1, 0.82, 0)
                if self._tipBody and self._tipBody ~= "" then
                    GameTooltip:AddLine(self._tipBody, 0.82, 0.85, 0.90, true)
                end
                GameTooltip:Show()
            end
        end)
        kr:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
        pd.pdKvRows[k] = { frame = kr, key = kl, val = vl }
    end

    pd.pdNoteBox = CreateFrame("Frame", nil, profDetailPanel)
    pd.pdNoteBox:SetPoint("TOPLEFT", pd.pdKvBox, "BOTTOMLEFT", 0, -4)
    pd.pdNoteBox:SetPoint("TOPRIGHT", pd.pdKvBox, "BOTTOMRIGHT", 0, -4)
    pd.pdNoteBox:SetHeight(24)
    T.PaintPanel(pd.pdNoteBox, C.bg, C.border)
    pd.pdNoteLbl = T.CreateLabel(pd.pdNoteBox, 10, { 0.58, 0.88, 0.78 }, "LEFT")
    pd.pdNoteLbl:SetPoint("TOPLEFT", pd.pdNoteBox, "TOPLEFT", 8, -5)
    pd.pdNoteLbl:SetPoint("TOPRIGHT", pd.pdNoteBox, "TOPRIGHT", -8, -5)
    pd.pdNoteLbl:SetWordWrap(true)
    pd.pdNoteLbl:SetJustifyV("TOP")
    pd.pdNoteBox:Hide()

    pd.pdActionRow = CreateFrame("Frame", nil, profDetailPanel)
    pd.pdActionRow:SetPoint("TOPLEFT", pd.pdKvBox, "BOTTOMLEFT", 0, -6)
    pd.pdActionRow:SetPoint("TOPRIGHT", pd.pdKvBox, "BOTTOMRIGHT", 0, -6)
    pd.pdActionRow:SetHeight(22)

    local function focusOrderBookItem(itemID, openChart, itemSuffix, itemLevel, itemLink, itemName)
        if not itemID then
            return
        end
        local sfx = itemSuffix or 0
        local ilv = itemLevel or 0
        state.selectedSubItemID = itemID
        state.selectedItemID = itemID
        state.selectedItemSuffix = sfx
        state.selectedItemLevel = ilv
        state.selectedItemName = itemName
        if chart then chart:SetItem(itemID) end
        if orderBook then orderBook:SetItem(itemID, sfx, ilv, itemLink, itemName) end
        if ns.HouseDetect.IsAtAH() then
            ns.Scanner.WatchItem(itemID, sfx, ilv, itemName)
        end
        if openChart then
            state.centerMode = "CHART"
            if updateCenterPaneVisibility then
                updateCenterPaneVisibility()
            end
            if chart then chart:Refresh() end
        elseif renderDetailPanel then
            renderDetailPanel(state.selectedDetailData)
        end
    end

    pd.pdOutputBar:SetScript("OnEnter", function(self)
        T.PaintPanel(self, C.panelAlt, C.gold)
        if GameTooltip and (self._itemID or self._spellID) then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if self._itemID then
                if ns.Compat and ns.Compat.SetTooltipItem then
                    ns.Compat.SetTooltipItem(GameTooltip, self._itemID, self._house or ns.HouseDetect.GetActiveHouse(), self._itemLink, self._itemSuffix, self._itemLevel)
                else
                    pcall(GameTooltip.SetItemByID, GameTooltip, self._itemID)
                end
            elseif self._spellID then
                pcall(GameTooltip.SetSpellByID, GameTooltip, self._spellID)
            end
            GameTooltip:Show()
        end
    end)
    pd.pdOutputBar:SetScript("OnLeave", function(self)
        local isSel = (state.selectedSubItemID ~= nil and self._itemID == state.selectedSubItemID)
        T.PaintPanel(self, C.panelAlt, isSel and C.gold or C.border)
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    pd.pdOutputBar:SetScript("OnClick", function(self, mouseBtn)
        if not self._itemID then
            return
        end
        if mouseBtn == "RightButton" and IsShiftKeyDown and IsShiftKeyDown() then
            if ns.VendorItems and ns.VendorItems.PinClosestVendor then
                ns.VendorItems.PinClosestVendor(self._itemID)
            end
            return
        end
        focusOrderBookItem(self._itemID, false, self._itemSuffix, self._itemLevel, self._itemLink, pd.outNameLbl and pd.outNameLbl:GetText() or nil)
    end)
    pd.pdOutputBar:SetScript("OnDoubleClick", function(self)
        if self._itemID then
            focusOrderBookItem(self._itemID, true, self._itemSuffix, self._itemLevel, self._itemLink, pd.outNameLbl and pd.outNameLbl:GetText() or nil)
        end
    end)

    pd.pdOutBtn = T.CreatePill(pd.pdActionRow, 94, 21, "Chart Output", function(self)
        if self._itemID then
            focusOrderBookItem(self._itemID, true)
        end
    end)
    attachTip(pd.pdOutBtn, "Chart Output Price", "Load this output item in the Order Book and open its candlestick price chart.")

    pd.pdRecBtn = T.CreatePill(pd.pdActionRow, 116, 21, "Chart Recipe", function(self)
        if self._itemID then
            focusOrderBookItem(self._itemID, true)
        end
    end)
    attachTip(pd.pdRecBtn, "Chart Recipe Scroll", "Load this recipe/formula/plans scroll in the Order Book and open its price chart.")

    pd.pdPinBtn = T.CreatePill(pd.pdActionRow, 90, 21, "Pin Vendor", function(self)
        if self._trainerLoc and ns.VendorItems and ns.VendorItems.SetMapWaypoint then
            local t = self._trainerLoc
            local ok = ns.VendorItems.SetMapWaypoint(t.uiMapId, t.x, t.y, t.npcName, t.label or t.npcName)
            if not ok then
                ns.Print(string.format("Trainer %s: %s (%.1f, %.1f) — cannot pin that map directly.", t.npcName or "Trainer", t.zoneName or "?", t.x or 0, t.y or 0))
            end
            return
        end
        if self._itemID and ns.VendorItems and ns.VendorItems.PinClosestVendor then
            ns.VendorItems.PinClosestVendor(self._itemID)
        end
    end)
    attachTip(pd.pdPinBtn, "Set 3D Map Pin", "Set an in-game map waypoint on the closest friendly NPC vendor or profession trainer.")

    pd.pdSetCostBtn = T.CreatePill(pd.pdActionRow, 76, 21, "Set Cost", function(self)
        if self._itemID and StaticPopup_Show then
            StaticPopup_Show("ASTRALEDGE_SET_COST", self._itemName or ("Item #" .. tostring(self._itemID)), nil, {
                itemID = self._itemID,
                itemName = self._itemName,
                curAvg = self._curAvg or 0,
            })
        end
    end)
    pd.pdSetCostBtn:SetActive(true, C.gold)
    attachTip(pd.pdSetCostBtn, "Edit Avg Cost Basis", "Manually set or clear your per-unit Avg Cost Basis to fix Unrealized P&L (e.g. 6.80s, 1.5g, or 0).")

    pd.pdOpenLvlBtn = T.CreatePill(pd.pdActionRow, 112, 21, "Open Leveling", function(self)
        if self._profName and Terminal.OpenProf then
            Terminal.OpenProf(self._profName, self._profView or "PROFIT")
            return
        end
        if not self._profIndex then
            return
        end
        state.profIndex = self._profIndex
        state.profView = "STEPS"
        state.scrollOffset = 0
        state.selectedRowKey = nil
        state.selectedSubItemID = nil
        local pName = ns.ProfessionsData.NAMES[state.profIndex]
        if ui.profBtn then ui.profBtn:SetText(pName) end
        local skill = ns.ProfessionsData.GetCurrentCharSkill(pName) or 1
        if ui.curSkillEdit then
            state.profCur = skill
            ui.curSkillEdit:SetText(tostring(skill))
        end
        if ui.profViewBtns then
            for k, btn in pairs(ui.profViewBtns) do btn:SetActive(k == "STEPS", C.gold) end
        end
        Terminal.RefreshList(true)
    end)
    pd.pdOpenLvlBtn:SetActive(true, C.gold)
    attachTip(pd.pdOpenLvlBtn, "Open Profession", "Open this profession in the Professions planner.")

    pd.pdShopMoveBtn = T.CreatePill(pd.pdActionRow, 68, 21, "Move To", function(self)
        if self._itemID and openShopMoveMenu then
            openShopMoveMenu(self, {
                mode = "MOVE",
                fromListId = self._listId or "unfiltered",
                itemID = self._itemID,
                itemName = self._itemName,
                itemLink = self._itemLink,
                itemSuffix = self._itemSuffix or 0,
            })
        end
    end)
    attachTip(pd.pdShopMoveBtn, "Move to Another List", "Move this item from the current list (e.g. Unfiltered) into one of your named lists, or create a new list.")

    pd.pdShopQtyBtn = T.CreatePill(pd.pdActionRow, 46, 21, "Qty", function(self)
        if self._itemID and StaticPopup_Show then
            StaticPopup_Show("ASTRALEDGE_SHOP_SET_QTY", self._itemName or ("Item #" .. tostring(self._itemID)), nil, {
                listId = self._listId or "unfiltered",
                itemID = self._itemID,
                curQty = self._curQty or 1,
            })
        end
    end)
    attachTip(pd.pdShopQtyBtn, "Set Quantity", "Set how many units of this item you need.")

    pd.pdShopMaxBtn = T.CreatePill(pd.pdActionRow, 50, 21, "Max", function(self)
        if self._itemID and StaticPopup_Show then
            StaticPopup_Show("ASTRALEDGE_SHOP_SET_MAX", self._itemName or ("Item #" .. tostring(self._itemID)), nil, {
                listId = self._listId or "unfiltered",
                itemID = self._itemID,
                curMax = self._curMax or 0,
            })
        end
    end)
    attachTip(pd.pdShopMaxBtn, "Set Max Buy Price", "Set a maximum target price per unit (highlights green when at/below limit, red when above).")

    pd.pdShopRemBtn = T.CreatePill(pd.pdActionRow, 58, 21, "Remove", function(self)
        if self._itemID and ns.Shopping and ns.Shopping.RemoveItem then
            ns.Shopping.RemoveItem(self._listId or "unfiltered", self._itemID)
        end
    end)
    attachTip(pd.pdShopRemBtn, "Remove Item", "Remove this item from the active shopping list.")

    pd.pdShopAddBtn = T.CreatePill(pd.pdActionRow, 58, 21, "+ List", function(self, mouseBtn)
        if not self._itemID or not ns.Shopping then
            return
        end
        local inAny = ns.Shopping.IsInAnyList and ns.Shopping.IsInAnyList(self._itemID)
        if (mouseBtn == "RightButton" or inAny) and openShopMoveMenu then
            openShopMoveMenu(self, {
                mode = "PICK",
                itemID = self._itemID,
                itemName = self._itemName,
                itemLink = self._itemLink,
                itemSuffix = self._itemSuffix or 0,
                itemQty = self._qty or 1,
            })
        elseif ns.Shopping.QuickAdd then
            ns.Shopping.QuickAdd(self._itemID, {
                name = self._itemName,
                link = self._itemLink,
                suffix = self._itemSuffix or 0,
                qty = self._qty or 1,
            })
        end
    end)
    if pd.pdShopAddBtn.RegisterForClicks then
        pd.pdShopAddBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    attachTip(pd.pdShopAddBtn, "Add to Shopping List", "Left-Click: Quick-Add to Unfiltered (or manage lists if already added).\nRight-Click: Pick a specific shopping list.")

    pd.pdShopMatsBtn = T.CreatePill(pd.pdActionRow, 58, 21, "+ Mats", function(self, mouseBtn)
        if not self._mats or #self._mats == 0 or not ns.Shopping then
            return
        end
        if mouseBtn == "RightButton" and openShopMoveMenu then
            openShopMoveMenu(self, {
                mode = "ADD_MATS",
                mats = self._mats,
                matsLabel = self._matsLabel,
            })
        elseif ns.Shopping.QuickAddMats then
            ns.Shopping.QuickAddMats(self._mats, self._matsLabel)
        end
    end)
    if pd.pdShopMatsBtn.RegisterForClicks then
        pd.pdShopMatsBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    attachTip(pd.pdShopMatsBtn, "Add Crafting Mats to Shopping List", "Left-Click: Add crafting materials into a shopping list named after this item/plan.\nRight-Click: Pick another list (e.g. Unfiltered) or create a custom list.")

    pd.pdListHdr = T.CreateLabel(profDetailPanel, 10, C.gold, "LEFT")
    pd.pdListHdr:SetPoint("TOPLEFT", pd.pdActionRow, "BOTTOMLEFT", 2, -6)
    pd.pdListHdr:SetPoint("TOPRIGHT", pd.pdActionRow, "BOTTOMRIGHT", -2, -6)
    pd.pdListHdr:SetWordWrap(false)
    pd.pdListHdr:SetText("Inputs & Sources")

    pd.pdSubColBar = CreateFrame("Frame", nil, profDetailPanel)
    pd.pdSubColBar:SetPoint("TOPLEFT", pd.pdListHdr, "BOTTOMLEFT", -2, -3)
    pd.pdSubColBar:SetPoint("TOPRIGHT", pd.pdActionRow, "BOTTOMRIGHT", 0, -3)
    pd.pdSubColBar:SetHeight(16)
    T.PaintPanel(pd.pdSubColBar, C.panelAlt, C.border)

    pd.sc1 = T.CreateLabel(pd.pdSubColBar, 9, C.gold, "LEFT")
    pd.sc1:SetPoint("LEFT", pd.pdSubColBar, "LEFT", 6, 0)
    pd.sc1:SetWidth(138)
    pd.sc1:SetText("Material")

    pd.sc2 = T.CreateLabel(pd.pdSubColBar, 9, C.gold, "RIGHT")
    pd.sc2:SetPoint("LEFT", pd.sc1, "RIGHT", 4, 0)
    pd.sc2:SetWidth(46)
    pd.sc2:SetText("Unit")

    pd.sc3 = T.CreateLabel(pd.pdSubColBar, 9, C.gold, "LEFT")
    pd.sc3:SetPoint("LEFT", pd.sc2, "RIGHT", 6, 0)
    pd.sc3:SetWidth(46)
    pd.sc3:SetText("Have / Buy")

    pd.sc4 = T.CreateLabel(pd.pdSubColBar, 9, C.gold, "RIGHT")
    pd.sc4:SetPoint("LEFT", pd.sc3, "RIGHT", 4, 0)
    pd.sc4:SetPoint("RIGHT", pd.pdSubColBar, "RIGHT", -6, 0)
    pd.sc4:SetText("Total")

    local PD_SUB_ROWS = 11

    pd.pdSec2Div = profDetailPanel:CreateTexture(nil, "ARTWORK")
    pd.pdSec2Div:SetHeight(1)
    pd.pdSec2Div:SetColorTexture(C.border[1], C.border[2], C.border[3], 0.95)
    pd.pdSec2Div:Hide()

    pd.pdSec2Hdr = T.CreateLabel(profDetailPanel, 10, C.gold, "LEFT")
    pd.pdSec2Hdr:SetWordWrap(false)
    pd.pdSec2Hdr:Hide()

    pd.pdSec2ColBar = CreateFrame("Frame", nil, profDetailPanel)
    pd.pdSec2ColBar:SetPoint("TOPLEFT", pd.pdSec2Hdr, "BOTTOMLEFT", -2, -3)
    pd.pdSec2ColBar:SetPoint("TOPRIGHT", pd.pdSec2Hdr, "BOTTOMRIGHT", 2, -3)
    pd.pdSec2ColBar:SetHeight(16)
    T.PaintPanel(pd.pdSec2ColBar, C.panelAlt, C.border)
    pd.pdSec2ColBar:Hide()

    pd.s2c1 = T.CreateLabel(pd.pdSec2ColBar, 9, C.gold, "LEFT")
    pd.s2c1:SetPoint("LEFT", pd.pdSec2ColBar, "LEFT", 6, 0)
    pd.s2c1:SetWidth(138)

    pd.s2c2 = T.CreateLabel(pd.pdSec2ColBar, 9, C.gold, "RIGHT")
    pd.s2c2:SetPoint("LEFT", pd.s2c1, "RIGHT", 4, 0)
    pd.s2c2:SetWidth(46)

    pd.s2c3 = T.CreateLabel(pd.pdSec2ColBar, 9, C.gold, "LEFT")
    pd.s2c3:SetPoint("LEFT", pd.s2c2, "RIGHT", 6, 0)
    pd.s2c3:SetWidth(46)

    pd.s2c4 = T.CreateLabel(pd.pdSec2ColBar, 9, C.gold, "RIGHT")
    pd.s2c4:SetPoint("LEFT", pd.s2c3, "RIGHT", 4, 0)
    pd.s2c4:SetPoint("RIGHT", pd.pdSec2ColBar, "RIGHT", -6, 0)

    pd.pdSubRows = {}
    for s = 1, PD_SUB_ROWS do
        local sr = CreateFrame("Button", nil, profDetailPanel)
        sr:SetPoint("TOPLEFT", pd.pdSubColBar, "BOTTOMLEFT", 0, -2 - (s - 1) * 20)
        sr:SetPoint("TOPRIGHT", pd.pdSubColBar, "BOTTOMRIGHT", 0, -2 - (s - 1) * 20)
        sr:SetHeight(20)
        sr:RegisterForClicks("LeftButtonUp", "RightButtonUp")

        local sbg = sr:CreateTexture(nil, "BACKGROUND")
        sbg:SetAllPoints(sr)
        sbg:SetColorTexture(0, 0, 0, 0)
        sr.bg = sbg
        sr._isEven = (s % 2 == 0)

        local sIcon = sr:CreateTexture(nil, "ARTWORK")
        sIcon:SetSize(13, 13)
        sIcon:SetPoint("LEFT", sr, "LEFT", 5, 0)
        sIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        sIcon:Hide()
        sr.icon = sIcon

        local c1 = T.CreateLabel(sr, 10, C.text, "LEFT")
        c1:SetPoint("LEFT", sr, "LEFT", 6, 0)
        c1:SetWidth(138)
        c1:SetWordWrap(false)
        sr.c1 = c1

        local c2 = T.CreateLabel(sr, 9, C.muted, "RIGHT")
        c2:SetPoint("LEFT", c1, "RIGHT", 4, 0)
        c2:SetWidth(46)
        c2:SetWordWrap(false)
        sr.c2 = c2

        local c3 = T.CreateLabel(sr, 9, C.muted, "LEFT")
        c3:SetPoint("LEFT", c2, "RIGHT", 6, 0)
        c3:SetWidth(46)
        c3:SetWordWrap(false)
        sr.c3 = c3

        local c4 = T.CreateLabel(sr, 9, C.text, "RIGHT")
        c4:SetPoint("LEFT", c3, "RIGHT", 4, 0)
        c4:SetPoint("RIGHT", sr, "RIGHT", -6, 0)
        c4:SetWordWrap(false)
        sr.c4 = c4

        function sr:Paint(sel)
            self._sel = sel
            if self._data and self._data.isHeader then
                self.bg:SetColorTexture(0.14, 0.16, 0.21, 0.90)
            elseif sel then
                self.bg:SetColorTexture(C.rowSelect[1], C.rowSelect[2], C.rowSelect[3], C.rowSelect[4])
            elseif self._isEven and C.rowZebra then
                self.bg:SetColorTexture(C.rowZebra[1], C.rowZebra[2], C.rowZebra[3], C.rowZebra[4])
            else
                self.bg:SetColorTexture(0, 0, 0, 0)
            end
        end

        sr:SetScript("OnEnter", function(self)
            if self._data and self._data.isHeader then
                return
            end
            if not self._sel then
                self.bg:SetColorTexture(C.rowHover[1], C.rowHover[2], C.rowHover[3], 0.5)
            end
            if GameTooltip and self._data and self._data.itemID then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if ns.Compat and ns.Compat.SetTooltipItem then
                    ns.Compat.SetTooltipItem(GameTooltip, self._data.itemID, self._data.house or ns.HouseDetect.GetActiveHouse(), self._data.itemLink, self._data.itemSuffix, self._data.itemLevel)
                else
                    pcall(GameTooltip.SetItemByID, GameTooltip, self._data.itemID)
                end
                GameTooltip:Show()
            end
        end)
        sr:SetScript("OnLeave", function(self)
            self:Paint(self._sel)
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
        sr:SetScript("OnClick", function(self, mouseBtn)
            if not self._data or self._data.isHeader then
                return
            end
            if mouseBtn == "RightButton" and IsShiftKeyDown and IsShiftKeyDown() and self._data.itemID then
                if ns.VendorItems and ns.VendorItems.PinClosestVendor then
                    ns.VendorItems.PinClosestVendor(self._data.itemID)
                end
                return
            end
            if self._data.itemID then
                focusOrderBookItem(self._data.itemID, false, self._data.itemSuffix, self._data.itemLevel, self._data.itemLink)
            end
        end)
        sr:SetScript("OnDoubleClick", function(self)
            if self._data and not self._data.isHeader and self._data.itemID then
                focusOrderBookItem(self._data.itemID, true, self._data.itemSuffix, self._data.itemLevel, self._data.itemLink)
            end
        end)
        sr:Hide()
        pd.pdSubRows[s] = sr
    end

    updateCenterPaneVisibility = function()
        local isDetailTab = isDetailModeTab()
        local showDetail = (isDetailTab and state.centerMode == "DETAIL")
        if profDetailPanel then profDetailPanel:SetShown(showDetail) end
        if chart and chart.frame then chart.frame:SetShown(not showDetail) end
        local showBack = (isDetailTab and state.centerMode == "CHART")
        if backToDetailsBtn then
            backToDetailsBtn:SetShown(showBack)
        end
        if chart and chart.SetRightHeaderInset then
            chart:SetRightHeaderInset(showBack and 84 or 4)
        end
        if ns.Tour and ns.Tour.IsActive and ns.Tour.IsActive() and ns.Tour.RefreshHighlight then
            ns.Tour.RefreshHighlight()
        end
    end

    local function setKV(idx, key, val, tipTitle, tipBody)
        local r = pd.pdKvRows[idx]
        if not r then
            return
        end
        if key and key ~= "" then
            r.key:SetText(key)
            r.val:SetText(val or "--")
            if not tipTitle then
                tipTitle, tipBody = getKVDefaultTip(key)
            end
            r.frame._tipTitle = tipTitle
            r.frame._tipBody = tipBody
            r.frame:Show()
        else
            r.frame._tipTitle = nil
            r.frame._tipBody = nil
            r.frame:Hide()
        end
    end

    local function setDetailNote(txt)
        if not pd.pdNoteBox or not pd.pdNoteLbl then
            return
        end
        pd.pdActionRow:ClearAllPoints()
        if txt and txt ~= "" then
            pd.pdNoteLbl:SetText(txt)
            local h = math.max(20, math.ceil((pd.pdNoteLbl:GetStringHeight() or 14) + 10))
            pd.pdNoteBox:SetHeight(h)
            pd.pdNoteBox:Show()
            pd.pdActionRow:SetPoint("TOPLEFT", pd.pdNoteBox, "BOTTOMLEFT", 0, -5)
            pd.pdActionRow:SetPoint("TOPRIGHT", pd.pdNoteBox, "BOTTOMRIGHT", 0, -5)
        else
            pd.pdNoteLbl:SetText("")
            pd.pdNoteBox:Hide()
            pd.pdActionRow:SetPoint("TOPLEFT", pd.pdKvBox, "BOTTOMLEFT", 0, -6)
            pd.pdActionRow:SetPoint("TOPRIGHT", pd.pdKvBox, "BOTTOMRIGHT", 0, -6)
        end
    end

    local function layoutActionBtns(list)
        local allBtns = { pd.pdOutBtn, pd.pdRecBtn, pd.pdPinBtn, pd.pdSetCostBtn, pd.pdOpenLvlBtn, pd.pdShopMoveBtn, pd.pdShopQtyBtn, pd.pdShopMaxBtn, pd.pdShopRemBtn, pd.pdShopAddBtn, pd.pdShopMatsBtn }
        for i = 1, #allBtns do allBtns[i]:Hide() end
        if #list == 0 then
            pd.pdActionRow:SetHeight(22)
            pd.pdActionRow:Hide()
            local hdrAnchor = (pd.pdNoteBox and pd.pdNoteBox:IsShown()) and pd.pdNoteBox or pd.pdKvBox
            pd.pdListHdr:ClearAllPoints()
            pd.pdListHdr:SetPoint("TOPLEFT", hdrAnchor, "BOTTOMLEFT", 2, -8)
            pd.pdListHdr:SetPoint("TOPRIGHT", hdrAnchor, "BOTTOMRIGHT", -2, -8)
            return
        end
        pd.pdActionRow:Show()
        local maxW = (pd.pdActionRow.GetWidth and pd.pdActionRow:GetWidth()) or 320
        if maxW < 120 then maxW = 320 end
        local xOff = 0
        local yOff = 0
        local rowsUsed = 1
        for i = 1, #list do
            local b = list[i]
            local bw = (b.GetWidth and b:GetWidth()) or 64
            if xOff > 0 and (xOff + bw) > maxW then
                xOff = 0
                yOff = yOff - 24
                rowsUsed = rowsUsed + 1
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", pd.pdActionRow, "TOPLEFT", xOff, yOff)
            b:Show()
            xOff = xOff + bw + 6
        end
        pd.pdActionRow:SetHeight(rowsUsed > 1 and (rowsUsed * 24 - 2) or 22)
        pd.pdListHdr:ClearAllPoints()
        pd.pdListHdr:SetPoint("TOPLEFT", pd.pdActionRow, "BOTTOMLEFT", 2, -6)
        pd.pdListHdr:SetPoint("TOPRIGHT", pd.pdActionRow, "BOTTOMRIGHT", -2, -6)
    end

    local function setOutputBar(itemID, labelTxt, priceTxt, houseCode, itemLink, itemSuffix, itemLevel, spellID, customIcon)
        pd.pdOutputBar._itemID = itemID
        pd.pdOutputBar._spellID = spellID
        pd.pdOutputBar._house = houseCode
        pd.pdOutputBar._itemLink = itemLink
        pd.pdOutputBar._itemSuffix = itemSuffix
        pd.pdOutputBar._itemLevel = itemLevel
        if itemID or spellID or labelTxt then
            local tex = customIcon or (itemID and ns.Compat.GetItemIcon and ns.Compat.GetItemIcon(itemID)) or nil
            if tex then
                pd.outIcon:SetTexture(tex)
                pd.outIcon:Show()
            else
                pd.outIcon:Hide()
            end
            pd.outNameLbl:SetText(labelTxt or "")
            pd.outPriceLbl:SetText(priceTxt or "")
            local isSel = (state.selectedSubItemID ~= nil and itemID ~= nil and itemID == state.selectedSubItemID)
            T.PaintPanel(pd.pdOutputBar, C.panelAlt, isSel and C.gold or C.border)
            pd.pdOutputBar:Show()
            pd.pdKvBox:ClearAllPoints()
            pd.pdKvBox:SetPoint("TOPLEFT", pd.pdOutputBar, "BOTTOMLEFT", 0, -5)
            pd.pdKvBox:SetPoint("TOPRIGHT", pd.pdOutputBar, "BOTTOMRIGHT", 0, -5)
        else
            pd.pdOutputBar:Hide()
            pd.pdKvBox:ClearAllPoints()
            pd.pdKvBox:SetPoint("TOPLEFT", pd.pdHeader, "BOTTOMLEFT", 0, -4)
            pd.pdKvBox:SetPoint("TOPRIGHT", pd.pdHeader, "BOTTOMRIGHT", 0, -4)
        end
    end

    local function appendHousePriceSubRows(subList, itemID, filterSuffix, filterSuffixName)
        if not itemID or itemID <= 0 then
            return
        end
        local nowT = ns.GetNow()
        local hasSfx = (filterSuffix ~= nil and filterSuffix ~= 0 and filterSuffix ~= "")
        local hasName = (type(filterSuffixName) == "string" and filterSuffixName ~= "")
        local useSuffix = ((hasSfx or hasName) and ns.DB and ns.DB.GetSuffixQuote) and true or false
        local houses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
        for _, code in ipairs(houses) do
            local q = useSuffix and ns.DB.GetSuffixQuote(itemID, code, filterSuffix, filterSuffixName) or ns.DB.GetQuote(itemID, code)
            local pTxt = (q and q.p and q.p > 0) and ns.FormatMoneyShort(q.p, true) or "|cff8b949e--|r"
            local ageTxt = (q and q.t) and ns.FormatAge(math.max(0, nowT - q.t)) or "--"
            local qTxt = (q and q.q) and ("Qty " .. tostring(q.q)) or "--"
            subList[#subList + 1] = {
                itemID = itemID,
                house = code,
                customIcon = ns.HOUSE_ICON and ns.HOUSE_ICON[code] or nil,
                itemLink = q and q.lnk or nil,
                itemSuffix = hasSfx and filterSuffix or nil,
                itemLevel = q and q.ilv or nil,
                c1 = (ns.HOUSE_COLOR[code] or "") .. (ns.HOUSE_NAME[code] or code) .. "|r",
                c2 = pTxt,
                c3 = ageTxt,
                c4 = qTxt,
            }
        end
        local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo(nil, itemID) or nil
        local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(itemID) or nil
        if (vInfo and vInfo.price and vInfo.price > 0) or closestV then
            local vp = (vInfo and vInfo.price and vInfo.price > 0) and ns.FormatMoneyShort(vInfo.price, true) or "--"
            local loc = closestV and (closestV.npcName .. " (" .. closestV.zoneName .. ")") or "Merchant"
            subList[#subList + 1] = {
                itemID = itemID,
                c1 = "|cff26a69aNPC Vendor|r",
                c2 = vp,
                c3 = (vInfo and vInfo.limited) and "Limited" or ((vInfo and vInfo.price and vInfo.price > 0) and "Unlimited" or "NPC"),
                c4 = loc,
            }
        end
    end

    local function buildCraftReagentRows(matsDetail, showOwned)
        if not matsDetail or #matsDetail == 0 then
            return nil
        end
        local rows = {}
        for i = 1, #matsDetail do
            local m = matsDetail[i]
            local c3Txt
            if showOwned then
                local mOwn = (m.itemID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(m.itemID) or 0
                c3Txt = (mOwn > 0) and ("|cff00d4aaOwn:" .. tostring(mOwn) .. "|r") or "|cff8b949eOwn:0|r"
            else
                c3Txt = m.srcTag or m.source or "AH"
            end
            local costVal = m.lineCost or ((m.unitPrice and m.unitPrice > 0) and (m.unitPrice * (m.qty or 1)) or nil)
            rows[#rows + 1] = {
                itemID = m.itemID,
                c1 = string.format("%s x%d", m.name or "Mat", m.qty or 1),
                c2 = (m.unitPrice and m.unitPrice > 0) and ns.FormatMoneyShort(m.unitPrice, false) or "--",
                c3 = c3Txt,
                c4 = (costVal and costVal > 0) and ns.FormatMoneyShort(costVal, true) or "--",
            }
        end
        return {
            rows = rows,
            cols = { "Reagent", "Unit", showOwned and "Owned" or "Source", "Cost" },
        }
    end

    local function scaleMatsList(src, mult)
        if not src or #src == 0 then
            return nil
        end
        local k = math.max(1, math.floor(tonumber(mult) or 1))
        local out = {}
        for i = 1, #src do
            local m = src[i]
            if m and (m.itemID or m.id or m.name) then
                out[#out + 1] = {
                    itemID = m.itemID or m.id,
                    name = m.name,
                    qty = math.max(1, math.floor((tonumber(m.qty) or 1) * k)),
                }
            end
        end
        return (#out > 0) and out or nil
    end

    local function extractDetailItemQty(d)
        if not d then
            return 1
        end
        if d.kind == "WRIT" and d.writEval then
            return math.max(1, d.writEval.reqQty or 1)
        elseif d.kind == "MYQUEST" and d.entry then
            return math.max(1, d.entry.need or 1)
        elseif d.kind == "MAT" then
            return math.max(1, d.totalNeeded or 1)
        elseif d.kind == "STEP" and d.step then
            return math.max(1, d.step.craftsNeeded or 1)
        end
        return 1
    end

    local function extractDetailMats(d, house)
        if not d then
            return nil, nil, nil
        end
        if d.kind == "STEP" and d.step then
            local mats = {}
            if d.step.details and #d.step.details > 0 then
                for i = 1, #d.step.details do
                    local det = d.step.details[i]
                    if det and det.itemID then
                        mats[#mats + 1] = { itemID = det.itemID, name = det.name, qty = math.max(1, det.qty or 1) }
                    end
                end
            end
            if d.step.needRecipeBuy and d.step.recipeID then
                mats[#mats + 1] = { itemID = d.step.recipeID, name = "Recipe: " .. (d.step.recipe or ""), qty = 1 }
            end
            if #mats > 0 then
                return mats, d.step.recipe, "+ Mats"
            end
        elseif d.kind == "ALL8" and ns.ProfessionsData and ns.ProfessionsData.PlanProfession then
            local plan = ns.ProfessionsData.PlanProfession(d.profName, d.curSkill or 1, d.targetSkill or 300, house)
            local mats = {}
            if plan and plan.matsList then
                for i = 1, #plan.matsList do
                    local m = plan.matsList[i]
                    if m and m.itemID and (m.totalNeeded or 0) > 0 then
                        mats[#mats + 1] = { itemID = m.itemID, name = m.name, qty = math.max(1, m.totalNeeded or 1) }
                    end
                end
            end
            if plan and plan.recipeShoppingList then
                for i = 1, #plan.recipeShoppingList do
                    local r = plan.recipeShoppingList[i]
                    if r and r.itemID then
                        mats[#mats + 1] = { itemID = r.itemID, name = r.name, qty = 1 }
                    end
                end
            end
            if #mats > 0 then
                return mats, string.format("%s %d-%d", d.profName or "Prof", d.curSkill or 1, d.targetSkill or 300), "+ Plan"
            end
        elseif (d.kind == "MAT" or d.kind == "RECIPE") and state.activeProfPlanMats and #state.activeProfPlanMats > 0 then
            return state.activeProfPlanMats, state.activeProfPlanLabel, "+ Plan"
        elseif d.kind == "BOOST" and d.boost and d.boost.matsDetail and #d.boost.matsDetail > 0 then
            return d.boost.matsDetail, (d.boost.tier and d.boost.tier.name) or state.selectedItemName, "+ Mats"
        elseif d.kind == "ENCHANT" and d.enchant and d.enchant.matsDetail and #d.enchant.matsDetail > 0 then
            return d.enchant.matsDetail, (d.enchant.entry and d.enchant.entry.name) or state.selectedItemName, "+ Mats"
        elseif d.kind == "WRIT" and d.writEval then
            local e = d.writEval
            local w = e.writ or {}
            local reqQty = math.max(1, e.reqQty or 1)
            local lbl = w.name or state.selectedItemName
            if w.category == "CRATES" and e.writItemID then
                local kit = {}
                if (e.writOwned or 0) == 0 then
                    kit[#kit + 1] = { itemID = e.writItemID, name = w.name, qty = 1 }
                end
                if e.bestBundle and e.bestBundle.itemID then
                    kit[#kit + 1] = { itemID = e.bestBundle.itemID, name = e.bestBundle.name, qty = math.max(1, e.bestBundle.qty or 1) }
                end
                if #kit > 0 then
                    return kit, lbl, "+ Kit"
                end
            end
            if e.craftSrc and e.craftSrc.matsDetail and #e.craftSrc.matsDetail > 0 then
                if e.craftSrc._preScaledForReq then
                    return e.craftSrc.matsDetail, lbl, "+ Mats"
                end
                local crafts = math.max(1, math.ceil(reqQty / math.max(1, e.craftSrc.yield or 1)))
                return scaleMatsList(e.craftSrc.matsDetail, crafts), lbl, "+ Mats"
            elseif e.writItemID and e.itemID then
                local kit = {}
                if (e.writOwned or 0) == 0 then
                    kit[#kit + 1] = { itemID = e.writItemID, qty = 1 }
                end
                kit[#kit + 1] = { itemID = e.itemID, name = w.shortName, qty = reqQty }
                return kit, lbl, "+ Kit"
            end
        elseif d.kind == "MYQUEST" and d.entry then
            local e = d.entry
            local rem = math.max(1, d.remaining or ((e.need or 1) - (e.have or 0)))
            if d.depGraph and (d.depGraph.kind == "SUBQUEST" or d.depGraph.kind == "SOURCE") and d.depGraph.nodes and #d.depGraph.nodes > 0 then
                local mats = {}
                for i = 1, #d.depGraph.nodes do
                    local nd = d.depGraph.nodes[i]
                    if nd and nd.itemID and nd.itemID > 0 then
                        mats[#mats + 1] = { itemID = nd.itemID, name = nd.name, qty = math.max(1, nd.qty or 1) }
                    end
                end
                if #mats > 0 then
                    return mats, e.name, "+ Mats"
                end
            elseif d.craftSrc and d.craftSrc.matsDetail and #d.craftSrc.matsDetail > 0 then
                local crafts = math.max(1, math.ceil(rem / math.max(1, d.craftSrc.yield or 1)))
                return scaleMatsList(d.craftSrc.matsDetail, crafts), e.name, "+ Mats"
            elseif d.depGraph and d.depGraph.kind == "CRAFT" and d.depGraph.nodes and #d.depGraph.nodes > 0 then
                local mats = {}
                for i = 1, #d.depGraph.nodes do
                    local nd = d.depGraph.nodes[i]
                    if nd and nd.itemID and nd.itemID > 0 and nd.depth == 1 then
                        mats[#mats + 1] = { itemID = nd.itemID, name = nd.name, qty = math.max(1, (nd.qty or 1) * rem) }
                    end
                end
                if #mats > 0 then
                    return mats, e.name, "+ Mats"
                end
            end
        elseif d.kind == "GOLD" and d.matsDetail and #d.matsDetail > 0 then
            local mats = {}
            if not d.alreadyKnown then
                local recID = d.recipeID
                local recName = nil
                if ns.ProfessionsData and ns.ProfessionsData.ResolveRecipeDetail then
                    local ri = ns.ProfessionsData.ResolveRecipeDetail(d.profName, d.recipe, d.outputID, recID, house, d.recipeInfo)
                    recID = (ri and ri.recipeID) or recID
                    recName = ri and ri.scrollName or nil
                end
                if recID and recID > 0 then
                    mats[#mats + 1] = {
                        itemID = recID,
                        name = recName or ("Recipe: " .. (d.recipe or "")),
                        qty = 1,
                    }
                end
            end
            for i = 1, #d.matsDetail do
                local m = d.matsDetail[i]
                if m then
                    mats[#mats + 1] = m
                end
            end
            return mats, (d.recipe or d.name or state.selectedItemName), "+ Mats"
        end
        if d.matsDetail and #d.matsDetail > 0 then
            return d.matsDetail, (d.recipe or d.name or state.selectedItemName), "+ Mats"
        end
        if d.craftSrc and d.craftSrc.matsDetail and #d.craftSrc.matsDetail > 0 then
            return d.craftSrc.matsDetail, (d.name or state.selectedItemName), "+ Mats"
        end
        if d.kind == "SHOP" and d.entry and d.entry.craftSrc and d.entry.craftSrc.matsDetail and #d.entry.craftSrc.matsDetail > 0 then
            local wantQty = math.max(1, d.entry.need or d.entry.qty or 1)
            local crafts = math.max(1, math.ceil(wantQty / math.max(1, d.entry.craftSrc.yield or 1)))
            return scaleMatsList(d.entry.craftSrc.matsDetail, crafts), d.entry.name, "+ Mats"
        end
        if state.selectedItemID and ns.Shopping and ns.Shopping.GetCraftMatsForItem then
            local fallbackMats = ns.Shopping.GetCraftMatsForItem(state.selectedItemID, house)
            if fallbackMats and #fallbackMats > 0 then
                return fallbackMats, state.selectedItemName, "+ Mats"
            end
        end
        return nil, nil, nil
    end

    local function formatRecipeAcquisitionLine(isKnown, profName, recipeName, outputID, recipeID, recipeCost, recipeTag, recipeShop, recipeInfo, breakEvenCrafts, house)
        if isKnown then
            return "|cff26a69aAlready Known|r", recipeID, nil, nil
        end
        local ri = recipeInfo
        if ns.ProfessionsData and ns.ProfessionsData.ResolveRecipeDetail then
            ri = ns.ProfessionsData.ResolveRecipeDetail(profName, recipeName, outputID, recipeID, house, recipeInfo)
        end
        local resolvedRecID = (ri and ri.recipeID) or recipeID
        local closestV = ri and ri.closestVendor or nil
        if (not closestV) and resolvedRecID and ns.VendorItems and ns.VendorItems.FindClosestVendor then
            closestV = ns.VendorItems.FindClosestVendor(resolvedRecID)
        end
        local bits = {}
        local vName = (closestV and closestV.npcName) or (ri and ri.vendorName)
        local vZone = (closestV and closestV.zoneName) or (ri and ri.vendorZone)
        local vPrefix = (ri and ri.vendorPriceEstimated) and "~" or ""
        if ri and ri.vendorPrice and ri.vendorPrice > 0 then
            local vWho = vName and (vZone and (vName .. ", " .. vZone) or vName) or "Vendor"
            if ri.ahPrice and ri.ahPrice > ri.vendorPrice then
                bits[#bits + 1] = string.format("|cff26a69a%s%s Vend (%s, save %s%s)|r", vPrefix, ns.FormatMoneyShort(ri.vendorPrice, true), vWho, vPrefix, ns.FormatMoneyShort(ri.ahPrice - ri.vendorPrice, false))
            else
                bits[#bits + 1] = vPrefix .. ns.FormatMoneyShort(ri.vendorPrice, true) .. " Vend (" .. vWho .. ")"
            end
        elseif vName then
            local vWho = vZone and (vName .. ", " .. vZone) or vName
            bits[#bits + 1] = "Vend: " .. vWho
        end
        if ri and ri.ahPrice and ri.ahPrice > 0 then
            local ahTag = (ns.FormatHouseShortColored and ns.FormatHouseShortColored(ri.ahHouse or house)) or tostring(ri.ahHouse or house)
            bits[#bits + 1] = ns.FormatMoneyShort(ri.ahPrice, true) .. " AH [" .. ahTag .. "]"
        end
        local trLoc = ri and ri.trainerLoc or nil
        if (not trLoc) and #bits == 0 and ns.ProfessionsData and ns.ProfessionsData.FindTrainerForRecipe and ((ri and (ri.trainerCost or ri.trainerNpc or ri.spec)) or recipeTag == "TRN") then
            trLoc = ns.ProfessionsData.FindTrainerForRecipe(profName, recipeName, ri and ri.reqSkill, ri and ri.spec, ri and ri.trainerNpc)
        end
        if #bits == 0 and ((ri and (ri.trainerCost or ri.trainerNpc)) or trLoc or recipeTag == "TRN") then
            local tCost = (ri and ri.trainerCost) or recipeCost or 0
            local tNpc = (ri and ri.trainerNpc) or (trLoc and trLoc.npcName)
            local tZone = (ri and ri.trainerZone) or (trLoc and trLoc.zoneName)
            local tCoords = (ri and ri.trainerCoords) or (trLoc and trLoc.x and trLoc.y and string.format("%.1f, %.1f", trLoc.x, trLoc.y) or nil)
            local locTxt = tZone and (tCoords and (tZone .. ", " .. tCoords) or tZone) or nil
            local tLabel = tNpc and ("Trainer: " .. tNpc .. (locTxt and (" (" .. locTxt .. ")") or "")) or "Trainer"
            if tCost > 0 then
                bits[#bits + 1] = tLabel .. " • " .. ns.FormatMoneyShort(tCost, false)
            else
                bits[#bits + 1] = tLabel
            end
        end
        local text
        if #bits > 0 then
            local pay = breakEvenCrafts and string.format(" • Payback %dx", breakEvenCrafts) or ""
            text = table.concat(bits, " | ") .. pay
        elseif (recipeCost or 0) > 0 then
            local pay = breakEvenCrafts and string.format(" • Payback %dx", breakEvenCrafts) or ""
            text = string.format("%s (%s%s)", ns.FormatMoneyShort(recipeCost, true), recipeShop or recipeTag or "Shop", pay)
        elseif type(recipeShop) == "string" and recipeShop ~= "" and recipeShop ~= "Unlearned Recipe" then
            text = string.format("%s (%s)", recipeShop, recipeTag or "REC")
        else
            text = (ri and ri.scrollName) and (ri.scrollName .. " (not listed)") or "Unlearned Recipe"
        end
        return text, resolvedRecID, closestV, ri, trLoc
    end

    local function buildRecipeInputRow(recID, recipeName, recipeCost, recipeTag, ri, isStepMode)
        if not recID or recID <= 0 then
            return nil
        end
        local itemName = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(recID)) or nil
        if not itemName or itemName == "" or string.find(itemName, "^Item #") then
            itemName = (ri and ri.scrollName) or ("Recipe: " .. tostring(recipeName or ""))
        end
        local recOwned = (ns.Inventory and ns.Inventory.GetTotalOwned and ns.Inventory.GetTotalOwned(recID)) or 0
        local vp = ri and ri.vendorPrice and ri.vendorPrice > 0 and ri.vendorPrice or nil
        local ahp = ri and ri.ahPrice and ri.ahPrice > 0 and ri.ahPrice or nil
        local bestP, srcTag = nil, recipeTag or "REC"
        if vp and (not ahp or vp <= ahp) then
            bestP, srcTag = vp, "V"
        elseif ahp then
            bestP, srcTag = ahp, "AH"
        elseif recipeCost and recipeCost > 0 then
            bestP = recipeCost
        end
        local uPrefix = (srcTag == "V" and ri and ri.vendorPriceEstimated) and "~" or ""
        local vCheaper = (srcTag == "V" and ahp and vp and vp < ahp)
        local uStr = (bestP and bestP > 0) and (uPrefix .. ns.FormatMoneyShort(bestP, false)) or "--"
        local c3
        if isStepMode then
            c3 = (recOwned > 0) and ("|cff26a69aOwn:" .. tostring(recOwned) .. "|r") or "B:1"
        else
            c3 = (recOwned > 0) and ("|cff00d4aaOwn:" .. tostring(recOwned) .. "|r") or "|cff8b949eOwn:0|r"
        end
        local c4
        if recOwned > 0 then
            c4 = "|cff26a69aOK|r"
        elseif bestP and bestP > 0 then
            local tagTxt = vCheaper and "|cff26a69a[V]|r" or ("[" .. tostring(srcTag) .. "]")
            c4 = uPrefix .. ns.FormatMoneyShort(bestP, true) .. " " .. tagTxt
        else
            c4 = "|cff8b949e[" .. tostring(srcTag) .. "]|r"
        end
        return {
            itemID = recID,
            c1 = "|cfff0b90b" .. itemName .. "|r",
            c2 = uStr,
            c3 = c3,
            c4 = c4,
        }
    end

    renderDetailPanel = function(d)
        if not profDetailPanel then
            return
        end
        pd.pdOpenLvlBtn._profName = nil
        pd.pdOpenLvlBtn._profIndex = nil
        pd.pdOpenLvlBtn._profView = nil
        pd.pdOutBtn._itemID = nil
        pd.pdRecBtn._itemID = nil
        pd.pdPinBtn._itemID = nil
        pd.pdPinBtn._trainerLoc = nil
        pd.pdPinBtn:SetText("Pin Vendor")
        pd.pdSetCostBtn._itemID = nil
        pd.pdSetCostBtn._itemName = nil
        pd.pdSetCostBtn._curAvg = nil
        pd.pdShopMoveBtn._itemID = nil
        pd.pdShopQtyBtn._itemID = nil
        pd.pdShopMaxBtn._itemID = nil
        pd.pdShopRemBtn._itemID = nil
        pd.pdShopAddBtn._itemID = nil
        pd.pdShopAddBtn._qty = 1
        pd.pdShopMatsBtn._mats = nil
        pd.pdShopMatsBtn._matsLabel = nil
        pd.pdKvBox:SetHeight(94)
        setDetailNote(nil)

        if not d then
            if viewChartBtn then viewChartBtn:Hide() end
            pd.pdTitle:SetText("No item selected")
            pd.pdSub:SetText("Select a row on the left to inspect breakdown & sources.")
            setOutputBar(nil)
            for k = 1, 5 do setKV(k, nil) end
            setDetailNote(nil)
            layoutActionBtns({})
            pd.pdListHdr:SetText("")
            pd.pdSubColBar:Hide()
            pd.pdSec2Div:Hide()
            pd.pdSec2Hdr:Hide()
            pd.pdSec2ColBar:Hide()
            for s = 1, PD_SUB_ROWS do pd.pdSubRows[s]:Hide() end
            return
        end

        local subList = {}
        local sec2List = {}
        local sec2Title = nil
        local sec2Cols = nil
        local actBtns = {}
        local house = d.house or ns.HouseDetect.GetActiveHouse()

        if d.kind == "STEP" and d.step then
            local st = d.step
            if st.isUnlockBook then
                pd.pdTitle:SetText(string.format("[Book %d] %s", st.capTo or 225, st.recipe or ""))
                pd.pdSub:SetText(string.format("%s  •  Unlock Skill Cap %d -> %d", d.profName or "", st.startSkill or 150, st.capTo or 225))
            else
                local dStart = st.isPartialRange and (st.effStart or st.startSkill or 1) or (st.startSkill or 1)
                local dEnd = st.isPartialRange and (st.effEnd or st.endSkill or 1) or (st.endSkill or 1)
                pd.pdTitle:SetText(string.format("[%d-%d] %s", dStart, dEnd, st.recipe or ""))
                pd.pdSub:SetText(string.format("%s  •  Est. %d crafts", d.profName or "", st.craftsNeeded or 1))
            end

            local barID = st.outputID or (st.isUnlockBook and st.primaryItemID) or nil
            local outName = (barID and ns.Compat.GetItemName(barID)) or st.recipe or "Output"
            local outUnitStr = "No AH Sell"
            if st.isUnlockBook then
                local ri = st.recipeInfo
                if st.recipeKnown then
                    outUnitStr = "|cff26a69aOwned in bags|r"
                elseif ri and ri.vendorPrice and ri.vendorPrice > 0 then
                    outUnitStr = "Vend " .. ns.FormatMoneyShort(ri.vendorPrice, true)
                    if ri.ahPrice and ri.ahPrice > 0 then
                        outUnitStr = outUnitStr .. "  |  AH " .. ns.FormatMoneyShort(ri.ahPrice, true)
                    end
                end
            elseif st.outputID then
                local oq = ns.DB.GetQuote(st.outputID, house)
                local unitP = (oq and oq.p and oq.p > 0) and oq.p or nil
                if unitP and (st.resaleValue or 0) > 0 then
                    outUnitStr = string.format("AH %s/ea  |  Net %s", ns.FormatMoneyShort(unitP, false), ns.FormatMoneyShort(st.resaleValue, true))
                elseif (st.resaleValue or 0) > 0 then
                    local vEach = math.floor(st.resaleValue / math.max(1, st.craftsNeeded or 1))
                    outUnitStr = string.format("Vend %s/ea  |  %s", ns.FormatMoneyShort(vEach, false), ns.FormatMoneyShort(st.resaleValue, true))
                elseif unitP then
                    outUnitStr = "AH " .. ns.FormatMoneyShort(unitP, true) .. "/ea"
                end
            end
            setOutputBar(barID, st.isUnlockBook and outName or string.format("%s x%d", outName, st.craftsNeeded or 1), outUnitStr)

            local savedTot = (st.savedSelf or 0) + (st.savedAlts or 0)
            local savedStr = (savedTot > 0)
                and string.format("|cff26a69aYou: %s  |  Alts: %s|r", ns.FormatMoneyShort(st.savedSelf or 0, false), ns.FormatMoneyShort(st.savedAlts or 0, false))
                or "|cff8b949eNone on account|r"

            local recStr, stepRecID, stepVendor, stepRecInfo, stepTrainerLoc = formatRecipeAcquisitionLine(
                st.recipeKnown == true,
                d.profName,
                st.recipe,
                st.outputID,
                st.recipeID,
                st.recipeCost,
                st.recipeSrcTag,
                st.recipeShop,
                st.recipeInfo,
                nil,
                house
            )

            local netStr = (st.netCost <= 0)
                and ("|cff26a69a" .. ns.FormatMoneyShort(-st.netCost, false) .. " profit|r")
                or ("|cffff5c5c" .. ns.FormatMoney(st.netCost or 0, false) .. "|r")

            setKV(1, "Gross Mats Value", ns.FormatMoney(st.grossCost or 0, true))
            setKV(2, "Saved (You / Alts)", savedStr)
            setKV(3, "Buy Missing Mats", ns.FormatMoney(st.buyCost or 0, true))
            setKV(4, "Recipe Source", recStr)
            setKV(5, "Net Step Cost", netStr)

            local chartTargetID = st.outputID or (st.isUnlockBook and st.primaryItemID) or nil
            if chartTargetID and chartTargetID ~= state.selectedItemID then
                pd.pdOutBtn._itemID = chartTargetID
                pd.pdOutBtn:SetText(st.isUnlockBook and "Chart Book" or "Chart Output")
                actBtns[#actBtns + 1] = pd.pdOutBtn
            end
            local pinID = (not st.recipeKnown and stepVendor and stepRecID)
                or st.outputID
                or (st.details and st.details[1] and st.details[1].itemID)
            if not st.recipeKnown and not stepVendor and stepTrainerLoc and stepTrainerLoc.uiMapId and stepTrainerLoc.x and stepTrainerLoc.y then
                pd.pdPinBtn:SetText("Pin Trainer")
                pd.pdPinBtn._trainerLoc = {
                    uiMapId = stepTrainerLoc.uiMapId,
                    x = stepTrainerLoc.x,
                    y = stepTrainerLoc.y,
                    npcName = stepTrainerLoc.npcName,
                    zoneName = stepTrainerLoc.zoneName,
                    label = st.recipe,
                }
                actBtns[#actBtns + 1] = pd.pdPinBtn
            elseif pinID and ((pinID == stepRecID and stepVendor) or (ns.VendorItems and ns.VendorItems.FindClosestVendor and ns.VendorItems.FindClosestVendor(pinID))) then
                pd.pdPinBtn:SetText("Pin Vendor")
                pd.pdPinBtn._itemID = pinID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end

            pd.pdListHdr:SetText("Inputs & Alt Pulls (click -> Order Book, 2x -> Chart)")
            pd.sc1:SetText("Material")
            pd.sc2:SetText("Unit")
            pd.sc3:SetText("Have / Buy")
            pd.sc4:SetText("Cost")
            pd.pdSubColBar:Show()

            if not st.recipeKnown and stepRecID and stepRecID ~= st.outputID then
                local rRow = buildRecipeInputRow(stepRecID, st.recipe, st.recipeCost, st.recipeSrcTag, stepRecInfo, true)
                if rRow then
                    subList[#subList + 1] = rRow
                end
            end

            local dets = st.details or {}
            for i = 1, #dets do
                local det = dets[i]
                local uStr = (det.unitPrice and det.unitPrice > 0) and ns.FormatMoneyShort(det.unitPrice, false) or "--"
                local hbParts = {}
                if (det.usedSelf or 0) > 0 then
                    hbParts[#hbParts + 1] = "Y:" .. tostring(det.usedSelf)
                end
                if (det.usedAlts or 0) > 0 then
                    hbParts[#hbParts + 1] = "|cff00d4aaA:" .. tostring(det.usedAlts) .. "|r"
                end
                if (det.toBuy or 0) > 0 then
                    hbParts[#hbParts + 1] = "B:" .. tostring(det.toBuy)
                end
                local costStr = (det.toBuy > 0 and det.lineCost and det.lineCost > 0)
                    and (ns.FormatMoneyShort(det.lineCost, true) .. " [" .. (det.source or "?") .. "]")
                    or "|cff26a69aOK|r"
                subList[#subList + 1] = {
                    itemID = det.itemID,
                    c1 = string.format("%s x%d", det.name or "Mat", det.qty or 1),
                    c2 = uStr,
                    c3 = table.concat(hbParts, " "),
                    c4 = costStr,
                }
            end
        elseif d.kind == "GOLD" then
            pd.pdTitle:SetText(d.recipe or "Craft")
            local reqPart = (d.reqSkill and d.reqSkill > 0) and ("Req " .. tostring(d.reqSkill)) or "Req ?"
            local specPart = d.spec and (" • |cff4da3ff" .. d.spec .. "|r") or ""
            pd.pdSub:SetText(string.format("%s%s %s (You: %d)  •  Activity: %s  •  Yield: x%d", d.profName or "", specPart, reqPart, d.curSkill or 1, d.actTier or "LOW", d.yield or 1))

            local unitOut = math.floor((d.ahSell or 0) / math.max(1, d.yield or 1))
            local outName = (d.outputID and ns.Compat.GetItemName(d.outputID)) or d.recipe or "Output"
            setOutputBar(d.outputID, string.format("%s x%d", outName, d.yield or 1), string.format("AH %s/ea  |  Net %s", ns.FormatMoneyShort(unitOut, false), ns.FormatMoneyShort(d.netSell or 0, true)))

            local fee = (ns.HOUSE_FEE and ns.HOUSE_FEE[house]) or 0.05
            local feePct = math.floor(fee * 100)
            local profitFull = formatNetProfitRoi(d.profit, d.roi, false)
            local recFull, goldRecID, goldVendor, goldRecInfo, goldTrainerLoc = formatRecipeAcquisitionLine(
                d.alreadyKnown == true,
                d.profName,
                d.recipe,
                d.outputID,
                d.recipeID,
                d.recipeCost,
                d.recipeTag,
                d.recipeShop,
                d.recipeInfo,
                d.breakEvenCrafts,
                house
            )

            setKV(1, "Inputs / Craft", ns.FormatMoney(d.craftCost or 0, true))
            setKV(2, "AH Sell (-" .. feePct .. "% fee)", ns.FormatMoney(d.ahSell or 0, true) .. " -> " .. ns.FormatMoney(d.netSell or 0, true))
            setKV(3, "Net Profit & ROI", profitFull)
            setKV(4, "Market Activity", string.format("%s (%d/100)", d.actTier or "LOW", d.actScore or 0),
                "Market Activity Score (0-100)",
                "Estimated AH turnover/liquidity for this item:\n• HIGH (65-100): Fast-moving / liquid market\n• MED (35-64): Steady moderate turnover\n• LOW (0-34): Niche / slow seller (common for rare epics)\n\nBuilt from AH listing depth, hourly price/supply churn across scans, and demand.")
            setKV(5, "Recipe Source", recFull)

            if d.outputID and d.outputID ~= state.selectedItemID then
                pd.pdOutBtn._itemID = d.outputID
                pd.pdOutBtn:SetText("Chart Output")
                actBtns[#actBtns + 1] = pd.pdOutBtn
            end
            local pinID = (not d.alreadyKnown and goldVendor and goldRecID) or d.outputID
            if not d.alreadyKnown and not goldVendor and goldTrainerLoc and goldTrainerLoc.uiMapId and goldTrainerLoc.x and goldTrainerLoc.y then
                pd.pdPinBtn:SetText("Pin Trainer")
                pd.pdPinBtn._trainerLoc = {
                    uiMapId = goldTrainerLoc.uiMapId,
                    x = goldTrainerLoc.x,
                    y = goldTrainerLoc.y,
                    npcName = goldTrainerLoc.npcName,
                    zoneName = goldTrainerLoc.zoneName,
                    label = d.recipe,
                }
                actBtns[#actBtns + 1] = pd.pdPinBtn
            elseif pinID and ((pinID == goldRecID and goldVendor) or (ns.VendorItems and ns.VendorItems.FindClosestVendor and ns.VendorItems.FindClosestVendor(pinID))) then
                pd.pdPinBtn:SetText("Pin Vendor")
                pd.pdPinBtn._itemID = pinID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end

            pd.pdListHdr:SetText("Inputs & Unit Prices (click -> Order Book, 2x -> Chart)")
            pd.sc1:SetText("Material")
            pd.sc2:SetText("Unit")
            pd.sc3:SetText("Owned")
            pd.sc4:SetText("Cost")
            pd.pdSubColBar:Show()

            if not d.alreadyKnown and goldRecID and goldRecID ~= d.outputID then
                local rRow = buildRecipeInputRow(goldRecID, d.recipe, d.recipeCost, d.recipeTag, goldRecInfo, false)
                if rRow then
                    subList[#subList + 1] = rRow
                end
            end

            local mats = d.matsDetail or {}
            for i = 1, #mats do
                local m = mats[i]
                local uStr = (m.unitPrice and m.unitPrice > 0) and ns.FormatMoneyShort(m.unitPrice, false) or "--"
                local c3 = (m.owned and m.owned > 0) and ("|cff00d4aaOwn:" .. tostring(m.owned) .. "|r") or "|cff8b949eOwn:0|r"
                local c4 = (m.lineCost and m.lineCost > 0)
                    and (ns.FormatMoneyShort(m.lineCost, true) .. " [" .. (m.source or "?") .. "]")
                    or "?"
                subList[#subList + 1] = {
                    itemID = m.itemID,
                    c1 = string.format("%s x%d", m.name or "Mat", m.qty or 1),
                    c2 = uStr,
                    c3 = c3,
                    c4 = c4,
                }
            end
        elseif d.kind == "MAT" then
            pd.pdTitle:SetText(d.name or "Material")
            pd.pdSub:SetText(string.format("%s Shopping Item  •  Source: %s", d.profName or "", d.source or "?"))
            setOutputBar(nil)

            local closestV = (d.itemID and ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(d.itemID) or nil
            local vInfo = (d.itemID and ns.VendorItems and ns.VendorItems.GetVendorInfo) and ns.VendorItems.GetVendorInfo(string.lower(d.name or ""), d.itemID) or nil
            local srcTxt = "Auction House / Farm"
            if closestV then
                local distStr = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(closestV.yards, closestV.sameContinent)) or ""
                srcTxt = string.format("%s (%s%s)", closestV.npcName, closestV.zoneName, distStr ~= "" and (", " .. distStr) or "")
            elseif vInfo and vInfo.price and vInfo.price > 0 then
                srcTxt = string.format("NPC Vendor (%s)", ns.FormatMoneyShort(vInfo.price, false))
            end

            setKV(1, "Total Needed", tostring(d.totalNeeded or 0))
            setKV(2, "Owned (You / Alts)", string.format("You: %d  |  Alts: %d", d.usedSelf or 0, d.usedAlts or 0))
            setKV(3, "Still to Buy", (d.toBuy > 0) and tostring(d.toBuy) or "|cff26a69a0 (Ready!)|r")
            setKV(4, "Best Unit -> Total", string.format("%s/ea -> %s", (d.unitPrice and d.unitPrice > 0) and ns.FormatMoneyShort(d.unitPrice, false) or "--", ns.FormatMoney(d.buyCost or 0, true)))
            setKV(5, "Closest Vendor / Src", srcTxt)

            if d.itemID then
                if closestV then
                    pd.pdPinBtn._itemID = d.itemID
                    actBtns[#actBtns + 1] = pd.pdPinBtn
                end
            end

            pd.pdListHdr:SetText("Alt Inventory Pulls")
            pd.sc1:SetText("Character")
            pd.sc2:SetText("")
            pd.sc3:SetText("Where")
            pd.sc4:SetText("Pull")
            pd.pdSubColBar:Show()

            local pulls = d.altPulls or {}
            for i = 1, #pulls do
                local p = pulls[i]
                subList[#subList + 1] = {
                    itemID = d.itemID,
                    c1 = p.shortName or p.char or "Alt",
                    c2 = "",
                    c3 = (p.loc and p.loc ~= "") and ("[" .. p.loc .. "]") or "Bags",
                    c4 = "x" .. tostring(p.qty or 0),
                }
            end
            if #pulls == 0 and (d.oppQty or 0) > 0 then
                subList[#subList + 1] = {
                    itemID = d.itemID,
                    c1 = "Opposite Faction",
                    c2 = "",
                    c3 = "Blackwater",
                    c4 = tostring(d.oppQty) .. " avail",
                }
            end
        elseif d.kind == "RECIPE" then
            pd.pdTitle:SetText(d.name or "Recipe")
            pd.pdSub:SetText(string.format("%s Unlearned Recipe", d.profName or ""))
            setOutputBar(nil)
            local closestV = (d.itemID and ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(d.itemID) or nil
            local locStr = closestV and string.format("%s (%s %.1f, %.1f)", closestV.npcName, closestV.zoneName, closestV.x, closestV.y) or (d.shopLabel or "Shop")

            setKV(1, "Source Type", d.srcTag == "AH" and "Auction House" or "Vendor")
            setKV(2, "Shop / Vendor", d.shopLabel or "Vendor")
            setKV(3, "Est. Cost", ns.FormatMoney(d.cost or 0, true))
            setKV(4, "Closest Vendor", locStr)
            setKV(5, "Status", "|cfff0b90bUnlearned (Buy 1)|r")

            if d.itemID then
                if d.itemID ~= state.selectedItemID then
                    pd.pdOutBtn._itemID = d.itemID
                    pd.pdOutBtn:SetText("Chart Recipe")
                    actBtns[#actBtns + 1] = pd.pdOutBtn
                end
                if closestV then
                    pd.pdPinBtn._itemID = d.itemID
                    actBtns[#actBtns + 1] = pd.pdPinBtn
                end
            end
            pd.pdListHdr:SetText("")
            pd.pdSubColBar:Hide()
        elseif d.kind == "ALL8" then
            pd.pdTitle:SetText(string.format("%s (%d -> %d)", d.profName or "", d.curSkill or 1, d.targetSkill or 300))
            pd.pdSub:SetText(string.format("%d steps  •  %d mats  •  %d recipes  •  House: %s", d.stepsCount or 0, d.matsCount or 0, d.recipeCount or 0, ns.HOUSE_NAME[house] or house))
            setOutputBar(nil)

            local netStr = (d.totalNetCost <= 0)
                and ("|cff26a69a" .. ns.FormatMoneyShort(-d.totalNetCost, false) .. " profit|r")
                or ("|cffff5c5c" .. ns.FormatMoney(d.totalNetCost or 0, false) .. "|r")

            setKV(1, "Gross (Mats + Recipes)", ns.FormatMoney(d.totalGrossCost or 0, true))
            setKV(2, "Saved (You / Alts)", string.format("|cff26a69aYou: %s  |  Alts: %s (%d%%)|r", ns.FormatMoneyShort(d.savedBySelf or 0, false), ns.FormatMoneyShort(d.savedByAlts or 0, false), d.readyPct or 0))
            setKV(3, "Mats + Recipes Buy", string.format("%s  +  %s", ns.FormatMoneyShort(d.totalBuyCost or 0, true), ns.FormatMoneyShort(d.totalRecipeCost or 0, true)))
            setKV(4, "Expected Resale", (d.totalResaleValue > 0) and ("|cff26a69a" .. ns.FormatMoney(d.totalResaleValue, true) .. "|r") or "--")
            setKV(5, "Total Net Cost", netStr)

            pd.pdOpenLvlBtn:SetText("Open Leveling")
            pd.pdOpenLvlBtn._profIndex = d.profIndex
            actBtns[#actBtns + 1] = pd.pdOpenLvlBtn

            pd.pdListHdr:SetText("Alt Mail Plan (pull from alts)")
            pd.sc1:SetText("Alt")
            pd.sc2:SetText("")
            pd.sc3:SetText("Items")
            pd.sc4:SetText("Value")
            pd.pdSubColBar:Show()

            local mailPlan = d.altMailPlan or {}
            for i = 1, #mailPlan do
                local alt = mailPlan[i]
                local firstIt = alt.items and alt.items[1]
                local firstId = firstIt and firstIt.itemID or nil
                local summary = firstIt and string.format("%s x%d", firstIt.name or "Item", firstIt.qty or 1) or ""
                if alt.items and #alt.items > 1 then
                    summary = summary .. string.format(" (+%d)", #alt.items - 1)
                end
                subList[#subList + 1] = {
                    itemID = firstId,
                    c1 = alt.shortName or alt.char or "Alt",
                    c2 = "",
                    c3 = summary,
                    c4 = "-" .. ns.FormatMoneyShort(alt.totalValue or 0, false),
                }
            end
        elseif d.kind == "ARB" and d.arb then
            local r = d.arb
            local itemName = r.name or ns.Compat.GetItemName(r.itemID)
            local routeLabel
            if r.isCraftVendor then
                routeLabel = string.format("Craft (%s) -> NPC Vendor", r.profName or r.src or "Prof")
            elseif r.isVendorFlip then
                routeLabel = "NPC Vendor -> Instant Sell"
            elseif r.isVendorToAH then
                routeLabel = string.format("NPC Vendor -> %s Arbitrage%s", ns.HOUSE_NAME[r.dst] or r.dst, r.isLimitedVendor and " [Limited]" or "")
            else
                routeLabel = string.format("%s -> %s Arbitrage", ns.HOUSE_NAME[r.src] or r.src, ns.HOUSE_NAME[r.dst] or r.dst)
            end
            pd.pdTitle:SetText(itemName)
            if r.isExpired then
                pd.pdSub:SetText(string.format("|cffff5c5c%s|r  |cff8b949e•  Clears on next click|r", r.expiredReason or "No longer profitable"))
            else
                local actLabel = (r.velTier == "INST")
                    and "Instant NPC vendor sale (0% fee)"
                    or string.format("Turnover: %s (%d/100)", r.velTier or "LOW", r.velScore or 0)
                local subTxt = string.format("%s  •  %s", routeLabel, actLabel)
                if r.isStale then
                    subTxt = subTxt .. "  •  |cff8b949eStale quote|r"
                end
                pd.pdSub:SetText(subTxt)
            end

            local qDst
            local hasArbSfx = (r.itemSuffix ~= nil and r.itemSuffix ~= 0 and r.itemSuffix ~= "")
            if hasArbSfx and ns.DB.GetSuffixQuote and r.dst and r.dst ~= "Vend" then
                qDst = ns.DB.GetSuffixQuote(r.itemID, r.dst, r.itemSuffix, r.suffixName or itemName)
            else
                qDst = (r.dst and r.dst ~= "Vend") and ns.DB.GetQuote(r.itemID, r.dst) or ns.DB.GetQuote(r.itemID, house)
            end
            local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(r.itemID) or 0
            local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(r.itemID, house) or nil
            local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(r.itemID) or nil

            local barSrc = r.srcPrice and ns.FormatMoneyShort(r.srcPrice, false) or "|cffff5c5c--|r"
            local barDst = r.dstPrice and ns.FormatMoneyShort(r.dstPrice, false) or "|cffff5c5c--|r"
            local barArr = (ns.FormatArrow and ns.FormatArrow(10)) or ">"
            setOutputBar(r.itemID, itemName, string.format("%s %s %s", barSrc, barArr, barDst), r.isVendorToAH and r.dst or r.src, r.itemLink, r.itemSuffix, r.itemLevel)

            local medTxt = (qDst and qDst.m and qDst.m > 0) and (ns.FormatMoneyShort(qDst.m, true) .. "  (" .. tostring(qDst.q or 0) .. " avail)")
                or ((r.itemSuffix and r.itemSuffix ~= 0) and (tostring(r.dstQty or 0) .. " avail (exact suffix)") or "--")
            local buySrcStr = r.srcPrice and ns.FormatMoney(r.srcPrice, true) or "|cffff5c5cNo listing|r"
            if r.isVendorToAH and r.srcPrice then
                buySrcStr = buySrcStr .. (r.isLimitedVendor and " (Limited)" or " (Unlimited)")
            end
            local srcLbl = (r.src and ns.FormatHouseShortColored and ns.HOUSE_SHORT and ns.HOUSE_SHORT[r.src]) and ns.FormatHouseShortColored(r.src) or (r.src or "?")
            local dstLbl = (r.dst and ns.FormatHouseShortColored and ns.HOUSE_SHORT and ns.HOUSE_SHORT[r.dst]) and ns.FormatHouseShortColored(r.dst) or (r.dst or "?")
            setKV(1, "Buy Route (" .. srcLbl .. ")", buySrcStr)
            setKV(2, "Sell (" .. dstLbl .. ")", (r.dstPrice and ns.FormatMoney(r.dstPrice, true) or "|cffff5c5cNo listing|r") .. ((r.isVendorFlip or r.isCraftVendor) and " (0% fee)" or " (-fee)"))
            local profitVal
            if r.profit == nil then
                profitVal = "|cffff5c5cNo listing (unavailable)|r"
            elseif r.profit <= 0 then
                profitVal = formatNetProfitRoi(r.profit, r.roi or 0, false)
            elseif r.isExpired then
                profitVal = formatNetProfitRoi(r.profit, r.roi or 0, true) .. "  |cff8b949e• filtered|r"
            else
                local pCol = r.isStale and "|cff8b949e" or (r.isOutlier and "|cffff8800" or (r.isThin and "|cfff0b90b" or "|cff26a69a"))
                profitVal = formatNetProfitRoi(r.profit, r.roi or 0, false, pCol)
            end
            setKV(3, "Net Profit & ROI", profitVal)
            if r.isOutlier then
                setKV(4, "High Sell Ask", string.format("|cffff8800%.1fx above %s (%s)  •  %d listed|r", r.outlierRatio or 2.5, (r.outlierSource == "base") and "base" or "7d avg", r.baseRefPrice and ns.FormatMoneyShort(r.baseRefPrice, false) or "?", r.dstQty or 0))
            elseif r.isThin then
                setKV(4, "Thin Supply", string.format("|cfff0b90bOnly %d listed on %s|r  |cff8b949e(%s)|r", r.dstQty or 0, ns.HOUSE_NAME[r.dst] or (r.dst or "AH"), medTxt))
            else
                setKV(4, "7d Med & Supply", medTxt)
            end
            setKV(5, "Account Owned", (owned > 0) and string.format("|cff00d4aa%d on account|r", owned) or "0")

            if closestV then
                pd.pdPinBtn._itemID = r.itemID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end
            if craftSrc and craftSrc.prof and craftSrc.prof ~= "Craft" then
                pd.pdOpenLvlBtn:SetText("Open " .. craftSrc.prof)
                pd.pdOpenLvlBtn._profName = craftSrc.prof
                pd.pdOpenLvlBtn._profView = "PROFIT"
                actBtns[#actBtns + 1] = pd.pdOpenLvlBtn
            end

            pd.sc1:SetText("Market")
            pd.sc2:SetText("Price")
            pd.sc3:SetText("Age")
            pd.sc4:SetText("Avail / Loc")
            pd.pdSubColBar:Show()
            appendHousePriceSubRows(subList, r.itemID, r.itemSuffix, r.suffixName or itemName)
            pd.pdListHdr:SetText("Cross-AH Prices & Vendor (click -> Order Book)")
            if r.isCraftVendor and craftSrc and craftSrc.matsDetail and #craftSrc.matsDetail > 0 then
                local built = buildCraftReagentRows(craftSrc.matsDetail, false)
                if built then
                    sec2Title = "Craft Reagents"
                    sec2Cols = built.cols
                    sec2List = built.rows
                end
            end
        elseif d.kind == "BOOST" and d.boost then
            local b = d.boost
            local t = b.tier or {}
            local closestV = (t.id and ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(t.id) or nil
            pd.pdTitle:SetText(t.name or "Boost")
            local vt = d.verdictText or b.verdictText
            local vtBit = (vt and vt ~= "" and vt ~= "|cff8b949e--|r") and ("  •  " .. vt) or ""
            local eqBit = (b.equippedItem and b.equippedItem ~= "") and ("  •  Equipped: " .. b.equippedItem) or ""
            pd.pdSub:SetText(string.format("%s  •  Req Lv %d%s%s", b.slotLabel or "Buff", b.effectiveReqLv or t.reqLv or 1, vtBit, eqBit))

            local ahStr = (b.ahPrice and b.ahPrice > 0) and ("AH " .. ns.FormatMoneyShort(b.ahPrice, true)) or "No AH"
            local craftStr = (b.craftCost and b.craftCost > 0) and ("Craft " .. ns.FormatMoneyShort(b.craftCost, false)) or "Not Craftable"
            setOutputBar(t.id, t.name or "Boost", ahStr .. "  |  " .. craftStr)

            local diffStr = "--"
            if b.craftCost and b.ahPrice and b.ahPrice > 0 then
                local diff = b.ahPrice - b.craftCost
                diffStr = (diff > 0)
                    and ("|cff26a69aCraft saves " .. ns.FormatMoneyShort(diff, false) .. "/ea|r")
                    or ("|cff4da3ffBuy AH saves " .. ns.FormatMoneyShort(-diff, false) .. "/ea|r")
            elseif b.owned and b.owned > 0 then
                diffStr = "|cff00d4aa" .. tostring(b.owned) .. " on account|r"
            end

            local crafterStr = "--"
            if t.prof then
                if b.crafter then
                    crafterStr = b.crafter.ready
                        and string.format("|cff26a69a%s (%s %d/%d Ready)|r", b.crafter.char, t.prof, b.crafter.rank, t.reqSkill or 1)
                        or string.format("|cfff0b90b%s (%s %d/%d +%d)|r", b.crafter.char, t.prof, b.crafter.rank, t.reqSkill or 1, b.crafter.gap or 0)
                else
                    crafterStr = "|cff8b949eNo alt logged with " .. t.prof .. "|r"
                end
            end

            local nxtStr = "|cff26a69aBest tier for cap!|r"
            if b.nextTier then
                local np = (b.nextAhPrice and b.nextAhPrice > 0) and ns.FormatMoneyShort(b.nextAhPrice, true) or "--"
                nxtStr = string.format("Lv %d: %s (%s)", b.nextEffectiveReqLv or b.nextTier.reqLv or 1, b.nextTier.name or "", np)
            end

            pd.pdKvBox:SetHeight(76)
            setKV(1, "Effect", "|cffffffff" .. (t.effect or "") .. "|r")
            setKV(2, "Craft vs Buy AH", diffStr)
            setKV(3, "Alt Crafter", crafterStr)
            setKV(4, "Next Upgrade", nxtStr)
            setKV(5, nil)

            local noteTxt = nil
            local hasClass = (b.classNote and b.classNote ~= "")
            local hasStack = (b.stackNote and b.stackNote ~= "")
            if hasClass and hasStack then
                noteTxt = "|cfff0b90b" .. b.classNote .. "|r\n|cff8b949eStacking:|r " .. b.stackNote
            elseif hasClass then
                noteTxt = "|cfff0b90b" .. b.classNote .. "|r"
            elseif hasStack then
                noteTxt = "|cff8b949eStacking:|r " .. b.stackNote
            end
            setDetailNote(noteTxt)

            if b.nextTier and b.nextTier.id then
                pd.pdRecBtn._itemID = b.nextTier.id
                pd.pdRecBtn:SetText("Chart Next")
                actBtns[#actBtns + 1] = pd.pdRecBtn
            end
            if t.id and closestV then
                pd.pdPinBtn._itemID = t.id
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end
            if t.prof then
                pd.pdOpenLvlBtn:SetText("Open " .. t.prof)
                pd.pdOpenLvlBtn._profName = t.prof
                pd.pdOpenLvlBtn._profView = "PROFIT"
                actBtns[#actBtns + 1] = pd.pdOpenLvlBtn
            end

            pd.sc1:SetText("Market")
            pd.sc2:SetText("Price")
            pd.sc3:SetText("Age")
            pd.sc4:SetText("Avail / Loc")
            pd.pdSubColBar:Show()
            appendHousePriceSubRows(subList, t.id)
            pd.pdListHdr:SetText("Market Prices & Vendor (click -> Order Book)")
            if b.matsDetail and #b.matsDetail > 0 then
                local built = buildCraftReagentRows(b.matsDetail, true)
                if built then
                    sec2Title = "Craft Reagents"
                    sec2Cols = built.cols
                    sec2List = built.rows
                end
            end
        elseif d.kind == "ENCHANT" and d.enchant then
            local r = d.enchant
            local e = r.entry or {}
            pd.pdTitle:SetText(r.shortName or e.name or "Enchant")
            local eqDesc = "No item equipped"
            if r.equipInfo and r.equipInfo.itemID then
                local stWord = (r.slotState == "BEST") and "|cff00d4aaBest|r"
                    or ((r.slotState == "UPGRADE") and "|cff4da3ffUpgrade|r" or "|cfff0b90bEmpty|r")
                eqDesc = string.format("%s (%s)", r.equipInfo.name or "Item", stWord)
            end
            pd.pdSub:SetText(string.format("%s  •  %s %d  •  %s", r.slotLabel or "Slot", e.prof or "Enchanting", e.reqSkill or 1, eqDesc))

            local bannerStr = "Mats --"
            if e.method == "BOE_ITEM" then
                local ahS = (r.ahPrice and r.ahPrice > 0) and ("AH " .. ns.FormatMoneyShort(r.ahPrice, true)) or "No AH"
                local matS = (r.grossMatsCost and r.grossMatsCost > 0) and ("Mats " .. ns.FormatMoneyShort(r.grossMatsCost, false)) or "Mats --"
                bannerStr = ahS .. "  |  " .. matS
            else
                local matS = (r.grossMatsCost and r.grossMatsCost > 0) and ("Mats " .. ns.FormatMoneyShort(r.grossMatsCost, false)) or "Mats --"
                local totS = (r.fairTotal and r.fairTotal > 0) and ("Est " .. ns.FormatMoneyShort(r.fairTotal, true)) or nil
                bannerStr = totS and (matS .. "  |  " .. totS) or matS
            end
            setOutputBar(r.displayItemID, r.shortName or e.name or "Enchant", bannerStr, nil, nil, nil, nil, r.spellID, r.displayIcon)

            local howStr
            if e.method == "TRADE_ENCHANT" then
                howStr = "|cff00d4aaTrade Enchanter (\"Will Not Be Traded\") - no prof needed|r"
            elseif e.prof == "Blacksmithing" then
                howStr = "|cff4da3ffBoE Item - Buy on AH, then trade a Blacksmith (\"Will Not Be Traded\" slot) to attach|r"
            else
                howStr = "|cff4da3ffBoE Item - Buy on AH or Craft & Right-Click (no prof needed)|r"
            end
            if r.note and r.note ~= "" then
                howStr = howStr .. "\n|cfff0b90b" .. r.note .. "|r"
            end
            if r.lockedByItemLv and r.equipInfo and r.equipInfo.itemLevel then
                howStr = howStr .. "\n|cffffd100" .. string.format("Requires item level %d+ (equipped item is iLvl %d).", r.minItemLv or e.minItemLv or 1, r.equipInfo.itemLevel) .. "|r"
            end

            local afterEff = r.shortEffect or e.effect or ""
            local curAfterStr
            if r.isEntryActive then
                curAfterStr = "|cff00d4aaAlready active (" .. afterEff .. ")|r"
            elseif r.equipInfo and r.equipInfo.enchantText and r.equipInfo.enchantText ~= "" then
                curAfterStr = "|cff8b949e" .. r.equipInfo.enchantText .. "|r -> |cff00d4aa" .. afterEff .. "|r"
            elseif r.equipInfo and r.equipInfo.isEnchanted then
                curAfterStr = "|cff8b949eExisting Enchant|r -> |cff00d4aa" .. afterEff .. "|r"
            else
                curAfterStr = "|cff8b949eNone|r -> |cff00d4aa" .. afterEff .. "|r"
            end

            local matsCostStr = "--"
            if r.grossMatsCost and r.grossMatsCost > 0 then
                if (r.ownedMatsValue or 0) > 0 then
                    matsCostStr = string.format(
                        "%s • Own %s • Buy %s",
                        ns.FormatMoneyShort(r.grossMatsCost, false),
                        ns.FormatMoneyShort(r.ownedMatsValue or 0, false),
                        ns.FormatMoneyShort(r.buyMissingCost or 0, true)
                    )
                else
                    matsCostStr = string.format(
                        "Buy %s |cff8b949e(Own 0)|r",
                        ns.FormatMoneyShort(r.buyMissingCost or 0, true)
                    )
                end
            end

            local fairStr = "--"
            if e.method == "TRADE_ENCHANT" then
                if r.grossMatsCost and r.grossMatsCost > 0 then
                    fairStr = string.format(
                        "Mats %s + Tip ~%s = |cfff0b90b%s|r",
                        ns.FormatMoneyShort(r.grossMatsCost, false),
                        ns.FormatMoneyShort(r.fairTip or 0, false),
                        ns.FormatMoneyShort(r.fairTotal or 0, true)
                    )
                end
            elseif r.ahPrice and r.grossMatsCost and r.grossMatsCost > 0 then
                local diff = r.ahPrice - r.grossMatsCost
                fairStr = (diff > 0)
                    and ("|cff26a69aCraft Mats save " .. ns.FormatMoneyShort(diff, false) .. " vs AH|r")
                    or ("|cff4da3ffBuy AH saves " .. ns.FormatMoneyShort(-diff, false) .. " vs Mats|r")
            end

            local crafterStr = "--"
            if e.prof then
                if r.crafter then
                    local tradeNote = (e.method == "TRADE_ENCHANT") and " [Same Acct/2-Acct Trade]" or ""
                    crafterStr = r.crafter.ready
                        and string.format("|cff26a69a%s (%s %d/%d Ready)%s|r", r.crafter.char, e.prof, r.crafter.rank, e.reqSkill or 1, tradeNote)
                        or string.format("|cfff0b90b%s (%s %d/%d +%d)|r", r.crafter.char, e.prof, r.crafter.rank, e.reqSkill or 1, r.crafter.gap or 0)
                else
                    crafterStr = "|cff8b949eNo alt logged with " .. e.prof .. "|r"
                end
            end

            pd.pdKvBox:SetHeight(76)
            setKV(1, "Current -> After", curAfterStr)
            setKV(2, "Mats Cost", matsCostStr)
            setKV(3, "Fair Price Guide", fairStr)
            setKV(4, "Alt Crafter", crafterStr)
            setKV(5, nil)
            setDetailNote(howStr)

            if e.prof then
                pd.pdOpenLvlBtn:SetText("Open " .. e.prof)
                pd.pdOpenLvlBtn._profName = e.prof
                pd.pdOpenLvlBtn._profView = "STEPS"
                actBtns[#actBtns + 1] = pd.pdOpenLvlBtn
            end

            if r.matsDetail and #r.matsDetail > 0 then
                pd.pdListHdr:SetText("Reagents Needed (click -> Order Book, 2x -> Chart)")
                pd.sc1:SetText("Material")
                pd.sc2:SetText("Unit")
                pd.sc3:SetText("Owned")
                pd.sc4:SetText("Total")
                pd.pdSubColBar:Show()
                for i = 1, #r.matsDetail do
                    local m = r.matsDetail[i]
                    local mOwn = m.owned or 0
                    subList[#subList + 1] = {
                        itemID = m.itemID,
                        c1 = string.format("%s x%d", m.name or "Mat", m.qty or 1),
                        c2 = (m.unitPrice and m.unitPrice > 0) and ns.FormatMoneyShort(m.unitPrice, false) or "--",
                        c3 = (mOwn >= (m.qty or 1))
                            and ("|cff00d4aaOwn:" .. tostring(mOwn) .. "|r")
                            or ((mOwn > 0) and ("|cfff0b90bOwn:" .. tostring(mOwn) .. "|r") or "|cff8b949eOwn:0|r"),
                        c4 = (m.lineCost and m.lineCost > 0) and ns.FormatMoneyShort(m.lineCost, true) or "--",
                    }
                end
            end
        elseif d.kind == "WRIT" and d.writEval then
            local e = d.writEval
            local w = e.writ or {}
            local cat = w.category or state.eventCat or "WRITS"
            local isSeasonal = (cat == "FISHING" or cat == "WINTER")
            local isCrates = (cat == "CRATES")
            local isPred = (ns.WritsData and ns.WritsData.IsPredictedCategory and ns.WritsData.IsPredictedCategory(cat)) or false
            local isMarket = (state.writCostMode == "MARKET")
            local itemName = (e.itemID and ns.Compat.GetItemName(e.itemID)) or w.shortName or w.name or "Item"
            local closestV = (e.itemID and ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(e.itemID) or nil
            pd.pdTitle:SetText(w.name or "Event Turn-in")
            local predPrefix = isPred and "|cfff0b90b[PREDICTION — unconfirmed on Forever]|r  •  " or ""
            if isCrates then
                pd.pdSub:SetText(string.format("%s (%s • +%d Merchant's Favor • no direct Rep)  •  %s", w.tier or "Crate", e.isCrafted and "Green 2x" or "White Raw", e.favor or 10, w.npc or "Supply Officer"))
            elseif isSeasonal then
                pd.pdSub:SetText(predPrefix .. string.format("%s  •  %s  •  %s", w.tier or "Event", w.npc or "Seasonal Event", w.zone or ""))
            else
                local rewardBit = e.noRep and "Merchant's Favor" or string.format("+%d Rep", e.rep or 75)
                local tixBit = (cat == "DMF" and (e.tickets or 0) > 0) and string.format(" / +%d Tickets", e.tickets) or ""
                pd.pdSub:SetText(predPrefix .. string.format("%s (%s%s)  •  Mode: %s  •  %s", w.tier or "Event", rewardBit, tixBit, isMarket and "Market" or "Net Cash", w.npc or "Quartermaster"))
            end

            if isCrates then
                local outSub = e.writAhPrice and ("Crate " .. ns.FormatMoneyShort(e.writAhPrice, true)) or "No Crate AH"
                if e.copperPerFavor then
                    outSub = outSub .. "  |  " .. ns.FormatMoneyShort(e.copperPerFavor, false) .. "/fav"
                end
                setOutputBar(e.writItemID or e.itemID, w.name or itemName, outSub)
            else
                local modePrice = (e.itemBestCost and e.itemBestCost > 0)
                    and string.format("%s: %s (x%d)", e.bestMethod or "Best", ns.FormatMoneyShort(e.itemBestCost, true), e.reqQty or 1)
                    or "No AH/Craft data"
                setOutputBar(e.itemID, string.format("%s x%d", itemName, e.reqQty or 1), modePrice)
            end

            local scrollStr = (cat == "DMF")
                and string.format("%s%s", w.tier or "DMF", (e.tickets and e.tickets > 0) and ("  •  +" .. tostring(e.tickets) .. " Tickets") or "  •  Deck (to Exalted)")
                or "|cff8b949eNot on AH|r"
            if cat ~= "DMF" then
                if (e.writOwned or 0) > 0 then
                    local ahBit = (e.writAhPrice and e.writAhPrice > 0) and ("  •  AH " .. ns.FormatMoneyShort(e.writAhPrice, true)) or ""
                    local limitBit = (cat == "WRITS" and e.writOwned > 1) and " (1/day limit)" or ""
                    scrollStr = string.format("|cff26a69aOwn %d%s (0c cash)|r%s", e.writOwned, limitBit, ahBit)
                elseif e.writAhPrice and e.writAhPrice > 0 then
                    scrollStr = string.format("Buy AH: %s", ns.FormatMoney(e.writAhPrice, true))
                elseif not e.writItemID then
                    scrollStr = "|cff8b949eDirect Turn-in (no scroll/crate item)|r"
                end
            end

            local cmpParts = {}
            if (e.ownedQty or 0) > 0 then
                cmpParts[#cmpParts + 1] = string.format("|cff26a69aOwn %d/%d|r", e.usedOwned or 0, e.reqQty or 1)
            end
            if e.buyCost then cmpParts[#cmpParts + 1] = "AH " .. ns.FormatMoneyShort(e.buyCost, false) end
            if e.craftCost then
                local profBit = (e.craftSrc and e.craftSrc.prof) and ("(" .. string.sub(e.craftSrc.prof, 1, 4) .. ") ") or ""
                cmpParts[#cmpParts + 1] = "Craft " .. profBit .. ns.FormatMoneyShort(e.craftCost, false)
            end
            if e.vendCost then cmpParts[#cmpParts + 1] = "Vend " .. ns.FormatMoneyShort(e.vendCost, false) end
            local cmpStr = (#cmpParts > 0) and table.concat(cmpParts, " | ")
                or (isPred and "|cfff0b90bNot on AH yet (predicted Classic item)|r" or "--")

            local totParts = {}
            totParts[#totParts + 1] = "Cash: " .. (e.cashCost and ns.FormatMoneyShort(e.cashCost, true) or "--")
            totParts[#totParts + 1] = "Mkt: " .. (e.marketCost and ns.FormatMoneyShort(e.marketCost, true) or "--")
            if (e.ownedSaved or 0) > 0 then
                totParts[#totParts + 1] = "|cff26a69aSaved " .. ns.FormatMoneyShort(e.ownedSaved, false) .. "|r"
            end
            local totStr = table.concat(totParts, "  |  ")

            local cprStr
            if e.noRep then
                cprStr = "N/A (Merchant's Favor only)"
            elseif cat == "DMF" and ((e.cashPerTicket or 0) > 0 or (e.marketPerTicket or 0) > 0) then
                cprStr = string.format(
                    "Tix: %s/tix (Mkt %s)  |  Rep: %s/rep",
                    e.cashPerTicket and ns.FormatMoneyShort(e.cashPerTicket, false) or "--",
                    e.marketPerTicket and ns.FormatMoneyShort(e.marketPerTicket, false) or "--",
                    e.copperPerRep and ns.FormatMoneyShort(e.copperPerRep, false) or "--"
                )
            else
                cprStr = string.format(
                    "Cash: %s/rep  |  Mkt: %s/rep",
                    e.cashPerRep and ns.FormatMoneyShort(e.cashPerRep, false) or "--",
                    e.marketPerRep and ns.FormatMoneyShort(e.marketPerRep, false) or "--"
                )
            end

            local statStr
            if e.completedToday then
                statStr = "|cff8b949eCompleted today (1x/day limit)"
                    .. ((e.writOwned or 0) > 0 and " — sell extra scroll or save for reset|r" or "|r")
            elseif e.shouldSellSwap and e.swapTarget then
                statStr = string.format(
                    "|cfff0b90bSell (+%s) -> Buy %s (%s/rep, avail today) = +%s saved|r",
                    ns.FormatMoneyShort(e.sellProceeds or 0, false),
                    e.swapTarget.writ.shortName or "Cheapest",
                    ns.FormatMoneyShort(e.swapTarget.marketPerRep or 0, false),
                    ns.FormatMoneyShort(e.swapSavings or 0, false)
                )
            elseif e.ready then
                statStr = "|cff26a69aREADY — Ready to turn in|r"
            elseif isSeasonal then
                if (e.ownedQty or 0) == 0 and not e.buyCost and not e.craftCost and not e.vendCost then
                    statStr = "|cfff0b90bPredicted event item — not seen on AH yet|r"
                else
                    statStr = string.format("Own %d/%d  •  Predicted event prep", e.ownedQty or 0, e.reqQty or 1)
                end
            elseif cat == "DMF" then
                local capNote = "Max rep: ~2k Friendly (tickets repeatable)"
                if w.dmfGroup == "Decks" then
                    capNote = "Friendly -> Exalted (350 rep)"
                elseif w.tier == "Tier 1" then
                    capNote = "Rep cap 500 Neutral"
                elseif w.tier == "Tier 2" then
                    capNote = "Rep cap 1,100 Neutral"
                elseif w.tier == "Tier 3" then
                    capNote = "Rep cap 1,700 Neutral"
                elseif w.tier == "Tier 4" then
                    capNote = "Rep cap 2,500 Neutral"
                end
                statStr = string.format("Own %d/%d  •  %s", e.ownedQty or 0, e.reqQty or 1, capNote)
            elseif cat == "CRATES" then
                statStr = string.format("Crate %d  •  Item %d/%d", e.writOwned or 0, e.ownedQty or 0, e.reqQty or 1)
            else
                statStr = string.format("Scroll %d/1  •  Item %d/%d", e.writOwned or 0, e.ownedQty or 0, e.reqQty or 1)
            end

            if isCrates then
                local favStr = string.format("|cff00d4aa+%d Merchant's Favor|r  |cff8b949e(Rep via Writs; 1st crate = +2k rep)|r", e.favor or 10)
                local fillStr = "|cff8b949eLoading crate bundles automatically...|r"
                if e.hasBundles and e.bestBundle then
                    local b = e.bestBundle
                    fillStr = string.format("%s x%d  |cff8b949e(%s)|r", b.name or "Item", b.qty or 1, b.bestCost and ns.FormatMoneyShort(b.bestCost, true) or "--")
                end
                local favEffStr = string.format(
                    "%s  |  Cash: %s/fav  •  Mkt: %s/fav",
                    totStr,
                    e.cashPerFavor and ns.FormatMoneyShort(e.cashPerFavor, false) or "--",
                    e.marketPerFavor and ns.FormatMoneyShort(e.marketPerFavor, false) or "--"
                )
                setKV(1, "Empty Crate (AH)", scrollStr)
                setKV(2, "Reward (Favor)", favStr)
                setKV(3, "Cheapest Fill", fillStr)
                setKV(4, "Total & Cost/Fav", favEffStr)
                setKV(5, "Turn-in NPC", string.format("%s (%s)", w.npc or "Supply Officer", w.zone or ""))
            elseif isSeasonal then
                local noteTxt = (w.note and w.note ~= "") and (" — " .. w.note) or ""
                setKV(1, "Event & Group", (w.tier or "Event") .. noteTxt)
                setKV(2, "Unit (Buy / Craft / Vend)", cmpStr)
                setKV(3, string.format("Total Spend (x%d)", e.reqQty or 1), totStr)
                setKV(4, "Event Window / Hub", (w.zone and w.zone ~= "") and w.zone or (w.npc or "Seasonal"))
                setKV(5, "Status", statStr)
            else
                setKV(1, (cat == "DMF") and "Turn-in & Tier" or "Writ Scroll", scrollStr)
                setKV(2, "Item (Buy vs Craft)", cmpStr)
                setKV(3, "Net Cash / Market", totStr)
                setKV(4, e.noRep and "Reward Type" or ((cat == "DMF") and "Cost / Ticket & Rep" or "Cost / Rep"), cprStr)
                setKV(5, (cat == "DMF") and "Status & Rep Cap" or "Verdict / Status", statStr)
            end

            if e.itemID and e.itemID ~= state.selectedItemID then
                pd.pdOutBtn._itemID = e.itemID
                pd.pdOutBtn:SetText("Chart Item")
                actBtns[#actBtns + 1] = pd.pdOutBtn
            end
            if e.writItemID then
                pd.pdRecBtn._itemID = e.writItemID
                pd.pdRecBtn:SetText(isCrates and "Chart Crate" or "Chart Writ")
                actBtns[#actBtns + 1] = pd.pdRecBtn
            end
            if e.itemID and closestV then
                pd.pdPinBtn._itemID = e.itemID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end
            if e.craftSrc and e.craftSrc.prof and e.craftSrc.prof ~= "Craft" then
                pd.pdOpenLvlBtn:SetText("Open " .. e.craftSrc.prof)
                pd.pdOpenLvlBtn._profName = e.craftSrc.prof
                pd.pdOpenLvlBtn._profView = "PROFIT"
                actBtns[#actBtns + 1] = pd.pdOpenLvlBtn
            end

            if isCrates then
                pd.pdListHdr:SetText(e.hasBundles and "Crate & Fill Bundle Options (cheapest first, click -> Order Book)" or "Empty Crate Markets (loading fill bundles...)")
            else
                pd.pdListHdr:SetText("Writ Scroll & Components (click -> Order Book)")
            end
            pd.sc1:SetText("Component")
            pd.sc2:SetText("AH Unit")
            pd.sc3:SetText("Owned")
            pd.sc4:SetText("Net / Action")
            pd.pdSubColBar:Show()

            if e.writItemID then
                local wAction = "|cff8b949eNo AH|r"
                if e.shouldSellSwap and (e.writSellNet or 0) > 0 then
                    wAction = "|cfff0b90bSell +" .. ns.FormatMoneyShort(e.writSellNet, false) .. "|r"
                elseif (e.writOwned or 0) > 0 then
                    wAction = "|cff26a69a0c (Own)|r"
                elseif e.writAhPrice and e.writAhPrice > 0 then
                    wAction = ns.FormatMoneyShort(e.writAhPrice, true)
                end
                subList[#subList + 1] = {
                    itemID = e.writItemID,
                    c1 = isCrates and "|cffffd100[Empty Crate]|r" or "|cffffd100[Writ Scroll]|r",
                    c2 = e.writAhPrice and ns.FormatMoneyShort(e.writAhPrice, false) or "--",
                    c3 = (e.writOwned and e.writOwned > 0) and ("|cff26a69aOwn:" .. tostring(e.writOwned) .. "|r") or "Own:0",
                    c4 = wAction,
                }
            end
            if isCrates then
                if e.crateBundles and #e.crateBundles > 0 then
                    for bi = 1, #e.crateBundles do
                        local b = e.crateBundles[bi]
                        local bAct = "--"
                        if (b.missingQty or 0) == 0 then
                            bAct = "|cff26a69a0c (Own)|r"
                        elseif b.cashCost and b.cashCost > 0 then
                            bAct = ns.FormatMoneyShort(b.cashCost, true) .. " [" .. (b.bestMethod or "BUY") .. "]"
                        end
                        subList[#subList + 1] = {
                            itemID = b.itemID,
                            c1 = string.format("%s x%d", b.name or "Item", b.qty or 1),
                            c2 = b.buyUnit and ns.FormatMoneyShort(b.buyUnit, false) or "--",
                            c3 = (b.ownedQty and b.ownedQty > 0) and ("|cff00d4aaOwn:" .. tostring(b.ownedQty) .. "|r") or "Own:0",
                            c4 = bAct,
                        }
                    end
                elseif e.writItemID then
                    appendHousePriceSubRows(subList, e.writItemID)
                end
            elseif e.itemID then
                local iAction = "--"
                if (e.missingQty or 0) == 0 then
                    if e.shouldSellSwap and (e.sellProceeds or 0) > (e.writSellNet or 0) then
                        iAction = "|cfff0b90bSell +" .. ns.FormatMoneyShort((e.sellProceeds or 0) - (e.writSellNet or 0), false) .. "|r"
                    else
                        iAction = "|cff26a69a0c (Own)|r"
                    end
                elseif e.itemCashCost and e.itemCashCost > 0 then
                    iAction = ns.FormatMoneyShort(e.itemCashCost, true) .. " [" .. (e.bestMethod or "BUY") .. "]"
                end
                subList[#subList + 1] = {
                    itemID = e.itemID,
                    c1 = string.format("%s x%d", itemName, e.reqQty or 1),
                    c2 = e.buyUnit and ns.FormatMoneyShort(e.buyUnit, false) or "--",
                    c3 = (e.ownedQty and e.ownedQty > 0) and ("|cff00d4aaOwn:" .. tostring(e.ownedQty) .. "|r") or "Own:0",
                    c4 = iAction,
                }
            end
            if e.craftSrc and e.craftSrc.matsDetail and #e.craftSrc.matsDetail > 0 then
                local mult = e.craftSrc._preScaledForReq and 1 or math.max(1, math.ceil((e.reqQty or 1) / math.max(1, e.craftSrc.yield or 1)))
                for i = 1, #e.craftSrc.matsDetail do
                    local m = e.craftSrc.matsDetail[i]
                    local mOwn = (m.itemID and ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(m.itemID) or 0
                    subList[#subList + 1] = {
                        itemID = m.itemID,
                        c1 = string.format("  -> %s x%d", m.name or "Mat", (m.qty or 1) * mult),
                        c2 = (m.unitPrice and m.unitPrice > 0) and ns.FormatMoneyShort(m.unitPrice, false) or "--",
                        c3 = (mOwn > 0) and ("|cff00d4aaOwn:" .. tostring(mOwn) .. "|r") or "Own:0",
                        c4 = (m.lineCost and m.lineCost > 0) and ns.FormatMoneyShort(m.lineCost * mult, true) or "--",
                    }
                end
            elseif #subList == 0 then
                appendHousePriceSubRows(subList, e.itemID)
            end
        elseif d.kind == "HOLDING" and d.holding then
            local h = d.holding
            local q = ns.DB.GetQuote(h.itemID, house)
            local cb = (ns.Ledger and ns.Ledger.GetCostBasis) and ns.Ledger.GetCostBasis(h.itemID) or nil
            local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(h.itemID) or nil
            pd.pdTitle:SetText(h.name or "Item")
            pd.pdSub:SetText(string.format("Inventory Holding  •  Total x%d", h.qty or 0))
            setOutputBar(h.itemID, h.name or "Item", (q and q.p and q.p > 0) and ("AH " .. ns.FormatMoneyShort(q.p, true) .. "/ea") or "No AH Quote")

            local bindStr = h.isAllBound and "|cff8b949eAll Soulbound (Vendor only)|r"
                or (h.isPartBound and string.format("|cfff0b90b%d Bound / %d Free|r", h.boundQty or 0, h.freeQty or 0) or "|cff26a69aTradeable|r")
            setKV(1, "Binding Status", bindStr)
            setKV(2, "AH Value (Free)", (h.freeAhVal or h.ahVal or 0) > 0 and ns.FormatMoney(h.freeAhVal or h.ahVal or 0, true) or "--")
            local deInfo = (ns.Pricing and ns.Pricing.ComputeDisenchantValue) and ns.Pricing.ComputeDisenchantValue(h.itemID, house) or nil
            if deInfo and deInfo.value and deInfo.value > 0 then
                local vTxt = (h.vendorVal or 0) > 0 and ns.FormatMoney(h.vendorVal, true) or "--"
                setKV(3, "NPC Vendor / DE", string.format("%s  |  DE: |cffbd8aff%s/ea|r", vTxt, ns.FormatMoneyShort(deInfo.value, false)))
            else
                setKV(3, "NPC Vendor Value", (h.vendorVal or 0) > 0 and ns.FormatMoney(h.vendorVal, true) or "--")
            end
            setKV(4, "Avg Cost Basis", (cb and cb.avg and cb.avg > 0) and (ns.FormatMoney(cb.avg, true) .. "/ea") or "--")
            local pnlDetail = "--"
            if h.unrealized and h.unrealized ~= 0 then
                local pCol = (h.unrealized >= 0) and "|cff26a69a" or "|cffff5c5c"
                pnlDetail = pCol .. ns.FormatMoney(math.abs(h.unrealized), false) .. "|r"
            end
            setKV(5, "Unrealized P&L", pnlDetail)

            if closestV then
                pd.pdPinBtn._itemID = h.itemID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end
            if not h.isAllBound then
                pd.pdSetCostBtn._itemID = h.itemID
                pd.pdSetCostBtn._itemName = h.name
                pd.pdSetCostBtn._curAvg = (cb and cb.avg) or 0
                actBtns[#actBtns + 1] = pd.pdSetCostBtn
            end

            pd.pdListHdr:SetText("Character Locations & Containers")
            pd.sc1:SetText("Character")
            pd.sc2:SetText("Bags/Bank")
            pd.sc3:SetText("Mail/AH")
            pd.sc4:SetText("Total")
            pd.pdSubColBar:Show()
            local _, breakdown = ns.Inventory.GetItemHoldings(h.itemID)
            for i = 1, #(breakdown or {}) do
                local br = breakdown[i]
                local cName = ns.GetCharDisplayName and ns.GetCharDisplayName(br.char) or (br.char or "")
                subList[#subList + 1] = {
                    itemID = h.itemID,
                    c1 = cName,
                    c2 = string.format("%d / %d", br.bags or 0, br.bank or 0),
                    c3 = string.format("%d / %d", br.mail or 0, br.ah or 0),
                    c4 = "x" .. tostring(br.total or 0),
                }
            end
        elseif d.kind == "TRADE" and d.trade then
            local t = d.trade
            pd.pdTitle:SetText(t.name or "Trade")
            if t.side == "PEND" then
                local etaTxt = (t.etaSec and t.etaSec > 0) and ("Arrives in ~" .. ns.FormatAge(t.etaSec)) or "Arriving shortly"
                pd.pdSub:SetText(string.format("INCOMING SALE x%d  •  %s  •  %s", t.qty or 1, t.house or "?", etaTxt))
                local unitP = ((t.total or 0) > 0 and (t.qty or 1) > 0) and math.floor(t.total / math.max(1, t.qty or 1)) or 0
                setOutputBar(t.itemID, t.name or "Item", unitP > 0 and (ns.FormatMoneyShort(unitP, true) .. "/ea") or "--")
                setKV(1, "Side & Quantity", string.format("|cfff0b90bINCOMING|r x%d", t.qty or 1))
                local grossBit = (t.gross and t.gross > 0 and t.gross ~= t.total) and (" (Gross " .. ns.FormatMoneyShort(t.gross, false) .. ")") or ""
                setKV(2, "Est. Net Payout", ns.FormatMoney(t.total or 0, true) .. grossBit)
                setKV(3, "Arrives In", (t.etaSec and t.etaSec > 0) and ns.FormatAge(t.etaSec) or "Ready / Open Mail")
                setKV(4, "House / Character", string.format("%s  •  %s", ns.HOUSE_NAME[t.house] or (t.house or "?"), t.char or "?"))
                setKV(5, "Recorded", ns.FormatAge(ns.GetNow() - (t.ts or 0)) .. " ago")
            else
                pd.pdSub:SetText(string.format("%s x%d  •  %s  •  %s", t.side or "TRADE", t.qty or 1, t.house or "?", ns.FormatAge(ns.GetNow() - (t.ts or 0))))
                local unitP = ((t.total or 0) > 0 and (t.qty or 1) > 0) and math.floor(t.total / math.max(1, t.qty or 1)) or 0
                setOutputBar(t.itemID, t.name or "Item", unitP > 0 and (ns.FormatMoneyShort(unitP, true) .. "/ea") or "--")

                local sideCol = (t.side == "BUY") and "|cff4da3ffBUY|r" or "|cff26a69aSELL|r"
                setKV(1, "Side & Quantity", string.format("%s x%d", sideCol, t.qty or 1))
                setKV(2, "Total Gold", ns.FormatMoney(t.total or 0, true))
                local realProfit = "--"
                if t.profit and t.profit ~= 0 then
                    local pCol = (t.profit >= 0) and "|cff26a69a" or "|cffff5c5c"
                    realProfit = pCol .. ns.FormatMoney(math.abs(t.profit), false) .. "|r"
                end
                setKV(3, "Realized Profit", realProfit)
                setKV(4, "House / Character", string.format("%s  •  %s", ns.HOUSE_NAME[t.house] or (t.house or "?"), t.char or "?"))
                setKV(5, "Recorded", ns.FormatAge(ns.GetNow() - (t.ts or 0)) .. " ago")
            end

            pd.pdListHdr:SetText("Current Market Prices & Vendor")
            pd.sc1:SetText("Market")
            pd.sc2:SetText("Price")
            pd.sc3:SetText("Age")
            pd.sc4:SetText("Avail / Loc")
            pd.pdSubColBar:Show()
            appendHousePriceSubRows(subList, t.itemID)
        elseif d.kind == "SEARCH" and d.itemID then
            local itemID = d.itemID
            local itemName = d.name or ns.Compat.GetItemName(itemID)
            local q = ns.DB.GetQuote(itemID, house) or ns.DB.GetQuote(itemID, "BW") or ns.DB.GetQuote(itemID, "H") or ns.DB.GetQuote(itemID, "A")
            local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(itemID, house) or nil
            local vInfo = (ns.VendorItems and ns.VendorItems.GetVendorInfo) and ns.VendorItems.GetVendorInfo(nil, itemID) or nil
            local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(itemID) or nil
            local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(itemID) or 0
            local meta = ns.DemandCatalog and ns.DemandCatalog.GetItemMeta(itemID) or nil

            pd.pdTitle:SetText(itemName)
            pd.pdSub:SetText((meta and ((meta.sub or meta.cat or "") .. (meta.quest and (" • " .. meta.quest) or ""))) or "Market Lookup")
            setOutputBar(itemID, itemName, (q and q.p and q.p > 0) and ("AH " .. ns.FormatMoneyShort(q.p, true)) or "No Quote")

            local ahStr = (q and q.p) and string.format("%s (%s • %d avail)", ns.FormatMoneyShort(q.p, true), (q.m and q.m > 0) and ("7d " .. ns.FormatMoneyShort(q.m, false)) or "no 7d", q.q or 0) or "--"
            local cStr = "--"
            if craftSrc then
                local who = craftSrc.crafter and (craftSrc.crafter.ready and (" • " .. craftSrc.crafter.char .. " Ready") or (" • " .. craftSrc.crafter.char)) or ""
                cStr = string.format("%s (%s%s)", craftSrc.craftCost and ns.FormatMoneyShort(craftSrc.craftCost, true) or "?", craftSrc.prof or "Craft", who)
            end
            local vStr = "--"
            if closestV then
                local vp = (vInfo and vInfo.price and vInfo.price > 0) and (ns.FormatMoneyShort(vInfo.price, false) .. " • ") or ""
                vStr = string.format("%s%s (%s)", vp, closestV.npcName, closestV.zoneName)
            elseif vInfo and vInfo.price and vInfo.price > 0 then
                vStr = ns.FormatMoney(vInfo.price, true)
            end

            local deInfo = (ns.Pricing and ns.Pricing.ComputeDisenchantValue) and ns.Pricing.ComputeDisenchantValue(itemID, house) or nil
            local kv5Label = "Demand / Usage"
            local kv5Val = (meta and (meta.sub or meta.cat)) or "--"
            if deInfo and deInfo.value and deInfo.value > 0 then
                if not meta then
                    local deParts = {}
                    for i = 1, math.min(2, #(deInfo.outcomes or {})) do
                        local o = deInfo.outcomes[i]
                        local pctTxt = (o.prob < 0.01) and string.format("%.1f%%", o.prob * 100) or string.format("%.0f%%", o.prob * 100)
                        deParts[#deParts + 1] = string.format("%s %s", pctTxt, o.name)
                    end
                    kv5Label = "Disenchant Value"
                    kv5Val = string.format("|cffbd8aff%s|r%s", ns.FormatMoney(deInfo.value, true), (#deParts > 0) and ("  (" .. table.concat(deParts, ", ") .. ")") or "")
                else
                    local deBit = "DE: |cffbd8aff" .. ns.FormatMoneyShort(deInfo.value, false) .. "|r"
                    vStr = (vStr == "--") and deBit or (vStr .. "  |  " .. deBit)
                end
            end

            setKV(1, "Active AH & Med", ahStr)
            setKV(2, "Craftable Source", cStr)
            setKV(3, (meta and deInfo and deInfo.value and deInfo.value > 0) and "Vendor / DE" or "Vendor / NPC", vStr)
            setKV(4, "Account Owned", (owned > 0) and ("|cff00d4aa" .. tostring(owned) .. " on account|r") or "0")
            setKV(5, kv5Label, kv5Val)

            if closestV then
                pd.pdPinBtn._itemID = itemID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end
            if craftSrc and craftSrc.prof and craftSrc.prof ~= "Craft" then
                pd.pdOpenLvlBtn:SetText("Open " .. craftSrc.prof)
                pd.pdOpenLvlBtn._profName = craftSrc.prof
                pd.pdOpenLvlBtn._profView = "PROFIT"
                actBtns[#actBtns + 1] = pd.pdOpenLvlBtn
            end

            pd.sc1:SetText("Market")
            pd.sc2:SetText("Price")
            pd.sc3:SetText("Age")
            pd.sc4:SetText("Avail / Loc")
            pd.pdSubColBar:Show()
            appendHousePriceSubRows(subList, itemID)
            pd.pdListHdr:SetText("Cross-AH Prices & Vendor (click -> Order Book)")
            if craftSrc and craftSrc.matsDetail and #craftSrc.matsDetail > 0 then
                local built = buildCraftReagentRows(craftSrc.matsDetail, true)
                if built then
                    sec2Title = "Craft Reagents"
                    sec2Cols = built.cols
                    sec2List = built.rows
                end
            end
        elseif d.kind == "MYQUEST" and d.entry then
            local e = d.entry
            local q = d.q
            local vInfo = d.vInfo
            local craftSrc = d.craftSrc
            local depGraph = d.depGraph
            local rem = d.remaining or math.max(0, (e.need or 1) - (e.have or 0))
            local closestV = (e.itemID and ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(e.itemID) or nil

            pd.pdTitle:SetText(e.name or "Quest Objective")
            local lvTxt = (e.questLevel and e.questLevel > 0) and ("Lv " .. tostring(e.questLevel)) or "Quest"
            pd.pdSub:SetText(string.format("%s  •  %s", e.questTitle or "Active Quest", lvTxt))

            local unitStr = "Sub-Quest / Drop"
            if vInfo and vInfo.price and vInfo.price > 0 and (not q or not q.p or vInfo.price <= q.p) then
                unitStr = "Vendor " .. ns.FormatMoneyShort(vInfo.price, true) .. "/ea"
            elseif craftSrc and craftSrc.craftCost and craftSrc.craftCost > 0 then
                unitStr = string.format("Craft %s/ea | AH %s", ns.FormatMoneyShort(craftSrc.craftCost, false), (q and q.p) and ns.FormatMoneyShort(q.p, true) or "--")
            elseif q and q.p and q.p > 0 then
                unitStr = "AH " .. ns.FormatMoneyShort(q.p, true) .. "/ea"
            elseif d.combineEst and d.combineEst > 0 then
                unitStr = "Inputs ~" .. ns.FormatMoneyShort(d.combineEst, true)
            end
            setOutputBar(e.itemID, string.format("%s (%d/%d)", e.name or "Item", e.have or 0, e.need or 1), unitStr)

            local wayStr = "Farm / Drop"
            local optParts = {}
            if rem > 0 then
                if vInfo and vInfo.price and vInfo.price > 0 then
                    optParts[#optParts + 1] = "Vend " .. ns.FormatMoneyShort(vInfo.price * rem, false)
                end
                if craftSrc and craftSrc.craftCost and craftSrc.craftCost > 0 then
                    optParts[#optParts + 1] = string.format("Craft(%s) %s", craftSrc.prof or "Craft", ns.FormatMoneyShort(craftSrc.craftCost * rem, false))
                end
                if q and q.p and q.p > 0 then
                    optParts[#optParts + 1] = "AH " .. ns.FormatMoneyShort(q.p * rem, false)
                end
            end
            if #optParts > 0 then
                wayStr = table.concat(optParts, "  |  ")
            elseif depGraph and (depGraph.kind == "SUBQUEST" or depGraph.kind == "SOURCE") then
                wayStr = string.format("|cffc89bffVia %s (%d items)|r", depGraph.label or "Sub-Quest", #(depGraph.nodes or {}))
            end

            local whoNpc = "--"
            if craftSrc then
                if craftSrc.crafter then
                    whoNpc = craftSrc.crafter.ready
                        and string.format("|cff26a69a%s (%s %d/%d Ready)|r", craftSrc.crafter.char, craftSrc.prof or "", craftSrc.crafter.rank, craftSrc.reqSkill or 1)
                        or string.format("|cfff0b90b%s (%s %d/%d +%d)|r", craftSrc.crafter.char, craftSrc.prof or "", craftSrc.crafter.rank, craftSrc.reqSkill or 1, craftSrc.crafter.gap or 0)
                else
                    whoNpc = string.format("%s %d (No alt logged)", craftSrc.prof or "Craft", craftSrc.reqSkill or 1)
                end
            elseif closestV then
                local distStr = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(closestV.yards, closestV.sameContinent)) or ""
                whoNpc = string.format("%s (%s%s)", closestV.npcName, closestV.zoneName, distStr ~= "" and (", " .. distStr) or "")
            elseif depGraph and depGraph.subQuestID then
                whoNpc = "Quest #" .. tostring(depGraph.subQuestID)
            end

            setKV(1, "Quest & Level", string.format("%s (%s)", e.questTitle or "Quest", lvTxt))
            setKV(2, "Need & Account", string.format("%d/%d (need %d)  •  Owned: %d", e.have or 0, e.need or 1, rem, d.owned or 0))
            setKV(3, (rem > 1) and ("How to Get (x" .. rem .. ")") or "How to Get", wayStr)
            setKV(4, "Crafter / Source", whoNpc)
            setKV(5, nil)

            if e.itemID and closestV then
                pd.pdPinBtn._itemID = e.itemID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end
            if craftSrc and craftSrc.prof and craftSrc.prof ~= "Craft" then
                pd.pdOpenLvlBtn:SetText("Open " .. craftSrc.prof)
                pd.pdOpenLvlBtn._profName = craftSrc.prof
                pd.pdOpenLvlBtn._profView = "PROFIT"
                actBtns[#actBtns + 1] = pd.pdOpenLvlBtn
            end

            pd.sc1:SetText("Market")
            pd.sc2:SetText("Price")
            pd.sc3:SetText("Age")
            pd.sc4:SetText("Avail / Loc")
            pd.pdSubColBar:Show()
            appendHousePriceSubRows(subList, e.itemID)
            pd.pdListHdr:SetText("Cross-AH Prices & Vendor (click -> Order Book)")
            if depGraph and (depGraph.kind == "SUBQUEST" or depGraph.kind == "SOURCE") and depGraph.nodes and #depGraph.nodes > 0 then
                sec2Title = "Components (" .. (depGraph.label or "Inputs") .. ")"
                sec2Cols = { "Component", "Price", "Owned", "Qty / Src" }
                for i = 1, #depGraph.nodes do
                    local nd = depGraph.nodes[i]
                    local pTxt = nd.ahPrice and ns.FormatMoneyShort(nd.ahPrice, true) or (nd.vendPrice and ("V:" .. ns.FormatMoneyShort(nd.vendPrice, false)) or "--")
                    local oTxt = (nd.owned and nd.owned > 0) and ("|cff00d4aaOwn:" .. tostring(nd.owned) .. "|r") or "Own:0"
                    local srcHouseTag = (nd.ahHouse and formatHouseTag) and formatHouseTag(nd.ahHouse) or ""
                    local qTxt = nd.qty and ("Need x" .. tostring(nd.qty) .. " • AH" .. srcHouseTag)
                        or (nd.ahPrice and ("AH" .. srcHouseTag) or (nd.vendPrice and "Vendor" or "Drop / Quest"))
                    sec2List[#sec2List + 1] = {
                        itemID = nd.itemID,
                        c1 = nd.name or ("Item #" .. tostring(nd.itemID)),
                        c2 = pTxt,
                        c3 = oTxt,
                        c4 = qTxt,
                    }
                end
            elseif depGraph and depGraph.kind == "CRAFT" and depGraph.nodes and #depGraph.nodes > 0 then
                sec2Title = "Craft Reagents & Sub-Mats"
                sec2Cols = { "Reagent", "Unit", "Owned", "Cost / Src" }
                for i = 1, #depGraph.nodes do
                    local nd = depGraph.nodes[i]
                    local prefix = (nd.depth == 2) and "  -> " or ""
                    local qtyMult = (rem > 0) and rem or 1
                    sec2List[#sec2List + 1] = {
                        itemID = nd.itemID,
                        c1 = string.format("%s%s x%d", prefix, nd.name or "Mat", (nd.qty or 1) * qtyMult),
                        c2 = (nd.unitPrice and nd.unitPrice > 0) and ns.FormatMoneyShort(nd.unitPrice, false) or "--",
                        c3 = (nd.owned and nd.owned > 0) and ("|cff00d4aaOwn:" .. tostring(nd.owned) .. "|r") or "Own:0",
                        c4 = (nd.lineCost and nd.lineCost > 0) and (ns.FormatMoneyShort(nd.lineCost * qtyMult, true) .. " [" .. (nd.srcTag or "AH") .. "]") or (nd.srcTag or "--"),
                    }
                end
            end
        elseif d.kind == "RAIDDAY" then
            pd.pdTitle:SetText((d.cat or "Consumables") .. " — Raid Night Effect")
            pd.pdSub:SetText(string.format("Best Buy: %s  •  Peak Sell: %s  •  Swing: %.1f%%", d.buyDayName or "?", d.sellDayName or "?", d.swing or 0))
            setOutputBar(nil)

            setKV(1, "Recommended Buy Day", string.format("|cff26a69a%s|r (%+.1f%% vs avg)", d.buyDayName or "?", d.buyPct or 0))
            setKV(2, "Recommended Sell Day", string.format("|cffffd100%s|r (%+.1f%% vs avg)", d.sellDayName or "?", d.sellPct or 0))
            setKV(3, "Market 7d Gold Flow", (d.goldFlow7d and d.goldFlow7d > 0) and ns.FormatMoney(d.goldFlow7d, true) or "--")
            setKV(4, "Active Listed Value", (d.listedValue and d.listedValue > 0) and string.format("%s  (%d shocks)", ns.FormatMoney(d.listedValue, true), d.shockCount or 0) or "--")
            setKV(5, "Est. 7d Units Sold", (d.unitsSold7d and d.unitsSold7d > 0) and tostring(d.unitsSold7d) or "--")

            pd.pdListHdr:SetText("Day-of-Week Price Deviation (vs Rolling Baseline)")
            pd.sc1:SetText("Day")
            pd.sc2:SetText("vs Avg")
            pd.sc3:SetText("Role")
            pd.sc4:SetText("Action")
            pd.pdSubColBar:Show()

            local dayNames = d.dayNames or { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
            local days = d.days or {}
            for w = 1, 7 do
                local v = days[w] or 0
                local isBuy = (w == d.buyIdx)
                local isSell = (w == d.sellIdx)
                local isToday = (w == d.todayIdx)
                local vCol = (v >= 5) and "|cff26a69a" or ((v <= -5) and "|cffff5c5c" or "|cffcfd6e3")
                local roleTxt = isToday and "|cffffd100Today|r" or "|cff8b949e--|r"
                local actTxt = "|cff8b949eHold|r"
                if isBuy then
                    actTxt = "|cff26a69aBUY|r"
                elseif isSell then
                    actTxt = "|cffffd100SELL|r"
                end
                subList[#subList + 1] = {
                    c1 = dayNames[w] or ("Day " .. w),
                    c2 = string.format("%s%+.1f%%|r", vCol, v),
                    c3 = roleTxt,
                    c4 = actTxt,
                }
            end
        elseif d.kind == "SHOP" and d.entry then
            local r = d.entry
            pd.pdTitle:SetText(r.name or ("Item #" .. tostring(r.itemID)))
            pd.pdSub:SetText(string.format("%s  •  Need %d/%d (Owned: %d)", d.listName or "Unfiltered", r.need or 0, r.qty or 1, r.owned or 0))

            local unitStr = (r.bestUnitPrice and r.bestUnitPrice > 0)
                and string.format("%s (%s/ea)", r.bestSource or "Best", ns.FormatMoneyShort(r.bestUnitPrice, false))
                or "No price"
            setOutputBar(r.itemID, r.name, unitStr, r.ahHouse or house, r.link, r.suffix or 0, 0)

            local bestSrcStr = "--"
            if r.bestUnitPrice and r.bestUnitPrice > 0 then
                bestSrcStr = string.format("%s @ %s/ea", r.bestSource or "AH", ns.FormatMoneyShort(r.bestUnitPrice, true))
                if r.craftPrice and r.craftPrice > 0 then
                    bestSrcStr = bestSrcStr .. string.format("  |  Craft %s", ns.FormatMoneyShort(r.craftPrice, false))
                end
            elseif r.craftPrice and r.craftPrice > 0 then
                bestSrcStr = "Craft " .. ns.FormatMoneyShort(r.craftPrice, true)
            end

            local estStr = "--"
            if r.need == 0 then
                estStr = "|cff26a69aCompleted (Have " .. tostring(r.owned or 0) .. "/" .. tostring(r.qty or 1) .. ")|r"
            elseif r.bestUnitPrice and r.bestUnitPrice > 0 then
                estStr = string.format("Remain: %s  (Full x%d: %s)", ns.FormatMoneyShort(r.remainTotal or 0, true), r.qty or 1, ns.FormatMoneyShort(r.estTotal or 0, false))
            end

            local maxStr = "|cff8b949eAny price (click Max to set)|r"
            if r.maxPrice and r.maxPrice > 0 then
                local statusBit = r.underMax and "|cff26a69aAt/Below Limit|r" or (r.overMax and "|cffff5c5cAbove Limit|r" or "|cff8b949eNo live price|r")
                maxStr = ns.FormatMoneyShort(r.maxPrice, true) .. "  •  " .. statusBit
            end

            local vendStr = "--"
            if r.closestVendor then
                local v = r.closestVendor
                local dStr = (ns.VendorItems and ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(v.yards, v.sameContinent)) or ""
                local vp = (r.vendPrice and r.vendPrice > 0) and (ns.FormatMoneyShort(r.vendPrice, true) .. " • ") or ""
                vendStr = string.format("%s%s (%s %.1f, %.1f%s)", vp, v.npcName, v.zoneName, v.x, v.y, dStr ~= "" and (" • " .. dStr) or "")
            elseif r.vendPrice and r.vendPrice > 0 then
                vendStr = ns.FormatMoneyShort(r.vendPrice, true) .. " (Vendor)"
            elseif r.craftSrc then
                local c = r.craftSrc
                vendStr = string.format("%s%s", c.prof or "Craft", c.crafter and (" (" .. c.crafter.char .. ")") or "")
            end

            setKV(1, "List & Quantity", string.format("%s  •  Want x%d (Own %d, Need %d)", d.listName or "Unfiltered", r.qty or 1, r.owned or 0, r.need or 0))
            setKV(2, "Best Price", bestSrcStr)
            setKV(3, "Est. Spend", estStr)
            setKV(4, "Max Buy Limit", maxStr)
            setKV(5, "Closest Vendor / Craft", vendStr)

            pd.pdShopMoveBtn._listId = d.listId
            pd.pdShopMoveBtn._itemID = r.itemID
            pd.pdShopMoveBtn._itemName = r.name
            pd.pdShopMoveBtn._itemLink = r.link
            pd.pdShopMoveBtn._itemSuffix = r.suffix or 0
            actBtns[#actBtns + 1] = pd.pdShopMoveBtn

            pd.pdShopQtyBtn._listId = d.listId
            pd.pdShopQtyBtn._itemID = r.itemID
            pd.pdShopQtyBtn._itemName = r.name
            pd.pdShopQtyBtn._curQty = r.qty or 1
            actBtns[#actBtns + 1] = pd.pdShopQtyBtn

            pd.pdShopMaxBtn._listId = d.listId
            pd.pdShopMaxBtn._itemID = r.itemID
            pd.pdShopMaxBtn._itemName = r.name
            pd.pdShopMaxBtn._curMax = r.maxPrice or 0
            actBtns[#actBtns + 1] = pd.pdShopMaxBtn

            if r.closestVendor then
                pd.pdPinBtn._itemID = r.itemID
                actBtns[#actBtns + 1] = pd.pdPinBtn
            end

            pd.pdShopRemBtn._listId = d.listId
            pd.pdShopRemBtn._itemID = r.itemID
            actBtns[#actBtns + 1] = pd.pdShopRemBtn

            pd.sc1:SetText("Market")
            pd.sc2:SetText("Price")
            pd.sc3:SetText("Age")
            pd.sc4:SetText("Avail / Loc")
            pd.pdSubColBar:Show()
            appendHousePriceSubRows(subList, r.itemID, r.suffix or 0)
            pd.pdListHdr:SetText("Cross-AH Prices & Vendor (click -> Order Book)")
            if r.craftSrc and r.craftSrc.matsDetail and #r.craftSrc.matsDetail > 0 then
                local built = buildCraftReagentRows(r.craftSrc.matsDetail, true)
                if built then
                    sec2Title = "Craft Reagents"
                    sec2Cols = built.cols
                    sec2List = built.rows
                end
            end
        end

        local isTradeEnch = (d.kind == "ENCHANT" and not (d.enchant and d.enchant.entry and d.enchant.entry.itemID))
        if d.kind ~= "SHOP" and not isTradeEnch and state.selectedItemID and state.selectedItemID > 0 and ns.Shopping then
            pd.pdShopAddBtn._itemID = state.selectedItemID
            pd.pdShopAddBtn._itemName = state.selectedItemName or ((ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(state.selectedItemID)) or nil)
            pd.pdShopAddBtn._itemLink = state.selectedItemLink or (d.entry and d.entry.link) or d.link
            pd.pdShopAddBtn._itemSuffix = state.selectedItemSuffix or 0
            pd.pdShopAddBtn._qty = extractDetailItemQty(d)
            local inAny = ns.Shopping.IsInAnyList and ns.Shopping.IsInAnyList(state.selectedItemID)
            pd.pdShopAddBtn:SetText(inAny and "In List" or "+ List")
            pd.pdShopAddBtn:SetActive(inAny == true, C.gold)
            actBtns[#actBtns + 1] = pd.pdShopAddBtn
        end

        local dMats, dMatsLabel, dMatsBtnText = extractDetailMats(d, house)
        if dMats and #dMats > 0 then
            pd.pdShopMatsBtn:SetText(dMatsBtnText or "+ Mats")
            pd.pdShopMatsBtn._mats = dMats
            pd.pdShopMatsBtn._matsLabel = dMatsLabel
            actBtns[#actBtns + 1] = pd.pdShopMatsBtn
        end

        if viewChartBtn then
            viewChartBtn:SetShown(state.selectedItemID ~= nil and not isTradeEnch)
        end
        layoutActionBtns(actBtns)
        local function populateSubRow(sr, rowD, isEven)
            sr._data = rowD
            sr._isEven = isEven
            local hasSubIcon = false
            if sr.icon then
                if rowD.isHeader then
                    sr.icon:Hide()
                else
                    local tex = rowD.customIcon or ((rowD.itemID and ns.Compat and ns.Compat.GetItemIcon) and ns.Compat.GetItemIcon(rowD.itemID) or nil)
                    if tex then
                        sr.icon:SetTexture(tex)
                        sr.icon:Show()
                        hasSubIcon = true
                    else
                        sr.icon:Hide()
                    end
                end
            end
            sr.c1:ClearAllPoints()
            sr.c1:SetPoint("LEFT", sr, "LEFT", hasSubIcon and 22 or 6, 0)
            sr.c1:SetWidth(hasSubIcon and 122 or 138)
            sr.c1:SetText(rowD.c1 or "")
            sr.c2:SetText(rowD.c2 or "")
            sr.c3:SetText(rowD.c3 or "")
            sr.c4:SetText(rowD.c4 or "")
            sr:Paint((not rowD.isHeader) and state.selectedSubItemID ~= nil and rowD.itemID == state.selectedSubItemID)
            sr:Show()
        end

        local sec1Count = math.min(#subList, PD_SUB_ROWS)
        for s = 1, sec1Count do
            local sr = pd.pdSubRows[s]
            sr:ClearAllPoints()
            sr:SetPoint("TOPLEFT", pd.pdSubColBar, "BOTTOMLEFT", 0, -2 - (s - 1) * 20)
            sr:SetPoint("TOPRIGHT", pd.pdSubColBar, "BOTTOMRIGHT", 0, -2 - (s - 1) * 20)
            populateSubRow(sr, subList[s], (s % 2 == 0))
        end

        local sec2Shown = 0
        if #sec2List > 0 and sec1Count < PD_SUB_ROWS then
            local anchorObj = (sec1Count > 0) and pd.pdSubRows[sec1Count] or pd.pdSubColBar
            pd.pdSec2Div:ClearAllPoints()
            pd.pdSec2Div:SetPoint("TOPLEFT", anchorObj, "BOTTOMLEFT", 2, -8)
            pd.pdSec2Div:SetPoint("TOPRIGHT", anchorObj, "BOTTOMRIGHT", -2, -8)
            pd.pdSec2Div:Show()

            pd.pdSec2Hdr:ClearAllPoints()
            pd.pdSec2Hdr:SetPoint("TOPLEFT", anchorObj, "BOTTOMLEFT", 2, -15)
            pd.pdSec2Hdr:SetPoint("TOPRIGHT", anchorObj, "BOTTOMRIGHT", -2, -15)
            pd.pdSec2Hdr:SetText(sec2Title or "Details")
            pd.pdSec2Hdr:Show()

            local cols = sec2Cols or { "Item", "Unit", "Owned", "Cost" }
            pd.s2c1:SetText(cols[1] or "")
            pd.s2c2:SetText(cols[2] or "")
            pd.s2c3:SetText(cols[3] or "")
            pd.s2c4:SetText(cols[4] or "")
            pd.pdSec2ColBar:Show()

            sec2Shown = math.min(#sec2List, PD_SUB_ROWS - sec1Count)
            for j = 1, sec2Shown do
                local sr = pd.pdSubRows[sec1Count + j]
                sr:ClearAllPoints()
                sr:SetPoint("TOPLEFT", pd.pdSec2ColBar, "BOTTOMLEFT", 0, -2 - (j - 1) * 20)
                sr:SetPoint("TOPRIGHT", pd.pdSec2ColBar, "BOTTOMRIGHT", 0, -2 - (j - 1) * 20)
                populateSubRow(sr, sec2List[j], (j % 2 == 0))
            end
        else
            pd.pdSec2Div:Hide()
            pd.pdSec2Hdr:Hide()
            pd.pdSec2ColBar:Hide()
        end

        for s = sec1Count + sec2Shown + 1, PD_SUB_ROWS do
            local sr = pd.pdSubRows[s]
            sr._data = nil
            if sr.icon then
                sr.icon:Hide()
            end
            sr:Hide()
        end
    end

    local function relayoutPanes()
        if not frame or not ui.leftPane then
            return
        end
        local fw = frame:GetWidth() or 1040
        local targetLeft = math.floor(math.max(415, math.min(580, fw * 0.43)))
        ui.leftPane:SetWidth(targetLeft)
        applyColumnLayout(getTabDef(state.tab))
        renderRows()
        if pd.pdNoteBox and pd.pdNoteBox:IsShown() and pd.pdNoteLbl then
            pd.pdNoteBox:SetHeight(math.max(20, math.ceil((pd.pdNoteLbl:GetStringHeight() or 14) + 10)))
        end
        if chart then
            chart:Refresh()
        end
    end
    frame:HookScript("OnSizeChanged", relayoutPanes)
    frame:HookScript("OnHide", function()
        if ns.Tour and ns.Tour.OnTerminalHidden then
            ns.Tour.OnTerminalHidden()
        end
    end)

    -- Familiar WoW Bottom Folder Tabs (PanelTabButtonTemplate)
    local prevTab = nil
    for i = 1, #TAB_DEFS do
        local def = TAB_DEFS[i]
        local isProfTab = (def.key == "Profs")
        local tabBtn = T.CreateBottomTab(frame, i, def.label, function()
            switchTab(def.key)
        end, isProfTab)
        if isProfTab and tabBtn.SetScript then
            tabBtn:SetScript("PreClick", function(_, button)
                if (not button or button == "LeftButton") and ns.ProfessionsData and ns.ProfessionsData.MarkKeepBgWindow then
                    ns.ProfessionsData.MarkKeepBgWindow()
                end
            end)
        end
        if i == 1 then
            tabBtn:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, 2)
        else
            tabBtn:SetPoint("LEFT", prevTab, "RIGHT", 4, 0)
        end
        ui.bottomTabs[def.key] = tabBtn
        prevTab = tabBtn
    end
    if ui.syncProfSecureAttrs then
        ui.syncProfSecureAttrs()
    end

    -- Resize grip in bottom-right
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -5, 5)
    grip:SetFrameLevel(frame:GetFrameLevel() + 10)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function()
        frame:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        relayoutPanes()
    end)

    frame:HookScript("OnHide", function()
        if ui.boostSlotsMenu then
            ui.boostSlotsMenu:Hide()
        end
        if ui.arbCfgMenu then
            ui.arbCfgMenu:Hide()
        end
        if ui.settingsMenu then
            ui.settingsMenu:Hide()
        end
        if ns.Scanner and ns.Scanner.StopWatching then
            ns.Scanner.StopWatching()
        end
    end)

    local flushElapsed = 0
    local autoElapsed = 0
    local visRefreshElapsed = 0
    frame:SetScript("OnUpdate", function(self, elapsed)
        if not self:IsShown() then
            return
        end
        elapsed = elapsed or 0
        flushElapsed = flushElapsed + elapsed
        if flushElapsed >= 0.4 then
            flushElapsed = 0
            if pendingListRefresh and not isListHovered() then
                Terminal.RefreshList(false)
            end
        end
        autoElapsed = autoElapsed + elapsed
        if autoElapsed >= 4.0 then
            autoElapsed = 0
            if not isListHovered() then
                local curVer = (ns.DB and ns.DB.marketVersion) or 0
                if lastRenderedMarketVer ~= curVer or (state.tab == "Ledger" and ledgerDirty) then
                    Terminal.RefreshList(false)
                end
            end
        end
        if state.tab == "Ledger" and state.ledgerView == "TRADES" then
            ledgerTradesAgeElapsed = ledgerTradesAgeElapsed + elapsed
            if ledgerTradesAgeElapsed >= 30.0 then
                ledgerTradesAgeElapsed = 0
                if not isListHovered() then
                    Terminal.RefreshList(false)
                end
            end
        end
        visRefreshElapsed = visRefreshElapsed + elapsed
        if visRefreshElapsed >= 20.0 then
            visRefreshElapsed = 0
            if ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH() and ns.Scanner and ns.Scanner.RefreshVisibleKeys then
                local keys = collectVisibleRefreshKeys()
                if #keys > 0 then
                    ns.Scanner.RefreshVisibleKeys(keys)
                end
            end
        end
    end)

    switchTab("Ledger")
    Terminal.RefreshHeader()
    orderBook:Refresh()
end

function Terminal.Show(tabName)
    if not frame then
        buildUI()
    end
    frame:Show()
    if frame.Raise then
        frame:Raise()
    end
    if tabName then
        switchTab(tabName)
    else
        Terminal.RefreshList()
        scheduleVisibleRefresh(0.35)
    end
    Terminal.RefreshHeader()
    if ns.Scanner and ns.Scanner.IsScanning and ns.Scanner.IsScanning() and ns.Scanner.GetLastProgress then
        local lp = ns.Scanner.GetLastProgress()
        if lp and lp.active then
            ns.Emit("SCAN_PROGRESS", lp.cur, lp.max, true, lp.label, lp.house)
        end
    end
    if ns.HouseDetect.IsAtAH() and state.selectedItemID then
        ns.Scanner.WatchItem(state.selectedItemID, state.selectedItemSuffix or 0, state.selectedItemLevel or 0, state.selectedItemName)
    end
    if ns.Tour and ns.Tour.MaybeAutoStart then
        ns.Tour.MaybeAutoStart()
    end
end

function Terminal.GetTourAnchors()
    local activeCenter = (ui.profDetailPanel and ui.profDetailPanel:IsShown()) and ui.profDetailPanel
        or (chart and chart.frame and chart.frame:IsShown()) and chart.frame
        or ui.profDetailPanel
        or (chart and chart.frame)
    return {
        frame = frame,
        leftPane = ui.leftPane,
        centerPane = activeCenter,
        rightPane = orderBook and orderBook.frame or nil,
        bottomTabs = ui.bottomTabs,
    }
end

function Terminal.CanToggleCenterMode()
    return isDetailModeTab()
end

function Terminal.GetCenterMode()
    if ui.profDetailPanel and ui.profDetailPanel:IsShown() then
        return "DETAIL"
    end
    return "CHART"
end

function Terminal.SetCenterMode(mode)
    if mode ~= "CHART" and mode ~= "DETAIL" then
        return
    end
    state.centerMode = mode
    if updateCenterPaneVisibility then
        updateCenterPaneVisibility()
    end
    if mode == "CHART" and chart and chart.Refresh then
        chart:Refresh()
    end
end

function Terminal.ToggleCenterMode()
    local nextMode = (Terminal.GetCenterMode() == "DETAIL") and "CHART" or "DETAIL"
    Terminal.SetCenterMode(nextMode)
    return nextMode
end

function Terminal.ToggleArbConfig()
    Terminal.Show("Arb")
    if ui.settingsMenu then
        ui.settingsMenu:Hide()
    end
    if ui.arbCfgMenu then
        if ui.arbCfgMenu:IsShown() then
            ui.arbCfgMenu:Hide()
        else
            if ui.syncArbCfgUI then ui.syncArbCfgUI() end
            ui.arbCfgMenu:Show()
        end
        if ui.syncArbCfgUI then ui.syncArbCfgUI() end
    end
end

function Terminal.ToggleSettings()
    if not frame then
        buildUI()
    end
    if not frame:IsShown() then
        Terminal.Show()
    end
    if ui.arbCfgMenu then
        ui.arbCfgMenu:Hide()
    end
    if ui.settingsMenu then
        if ui.settingsMenu:IsShown() then
            ui.settingsMenu:Hide()
        else
            if ui.syncSettingsUI then ui.syncSettingsUI() end
            ui.settingsMenu:Show()
        end
    end
end

function Terminal.OpenEvents(cat)
    if not frame then
        buildUI()
    end
    local valid = (cat == "CRATES" or cat == "DMF" or cat == "FISHING" or cat == "WINTER") and cat or "WRITS"
    state.eventCat = valid
    state.writTier = "ALL"
    if ui.syncEventBar then
        ui.syncEventBar()
    end
    Terminal.Show("Writs")
end

function Terminal.OpenProf(profName, profView)
    if not frame then
        buildUI()
    end
    if profName and profName ~= "" then
        state.profSpec = "ALL"
        local low = string.lower(profName)
        if low == "all" or low == "all8" then
            state.profView = "ALL8"
        else
            for i = 1, #ns.ProfessionsData.NAMES do
                if string.find(string.lower(ns.ProfessionsData.NAMES[i]), low, 1, true) then
                    state.profUserPicked = true
                    state.profIndex = i
                    local fullName = ns.ProfessionsData.NAMES[i]
                    if ui.profBtn then ui.profBtn:SetText(fullName) end
                    local skill = ns.ProfessionsData.GetCurrentCharSkill(fullName)
                    if skill and ui.curSkillEdit then
                        state.profCur = skill
                        suppressSkillUserFlag = true
                        ui.curSkillEdit:SetText(tostring(skill))
                        suppressSkillUserFlag = false
                    end
                    break
                end
            end
            local wanted = (profView and profView ~= "MATS") and profView or "STEPS"
            state.profView = wanted
        end
    elseif profView and profView ~= "MATS" then
        state.profView = profView
    end
    if ui.profViewBtns then
        for k, btn in pairs(ui.profViewBtns) do
            btn:SetActive(k == state.profView, ns.Theme.C.gold)
        end
    end
    Terminal.Show("Profs")
end

function Terminal.Toggle(tabName)
    if frame and frame:IsShown() and not tabName then
        frame:Hide()
        return
    end
    Terminal.Show(tabName)
end

-- Non-intrusive corner toggle button on Blizzard's untouched AuctionHouseFrame
local function ensureAHCornerButton()
    if ahCornerBtn or not AuctionHouseFrame then
        return
    end
    local T = ns.Theme
    ahCornerBtn = T.CreateButton(AuctionHouseFrame, 102, 20, "  AstralEdge", function()
        if frame and frame:IsShown() then
            frame:Hide()
        else
            Terminal.Show()
        end
    end)
    local closeBtn = AuctionHouseFrame.CloseButton or (_G and _G["AuctionHouseFrameCloseButton"])
    if closeBtn then
        ahCornerBtn:SetPoint("RIGHT", closeBtn, "LEFT", -3, 0)
    else
        ahCornerBtn:SetPoint("TOPRIGHT", AuctionHouseFrame, "TOPRIGHT", -30, -1)
    end
    ahCornerBtn:SetFrameLevel(((closeBtn and closeBtn:GetFrameLevel()) or (AuctionHouseFrame:GetFrameLevel() or 10)) + 1)
    local cornerIco = ahCornerBtn:CreateTexture(nil, "OVERLAY")
    cornerIco:SetSize(13, 13)
    cornerIco:SetPoint("LEFT", ahCornerBtn, "LEFT", 6, 0)
    cornerIco:SetTexture(AE_ICON_TEX)
    cornerIco:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

ns.On("DB_READY", function()
    createMinimapButton()
end)

local loginHook = CreateFrame("Frame")
loginHook:RegisterEvent("PLAYER_LOGIN")
loginHook:SetScript("OnEvent", function()
    createMinimapButton()
end)

ns.On("AH_OPENED", function()
    ensureAHCornerButton()
    if chart then
        local phys = (ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or ns.HouseDetect.GetActiveHouse()
        chart:SetHouse(phys)
        if not (ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode()) and chart.SetCompareHouse then
            chart:SetCompareHouse("NONE")
        end
        chart:Refresh()
    end
    if ns.DB.settings.openOnAH then
        Terminal.Show()
    elseif frame and frame:IsShown() then
        Terminal.RefreshHeader()
        Terminal.RefreshList()
        if orderBook then orderBook:Refresh() end
        scheduleVisibleRefresh(0.4)
    end
    if frame and frame:IsShown() and state.selectedItemID then
        ns.Scanner.WatchItem(state.selectedItemID, state.selectedItemSuffix or 0, state.selectedItemLevel or 0, state.selectedItemName)
    end
end)

ns.On("AH_CLOSED", function()
    Terminal.RefreshHeader()
    if orderBook then orderBook:Refresh() end
    if chart then chart:Refresh() end
end)

ns.On("MARKET_UPDATED", function(itemID)
    if not frame or not frame:IsShown() then
        return
    end
    if chart and (not itemID or chart.itemID == itemID) then
        chart:Refresh()
    end
    local nowG = GetTime and GetTime() or 0
    local isClickedReply = (itemID ~= nil and itemID == forceClickRefreshItem and (nowG - forceClickRefreshAt) <= 3.0)
    local curVer = (ns.DB and ns.DB.marketVersion) or 0
    if itemID ~= nil and not isClickedReply then
        if curVer == lastRenderedMarketVer then
            return
        end
        if state.tab == "Arb" and ns.Pricing and ns.Pricing.GetArbRevision then
            if ns.Pricing.GetArbRevision() == lastRenderedArbRev then
                lastRenderedMarketVer = curVer
                return
            end
        end
    end
    local isPinnedArbItem = (state.tab == "Arb" and itemID ~= nil and state.pinnedArb and state.pinnedArb.itemID == itemID)
    if isClickedReply or isPinnedArbItem then
        if isClickedReply then
            forceClickRefreshItem = nil
        end
        Terminal.RefreshList(true)
        return
    end
    if not marketRefreshPending and C_Timer and C_Timer.After then
        marketRefreshPending = true
        C_Timer.After(0.45, function()
            marketRefreshPending = false
            if frame and frame:IsShown() then
                Terminal.RefreshList(false)
                if chart then chart:Refresh() end
            end
        end)
    elseif not (C_Timer and C_Timer.After) then
        Terminal.RefreshList(false)
    end
end)

ns.On("SCAN_COMPLETE", function()
    if not frame or not frame:IsShown() then
        return
    end
    Terminal.RefreshList(true)
    if chart then
        chart:Refresh()
    end
    if orderBook then
        orderBook:Refresh()
    end
end)

local function refreshHoveredRowTooltip(itemID)
    if GameTooltip and GameTooltip:IsShown() and GameTooltip.GetOwner then
        local owner = GameTooltip:GetOwner()
        if owner and owner._showTooltip and owner._data and (not itemID or owner._data.itemID == itemID) then
            owner:_showTooltip()
        end
    end
end

ns.On("ORDERBOOK_UPDATED", function(itemID)
    if frame and frame:IsShown() then
        if orderBook and orderBook.itemID == itemID then
            orderBook:Refresh()
        end
        refreshHoveredRowTooltip(itemID)
    end
end)

ns.On("ITEM_KEY_INFO_UPDATED", function(itemID)
    if frame and frame:IsShown() then
        refreshHoveredRowTooltip(itemID)
    end
end)

ns.On("BROWSE_UPDATED", function()
    if frame and frame:IsShown() and state.tab == "Search" then
        Terminal.RefreshList(true)
    end
end)

ns.On("SCAN_PROGRESS", function(idx, total, active, label, scanHouse)
    local maxV = math.max(1, total or 1)
    local curV = math.min(maxV, math.max(0, idx or 0))
    local pct = math.floor((curV / maxV) * 100)
    local hName = (scanHouse and ns.HOUSE_NAME and ns.HOUSE_NAME[scanHouse])
        or (ns.HouseDetect and ns.HouseDetect.GetPhysicalHouse and ns.HOUSE_NAME and ns.HOUSE_NAME[ns.HouseDetect.GetPhysicalHouse()])
        or "AH"

    if ahCornerBtn then
        if active then
            if label == "Yield" then
                ahCornerBtn:SetText("  AE Yield")
            elseif label and string.find(label, "^SnapWait") then
                ahCornerBtn:SetText("  AE Snap...")
            else
                ahCornerBtn:SetText(string.format("  AE %d%%", pct))
            end
        else
            ahCornerBtn:SetText("  AstralEdge")
        end
    end

    if ui.scanBtn then
        if active then
            ui.scanBtn:SetText("Stop Scan")
            ui.scanBtn:SetActive(true, ns.Theme.C.gold)
        else
            ui.scanBtn:SetText("Rescan")
            ui.scanBtn:SetActive(false)
        end
    end

    if ui.statusBar then
        if active then
            ui.statusBar:SetMinMaxValues(0, maxV)
            ui.statusBar:SetValue(curV)
            local msg = label or "Scanning..."
            if label and string.find(label, "^SnapWait") then
                local waitSec = string.match(label, "^SnapWait%s+(%d+)$")
                if waitSec then
                    msg = string.format("Waiting for %s AH snapshot from server... (%ss)", hName, waitSec)
                else
                    msg = string.format("Waiting for %s AH snapshot from server...", hName)
                end
            elseif label and string.find(label, "^Rep") then
                msg = string.format("%s Snapshot: %s items (%d%%)", hName, string.gsub(label, "^Rep%s*", ""), pct)
            elseif label and string.find(label, "^Full") then
                msg = string.format("%s Rescan: %s items (%d%%)", hName, string.gsub(label, "^Full%s*", ""), pct)
            elseif label and string.find(label, "^Quick") then
                msg = string.format("%s Quick Scan: %s items (%d%%)", hName, string.gsub(label, "^Quick%s*", ""), pct)
            elseif label == "Yield" then
                msg = string.format("Paused — yielding to your native AH action (%d%%)", pct)
            elseif label then
                msg = string.format("%s Smart Scan: %s (%d%%)", hName, label, pct)
            end
            ui.statusText:SetText(msg)
        else
            updateIdleStatusBar()
        end
    end
end)

ns.On("INVENTORY_UPDATED", function()
    ledgerDirty = true
    if frame and frame:IsShown() then
        if orderBook then orderBook:Refresh() end
        if state.tab == "Ledger" or state.tab == "Writs" or state.tab == "Profs" or state.tab == "Boosts" or state.tab == "Enchants" or state.tab == "Shopping" then
            Terminal.RefreshList(false)
        end
    end
end)

ns.On("SHOPPING_UPDATED", function()
    if frame and frame:IsShown() then
        if state.tab == "Shopping" then
            Terminal.RefreshList(true)
        elseif state.selectedDetailData and renderDetailPanel then
            renderDetailPanel(state.selectedDetailData)
        end
    end
end)

ns.On("LEDGER_UPDATED", function()
    ledgerDirty = true
    if frame and frame:IsShown() and state.tab == "Ledger" then
        Terminal.RefreshList(false)
    end
end)

ns.On("PROFESSIONS_UPDATED", function()
    syncDefaultProfession()
    if ui.syncProfSecureAttrs then
        ui.syncProfSecureAttrs()
    end
    if frame and frame:IsShown() and (state.tab == "Profs" or state.tab == "Boosts" or state.tab == "Enchants") then
        Terminal.RefreshList(false)
    end
end)

ns.On("PROFESSIONS_WINDOW_CHANGED", function()
    if ui.syncProfSecureAttrs then
        ui.syncProfSecureAttrs()
    end
end)

ns.On("WRITS_UPDATED", function()
    if frame and frame:IsShown() and state.tab == "Writs" then
        Terminal.RefreshList(true)
    end
end)

ns.On("ITEM_INFO_LOADED", function()
    if frame and frame:IsShown() then
        if state.tab ~= "Arb" then
            Terminal.RefreshList(false)
        end
        if orderBook then
            orderBook:Refresh()
        end
    end
end)

local questEv = CreateFrame("Frame")
questEv:RegisterEvent("QUEST_LOG_UPDATE")
pcall(questEv.RegisterEvent, questEv, "PLAYER_EQUIPMENT_CHANGED")
pcall(questEv.RegisterEvent, questEv, "PLAYER_REGEN_ENABLED")
questEv:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if ui.syncProfSecureAttrs then
            ui.syncProfSecureAttrs()
        end
        return
    end
    if not frame or not frame:IsShown() then
        return
    end
    if event == "PLAYER_EQUIPMENT_CHANGED" then
        if state.tab == "Boosts" or state.tab == "Enchants" then
            Terminal.RefreshList(true)
        end
    elseif state.tab == "Hot" and state.hotFilter == "MYQUEST" then
        Terminal.RefreshList()
    end
end)
