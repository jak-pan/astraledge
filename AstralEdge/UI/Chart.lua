local _, ns = ...

local Chart = {}
ns.Chart = Chart

local MAX_SLOTS = 48
local GRID_ROWS = 5
local AREA_COLS = 144
local X_TICKS = 4

local STONE_BASE    = { 0.070, 0.058, 0.042, 0.96 }
local VIGNETTE_BOT  = { 0.050, 0.042, 0.032, 0.62 }
local VIGNETTE_TOP  = { 0.140, 0.110, 0.072, 0.22 }
local PLOT_BORDER   = { 0.760, 0.620, 0.320, 0.95 }
local PLOT_SHEEN    = { 1.000, 0.840, 0.420, 0.16 }
local GRID_WARM     = { 0.720, 0.600, 0.360, 0.16 }
local GRID_VERT     = { 0.720, 0.600, 0.360, 0.09 }
local PARCHMENT     = { 0.820, 0.760, 0.600, 0.95 }
local PARCHMENT_DIM = { 0.680, 0.620, 0.480, 0.85 }

local LINE_GOLD     = { 1.000, 0.800, 0.280, 0.96 }
local LINE_GOLD_HI  = { 1.000, 0.900, 0.520, 1.00 }
local LINE_SHADOW   = { 0.040, 0.030, 0.015, 0.62 }
local SPINE_GOLD    = { 0.940, 0.760, 0.320, 0.22 }

local BULL_RIM      = { 0.400, 0.800, 0.360, 0.94 }
local BULL_WICK     = { 0.480, 0.860, 0.420, 0.92 }
local BULL_BOT      = { 0.130, 0.330, 0.140, 0.96 }
local BULL_TOP      = { 0.280, 0.620, 0.260, 0.98 }

local BEAR_RIM      = { 0.860, 0.340, 0.260, 0.94 }
local BEAR_WICK     = { 0.900, 0.420, 0.320, 0.92 }
local BEAR_BOT      = { 0.380, 0.100, 0.090, 0.96 }
local BEAR_TOP      = { 0.700, 0.220, 0.180, 0.98 }

local DOJI_BAR      = { 0.960, 0.780, 0.260, 0.95 }
local DOJI_WICK     = { 0.900, 0.740, 0.280, 0.80 }

local VOL_BULL_BOT  = { 0.160, 0.380, 0.160, 0.06 }
local VOL_BULL_TOP  = { 0.300, 0.640, 0.280, 0.28 }
local VOL_BEAR_BOT  = { 0.440, 0.140, 0.120, 0.06 }
local VOL_BEAR_TOP  = { 0.740, 0.260, 0.200, 0.28 }
local VOL_GOLD_BOT  = { 0.540, 0.430, 0.180, 0.06 }
local VOL_GOLD_TOP  = { 0.840, 0.680, 0.280, 0.25 }

local function formatCandleTime(ts, timeframe)
    if not ts or ts <= 0 then
        return ""
    end
    local d = date("*t", ts)
    if not d then
        return ""
    end
    if timeframe == "LIVE" then
        return string.format("%02d:%02d:%02d", d.hour, d.min, d.sec)
    elseif timeframe == "1D" then
        return string.format("%02d/%02d", d.month, d.day)
    end
    return string.format("%02d/%02d %02d:00", d.month, d.day, d.hour)
end

local function formatXAxisTick(ts, timeframe, multiDay)
    if not ts or ts <= 0 then
        return ""
    end
    local d = date("*t", ts)
    if not d then
        return ""
    end
    if timeframe == "LIVE" then
        return string.format("%02d:%02d:%02d", d.hour, d.min, d.sec)
    elseif not multiDay and timeframe ~= "1D" then
        return string.format("%02d:%02d", d.hour, d.min)
    end
    return string.format("%02d/%02d", d.month, d.day)
end

local function formatChartPrice(copper, span, colored)
    copper = math.floor(ns.SafeNumber(copper, 0))
    span = math.max(1, ns.SafeNumber(span, 1000))
    local neg = copper < 0
    if neg then
        copper = -copper
    end
    local prefix = neg and "-" or ""
    local icons = (ns.UseCoinIcons and ns.UseCoinIcons()) == true

    if copper >= 10000 then
        local g = copper / 10000
        local fmt = (span < 20000 or g < 10) and "%.2f" or ((span < 200000 or g < 100) and "%.1f" or "%.0f")
        local numStr = string.format(fmt, g)
        if icons then
            return colored and (prefix .. "|cffffffff" .. numStr .. "|r" .. ns.ICON_GOLD) or (prefix .. numStr .. ns.ICON_GOLD)
        end
        return colored and (prefix .. "|cffffd700" .. numStr .. "g|r") or (prefix .. numStr .. "g")
    elseif copper >= 100 then
        local s = copper / 100
        local fmt = (span < 200 or s < 10) and "%.2f" or ((span < 2000) and "%.1f" or "%.0f")
        local numStr = string.format(fmt, s)
        if icons then
            return colored and (prefix .. "|cffffffff" .. numStr .. "|r" .. ns.ICON_SILVER) or (prefix .. numStr .. ns.ICON_SILVER)
        end
        return colored and (prefix .. "|cffc7c7cf" .. numStr .. "s|r") or (prefix .. numStr .. "s")
    else
        local numStr = string.format("%d", copper)
        if icons then
            return colored and (prefix .. "|cffffffff" .. numStr .. "|r" .. ns.ICON_COPPER) or (prefix .. numStr .. ns.ICON_COPPER)
        end
        return colored and (prefix .. "|cffeda55f" .. numStr .. "c|r") or (prefix .. numStr .. "c")
    end
end

local function applyHouseWatermark(tex, house)
    if not tex then
        return
    end
    if house == "H" then
        tex:SetTexture("Interface\\TargetingFrame\\UI-PVP-Horde")
        tex:SetTexCoord(0.02, 0.60, 0.02, 0.60)
    elseif house == "A" then
        tex:SetTexture("Interface\\TargetingFrame\\UI-PVP-Alliance")
        tex:SetTexCoord(0.02, 0.60, 0.02, 0.60)
    else
        tex:SetTexture("Interface\\Icons\\INV_Misc_Coin_02")
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    pcall(tex.SetDesaturated, tex, true)
    tex:SetVertexColor(0.90, 0.76, 0.44, 0.085)
    tex:Show()
end

function Chart.Create(parent)
    local T = ns.Theme
    local C = T.C

    local root = T.CreateInset(parent, 0.80)

    -- 3-row header so framed item icon+title, OHLC HUD, and Blizzard controls stay cleanly separated
    local header = CreateFrame("Frame", nil, root)
    header:SetPoint("TOPLEFT", root, "TOPLEFT", 8, -6)
    header:SetPoint("TOPRIGHT", root, "TOPRIGHT", -8, -6)
    header:SetHeight(56)

    local iconFrame = CreateFrame("Frame", nil, header)
    iconFrame:SetSize(18, 18)
    iconFrame:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 2)
    T.PaintPanel(iconFrame, { 0.10, 0.08, 0.05, 0.96 }, PLOT_BORDER)
    iconFrame:Hide()

    local titleIcon = iconFrame:CreateTexture(nil, "ARTWORK")
    titleIcon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 1, -1)
    titleIcon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 1)
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local title = T.CreateLabel(header, 12, C.gold, "LEFT")
    title:SetPoint("LEFT", iconFrame, "RIGHT", 5, 0)
    title:SetPoint("RIGHT", header, "RIGHT", -4, 0)
    title:SetWordWrap(false)
    title:SetText("Select an item to chart")

    local ohlcHud = T.CreateLabel(header, 10, PARCHMENT_DIM, "LEFT")
    ohlcHud:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -17)
    ohlcHud:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, -17)
    ohlcHud:SetWordWrap(false)
    ohlcHud:SetText("O: --   H: --   L: --   C: --   Qty: --")

    local tfMetaLbl = T.CreateLabel(header, 9, PARCHMENT_DIM, "LEFT")
    tfMetaLbl:SetWordWrap(false)
    tfMetaLbl:SetText("")
    tfMetaLbl:Hide()

    local defaultHouse = (ns.DB and ns.DB.settings and ns.DB.settings.chartHouse)
        or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse())
        or "H"

    local savedStyle = (ns.DB and ns.DB.settings and ns.DB.settings.chartStyle) or "OHLC"
    if savedStyle == "LINE" then
        savedStyle = "LINE"
    else
        savedStyle = "OHLC"
    end

    local savedTf = (ns.DB and ns.DB.settings and ns.DB.settings.chartTimeframe) or "1H"
    if savedTf ~= "1H" and savedTf ~= "4H" and savedTf ~= "1D" then
        savedTf = "1H"
    end

    local widget = {
        frame = root,
        itemID = nil,
        house = defaultHouse,
        compareHouse = (ns.DB and ns.DB.settings and ns.DB.settings.chartCompareHouse) or "NONE",
        timeframe = savedTf,
        _lastHistTf = savedTf,
        chartStyle = savedStyle,
        candles = {},
        compareMap = {},
        slots = {},
        spineSegs = {},
        lineSegs = {},
        lineShadows = {},
        areaCols = {},
        overlaySegs = {},
        gridLines = {},
        gridLabels = {},
        vGridLines = {},
        xAxisLabels = {},
        _pointXs = {},
        _pointYs = {},
        _layoutRetryPending = false,
        _drawCount = 0,
        _startIdx = 1,
        _startX = 0,
        _slotW = 1,
        _titleRightInset = 4,
    }

    -- Row 3/4: Responsive Blizzard controls (1-row on wide windows, 2-row on compact windows)
    local row3Y = -33
    local function getChartAccessibleSet()
        local list = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
        local set = {}
        for i = 1, #list do
            set[list[i]] = true
        end
        return set, list
    end

    local function attachChartTip(btn, title, body)
        if not btn or not btn.HookScript then
            return
        end
        btn:HookScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(title, 1, 0.82, 0)
                if body and body ~= "" then
                    GameTooltip:AddLine(body, 0.82, 0.85, 0.90, true)
                end
                GameTooltip:Show()
            end
        end)
        btn:HookScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
    end

    local houseBar, houseBtns = T.CreateSegmentedBar(header, 20, {
        { key = "A",  label = "A",  w = 26, onClick = function() widget.house = "A";  if ns.DB and ns.DB.settings then ns.DB.settings.chartHouse = "A"  end; widget:Refresh() end },
        { key = "H",  label = "H",  w = 26, onClick = function() widget.house = "H";  if ns.DB and ns.DB.settings then ns.DB.settings.chartHouse = "H"  end; widget:Refresh() end },
        { key = "BW", label = "BW", w = 34, onClick = function() widget.house = "BW"; if ns.DB and ns.DB.settings then ns.DB.settings.chartHouse = "BW" end; widget:Refresh() end },
    })
    attachChartTip(houseBtns["A"], "Alliance Auction House", "Show price history on the Alliance AH (5% cut).")
    attachChartTip(houseBtns["H"], "Horde Auction House", "Show price history on the Horde AH (5% cut).")
    attachChartTip(houseBtns["BW"], "Blackwater Neutral AH", "Show price history on the Neutral Blackwater AH - Booty Bay, Gadgetzan, Everlook, Ratchet (15% cut).")

    local cmpOrder = { "NONE", "A", "H", "BW" }
    local cmpLabels = { NONE = "vs None", A = "vs A", H = "vs H", BW = "vs BW" }
    local cmpBtn = T.CreatePill(header, 64, 20, cmpLabels[widget.compareHouse] or "vs None", function()
        local accSet = getChartAccessibleSet()
        local avail = { "NONE" }
        for i = 2, #cmpOrder do
            local k = cmpOrder[i]
            if accSet[k] then
                avail[#avail + 1] = k
            end
        end
        local idx = 1
        for i = 1, #avail do
            if avail[i] == widget.compareHouse then idx = i break end
        end
        local nxt = avail[(idx % #avail) + 1]
        widget.compareHouse = nxt
        if ns.DB and ns.DB.settings then
            ns.DB.settings.chartCompareHouse = nxt
        end
        widget:Refresh()
    end)
    attachChartTip(cmpBtn, "Cross-House Price Overlay", "Click to overlay another Auction House's price line on this chart to compare cross-AH spreads over time.")

    local styleBar, styleBtns = T.CreateSegmentedBar(header, 20, {
        { key = "OHLC", label = "OHLC", w = 48, onClick = function() widget.chartStyle = "OHLC"; if ns.DB and ns.DB.settings then ns.DB.settings.chartStyle = "OHLC" end; widget:Refresh() end },
        { key = "LINE", label = "Line", w = 40, onClick = function() widget.chartStyle = "LINE"; if ns.DB and ns.DB.settings then ns.DB.settings.chartStyle = "LINE" end; widget:Refresh() end },
    })
    attachChartTip(styleBtns["OHLC"], "OHLC Candlesticks", "Open / High / Low / Close candles. Green = closed higher than open; Red = closed lower; wicks show min/max range.")
    attachChartTip(styleBtns["LINE"], "Closing Price Line", "Simplified line graph of closing prices over time.")

    local tfBar, tfBtns = T.CreateSegmentedBar(header, 20, {
        { key = "LIVE", label = "Live", w = 42, onClick = function()
            if not (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH()) then
                return
            end
            widget.timeframe = "LIVE"
            if ns.HouseDetect.GetPhysicalHouse then
                local phys = ns.HouseDetect.GetPhysicalHouse()
                if phys then
                    widget.house = phys
                end
            end
            widget:Refresh()
        end },
        { key = "1H",   label = "1H",   w = 32, onClick = function() widget.timeframe = "1H"; widget._lastHistTf = "1H"; if ns.DB and ns.DB.settings then ns.DB.settings.chartTimeframe = "1H" end; widget:Refresh() end },
        { key = "4H",   label = "4H",   w = 32, onClick = function() widget.timeframe = "4H"; widget._lastHistTf = "4H"; if ns.DB and ns.DB.settings then ns.DB.settings.chartTimeframe = "4H" end; widget:Refresh() end },
        { key = "1D",   label = "1D",   w = 32, onClick = function() widget.timeframe = "1D"; widget._lastHistTf = "1D"; if ns.DB and ns.DB.settings then ns.DB.settings.chartTimeframe = "1D" end; widget:Refresh() end },
    })
    attachChartTip(tfBtns["1H"], "1-Hour Candles", "Aggregates scanned AH prices into 1-hour intervals.")
    attachChartTip(tfBtns["4H"], "4-Hour Candles", "Aggregates scanned AH prices into 4-hour intervals.")
    attachChartTip(tfBtns["1D"], "1-Day Candles", "Aggregates scanned AH prices into daily candles over multiple weeks.")

    if tfBtns["LIVE"] then
        local liveBtn = tfBtns["LIVE"]
        if liveBtn.SetMotionScriptsWhileDisabled then
            pcall(liveBtn.SetMotionScriptsWhileDisabled, liveBtn, true)
        end
        liveBtn:HookScript("OnEnter", function(self)
            if not GameTooltip then
                return
            end
            local isAtAH = (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH()) == true
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Live 10s Candles", 1, 0.82, 0)
            if isAtAH then
                GameTooltip:AddLine("Streams ~1.5s live prices into 10-second candles (15m rolling window).", 0.15, 0.85, 0.65, true)
                GameTooltip:AddLine("Kept in memory only and cleared when leaving the AH.", 0.78, 0.80, 0.85, true)
            else
                GameTooltip:AddLine("Only available while standing at an Auction House.", 1.0, 0.36, 0.36, true)
            end
            GameTooltip:Show()
        end)
        liveBtn:HookScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
    end

    local function layoutToolbar()
        local hw = header:GetWidth() or 320
        houseBar:ClearAllPoints()
        cmpBtn:ClearAllPoints()
        styleBar:ClearAllPoints()
        tfBar:ClearAllPoints()
        tfMetaLbl:ClearAllPoints()

        if hw >= 410 then
            header:SetHeight(56)
            houseBar:SetPoint("TOPLEFT", header, "TOPLEFT", 0, row3Y)
            cmpBtn:SetPoint("LEFT", houseBar, "RIGHT", 5, 0)
            styleBar:SetPoint("LEFT", cmpBtn, "RIGHT", 5, 0)
            tfBar:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, row3Y)
            tfMetaLbl:Hide()
            widget._toolbarMode = "ONE_ROW"
        else
            header:SetHeight(78)
            houseBar:SetPoint("TOPLEFT", header, "TOPLEFT", 0, row3Y)
            cmpBtn:SetPoint("LEFT", houseBar, "RIGHT", 5, 0)
            styleBar:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, row3Y)
            tfBar:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, -55)
            tfMetaLbl:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -59)
            tfMetaLbl:SetPoint("RIGHT", tfBar, "LEFT", -6, 0)
            tfMetaLbl:Show()
            widget._toolbarMode = "TWO_ROW"
        end
    end
    layoutToolbar()

    -- Classic Carved-Stone Plot Canvas with Beveled Antique-Gold Tooltip Border
    local okBd, plot = pcall(CreateFrame, "Frame", nil, root, "BackdropTemplate")
    if not okBd or not plot then
        plot = CreateFrame("Frame", nil, root)
    end
    plot:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -4)
    plot:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -54, 32)
    plot:EnableMouse(true)

    local hasNativeBackdrop = false
    if plot.SetBackdrop then
        local okSet = pcall(plot.SetBackdrop, plot, {
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        if okSet then
            pcall(plot.SetBackdropBorderColor, plot, PLOT_BORDER[1], PLOT_BORDER[2], PLOT_BORDER[3], PLOT_BORDER[4])
            hasNativeBackdrop = true
        end
    end
    if not hasNativeBackdrop then
        T.PaintPanel(plot, STONE_BASE, PLOT_BORDER)
    end

    local baseBg = plot:CreateTexture(nil, "BACKGROUND", nil, -3)
    baseBg:SetPoint("TOPLEFT", plot, "TOPLEFT", 3, -3)
    baseBg:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -3, 3)
    baseBg:SetColorTexture(STONE_BASE[1], STONE_BASE[2], STONE_BASE[3], STONE_BASE[4])

    local stoneBg = plot:CreateTexture(nil, "BACKGROUND", nil, -2)
    stoneBg:SetPoint("TOPLEFT", plot, "TOPLEFT", 3, -3)
    stoneBg:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -3, 3)
    pcall(stoneBg.SetTexture, stoneBg, "Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
    pcall(stoneBg.SetHorizTile, stoneBg, true)
    pcall(stoneBg.SetVertTile, stoneBg, true)
    stoneBg:SetVertexColor(0.28, 0.23, 0.18, 0.95)

    local vignetteBg = plot:CreateTexture(nil, "BACKGROUND", nil, -1)
    vignetteBg:SetPoint("TOPLEFT", plot, "TOPLEFT", 3, -3)
    vignetteBg:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -3, 3)
    T.ApplyVerticalGradient(vignetteBg, VIGNETTE_BOT, VIGNETTE_TOP)

    local watermark = plot:CreateTexture(nil, "BACKGROUND", nil, 0)
    watermark:SetSize(72, 72)
    watermark:SetPoint("CENTER", plot, "CENTER", 0, 10)
    watermark:Hide()

    local topSheen = plot:CreateTexture(nil, "BORDER")
    topSheen:SetPoint("TOPLEFT", plot, "TOPLEFT", 4, -3)
    topSheen:SetPoint("TOPRIGHT", plot, "TOPRIGHT", -4, -3)
    topSheen:SetHeight(1)
    topSheen:SetColorTexture(PLOT_SHEEN[1], PLOT_SHEEN[2], PLOT_SHEEN[3], PLOT_SHEEN[4])

    local axisBg = CreateFrame("Frame", nil, root)
    axisBg:SetPoint("TOPLEFT", plot, "TOPRIGHT", 2, 0)
    axisBg:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -4, 32)

    -- X-axis time ticks & faint ledger vertical time guides
    for i = 1, X_TICKS do
        local xLbl = T.CreateLabel(root, 8, PARCHMENT_DIM, "CENTER")
        xLbl:SetWordWrap(false)
        xLbl:Hide()
        widget.xAxisLabels[i] = xLbl

        local vLine = plot:CreateTexture(nil, "BACKGROUND", nil, 1)
        vLine:SetColorTexture(GRID_VERT[1], GRID_VERT[2], GRID_VERT[3], GRID_VERT[4])
        vLine:SetWidth(1)
        vLine:Hide()
        widget.vGridLines[i] = vLine
    end

    -- Bottom cross-AH comparison strip
    local footer = T.CreateLabel(root, 10, PARCHMENT_DIM, "LEFT")
    footer:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 8, 5)
    footer:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -8, 5)
    footer:SetWordWrap(false)
    footer:SetText("")

    -- Empty state & single-snapshot note
    local emptyLbl = T.CreateLabel(plot, 11, PARCHMENT_DIM, "CENTER")
    emptyLbl:SetPoint("LEFT", plot, "LEFT", 14, 0)
    emptyLbl:SetPoint("RIGHT", plot, "RIGHT", -14, 0)
    emptyLbl:SetText("Select an item on the left (or run a scan) to view price history.")
    emptyLbl:Show()

    local noteLbl = T.CreateLabel(plot, 9, PARCHMENT_DIM, "LEFT")
    noteLbl:SetPoint("TOPLEFT", plot, "TOPLEFT", 8, -7)
    noteLbl:SetText("")
    noteLbl:Hide()

    local singleLine = plot:CreateTexture(nil, "ARTWORK")
    singleLine:SetColorTexture(LINE_GOLD[1], LINE_GOLD[2], LINE_GOLD[3], 0.42)
    singleLine:SetHeight(1)
    singleLine:Hide()

    -- Pre-allocate 5 horizontal ledger gridlines & parchment price labels
    for i = 1, GRID_ROWS do
        local line = plot:CreateTexture(nil, "BACKGROUND", nil, 1)
        line:SetColorTexture(GRID_WARM[1], GRID_WARM[2], GRID_WARM[3], GRID_WARM[4])
        line:SetHeight(1)
        widget.gridLines[i] = line

        local lbl = T.CreateLabel(axisBg, 9, PARCHMENT, "LEFT")
        widget.gridLabels[i] = lbl
    end

    -- Pre-allocate area fill columns (interpolated smooth vertical gradient under Line curve)
    for i = 1, AREA_COLS do
        local colTex = plot:CreateTexture(nil, "BACKGROUND", nil, 2)
        colTex:Hide()
        widget.areaCols[i] = colTex
    end

    -- Pre-allocate 7d median line + tag, volume divider, and last-price line + Y-axis badge
    local medianLine = plot:CreateTexture(nil, "ARTWORK", nil, 0)
    medianLine:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.36)
    medianLine:SetHeight(1)
    medianLine:Hide()

    local medianLbl = T.CreateLabel(plot, 8, C.gold, "LEFT")
    medianLbl:SetAlpha(0.82)
    medianLbl:SetText("7d Med")
    medianLbl:Hide()

    local volDivider = plot:CreateTexture(nil, "BACKGROUND", nil, 3)
    volDivider:SetColorTexture(PLOT_BORDER[1], PLOT_BORDER[2], PLOT_BORDER[3], 0.28)
    volDivider:SetHeight(1)
    volDivider:Hide()

    local volLbl = T.CreateLabel(plot, 8, PARCHMENT_DIM, "LEFT")
    volLbl:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 6, 5)
    volLbl:SetAlpha(0.55)
    volLbl:SetText("Listed")
    volLbl:Hide()

    local lastLine = plot:CreateTexture(nil, "ARTWORK", nil, 0)
    lastLine:SetColorTexture(LINE_GOLD[1], LINE_GOLD[2], LINE_GOLD[3], 0.35)
    lastLine:SetHeight(1)
    lastLine:Hide()

    local lastPriceTag = CreateFrame("Frame", nil, axisBg)
    lastPriceTag:SetSize(48, 15)
    lastPriceTag:SetFrameLevel((axisBg:GetFrameLevel() or 2) + 3)
    T.PaintPanel(lastPriceTag, { 0.16, 0.12, 0.06, 0.96 }, LINE_GOLD)
    local lastPriceLbl = T.CreateLabel(lastPriceTag, 9, LINE_GOLD_HI, "CENTER")
    lastPriceLbl:SetAllPoints(lastPriceTag)
    lastPriceLbl:SetWordWrap(false)
    lastPriceTag:Hide()

    -- Pre-allocate 48 recycled candle/line slots + spine/line/compare segments
    local canLine = (plot.CreateLine ~= nil)
    for i = 1, MAX_SLOTS do
        local wickTop = plot:CreateTexture(nil, "ARTWORK", nil, 1)
        local wickBot = plot:CreateTexture(nil, "ARTWORK", nil, 1)
        local rim = plot:CreateTexture(nil, "ARTWORK", nil, 2)
        local body = plot:CreateTexture(nil, "ARTWORK", nil, 3)
        local dot = plot:CreateTexture(nil, "ARTWORK", nil, 4)
        local vol = plot:CreateTexture(nil, "BACKGROUND", nil, 3)
        wickTop:Hide()
        wickBot:Hide()
        rim:Hide()
        body:Hide()
        dot:Hide()
        vol:Hide()
        widget.slots[i] = {
            wickTop = wickTop,
            wickBot = wickBot,
            rim = rim,
            body = body,
            dot = dot,
            vol = vol,
        }

        if i < MAX_SLOTS then
            if canLine then
                local spine = plot:CreateLine(nil, "ARTWORK", nil, 0)
                spine:SetThickness(1.2)
                spine:SetColorTexture(SPINE_GOLD[1], SPINE_GOLD[2], SPINE_GOLD[3], SPINE_GOLD[4])
                spine:Hide()
                widget.spineSegs[i] = spine

                local sh = plot:CreateLine(nil, "ARTWORK", nil, 2)
                sh:SetThickness(2.6)
                sh:SetColorTexture(LINE_SHADOW[1], LINE_SHADOW[2], LINE_SHADOW[3], LINE_SHADOW[4])
                sh:Hide()
                widget.lineShadows[i] = sh

                local ls = plot:CreateLine(nil, "ARTWORK", nil, 3)
                ls:SetThickness(2.0)
                ls:SetColorTexture(LINE_GOLD[1], LINE_GOLD[2], LINE_GOLD[3], LINE_GOLD[4])
                ls:Hide()
                widget.lineSegs[i] = ls

                local seg = plot:CreateLine(nil, "OVERLAY")
                seg:SetThickness(1.5)
                seg:SetColorTexture(C.alliance[1], C.alliance[2], C.alliance[3], 0.85)
                seg:Hide()
                widget.overlaySegs[i] = seg
            else
                local pt = plot:CreateTexture(nil, "ARTWORK", nil, 3)
                pt:SetSize(3, 3)
                pt:Hide()
                widget.lineSegs[i] = pt

                local dotCmp = plot:CreateTexture(nil, "OVERLAY")
                dotCmp:SetSize(4, 4)
                dotCmp:Hide()
                widget.overlaySegs[i] = dotCmp
            end
        end
    end

    -- Hover crosshair, vertical candlelight slice highlight, and beacon point
    local hoverBand = plot:CreateTexture(nil, "BACKGROUND", nil, 4)
    hoverBand:SetColorTexture(1.0, 0.85, 0.35, 0.065)
    hoverBand:Hide()

    local crossV = plot:CreateTexture(nil, "OVERLAY", nil, 0)
    crossV:SetColorTexture(1.0, 0.84, 0.36, 0.26)
    crossV:SetWidth(1)
    crossV:Hide()

    local crossH = plot:CreateTexture(nil, "OVERLAY", nil, 0)
    crossH:SetColorTexture(1.0, 0.84, 0.36, 0.20)
    crossH:SetHeight(1)
    crossH:Hide()

    local hoverDotOuter = plot:CreateTexture(nil, "OVERLAY", nil, 1)
    hoverDotOuter:SetSize(7, 7)
    hoverDotOuter:SetColorTexture(0.08, 0.06, 0.03, 0.95)
    hoverDotOuter:Hide()

    local hoverDotInner = plot:CreateTexture(nil, "OVERLAY", nil, 2)
    hoverDotInner:SetSize(5, 5)
    hoverDotInner:SetColorTexture(LINE_GOLD_HI[1], LINE_GOLD_HI[2], LINE_GOLD_HI[3], 1)
    hoverDotInner:Hide()

    local hoverIndex = nil

    local function updateHeaderButtons()
        local isAtAH = (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH()) == true
        if not isAtAH and widget.timeframe == "LIVE" then
            widget.timeframe = widget._lastHistTf or "1H"
        elseif isAtAH and widget.timeframe == "LIVE" and ns.HouseDetect and ns.HouseDetect.GetPhysicalHouse then
            local phys = ns.HouseDetect.GetPhysicalHouse()
            if phys then
                widget.house = phys
            end
        end
        local accSet = getChartAccessibleSet()
        if widget.house and not accSet[widget.house] and ns.HouseDetect and ns.HouseDetect.GetFactionHouse then
            widget.house = ns.HouseDetect.GetFactionHouse()
        end
        if widget.compareHouse and widget.compareHouse ~= "NONE" and not accSet[widget.compareHouse] then
            widget.compareHouse = "NONE"
        end
        local segSpecs = {
            { key = "A",  w = 26 },
            { key = "H",  w = 26 },
            { key = "BW", w = 34 },
        }
        local x = 0
        local visCount = 0
        for i = 1, #segSpecs do
            local sp = segSpecs[i]
            local btn = houseBtns[sp.key]
            if btn then
                if accSet[sp.key] then
                    btn:ClearAllPoints()
                    btn:SetPoint("LEFT", houseBar, "LEFT", x, 0)
                    btn:Show()
                    x = x + sp.w + 2
                    visCount = visCount + 1
                    local rgb = ns.HOUSE_RGB[sp.key] or C.gold
                    btn:SetActive(widget.house == sp.key, { rgb[1], rgb[2], rgb[3], 1 })
                else
                    btn:Hide()
                end
            end
        end
        houseBar:SetWidth(math.max(10, visCount > 0 and (x - 2) or 10))
        local cKey = widget.compareHouse or "NONE"
        cmpBtn:SetText(cmpLabels[cKey] or "vs None")
        if cKey == "NONE" then
            cmpBtn:SetActive(false)
        else
            local rgb = ns.HOUSE_RGB[cKey] or C.gold
            cmpBtn:SetActive(true, { rgb[1], rgb[2], rgb[3], 1 })
        end
        for sk, btn in pairs(styleBtns) do
            btn:SetActive(widget.chartStyle == sk, C.gold)
        end
        for tf, btn in pairs(tfBtns) do
            if tf == "LIVE" then
                if isAtAH then
                    if btn.Enable then btn:Enable() end
                    if btn.SetAlpha then btn:SetAlpha(1.0) end
                    btn:SetActive(widget.timeframe == "LIVE", C.gold)
                else
                    if btn.Disable then btn:Disable() end
                    if btn.SetAlpha then btn:SetAlpha(0.35) end
                    btn:SetActive(false)
                end
            else
                btn:SetActive(widget.timeframe == tf, C.gold)
            end
        end
    end

    local function updateHudForCandle(c, idx)
        if not c then
            if widget.chartStyle == "OHLC" then
                ohlcHud:SetText("O: --   H: --   L: --   C: --   Qty: --")
            else
                ohlcHud:SetText("Price: --   Qty: --")
            end
            return
        end
        local span = widget._priceSpan or 0
        local cmpText = ""
        if widget.compareHouse ~= "NONE" and widget.compareHouse ~= widget.house then
            local cmpP = widget.compareMap[c[1]]
            if cmpP then
                cmpText = string.format("   %s: %s", widget.compareHouse, formatChartPrice(cmpP, span, true))
            end
        end

        if widget.chartStyle == "OHLC" then
            ohlcHud:SetText(string.format(
                "%s   O:%s  H:%s  L:%s  C:%s  Qty:%d%s",
                formatCandleTime(c[1], widget.timeframe),
                formatChartPrice(c[2], span, false),
                formatChartPrice(c[3], span, false),
                formatChartPrice(c[4], span, false),
                formatChartPrice(c[5], span, true),
                c[6] or 0,
                cmpText
            ))
            return
        end

        local pctStr = ""
        local baseCandle = widget.candles and widget.candles[widget._startIdx or 1]
        if baseCandle and (baseCandle[5] or 0) > 0 and idx and idx > (widget._startIdx or 1) then
            local pct = ((c[5] - baseCandle[5]) / baseCandle[5]) * 100
            if pct >= 0.5 then
                pctStr = string.format(" (|cff60cf56+%.1f%%|r)", pct)
            elseif pct <= -0.5 then
                pctStr = string.format(" (|cffdf5846%.1f%%|r)", pct)
            else
                pctStr = " (0%)"
            end
        end
        local rngStr = ""
        if (c[3] or 0) > (c[4] or 0) then
            rngStr = string.format("   Rng:%s-%s", formatChartPrice(c[4], span, false), formatChartPrice(c[3], span, false))
        end
        ohlcHud:SetText(string.format(
            "%s   Price: %s%s%s   Qty:%d%s",
            formatCandleTime(c[1], widget.timeframe),
            formatChartPrice(c[5], span, true),
            pctStr,
            rngStr,
            c[6] or 0,
            cmpText
        ))
    end

    local function pickBestHouseForItem(itemID, preferred)
        if not itemID then
            return preferred
        end
        if not (ns.HouseDetect and ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode()) then
            return preferred
        end
        local cur = ns.DB.GetCandles(itemID, preferred, widget.timeframe)
        if cur and #cur > 0 then
            return preferred
        end
        local active = ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse() or nil
        local _, accList = getChartAccessibleSet()
        local order = { active }
        for i = 1, #accList do
            order[#order + 1] = accList[i]
        end
        for i = 1, #order do
            local h = order[i]
            if h and h ~= preferred then
                local c = ns.DB.GetCandles(itemID, h, widget.timeframe)
                if c and #c > 0 then
                    return h
                end
            end
        end
        return preferred
    end

    function widget:SetHouse(house)
        if house and house ~= self.house then
            self.house = house
            self:Refresh()
        end
    end

    function widget:SetCompareHouse(cmpHouse)
        if cmpHouse and cmpHouse ~= self.compareHouse then
            self.compareHouse = cmpHouse
            if ns.DB and ns.DB.settings then
                ns.DB.settings.chartCompareHouse = cmpHouse
            end
            self:Refresh()
        end
    end

    function widget:SetItem(itemID)
        self.itemID = itemID
        if itemID then
            self.house = pickBestHouseForItem(itemID, self.house)
        end
        self:Refresh()
    end

    function widget:SetRightHeaderInset(px)
        self._titleRightInset = px or 4
        title:SetPoint("RIGHT", header, "RIGHT", -(self._titleRightInset or 4), 0)
    end

    function widget:SyncLiveFastMode()
        if not ns.Scanner or not ns.Scanner.SetLiveFastMode then
            return
        end
        local isAtAH = (ns.HouseDetect and ns.HouseDetect.IsAtAH and ns.HouseDetect.IsAtAH() == true)
        local isShown = (root.IsVisible and root:IsVisible() == true) or false
        ns.Scanner.SetLiveFastMode(self.timeframe == "LIVE" and isShown and isAtAH)
    end

    function widget:Refresh()
        layoutToolbar()
        updateHeaderButtons()
        self:SyncLiveFastMode()

        for i = 1, MAX_SLOTS do
            local s = self.slots[i]
            s.wickTop:Hide()
            s.wickBot:Hide()
            s.rim:Hide()
            s.body:Hide()
            s.dot:Hide()
            s.vol:Hide()
            if self.spineSegs[i] then
                self.spineSegs[i]:Hide()
            end
            if self.lineShadows[i] then
                self.lineShadows[i]:Hide()
            end
            if self.lineSegs[i] then
                self.lineSegs[i]:Hide()
            end
            if self.overlaySegs[i] then
                self.overlaySegs[i]:Hide()
            end
        end
        for i = 1, AREA_COLS do
            if self.areaCols[i] then
                self.areaCols[i]:Hide()
            end
        end
        for i = 1, X_TICKS do
            if self.xAxisLabels[i] then
                self.xAxisLabels[i]:Hide()
            end
            if self.vGridLines[i] then
                self.vGridLines[i]:Hide()
            end
        end
        medianLine:Hide()
        medianLbl:Hide()
        volDivider:Hide()
        volLbl:Hide()
        lastLine:Hide()
        lastPriceTag:Hide()
        singleLine:Hide()
        noteLbl:Hide()
        hoverBand:Hide()
        hoverDotOuter:Hide()
        hoverDotInner:Hide()
        wipe(self._pointXs)
        wipe(self._pointYs)

        if not self.itemID then
            iconFrame:Hide()
            watermark:Hide()
            tfMetaLbl:SetText("")
            title:ClearAllPoints()
            title:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
            title:SetPoint("RIGHT", header, "RIGHT", -(self._titleRightInset or 4), 0)
            title:SetText("Select an item to chart")
            updateHudForCandle(nil)
            footer:SetText("")
            emptyLbl:Show()
            return
        end

        applyHouseWatermark(watermark, self.house)

        local ico = (ns.Compat and ns.Compat.GetItemIcon) and ns.Compat.GetItemIcon(self.itemID) or nil
        local _, _, qual = ns.Compat.GetItemInfo(self.itemID)
        title:ClearAllPoints()
        if ico then
            titleIcon:SetTexture(ico)
            local borderCol = PLOT_BORDER
            if qual and GetItemQualityColor then
                local okQ, qr, qg, qb = pcall(GetItemQualityColor, qual)
                if okQ and qr then
                    borderCol = { qr, qg, qb, 0.92 }
                end
            end
            T.PaintPanel(iconFrame, { 0.10, 0.08, 0.05, 0.96 }, borderCol)
            iconFrame:Show()
            title:SetPoint("LEFT", iconFrame, "RIGHT", 5, 0)
        else
            iconFrame:Hide()
            title:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
        end
        title:SetPoint("RIGHT", header, "RIGHT", -(self._titleRightInset or 4), 0)

        local itemName = ns.Compat.GetItemName(self.itemID)
        local houseName = ns.HOUSE_NAME[self.house] or self.house
        local hCol = ns.HOUSE_COLOR[self.house] or "|cffffffff"
        title:SetText(string.format("%s  %s[%s]|r", itemName, hCol, houseName))

        local candles = ns.DB.GetCandles(self.itemID, self.house, self.timeframe)
        self.candles = candles

        wipe(self.compareMap)
        if self.compareHouse ~= "NONE" and self.compareHouse ~= self.house then
            local cmpCandles = ns.DB.GetCandles(self.itemID, self.compareHouse, self.timeframe)
            for i = 1, #cmpCandles do
                self.compareMap[cmpCandles[i][1]] = cmpCandles[i][5]
            end
        end

        local arb, quotes = ns.Pricing.ComputeArbitrage(self.itemID)
        local _, accList = getChartAccessibleSet()
        local qParts = {}
        for i = 1, #accList do
            local h = accList[i]
            local q = quotes and quotes[h]
            qParts[#qParts + 1] = string.format(
                "%s:%s",
                h,
                (q and q.p and q.p > 0) and (ns.FormatMoneyShort(q.p, true) .. "(" .. ns.FormatAge(ns.GetNow() - (q.t or 0)) .. ")") or "--"
            )
        end
        local qStr = table.concat(qParts, "  ")
        if arb then
            qStr = qStr .. string.format("   |cff59cf5cArb %s->%s +%s (%s)|r", arb.src, arb.dst, ns.FormatMoneyShort(arb.profit, false), ns.FormatPct(arb.roi))
        end
        footer:SetText(qStr)

        local count = #candles
        if count == 0 then
            if self.timeframe == "LIVE" then
                emptyLbl:SetText("Streaming live 10s candles (~1.5s updates)...")
            else
                emptyLbl:SetText("No snapshots for " .. itemName .. " on " .. houseName .. " yet.")
            end
            emptyLbl:Show()
            updateHudForCandle(nil)
            return
        end
        emptyLbl:Hide()

        local w = plot:GetWidth()
        local h = plot:GetHeight()
        if not w or w < 40 or not h or h < 40 then
            if not self._layoutRetryPending and C_Timer and C_Timer.After then
                self._layoutRetryPending = true
                C_Timer.After(0.05, function()
                    self._layoutRetryPending = false
                    if self.itemID then
                        self:Refresh()
                    end
                end)
            end
            return
        end

        local volH = math.max(14, math.floor(h * 0.14))
        local padTop = 10
        local padBot = volH + 7
        local priceHeight = math.max(20, h - padTop - padBot)

        local q = ns.DB.GetQuote(self.itemID, self.house)
        local med = q and q.m or nil

        local drawCount = math.min(count, MAX_SLOTS)
        local startIdx = count - drawCount + 1
        self._drawCount = drawCount
        self._startIdx = startIdx

        local minP, maxP = candles[startIdx][4], candles[startIdx][3]
        local maxVol = 1
        for sIdx = 1, drawCount do
            local c = candles[startIdx + sIdx - 1]
            if c[4] < minP then minP = c[4] end
            if c[3] > maxP then maxP = c[3] end
            if (c[6] or 0) > maxVol then maxVol = c[6] end
            local cmpP = self.compareMap[c[1]]
            if cmpP then
                if cmpP < minP then minP = cmpP end
                if cmpP > maxP then maxP = cmpP end
            end
        end
        if med and med > 0 then
            if med < minP then minP = med end
            if med > maxP then maxP = med end
        end

        if maxP <= minP then
            maxP = minP + math.max(10, math.floor(minP * 0.10))
            minP = math.max(0, minP - math.max(10, math.floor(minP * 0.10)))
        else
            local pad = (maxP - minP) * 0.08
            minP = math.max(0, minP - pad)
            maxP = maxP + pad
        end

        local priceSpan = math.max(1, maxP - minP)
        self._priceSpan = priceSpan

        local function priceToY(p)
            local ratio = (p - minP) / priceSpan
            return padBot + math.max(1, math.min(priceHeight - 1, ratio * priceHeight))
        end

        local gridYs = {}
        for i = 1, GRID_ROWS do
            local frac = (i - 1) / (GRID_ROWS - 1)
            local y = padBot + frac * priceHeight
            gridYs[i] = y
            local pVal = minP + frac * (maxP - minP)
            local line = self.gridLines[i]
            line:ClearAllPoints()
            line:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 4, y)
            line:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -4, y)
            line:Show()

            local lbl = self.gridLabels[i]
            lbl:ClearAllPoints()
            lbl:SetPoint("LEFT", axisBg, "BOTTOMLEFT", 4, y)
            lbl:SetText(formatChartPrice(pVal, priceSpan, false))
            lbl:Show()
        end

        if med and med > 0 then
            local my = priceToY(med)
            medianLine:ClearAllPoints()
            medianLine:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 4, my)
            medianLine:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -4, my)
            medianLine:Show()

            medianLbl:ClearAllPoints()
            if my < h - 16 then
                medianLbl:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 6, my + 2)
            else
                medianLbl:SetPoint("TOPLEFT", plot, "BOTTOMLEFT", 6, my - 2)
            end
            medianLbl:Show()
        end

        local padL = 10
        local padR = 10
        local usableW = math.max(10, w - padL - padR)
        local isOHLC = (self.chartStyle == "OHLC")
        local slotW = isOHLC and math.min(18, usableW / math.max(1, drawCount)) or (usableW / math.max(1, drawCount))
        local startX = isOHLC and (padL + math.max(0, usableW - drawCount * slotW)) or padL
        local bodyW = isOHLC and math.max(3, math.min(9, math.floor(slotW * 0.54))) or math.max(2, math.min(3, math.floor(slotW * 0.22)))
        self._startX = startX
        self._slotW = slotW
        tfMetaLbl:SetText(string.format("%s %s  •  %d pts", self.timeframe, isOHLC and "Candles" or "Line", drawCount))

        volDivider:ClearAllPoints()
        volDivider:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 4, volH + 5)
        volDivider:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -4, volH + 5)
        volDivider:Show()
        volLbl:Show()

        if drawCount == 1 then
            local sy = priceToY(candles[startIdx][5])
            singleLine:ClearAllPoints()
            singleLine:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 4, sy)
            singleLine:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -4, sy)
            singleLine:Show()
            if self.timeframe == "LIVE" then
                noteLbl:SetText("Live 10s candles (~1.5s updates at AH — cleared on AH close)")
            else
                noteLbl:SetText("1 snapshot so far — hourly/daily candles build over time")
            end
            noteLbl:Show()
        end

        for sIdx = 1, drawCount do
            local c = candles[startIdx + sIdx - 1]
            local cx
            if isOHLC then
                cx = startX + (sIdx - 0.5) * slotW
            elseif drawCount == 1 then
                cx = padL + usableW * 0.5
            else
                cx = padL + ((sIdx - 1) / (drawCount - 1)) * usableW
            end
            self._pointXs[sIdx] = cx
            self._pointYs[sIdx] = priceToY(c[5])
        end

        local firstClose = candles[startIdx][5] or 0
        local lastClose = candles[count][5] or 0
        local periodDeltaPct = (firstClose > 0) and ((lastClose - firstClose) / firstClose) or 0
        local areaTopCol, areaBotCol
        local lineCol, lineHiCol
        if periodDeltaPct >= 0.02 then
            areaBotCol = { 0.14, 0.36, 0.16, 0.01 }
            areaTopCol = { 0.28, 0.64, 0.26, 0.20 }
            lineCol = { 0.44, 0.84, 0.40, 0.96 }
            lineHiCol = { 0.68, 0.96, 0.62, 1.00 }
        elseif periodDeltaPct <= -0.02 then
            areaBotCol = { 0.44, 0.14, 0.12, 0.01 }
            areaTopCol = { 0.74, 0.26, 0.20, 0.20 }
            lineCol = { 0.92, 0.46, 0.32, 0.96 }
            lineHiCol = { 1.00, 0.66, 0.50, 1.00 }
        else
            areaBotCol = { 0.64, 0.48, 0.16, 0.01 }
            areaTopCol = { 0.92, 0.72, 0.24, 0.19 }
            lineCol = LINE_GOLD
            lineHiCol = LINE_GOLD_HI
        end

        -- Smooth interpolated vertical gradient area shading under Line curve
        if not isOHLC and drawCount >= 2 then
            local numSeg = drawCount - 1
            local subs = math.max(1, math.min(6, math.floor(AREA_COLS / numSeg)))
            local colIdx = 0
            for segIdx = 1, numSeg do
                local x1, y1 = self._pointXs[segIdx], self._pointYs[segIdx]
                local x2, y2 = self._pointXs[segIdx + 1], self._pointYs[segIdx + 1]
                for k = 1, subs do
                    colIdx = colIdx + 1
                    local areaTex = self.areaCols[colIdx]
                    if areaTex then
                        local f0 = (k - 1) / subs
                        local f1 = k / subs
                        local sx0 = x1 + (x2 - x1) * f0
                        local sx1 = x1 + (x2 - x1) * f1
                        local ym = y1 + (y2 - y1) * ((f0 + f1) * 0.5)
                        local colH = math.max(1, ym - padBot)
                        local colW = math.max(1, (sx1 - sx0) + 0.6)
                        areaTex:ClearAllPoints()
                        areaTex:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", sx0, padBot)
                        areaTex:SetSize(colW, colH)
                        T.ApplyVerticalGradient(areaTex, areaBotCol, areaTopCol)
                        areaTex:Show()
                    end
                end
            end
        end

        local cmpRgb = ns.HOUSE_RGB[self.compareHouse] or C.alliance
        local prevCmpX, prevCmpY = nil, nil

        for sIdx = 1, drawCount do
            local c = candles[startIdx + sIdx - 1]
            local slot = self.slots[sIdx]
            local cx = self._pointXs[sIdx]
            local cY = self._pointYs[sIdx]

            local oY = priceToY(c[2])
            local hY = priceToY(c[3])
            local lY = priceToY(c[4])
            local isDoji = (c[5] == c[2]) or (math.abs(cY - oY) < 1.5)
            local isBull = (c[5] >= c[2])

            if isOHLC then
                if sIdx > 1 and self.spineSegs[sIdx - 1] then
                    local sp = self.spineSegs[sIdx - 1]
                    if sp.SetStartPoint then
                        sp:SetStartPoint("BOTTOMLEFT", plot, self._pointXs[sIdx - 1], self._pointYs[sIdx - 1])
                        sp:SetEndPoint("BOTTOMLEFT", plot, cx, cY)
                        sp:Show()
                    end
                end

                local botY = math.min(oY, cY)
                local topY = math.max(oY, cY)

                if isDoji then
                    slot.rim:Hide()
                    slot.body:ClearAllPoints()
                    slot.body:SetPoint("CENTER", plot, "BOTTOMLEFT", cx, cY)
                    slot.body:SetSize(bodyW, 2)
                    T.ApplyVerticalGradient(slot.body, DOJI_BAR, DOJI_BAR)
                    slot.body:Show()

                    if hY > cY + 1 then
                        slot.wickTop:ClearAllPoints()
                        slot.wickTop:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, cY + 1)
                        slot.wickTop:SetSize(1, hY - (cY + 1))
                        slot.wickTop:SetColorTexture(DOJI_WICK[1], DOJI_WICK[2], DOJI_WICK[3], DOJI_WICK[4])
                        slot.wickTop:Show()
                    end
                    if cY - 1 > lY then
                        slot.wickBot:ClearAllPoints()
                        slot.wickBot:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, lY)
                        slot.wickBot:SetSize(1, (cY - 1) - lY)
                        slot.wickBot:SetColorTexture(DOJI_WICK[1], DOJI_WICK[2], DOJI_WICK[3], DOJI_WICK[4])
                        slot.wickBot:Show()
                    end
                else
                    local rimCol = isBull and BULL_RIM or BEAR_RIM
                    local wickCol = isBull and BULL_WICK or BEAR_WICK
                    local cBot = isBull and BULL_BOT or BEAR_BOT
                    local cTop = isBull and BULL_TOP or BEAR_TOP
                    local bH = math.max(2, topY - botY)

                    if hY > topY + 0.5 then
                        slot.wickTop:ClearAllPoints()
                        slot.wickTop:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, topY)
                        slot.wickTop:SetSize(1, math.max(1, hY - topY))
                        slot.wickTop:SetColorTexture(wickCol[1], wickCol[2], wickCol[3], wickCol[4])
                        slot.wickTop:Show()
                    end
                    if botY > lY + 0.5 then
                        slot.wickBot:ClearAllPoints()
                        slot.wickBot:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, lY)
                        slot.wickBot:SetSize(1, math.max(1, botY - lY))
                        slot.wickBot:SetColorTexture(wickCol[1], wickCol[2], wickCol[3], wickCol[4])
                        slot.wickBot:Show()
                    end

                    if bodyW >= 5 and bH >= 4 then
                        slot.rim:ClearAllPoints()
                        slot.rim:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, botY)
                        slot.rim:SetSize(bodyW, bH)
                        slot.rim:SetColorTexture(rimCol[1], rimCol[2], rimCol[3], rimCol[4])
                        slot.rim:Show()

                        slot.body:ClearAllPoints()
                        slot.body:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, botY + 1)
                        slot.body:SetSize(bodyW - 2, bH - 2)
                        T.ApplyVerticalGradient(slot.body, cBot, cTop)
                        slot.body:Show()
                    else
                        slot.rim:Hide()
                        slot.body:ClearAllPoints()
                        slot.body:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, botY)
                        slot.body:SetSize(bodyW, bH)
                        T.ApplyVerticalGradient(slot.body, cBot, cTop)
                        slot.body:Show()
                    end
                end

                local vBot = isDoji and VOL_GOLD_BOT or (isBull and VOL_BULL_BOT or VOL_BEAR_BOT)
                local vTop = isDoji and VOL_GOLD_TOP or (isBull and VOL_BULL_TOP or VOL_BEAR_TOP)
                local vh = math.max(1, ((c[6] or 0) / maxVol) * (volH - 2))
                slot.vol:ClearAllPoints()
                slot.vol:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, 4)
                slot.vol:SetSize(math.max(2, bodyW - 1), vh)
                T.ApplyVerticalGradient(slot.vol, vBot, vTop)
                slot.vol:Show()
            else
                -- Line mode: faint spread whisk, smooth gold price line, sparse knots, muted supply bars
                if (hY - lY) >= 3 then
                    slot.wickTop:ClearAllPoints()
                    slot.wickTop:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, lY)
                    slot.wickTop:SetSize(1, hY - lY)
                    slot.wickTop:SetColorTexture(lineCol[1], lineCol[2], lineCol[3], 0.24)
                    slot.wickTop:Show()
                end

                if sIdx > 1 and self.lineSegs[sIdx - 1] then
                    local px, py = self._pointXs[sIdx - 1], self._pointYs[sIdx - 1]
                    local sh = self.lineShadows[sIdx - 1]
                    if sh and sh.SetStartPoint then
                        sh:SetStartPoint("BOTTOMLEFT", plot, px, math.max(padBot, py - 1))
                        sh:SetEndPoint("BOTTOMLEFT", plot, cx, math.max(padBot, cY - 1))
                        sh:Show()
                    end
                    local ls = self.lineSegs[sIdx - 1]
                    if ls.SetStartPoint then
                        ls:SetStartPoint("BOTTOMLEFT", plot, px, py)
                        ls:SetEndPoint("BOTTOMLEFT", plot, cx, cY)
                        ls:SetColorTexture(lineCol[1], lineCol[2], lineCol[3], lineCol[4])
                        ls:Show()
                    else
                        ls:ClearAllPoints()
                        ls:SetPoint("CENTER", plot, "BOTTOMLEFT", cx, cY)
                        ls:SetColorTexture(lineCol[1], lineCol[2], lineCol[3], lineCol[4])
                        ls:Show()
                    end
                end

                if drawCount <= 22 then
                    local dotSz = (drawCount == 1) and 5 or 3
                    slot.dot:ClearAllPoints()
                    slot.dot:SetPoint("CENTER", plot, "BOTTOMLEFT", cx, cY)
                    slot.dot:SetSize(dotSz, dotSz)
                    slot.dot:SetColorTexture(lineHiCol[1], lineHiCol[2], lineHiCol[3], 0.95)
                    slot.dot:Show()
                end

                local vh = math.max(1, ((c[6] or 0) / maxVol) * (volH - 2))
                slot.vol:ClearAllPoints()
                slot.vol:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, 4)
                slot.vol:SetSize(bodyW, vh)
                T.ApplyVerticalGradient(slot.vol, VOL_GOLD_BOT, VOL_GOLD_TOP)
                slot.vol:Show()
            end

            local cmpP = self.compareMap[c[1]]
            if cmpP then
                local cy = priceToY(cmpP)
                if prevCmpX and sIdx > 1 and self.overlaySegs[sIdx - 1] then
                    local seg = self.overlaySegs[sIdx - 1]
                    if seg.SetStartPoint then
                        seg:SetStartPoint("BOTTOMLEFT", plot, prevCmpX, prevCmpY)
                        seg:SetEndPoint("BOTTOMLEFT", plot, cx, cy)
                        seg:SetColorTexture(cmpRgb[1], cmpRgb[2], cmpRgb[3], 0.85)
                        seg:Show()
                    else
                        seg:ClearAllPoints()
                        seg:SetPoint("CENTER", plot, "BOTTOMLEFT", cx, cy)
                        seg:SetColorTexture(cmpRgb[1], cmpRgb[2], cmpRgb[3], 0.85)
                        seg:Show()
                    end
                end
                prevCmpX, prevCmpY = cx, cy
            else
                prevCmpX, prevCmpY = nil, nil
            end
        end

        -- X-axis time ticks along bottom of plot with collision-free >= 44px spacing
        if drawCount >= 1 then
            local firstTs = candles[startIdx][1] or 0
            local lastTs = candles[count][1] or 0
            local fd = date("*t", firstTs)
            local ld = date("*t", lastTs)
            local multiDay = (not fd or not ld or fd.day ~= ld.day or fd.month ~= ld.month or fd.year ~= ld.year)

            local firstX = self._pointXs[1] or 0
            local lastX = self._pointXs[drawCount] or firstX
            local spanW = math.abs(lastX - firstX)
            local candidates
            if drawCount == 1 then
                candidates = { 1 }
            elseif spanW < 46 then
                candidates = { drawCount }
            elseif spanW < 108 then
                candidates = { 1, drawCount }
            elseif spanW < 170 then
                candidates = { 1, math.max(2, math.floor(1 + (drawCount - 1) * 0.5)), drawCount }
            else
                candidates = {
                    1,
                    math.max(2, math.floor(1 + (drawCount - 1) * 0.33)),
                    math.max(2, math.floor(1 + (drawCount - 1) * 0.67)),
                    drawCount,
                }
            end

            local tickIndices = {}
            if #candidates <= 1 then
                tickIndices = candidates
            elseif #candidates == 2 then
                if candidates[1] ~= candidates[2] and math.abs((self._pointXs[candidates[2]] or 0) - (self._pointXs[candidates[1]] or 0)) >= 44 then
                    tickIndices = { candidates[1], candidates[2] }
                else
                    tickIndices = { candidates[2] }
                end
            else
                local firstIdx = candidates[1]
                local lastIdx = candidates[#candidates]
                tickIndices[1] = firstIdx
                local lastAcceptedX = self._pointXs[firstIdx] or 0
                local endX = self._pointXs[lastIdx] or lastAcceptedX
                for i = 2, #candidates - 1 do
                    local idx = candidates[i]
                    local px = self._pointXs[idx] or 0
                    if idx ~= firstIdx and idx ~= lastIdx and (px - lastAcceptedX) >= 44 and (endX - px) >= 44 then
                        tickIndices[#tickIndices + 1] = idx
                        lastAcceptedX = px
                    end
                end
                if lastIdx ~= firstIdx and (endX - lastAcceptedX) >= 44 then
                    tickIndices[#tickIndices + 1] = lastIdx
                elseif #tickIndices == 1 and lastIdx ~= firstIdx then
                    tickIndices[1] = lastIdx
                end
            end

            for i = 1, #tickIndices do
                local sIdx = tickIndices[i]
                local c = candles[startIdx + sIdx - 1]
                local xLbl = self.xAxisLabels[i]
                local vLine = self.vGridLines[i]
                local tx = self._pointXs[sIdx] or 0
                if vLine then
                    vLine:ClearAllPoints()
                    vLine:SetPoint("BOTTOM", plot, "BOTTOMLEFT", tx, padBot)
                    vLine:SetPoint("TOP", plot, "BOTTOMLEFT", tx, h - 4)
                    vLine:Show()
                end
                if xLbl and c then
                    xLbl:ClearAllPoints()
                    if #tickIndices == 1 then
                        xLbl:SetJustifyH("CENTER")
                        xLbl:SetPoint("TOP", plot, "BOTTOMLEFT", tx, -3)
                    elseif i == 1 then
                        xLbl:SetJustifyH("LEFT")
                        xLbl:SetPoint("TOPLEFT", plot, "BOTTOMLEFT", math.max(4, tx - 4), -3)
                    elseif i == #tickIndices then
                        xLbl:SetJustifyH("RIGHT")
                        xLbl:SetPoint("TOPRIGHT", plot, "BOTTOMLEFT", math.min(w - 4, tx + 4), -3)
                    else
                        xLbl:SetJustifyH("CENTER")
                        xLbl:SetPoint("TOP", plot, "BOTTOMLEFT", tx, -3)
                    end
                    xLbl:SetText(formatXAxisTick(c[1], self.timeframe, multiDay))
                    xLbl:Show()
                end
            end
        end

        local lastC = candles[count]
        if lastC and drawCount > 1 then
            local ly = self._pointYs[drawCount]
            local badgeBg, badgeBorder, badgeTextCol, lineAlphaCol
            if isOHLC then
                local isLastDoji = (lastC[5] == lastC[2])
                local isLastBull = (lastC[5] >= lastC[2])
                if isLastDoji then
                    badgeBorder = LINE_GOLD
                    badgeBg = { 0.16, 0.12, 0.06, 0.96 }
                    badgeTextCol = LINE_GOLD_HI
                    lineAlphaCol = LINE_GOLD
                elseif isLastBull then
                    badgeBorder = BULL_RIM
                    badgeBg = { 0.10, 0.20, 0.10, 0.96 }
                    badgeTextCol = { 0.65, 0.94, 0.58, 1 }
                    lineAlphaCol = BULL_RIM
                else
                    badgeBorder = BEAR_RIM
                    badgeBg = { 0.20, 0.09, 0.08, 0.96 }
                    badgeTextCol = { 0.96, 0.64, 0.58, 1 }
                    lineAlphaCol = BEAR_RIM
                end
            else
                badgeBorder = lineCol
                badgeBg = { 0.16, 0.12, 0.06, 0.96 }
                badgeTextCol = lineHiCol
                lineAlphaCol = lineCol
            end

            lastLine:ClearAllPoints()
            lastLine:SetPoint("BOTTOMLEFT", plot, "BOTTOMLEFT", 4, ly)
            lastLine:SetPoint("BOTTOMRIGHT", plot, "BOTTOMRIGHT", -4, ly)
            lastLine:SetColorTexture(lineAlphaCol[1], lineAlphaCol[2], lineAlphaCol[3], 0.34)
            lastLine:Show()

            local clampedY = math.max(padBot, math.min(h - 8, ly))
            for i = 1, GRID_ROWS do
                if gridYs[i] and math.abs(gridYs[i] - clampedY) < 14 and self.gridLabels[i] then
                    self.gridLabels[i]:Hide()
                end
            end
            lastPriceTag:ClearAllPoints()
            lastPriceTag:SetPoint("LEFT", axisBg, "BOTTOMLEFT", 2, clampedY)
            T.PaintPanel(lastPriceTag, badgeBg, badgeBorder)
            lastPriceLbl:SetTextColor(badgeTextCol[1], badgeTextCol[2], badgeTextCol[3], 1)
            lastPriceLbl:SetText(formatChartPrice(lastC[5], priceSpan, false))
            lastPriceTag:Show()
        end

        updateHudForCandle(candles[count], count)
    end

    local function onPlotUpdate()
        local drawCount = widget._drawCount or 0
        local count = #widget.candles
        if count == 0 or drawCount == 0 then
            crossV:Hide()
            crossH:Hide()
            hoverBand:Hide()
            hoverDotOuter:Hide()
            hoverDotInner:Hide()
            return
        end
        local scale = plot:GetEffectiveScale() or 1
        local mx, my = GetCursorPosition()
        mx = mx / scale
        my = my / scale

        local left = plot:GetLeft()
        local bottom = plot:GetBottom()
        local w = plot:GetWidth()
        local h = plot:GetHeight()
        if not left or not bottom or not w or w <= 0 then
            return
        end

        local rx = math.max(0, math.min(w, mx - left))
        local bestIdx = 1
        local bestDist = 1e9
        for i = 1, drawCount do
            local px = widget._pointXs[i]
            if px then
                local dist = math.abs(rx - px)
                if dist < bestDist then
                    bestDist = dist
                    bestIdx = i
                end
            end
        end

        local cx = widget._pointXs[bestIdx] or rx
        local cy = widget._pointYs[bestIdx] or math.max(0, math.min(h, my - bottom))

        local bandW = math.max(4, math.min(18, (widget._slotW or 8) * 0.65))
        hoverBand:ClearAllPoints()
        hoverBand:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, 4)
        hoverBand:SetSize(bandW, math.max(2, h - 8))
        hoverBand:Show()

        crossV:ClearAllPoints()
        crossV:SetPoint("TOP", plot, "BOTTOMLEFT", cx, h - 4)
        crossV:SetPoint("BOTTOM", plot, "BOTTOMLEFT", cx, 4)
        crossV:Show()

        crossH:ClearAllPoints()
        crossH:SetPoint("LEFT", plot, "BOTTOMLEFT", 4, cy)
        crossH:SetPoint("RIGHT", plot, "BOTTOMLEFT", w - 4, cy)
        crossH:Show()

        hoverDotOuter:ClearAllPoints()
        hoverDotOuter:SetPoint("CENTER", plot, "BOTTOMLEFT", cx, cy)
        hoverDotOuter:Show()

        hoverDotInner:ClearAllPoints()
        hoverDotInner:SetPoint("CENTER", plot, "BOTTOMLEFT", cx, cy)
        hoverDotInner:Show()

        local startIdx = widget._startIdx or (count - drawCount + 1)
        local cIdx = startIdx + bestIdx - 1
        if hoverIndex ~= cIdx then
            hoverIndex = cIdx
            updateHudForCandle(widget.candles[cIdx], cIdx)
        end
    end

    plot:SetScript("OnEnter", function(self)
        hoverIndex = nil
        self:SetScript("OnUpdate", onPlotUpdate)
    end)

    plot:SetScript("OnLeave", function(self)
        self:SetScript("OnUpdate", nil)
        hoverIndex = nil
        crossV:Hide()
        crossH:Hide()
        hoverBand:Hide()
        hoverDotOuter:Hide()
        hoverDotInner:Hide()
        local count = #widget.candles
        updateHudForCandle(count > 0 and widget.candles[count] or nil, count)
    end)

    plot:SetScript("OnSizeChanged", function()
        if widget.itemID then
            widget:Refresh()
        end
    end)

    if root.HookScript then
        root:HookScript("OnShow", function()
            widget:SyncLiveFastMode()
        end)
        root:HookScript("OnHide", function()
            if ns.Scanner and ns.Scanner.SetLiveFastMode then
                ns.Scanner.SetLiveFastMode(false)
            end
        end)
    end

    return widget
end
