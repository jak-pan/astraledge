local _, ns = ...

local Tour = {}
ns.Tour = Tour

local CARD_WIDTH = 416
local CARD_INNER_WIDTH = CARD_WIDTH - 6 -- 3px backdrop border inset on each side
local STATUS_BAR_INNER_WIDTH = CARD_WIDTH - 32 -- 16px card padding each side

local COL_BG_OPAQUE = { 0.055, 0.072, 0.102, 1.0 }
local COL_SUB_BG = { 0.035, 0.048, 0.072, 1.0 }
local COL_SUB_BORDER = { 0.190, 0.250, 0.350, 0.95 }
local COL_GOLD_BORDER = { 0.840, 0.680, 0.300, 0.95 }
local COL_GOLD_TITLE = { 0.960, 0.810, 0.280, 1.0 }
local COL_GOLD_ACCENT = { 0.880, 0.720, 0.300, 0.95 }
local COL_CHAMPAGNE = { 0.840, 0.740, 0.480, 1.0 }
local COL_GOLD_LINE = { 0.830, 0.670, 0.270, 0.45 }
local COL_GOLD_DIVIDER = { 0.830, 0.670, 0.270, 0.24 }
local COL_HL_GOLD = { 0.920, 0.760, 0.340, 0.95 }
local COL_HL_GLOW = { 0.920, 0.760, 0.340, 0.28 }
local COL_SCRIM = { 0.015, 0.020, 0.032, 0.68 }
local COL_BODY_TEXT = { 0.900, 0.930, 0.960, 1.0 }
local COL_HEADER_BOT = { 0.065, 0.090, 0.132, 1.0 }
local COL_HEADER_TOP = { 0.118, 0.152, 0.212, 1.0 }
local COL_VIG_BOT = { 0.040, 0.055, 0.082, 0.55 }
local COL_VIG_TOP = { 0.095, 0.125, 0.175, 0.35 }
local COL_PROG_TRACK = { 0.070, 0.100, 0.150, 1.0 }
local COL_SHEEN = { 1.0, 1.0, 1.0, 0.05 }

local STEPS = {
    {
        id = "AH_GATE",
        title = "Welcome to AstralEdge: Visit an Auction House",
        body = "AstralEdge calculates Arbitrage, Professions, Events, Enchants, and Tooltip prices from chunked 15-min ReplicateItems snapshots.\n\nWalk up to any Auctioneer (Alliance, Horde, or Blackwater) for your first fast scan, pull optional hourly snapshots via astraledge-syncer, or click Next anytime to preview the layout first.",
        showAHStatus = true,
        pane = nil,
    },
    {
        id = "PANE_LEFT",
        title = "Left Pane: Lists & Planners",
        body = "Every screen starts here. Click column headers to sort (hover any header to see what it means), filter at the top, and click any row to load its details on the right.",
        pane = "LEFT",
    },
    {
        id = "PANE_CENTER",
        title = "Center Pane: Breakdown & Price Charts",
        body = "Inspect full profit math, reagents, vendors, and tips for the selected row - or flip to TradingView candlestick charts (1H, 4H, 1D, and AH-only Live 10s).",
        pane = "CENTER",
    },
    {
        id = "PANE_RIGHT",
        title = "Right Pane: Order Book & Holdings",
        body = "Shows live AH ask ladder & book depth (Ask2, Book Median, Depth5) with 2-click safe buying and quick-posting at an AH, 7-day medians when away, and account-wide alt holdings at the bottom.",
        pane = "RIGHT",
    },
    {
        id = "TAB_ARB",
        tab = "Arb",
        pane = "TAB",
        title = "Screen: Arbitrage",
        body = "Finds profitable flips across Alliance, Horde, and Neutral Blackwater AHs (Cross), plus NPC Vendor (V->AH, AH->V) and Craft flips - net profit & ROI after 5%/15% AH cuts.",
    },
    {
        id = "TAB_MARKET",
        tab = "Hot",
        pane = "TAB",
        title = "Screen: Market",
        body = "Curated boards for Raid consumables, My Quests (live Quest Log detector), and server Staples, plus Market Pulse views (Shocks, Turnover, Raid Days) paired directly with live Price Charts.",
    },
    {
        id = "TAB_BOOSTS",
        tab = "Boosts",
        pane = "TAB",
        title = "Screen: Consumables",
        body = "Class- and level-aware buff planner tuned to WoW: Forever stacking rules, comparing AH buyouts against crafting cost for stones, oils, scopes, elixirs, food, and flasks.",
    },
    {
        id = "TAB_ENCHANTS",
        tab = "Enchants",
        pane = "TAB",
        title = "Screen: Enchants",
        body = "Slot-by-slot upgrade planner for your equipped gear: Trade Enchants, Armor Kits, Scopes, Shield Spikes, and Weapon Chains with character level and item level checks.",
    },
    {
        id = "TAB_EVENTS",
        tab = "Writs",
        pane = "TAB",
        title = "Screen: Events",
        body = "All-in-one event optimizer: 150 Craftsman's Writs (Cost/Rep), 30 Waylaid Crates (Cost/Fav), Darkmoon Faire tickets, STV Fishing Extravaganza, and Winter Veil prep.",
    },
    {
        id = "TAB_PROFS",
        tab = "Profs",
        pane = "TAB",
        title = "Screen: Professions",
        body = "Plans the cheapest 1-300 leveling route using bags & same-faction alt inventories, evaluates Gold Farm profits with Market Activity, and compares All 8 professions.",
    },
    {
        id = "TAB_LEDGER",
        tab = "Ledger",
        pane = "TAB",
        title = "Screen: Ledger",
        body = "Tracks account-wide net worth across bags, bank, mail, and active auctions, plus weighted average cost basis and realized trade Profit & Loss.",
    },
    {
        id = "TAB_SHOP",
        tab = "Shopping",
        pane = "TAB",
        title = "Screens: Shopping & Search",
        body = "Multi-list Shopping tracker (hover any item: Ctrl+Alt adds it, Ctrl+Shift adds crafting mats, Shift+Alt pins closest vendor on the World Map), plus cross-house Search on the next tab.",
    },
    {
        id = "OPTIONAL_ADDONS",
        pane = nil,
        height = 248,
        title = "Optional: Questie & Syndicator",
        body = "AstralEdge works completely standalone with zero required addons.\n\nIf you use Questie: adds live AH/craft/vendor prices to Questie's Quest Tracker tooltips, expands Closest Vendor map pins worldwide, and resolves sub-quest items in My Quests.\n\nIf you use Syndicator: imports alt bags, bank, and mail automatically.",
    },
    {
        id = "DONE",
        pane = nil,
        showSupportBox = true,
        title = "Support & You're All Set!",
        body = "Hover tooltips: Shift for craft breakdown, Alt for recipe output, Shift+Alt for vendor pin. Run /ae tour to replay or /ae bug for diagnostics.\n\nNeed help or have feedback? Copy our Discord link below (click -> Ctrl+C):",
    },
}

local tourCard = nil
local tourShadow = nil
local scrimFrame = nil
local scrimFull = nil
local scrimStrips = nil
local hlFrame = nil
local hlEdges = nil
local hlGlowEdges = nil
local tourStep = 1
local lastStepId = nil
local savedCenterMode = nil
local centerFlipTicker = nil
local tourActive = false
local autoTriggeredSession = false
local ahEventFrame = nil
local lastScanState = { cur = 0, max = 0, active = false, label = nil, house = nil }

local function getSettings()
    return ns.DB and ns.DB.settings
end

local function countTotalScanned()
    if not ns.DB or not ns.DB.CountHouseItems then
        return 0, 0, 0, 0
    end
    local a = ns.DB.CountHouseItems("A") or 0
    local h = ns.DB.CountHouseItems("H") or 0
    local bw = ns.DB.CountHouseItems("BW") or 0
    return (a + h + bw), a, h, bw
end

local function estimateTextHeight(text, charsPerLine, lineHeight)
    if not text or text == "" then
        return lineHeight
    end
    local lines = 0
    local pos = 1
    local len = #text
    while pos <= len do
        local nl = string.find(text, "\n", pos, true)
        local segLen = nl and (nl - pos) or (len - pos + 1)
        if segLen == 0 then
            lines = lines + 1
        else
            lines = lines + math.max(1, math.ceil(segLen / charsPerLine))
        end
        if not nl then
            break
        end
        pos = nl + 1
    end
    return math.max(1, lines) * lineHeight
end

local function stopCenterFlip(restoreMode)
    if centerFlipTicker then
        if centerFlipTicker.Cancel then
            centerFlipTicker:Cancel()
        end
        centerFlipTicker = nil
    end
    if restoreMode and savedCenterMode then
        local modeToRestore = savedCenterMode
        savedCenterMode = nil
        if ns.Terminal and ns.Terminal.SetCenterMode then
            ns.Terminal.SetCenterMode(modeToRestore)
        end
    end
end

local function refreshCenterFlipStrip()
    if not tourCard or not tourCard._centerFlipStrip then
        return
    end
    local step = STEPS[tourStep]
    if not step or step.id ~= "PANE_CENTER" then
        tourCard._centerFlipStrip:Hide()
        return
    end
    local mode = (ns.Terminal and ns.Terminal.GetCenterMode and ns.Terminal.GetCenterMode()) or "DETAIL"
    if mode == "DETAIL" then
        tourCard._centerModeLbl:SetText("Viewing: Breakdown Details")
        tourCard._centerFlipBtn:SetText("Show Chart")
    else
        tourCard._centerModeLbl:SetText("Viewing: Candlestick Chart")
        tourCard._centerFlipBtn:SetText("Show Details")
    end
    tourCard._centerFlipStrip:Show()
end

local function updateCardHeight(step, showExtraStrip, showSupport)
    if not tourCard then
        return
    end
    local titleStr = (step and step.title) or ""
    local bodyStr = (step and step.body) or ""
    local measuredTitle = (tourCard._titleLbl and tourCard._titleLbl.GetStringHeight and tourCard._titleLbl:GetStringHeight()) or 0
    local measuredBody = (tourCard._bodyLbl and tourCard._bodyLbl.GetStringHeight and tourCard._bodyLbl:GetStringHeight()) or 0
    local titleH = math.max(measuredTitle, estimateTextHeight(titleStr, 46, 17))
    local bodyH = math.max(measuredBody, estimateTextHeight(bodyStr, 58, 15))

    local headerTop = 50
    local gapTitleBody = 8
    local extraBox = 0
    local minH = 186

    if showSupport then
        extraBox = 58 + 14
        minH = 266
    elseif showExtraStrip then
        extraBox = 24 + 10
        minH = 216
    end

    local footerAndPad = 56
    local computed = math.ceil(headerTop + titleH + gapTitleBody + bodyH + extraBox + footerAndPad)
    local targetH = math.max(minH, (step and step.height) or 0, computed)
    tourCard:SetHeight(targetH)
end

local function ensureScrimFrame()
    if scrimFrame then
        return scrimFrame
    end
    local anchors = ns.Terminal and ns.Terminal.GetTourAnchors and ns.Terminal.GetTourAnchors()
    local parent = (anchors and anchors.frame) or UIParent
    scrimFrame = CreateFrame("Frame", nil, parent)
    scrimFrame:SetFrameStrata("DIALOG")
    scrimFrame:SetFrameLevel(175)
    scrimFrame:EnableMouse(false)

    scrimFull = scrimFrame:CreateTexture(nil, "BACKGROUND")
    scrimFull:SetAllPoints(scrimFrame)
    scrimFull:SetColorTexture(COL_SCRIM[1], COL_SCRIM[2], COL_SCRIM[3], COL_SCRIM[4])
    scrimFull:Hide()

    local strips = {}
    local names = { "TOP", "BOTTOM", "LEFT", "RIGHT" }
    for i = 1, 4 do
        local tex = scrimFrame:CreateTexture(nil, "BACKGROUND")
        tex:SetColorTexture(COL_SCRIM[1], COL_SCRIM[2], COL_SCRIM[3], COL_SCRIM[4])
        tex:Hide()
        strips[names[i]] = tex
    end
    scrimStrips = strips
    scrimFrame:Hide()
    return scrimFrame
end

local function hideOverlayFrames()
    if hlFrame then hlFrame:Hide() end
    if scrimFrame then scrimFrame:Hide() end
end

local function ensureHighlightFrame()
    if hlFrame then
        return hlFrame
    end
    local anchors = ns.Terminal and ns.Terminal.GetTourAnchors and ns.Terminal.GetTourAnchors()
    local parent = (anchors and anchors.frame) or UIParent
    hlFrame = CreateFrame("Frame", nil, parent)
    hlFrame:SetFrameStrata("DIALOG")
    hlFrame:SetFrameLevel(180)
    hlFrame:EnableMouse(false)

    -- Subtle 1px outer antique-gold glow just outside the 2px highlight border
    local glow = {}
    local dirs = { "TOP", "BOTTOM", "LEFT", "RIGHT" }
    for i = 1, 4 do
        local g = hlFrame:CreateTexture(nil, "ARTWORK")
        g:SetColorTexture(COL_HL_GLOW[1], COL_HL_GLOW[2], COL_HL_GLOW[3], COL_HL_GLOW[4])
        glow[dirs[i]] = g
    end
    glow.TOP:SetPoint("BOTTOMLEFT", hlFrame, "TOPLEFT", -1, 0)
    glow.TOP:SetPoint("BOTTOMRIGHT", hlFrame, "TOPRIGHT", 1, 0)
    glow.TOP:SetHeight(1)

    glow.BOTTOM:SetPoint("TOPLEFT", hlFrame, "BOTTOMLEFT", -1, 0)
    glow.BOTTOM:SetPoint("TOPRIGHT", hlFrame, "BOTTOMRIGHT", 1, 0)
    glow.BOTTOM:SetHeight(1)

    glow.LEFT:SetPoint("TOPRIGHT", hlFrame, "TOPLEFT", 0, 0)
    glow.LEFT:SetPoint("BOTTOMRIGHT", hlFrame, "BOTTOMLEFT", 0, 0)
    glow.LEFT:SetWidth(1)

    glow.RIGHT:SetPoint("TOPLEFT", hlFrame, "TOPRIGHT", 0, 0)
    glow.RIGHT:SetPoint("BOTTOMLEFT", hlFrame, "BOTTOMRIGHT", 0, 0)
    glow.RIGHT:SetWidth(1)
    hlGlowEdges = glow

    local edges = {}
    for i = 1, 4 do
        local tex = hlFrame:CreateTexture(nil, "OVERLAY")
        tex:SetColorTexture(COL_HL_GOLD[1], COL_HL_GOLD[2], COL_HL_GOLD[3], COL_HL_GOLD[4])
        edges[dirs[i]] = tex
    end
    local th = 2
    edges.TOP:SetPoint("TOPLEFT", hlFrame, "TOPLEFT", 0, 0)
    edges.TOP:SetPoint("TOPRIGHT", hlFrame, "TOPRIGHT", 0, 0)
    edges.TOP:SetHeight(th)

    edges.BOTTOM:SetPoint("BOTTOMLEFT", hlFrame, "BOTTOMLEFT", 0, 0)
    edges.BOTTOM:SetPoint("BOTTOMRIGHT", hlFrame, "BOTTOMRIGHT", 0, 0)
    edges.BOTTOM:SetHeight(th)

    edges.LEFT:SetPoint("TOPLEFT", hlFrame, "TOPLEFT", 0, 0)
    edges.LEFT:SetPoint("BOTTOMLEFT", hlFrame, "BOTTOMLEFT", 0, 0)
    edges.LEFT:SetWidth(th)

    edges.RIGHT:SetPoint("TOPRIGHT", hlFrame, "TOPRIGHT", 0, 0)
    edges.RIGHT:SetPoint("BOTTOMRIGHT", hlFrame, "BOTTOMRIGHT", 0, 0)
    edges.RIGHT:SetWidth(th)

    hlEdges = edges
    hlFrame:Hide()
    return hlFrame
end

local function updateHighlight(step)
    local scrim = ensureScrimFrame()
    local hl = ensureHighlightFrame()
    local anchors = ns.Terminal and ns.Terminal.GetTourAnchors and ns.Terminal.GetTourAnchors()
    local root = anchors and anchors.frame
    if not root or not root:IsShown() then
        hideOverlayFrames()
        return
    end

    scrim:ClearAllPoints()
    scrim:SetPoint("TOPLEFT", root, "TOPLEFT", -4, 4)
    scrim:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 4, -36)
    scrim:Show()

    local target = nil
    if step and step.pane == "LEFT" then
        target = anchors.leftPane
    elseif step and step.pane == "CENTER" then
        target = anchors.centerPane
    elseif step and step.pane == "RIGHT" then
        target = anchors.rightPane
    elseif step and step.pane == "TAB" and step.tab and anchors.bottomTabs then
        target = anchors.bottomTabs[step.tab]
    end

    if not target or (target.IsShown and not target:IsShown()) then
        hl:Hide()
        for _, tex in pairs(scrimStrips) do
            tex:Hide()
        end
        scrimFull:Show()
        return
    end

    for _, tex in pairs(hlEdges) do
        tex:SetColorTexture(COL_HL_GOLD[1], COL_HL_GOLD[2], COL_HL_GOLD[3], COL_HL_GOLD[4])
    end
    for _, g in pairs(hlGlowEdges) do
        g:SetColorTexture(COL_HL_GLOW[1], COL_HL_GLOW[2], COL_HL_GLOW[3], COL_HL_GLOW[4])
    end
    hl:ClearAllPoints()
    local pad = (step.pane == "TAB") and 2 or 1
    hl:SetPoint("TOPLEFT", target, "TOPLEFT", -pad, pad)
    hl:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", pad, -pad)
    hl:Show()

    scrimFull:Hide()
    scrimStrips.TOP:ClearAllPoints()
    scrimStrips.TOP:SetPoint("TOPLEFT", scrim, "TOPLEFT", 0, 0)
    scrimStrips.TOP:SetPoint("TOPRIGHT", scrim, "TOPRIGHT", 0, 0)
    scrimStrips.TOP:SetPoint("BOTTOM", hl, "TOP", 0, 0)
    scrimStrips.TOP:Show()

    scrimStrips.BOTTOM:ClearAllPoints()
    scrimStrips.BOTTOM:SetPoint("BOTTOMLEFT", scrim, "BOTTOMLEFT", 0, 0)
    scrimStrips.BOTTOM:SetPoint("BOTTOMRIGHT", scrim, "BOTTOMRIGHT", 0, 0)
    scrimStrips.BOTTOM:SetPoint("TOP", hl, "BOTTOM", 0, 0)
    scrimStrips.BOTTOM:Show()

    scrimStrips.LEFT:ClearAllPoints()
    scrimStrips.LEFT:SetPoint("TOP", hl, "TOP", 0, 0)
    scrimStrips.LEFT:SetPoint("BOTTOM", hl, "BOTTOM", 0, 0)
    scrimStrips.LEFT:SetPoint("LEFT", scrim, "LEFT", 0, 0)
    scrimStrips.LEFT:SetPoint("RIGHT", hl, "LEFT", 0, 0)
    scrimStrips.LEFT:Show()

    scrimStrips.RIGHT:ClearAllPoints()
    scrimStrips.RIGHT:SetPoint("TOP", hl, "TOP", 0, 0)
    scrimStrips.RIGHT:SetPoint("BOTTOM", hl, "BOTTOM", 0, 0)
    scrimStrips.RIGHT:SetPoint("LEFT", hl, "RIGHT", 0, 0)
    scrimStrips.RIGHT:SetPoint("RIGHT", scrim, "RIGHT", 0, 0)
    scrimStrips.RIGHT:Show()
end

local function updateCardPosition(step)
    if not tourCard then
        return
    end
    local anchors = ns.Terminal and ns.Terminal.GetTourAnchors and ns.Terminal.GetTourAnchors()
    local root = anchors and anchors.frame
    tourCard:ClearAllPoints()
    if not root or not root:IsShown() then
        tourCard:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
        return
    end
    if step and step.pane == "LEFT" then
        tourCard:SetPoint("TOPRIGHT", root, "TOPRIGHT", -24, -84)
    elseif step and (step.pane == "CENTER" or step.pane == "RIGHT") then
        tourCard:SetPoint("TOPLEFT", root, "TOPLEFT", 24, -84)
    elseif step and step.pane == "TAB" then
        tourCard:SetPoint("BOTTOM", root, "BOTTOM", 0, 52)
    else
        tourCard:SetPoint("CENTER", root, "CENTER", 0, 20)
    end
end

local function refreshAHStatusBox()
    if not tourCard or not tourCard._scanStrip then
        return
    end
    local step = STEPS[tourStep]
    local showStepAH = step and step.showAHStatus == true
    local showCenterFlip = step and step.id == "PANE_CENTER"
    local showSupport = step and step.showSupportBox == true
    if tourCard._supportBox then
        tourCard._supportBox:SetShown(showSupport)
    end
    if not showStepAH then
        tourCard._scanStrip:Hide()
        refreshCenterFlipStrip()
        updateCardHeight(step, showCenterFlip, showSupport)
        return
    end
    if tourCard._centerFlipStrip then
        tourCard._centerFlipStrip:Hide()
    end

    local total = countTotalScanned()
    local atAH = (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH()) == true
    local scanning = (ns.Scanner and ns.Scanner.IsScanning and ns.Scanner.IsScanning()) or lastScanState.active

    if scanning then
        local pct = 15
        if (lastScanState.max or 0) > 0 then
            pct = math.max(2, math.min(100, math.floor((lastScanState.cur / lastScanState.max) * 100)))
        end
        local fillW = math.max(1, math.floor(STATUS_BAR_INNER_WIDTH * (pct / 100)))
        local lbl = (lastScanState.label and lastScanState.label ~= "") and lastScanState.label or "Auction House"
        tourCard._progBg:Show()
        tourCard._progFill:SetWidth(fillW)
        tourCard._progFill:SetColorTexture(COL_GOLD_ACCENT[1], COL_GOLD_ACCENT[2], COL_GOLD_ACCENT[3], COL_GOLD_ACCENT[4])
        tourCard._progFill:Show()
        tourCard._statusText:ClearAllPoints()
        tourCard._statusText:SetPoint("TOPLEFT", tourCard._progBg, "BOTTOMLEFT", 0, -5)
        tourCard._statusText:SetPoint("TOPRIGHT", tourCard._progBg, "BOTTOMRIGHT", 0, -5)
        tourCard._statusText:SetText(string.format("Scanning Auction House... %d%% (%s)", pct, lbl))
        tourCard._scanBtn:Hide()
        tourCard._scanStrip:Show()
        updateCardHeight(step, true, false)
    elseif atAH and total == 0 then
        tourCard._progBg:Hide()
        tourCard._progFill:Hide()
        tourCard._statusText:ClearAllPoints()
        tourCard._statusText:SetPoint("LEFT", tourCard._scanStrip, "LEFT", 0, 0)
        tourCard._statusText:SetPoint("RIGHT", tourCard._scanBtn, "LEFT", -8, 0)
        tourCard._statusText:SetText("At Auction House — ready for your first scan.")
        tourCard._scanBtn:Show()
        tourCard._scanStrip:Show()
        updateCardHeight(step, true, false)
    else
        tourCard._scanStrip:Hide()
        updateCardHeight(step, false, false)
    end
end

local function renderStep()
    if not tourCard then
        return
    end
    local step = STEPS[tourStep]
    if not step then
        Tour.Finish()
        return
    end

    local enteringCenter = (step.id == "PANE_CENTER" and lastStepId ~= "PANE_CENTER")
    local leavingCenter = (lastStepId == "PANE_CENTER" and step.id ~= "PANE_CENTER")
    if leavingCenter then
        stopCenterFlip(true)
    end

    if step.tab and ns.Terminal and ns.Terminal.Show then
        ns.Terminal.Show(step.tab)
    end

    if enteringCenter then
        stopCenterFlip(false)
        if ns.Terminal and ns.Terminal.CanToggleCenterMode and not ns.Terminal.CanToggleCenterMode() and ns.Terminal.Show then
            ns.Terminal.Show("Arb")
        end
        if ns.Terminal and ns.Terminal.GetCenterMode then
            savedCenterMode = ns.Terminal.GetCenterMode()
        end
        if ns.Terminal and ns.Terminal.SetCenterMode then
            ns.Terminal.SetCenterMode("DETAIL")
        end
        if C_Timer and C_Timer.NewTicker then
            centerFlipTicker = C_Timer.NewTicker(2.6, function()
                if not tourActive or not STEPS[tourStep] or STEPS[tourStep].id ~= "PANE_CENTER" then
                    stopCenterFlip(false)
                    return
                end
                if ns.Terminal and ns.Terminal.ToggleCenterMode then
                    ns.Terminal.ToggleCenterMode()
                end
                refreshCenterFlipStrip()
                updateHighlight(STEPS[tourStep])
            end)
        end
    end
    lastStepId = step.id

    if tourCard._tourProgFill then
        local ratio = math.max(0, math.min(1, tourStep / #STEPS))
        tourCard._tourProgFill:SetWidth(math.max(8, math.floor(CARD_INNER_WIDTH * ratio)))
    end
    tourCard._stepLbl:SetText(string.format("Intro Tour  •  Step %d / %d", tourStep, #STEPS))
    tourCard._titleLbl:SetText(step.title)
    tourCard._bodyLbl:SetText(step.body)
    tourCard._backBtn:SetEnabled(tourStep > 1)
    tourCard._backBtn:SetAlpha((tourStep > 1) and 1 or 0.45)
    tourCard._nextBtn:SetText((tourStep >= #STEPS) and "Finish" or "Next")
    refreshAHStatusBox()
    updateCardPosition(step)
    updateHighlight(step)
end

local function paintInsetBox(box)
    local T = ns.Theme
    T.PaintPanel(box, COL_SUB_BG, COL_SUB_BORDER)
    local sheen = box:CreateTexture(nil, "OVERLAY")
    sheen:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
    sheen:SetPoint("TOPRIGHT", box, "TOPRIGHT", -1, -1)
    sheen:SetHeight(1)
    sheen:SetColorTexture(COL_SHEEN[1], COL_SHEEN[2], COL_SHEEN[3], COL_SHEEN[4])
end

local function buildTourCard()
    if tourCard then
        return tourCard
    end
    local T = ns.Theme
    local C = T.C

    local okBd, created = pcall(CreateFrame, "Frame", "AstralEdgeTourFrame", UIParent, "BackdropTemplate")
    local f = (okBd and created) or CreateFrame("Frame", "AstralEdgeTourFrame", UIParent)
    f:SetSize(CARD_WIDTH, 262)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(220)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)

    if f.SetBackdrop then
        local okSet = pcall(f.SetBackdrop, f, {
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        if okSet then
            pcall(f.SetBackdropColor, f, COL_BG_OPAQUE[1], COL_BG_OPAQUE[2], COL_BG_OPAQUE[3], COL_BG_OPAQUE[4])
            pcall(f.SetBackdropBorderColor, f, COL_GOLD_BORDER[1], COL_GOLD_BORDER[2], COL_GOLD_BORDER[3], COL_GOLD_BORDER[4])
        else
            T.PaintPanel(f, COL_BG_OPAQUE, COL_GOLD_BORDER)
        end
    else
        T.PaintPanel(f, COL_BG_OPAQUE, COL_GOLD_BORDER)
    end

    -- Non-interactive outer drop-shadow sibling anchored behind the card
    local sh = CreateFrame("Frame", nil, UIParent)
    sh:SetFrameStrata("DIALOG")
    sh:SetFrameLevel(215)
    sh:EnableMouse(false)
    sh:SetPoint("TOPLEFT", f, "TOPLEFT", -7, 5)
    sh:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 7, -9)
    local shOuter = sh:CreateTexture(nil, "BACKGROUND", nil, -2)
    shOuter:SetAllPoints(sh)
    shOuter:SetColorTexture(0, 0, 0, 0.34)
    local shInner = sh:CreateTexture(nil, "BACKGROUND", nil, -1)
    shInner:SetPoint("TOPLEFT", sh, "TOPLEFT", 3, -3)
    shInner:SetPoint("BOTTOMRIGHT", sh, "BOTTOMRIGHT", -3, 3)
    shInner:SetColorTexture(0, 0, 0, 0.55)
    sh:Hide()
    tourShadow = sh

    if f.HookScript then
        f:HookScript("OnShow", function()
            if tourShadow then tourShadow:Show() end
        end)
        f:HookScript("OnHide", function()
            stopCenterFlip(true)
            lastStepId = nil
            if tourShadow then tourShadow:Hide() end
            hideOverlayFrames()
        end)
    end

    -- Opaque layered card surface (zero text bleed-through in WoW and web simulator)
    local solidBg = f:CreateTexture(nil, "BACKGROUND", nil, -3)
    solidBg:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
    solidBg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
    solidBg:SetColorTexture(COL_BG_OPAQUE[1], COL_BG_OPAQUE[2], COL_BG_OPAQUE[3], COL_BG_OPAQUE[4])

    local rockBg = f:CreateTexture(nil, "BACKGROUND", nil, -2)
    rockBg:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
    rockBg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
    pcall(rockBg.SetTexture, rockBg, "Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
    pcall(rockBg.SetHorizTile, rockBg, true)
    pcall(rockBg.SetVertTile, rockBg, true)
    rockBg:SetVertexColor(0.18, 0.22, 0.28, 0.35)

    local vignette = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    vignette:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
    vignette:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
    T.ApplyVerticalGradient(vignette, COL_VIG_BOT, COL_VIG_TOP)

    -- Branded header strip matching website .ae-titlebar
    local hdrBg = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    hdrBg:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
    hdrBg:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -3)
    hdrBg:SetHeight(36)
    T.ApplyVerticalGradient(hdrBg, COL_HEADER_BOT, COL_HEADER_TOP)

    local tourProgTrack = f:CreateTexture(nil, "ARTWORK", nil, 0)
    tourProgTrack:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -37)
    tourProgTrack:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -37)
    tourProgTrack:SetHeight(2)
    tourProgTrack:SetColorTexture(0.03, 0.04, 0.06, 0.90)

    local tourProgFill = f:CreateTexture(nil, "ARTWORK", nil, 1)
    tourProgFill:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -37)
    tourProgFill:SetHeight(2)
    tourProgFill:SetWidth(math.max(8, math.floor(CARD_INNER_WIDTH / #STEPS)))
    tourProgFill:SetColorTexture(COL_GOLD_ACCENT[1], COL_GOLD_ACCENT[2], COL_GOLD_ACCENT[3], COL_GOLD_ACCENT[4])
    f._tourProgFill = tourProgFill

    local hdrLine = f:CreateTexture(nil, "BORDER")
    hdrLine:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -39)
    hdrLine:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -39)
    hdrLine:SetHeight(1)
    hdrLine:SetColorTexture(COL_GOLD_LINE[1], COL_GOLD_LINE[2], COL_GOLD_LINE[3], COL_GOLD_LINE[4])

    local orb = CreateFrame("Frame", nil, f)
    orb:SetSize(22, 22)
    orb:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
    T.PaintPanel(orb, { 0.06, 0.08, 0.11, 1.0 }, COL_GOLD_BORDER)
    local orbTex = orb:CreateTexture(nil, "ARTWORK")
    orbTex:SetSize(20, 20)
    orbTex:SetPoint("CENTER", orb, "CENTER", 0, 0)
    orbTex:SetTexture("Interface\\AddOns\\AstralEdge\\Media\\icon")

    local stepLbl = T.CreateLabel(f, 10, COL_CHAMPAGNE, "LEFT")
    stepLbl:SetPoint("LEFT", orb, "RIGHT", 8, 0)
    f._stepLbl = stepLbl

    local closeBtn = T.CreatePill(f, 22, 20, "X", function()
        Tour.Skip()
    end)
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10)
    f._closeBtn = closeBtn

    local titleLbl = T.CreateLabel(f, 13, COL_GOLD_TITLE, "LEFT")
    titleLbl:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -50)
    titleLbl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -50)
    titleLbl:SetWordWrap(true)
    f._titleLbl = titleLbl

    local bodyLbl = T.CreateLabel(f, 10, COL_BODY_TEXT, "LEFT")
    bodyLbl:SetPoint("TOPLEFT", titleLbl, "BOTTOMLEFT", 0, -8)
    bodyLbl:SetPoint("RIGHT", f, "RIGHT", -16, 0)
    bodyLbl:SetWordWrap(true)
    bodyLbl:SetJustifyV("TOP")
    if bodyLbl.SetSpacing then
        pcall(bodyLbl.SetSpacing, bodyLbl, 2)
    end
    f._bodyLbl = bodyLbl

    -- Minimal borderless conditional scan strip (hidden unless scanning or first-time at AH)
    local scanStrip = CreateFrame("Frame", nil, f)
    scanStrip:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 48)
    scanStrip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 48)
    scanStrip:SetHeight(24)
    scanStrip:Hide()
    f._scanStrip = scanStrip

    local progBg = CreateFrame("Frame", nil, scanStrip)
    progBg:SetPoint("TOPLEFT", scanStrip, "TOPLEFT", 0, -1)
    progBg:SetPoint("TOPRIGHT", scanStrip, "TOPRIGHT", 0, -1)
    progBg:SetHeight(4)
    T.PaintPanel(progBg, COL_PROG_TRACK, COL_SUB_BORDER)
    progBg:Hide()
    f._progBg = progBg

    local progFill = progBg:CreateTexture(nil, "OVERLAY")
    progFill:SetPoint("TOPLEFT", progBg, "TOPLEFT", 0, 0)
    progFill:SetPoint("BOTTOMLEFT", progBg, "BOTTOMLEFT", 0, 0)
    progFill:SetWidth(1)
    progFill:SetColorTexture(COL_GOLD_ACCENT[1], COL_GOLD_ACCENT[2], COL_GOLD_ACCENT[3], COL_GOLD_ACCENT[4])
    progFill:Hide()
    f._progFill = progFill

    local statusText = T.CreateLabel(scanStrip, 9, C.muted, "LEFT")
    statusText:SetPoint("LEFT", scanStrip, "LEFT", 0, 0)
    statusText:SetPoint("RIGHT", scanStrip, "RIGHT", 0, 0)
    statusText:SetWordWrap(false)
    f._statusText = statusText

    local scanBtn = T.CreatePill(scanStrip, 104, 21, "Scan AH Now", function()
        if ns.Scanner and ns.Scanner.StartReplicateScan then
            ns.Scanner.StartReplicateScan(true)
            refreshAHStatusBox()
        end
    end)
    scanBtn:SetPoint("RIGHT", scanStrip, "RIGHT", 0, 0)
    scanBtn:SetActive(true, COL_GOLD_ACCENT)
    scanBtn:Hide()
    f._scanBtn = scanBtn

    -- Step 3 center pane Detail <-> Chart preview strip
    local centerFlipStrip = CreateFrame("Frame", nil, f)
    centerFlipStrip:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 48)
    centerFlipStrip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 48)
    centerFlipStrip:SetHeight(24)
    centerFlipStrip:Hide()
    f._centerFlipStrip = centerFlipStrip

    local centerModeLbl = T.CreateLabel(centerFlipStrip, 9, C.muted, "LEFT")
    centerModeLbl:SetPoint("LEFT", centerFlipStrip, "LEFT", 0, 0)
    centerModeLbl:SetText("Viewing: Breakdown Details")
    f._centerModeLbl = centerModeLbl

    local centerFlipBtn = T.CreatePill(centerFlipStrip, 102, 21, "Show Chart", function()
        stopCenterFlip(false)
        if ns.Terminal and ns.Terminal.ToggleCenterMode then
            ns.Terminal.ToggleCenterMode()
        end
        refreshCenterFlipStrip()
        updateHighlight(STEPS[tourStep])
    end)
    centerFlipBtn:SetPoint("RIGHT", centerFlipStrip, "RIGHT", 0, 0)
    centerFlipBtn:SetActive(true, COL_GOLD_ACCENT)
    f._centerFlipBtn = centerFlipBtn

    centerModeLbl:SetPoint("RIGHT", centerFlipBtn, "LEFT", -8, 0)

    local supportBox = CreateFrame("Frame", nil, f)
    supportBox:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 48)
    supportBox:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 48)
    supportBox:SetHeight(58)
    paintInsetBox(supportBox)
    supportBox:Hide()
    f._supportBox = supportBox

    local supLbl = T.CreateLabel(supportBox, 9, COL_CHAMPAGNE, "LEFT")
    supLbl:SetPoint("TOPLEFT", supportBox, "TOPLEFT", 10, -8)
    supLbl:SetText("Discord Support (click box, then Ctrl+C):")

    local discordUrl = "https://discord.gg/nBbJxP29Hp"
    local discordEdit = T.CreateEditBox(supportBox, 266, 20)
    discordEdit:SetPoint("BOTTOMLEFT", supportBox, "BOTTOMLEFT", 10, 8)
    discordEdit:SetText(discordUrl)
    discordEdit:SetCursorPosition(0)
    discordEdit:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
    end)
    discordEdit:SetScript("OnMouseUp", function(self)
        self:SetFocus()
        self:HighlightText()
    end)
    discordEdit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    local resettingDiscord = false
    discordEdit:SetScript("OnTextChanged", function(self)
        if resettingDiscord then
            return
        end
        if self:GetText() ~= discordUrl then
            resettingDiscord = true
            self:SetText(discordUrl)
            self:HighlightText()
            resettingDiscord = false
        end
    end)

    local bugBtn = T.CreatePill(supportBox, 90, 20, "Copy /ae bug", function()
        if SlashCmdList and SlashCmdList["ASTRALEDGE"] then
            SlashCmdList["ASTRALEDGE"]("bug")
        end
    end)
    bugBtn:SetPoint("BOTTOMRIGHT", supportBox, "BOTTOMRIGHT", -8, 8)
    bugBtn:SetActive(true, C.gold)

    -- Subtle footer divider & button row
    local ftrLine = f:CreateTexture(nil, "BORDER")
    ftrLine:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 10, 40)
    ftrLine:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 40)
    ftrLine:SetHeight(1)
    ftrLine:SetColorTexture(COL_GOLD_DIVIDER[1], COL_GOLD_DIVIDER[2], COL_GOLD_DIVIDER[3], COL_GOLD_DIVIDER[4])

    local skipBtn = T.CreatePill(f, 82, 23, "Skip Tour", function()
        Tour.Skip()
    end)
    skipBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 10)
    f._skipBtn = skipBtn

    local nextBtn = T.CreateButton(f, 80, 23, "Next", function()
        if tourStep >= #STEPS then
            Tour.Finish()
        else
            tourStep = tourStep + 1
            renderStep()
        end
    end)
    nextBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 10)
    f._nextBtn = nextBtn

    local backBtn = T.CreatePill(f, 64, 23, "Back", function()
        if tourStep > 1 then
            tourStep = tourStep - 1
            renderStep()
        end
    end)
    backBtn:SetPoint("RIGHT", nextBtn, "LEFT", -6, 0)
    f._backBtn = backBtn

    f:Hide()
    tourCard = f
    return f
end

function Tour.RefreshHighlight()
    if not tourActive then
        return
    end
    updateHighlight(STEPS[tourStep])
    refreshCenterFlipStrip()
end

function Tour.IsActive()
    return tourActive == true
end

function Tour.Start(force)
    if InCombatLockdown and InCombatLockdown() then
        ns.Print("AstralEdge Intro Tour cannot open during combat.")
        return
    end
    autoTriggeredSession = true
    if ns.Terminal and ns.Terminal.Show then
        local anchors = ns.Terminal.GetTourAnchors and ns.Terminal.GetTourAnchors()
        if not anchors or not anchors.frame or not anchors.frame:IsShown() then
            ns.Terminal.Show()
        end
    end
    buildTourCard()
    if force then
        tourStep = 1
    end
    tourActive = true
    if tourShadow then tourShadow:Show() end
    tourCard:Show()
    if tourCard.Raise then
        tourCard:Raise()
    end
    renderStep()
end

function Tour.Skip()
    stopCenterFlip(true)
    lastStepId = nil
    local s = getSettings()
    if s then
        s.tourCompleted = true
    end
    tourActive = false
    if tourCard then tourCard:Hide() end
    if tourShadow then tourShadow:Hide() end
    hideOverlayFrames()
end

function Tour.Finish()
    Tour.Skip()
end

function Tour.OnTerminalHidden()
    stopCenterFlip(true)
    lastStepId = nil
    tourActive = false
    if tourCard then tourCard:Hide() end
    if tourShadow then tourShadow:Hide() end
    hideOverlayFrames()
end

function Tour.MaybeAutoStart()
    local s = getSettings()
    if not s or s.tourCompleted == true or autoTriggeredSession or tourActive then
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    Tour.Start(true)
end

ns.On("SCAN_PROGRESS", function(cur, total, active, label, scanHouse)
    lastScanState.cur = cur or 0
    lastScanState.max = total or 0
    lastScanState.active = active == true
    lastScanState.label = label
    lastScanState.house = scanHouse
    if tourActive then
        refreshAHStatusBox()
    end
end)

ns.On("SCAN_COMPLETE", function()
    lastScanState.active = false
    if tourActive then
        refreshAHStatusBox()
    end
end)

if CreateFrame then
    ahEventFrame = CreateFrame("Frame")
    ahEventFrame:RegisterEvent("AUCTION_HOUSE_SHOW")
    ahEventFrame:RegisterEvent("AUCTION_HOUSE_CLOSED")
    ahEventFrame:SetScript("OnEvent", function()
        if tourActive then
            refreshAHStatusBox()
        end
    end)
end
