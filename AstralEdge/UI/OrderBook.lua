local _, ns = ...

local OrderBook = {}
ns.OrderBook = OrderBook

local LADDER_ROWS = 9

local OFF_ROW_TIPS = {
    { "AH Min Price", "Lowest scanned buyout on the active AH, alongside total listed count and scan age." },
    { "7-Day Median", "7-day rolling median price and % difference vs current ask (green - = cheaper than usual, red + = pricier)." },
    { "Other Auction House", "Cheapest scanned price on your other accessible Auction House(s) for cross-AH comparison." },
    { "NPC Vendor Price", "NPC vendor sell value (and NPC buy price if sold by a merchant)." },
    { "Primary Source", "Primary origin: crafting profession, dungeon/world drop, or NPC vendor." },
}

local function attachBookTip(f, title, body)
    if not f or not f.HookScript then
        return
    end
    f:HookScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(title, 1, 0.82, 0)
            if body and body ~= "" then
                GameTooltip:AddLine(body, 0.82, 0.85, 0.90, true)
            end
            GameTooltip:Show()
        end
    end)
    f:HookScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
end

function OrderBook.Create(parent)
    local T = ns.Theme
    local C = T.C

    local root = T.CreateInset(parent, 0.78)

    local hdr = T.CreateLabel(root, 11, C.gold, "LEFT")
    hdr:SetPoint("TOPLEFT", root, "TOPLEFT", 8, -8)
    hdr:SetText("Order Book")

    local statusLbl = T.CreateLabel(root, 10, C.muted, "RIGHT")
    statusLbl:SetPoint("TOPRIGHT", root, "TOPRIGHT", -8, -9)
    statusLbl:SetText("Offline")

    local itemStrip = CreateFrame("Button", nil, root)
    itemStrip:SetPoint("TOPLEFT", root, "TOPLEFT", 6, -24)
    itemStrip:SetPoint("TOPRIGHT", root, "TOPRIGHT", -6, -24)
    itemStrip:SetHeight(18)
    T.PaintPanel(itemStrip, C.bg, C.border)

    local itemIcon = itemStrip:CreateTexture(nil, "ARTWORK")
    itemIcon:SetSize(14, 14)
    itemIcon:SetPoint("LEFT", itemStrip, "LEFT", 3, 0)
    itemIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    itemIcon:Hide()

    local itemNameLbl = T.CreateLabel(itemStrip, 10, C.text, "LEFT")
    itemNameLbl:SetPoint("LEFT", itemIcon, "RIGHT", 4, 0)
    itemNameLbl:SetPoint("RIGHT", itemStrip, "RIGHT", -4, 0)
    itemNameLbl:SetWordWrap(false)
    itemNameLbl:SetText("Select an item")

    -- Native Blizzard column header tabs matching the left table (flush 0px gap)
    local hdrBar = CreateFrame("Frame", nil, root)
    hdrBar:SetPoint("TOPLEFT", root, "TOPLEFT", 6, -44)
    hdrBar:SetPoint("TOPRIGHT", root, "TOPRIGHT", -6, -44)
    hdrBar:SetHeight(18)

    local colCum = T.CreateColumnHeader(hdrBar, 40, 18, "Cum", "RIGHT")
    colCum:SetPoint("TOPRIGHT", hdrBar, "TOPRIGHT", 0, 0)
    attachBookTip(colCum, "Cumulative Quantity", "Total units listed at or below this price level. Clicking a commodity row fills Buy Qty with this cumulative total so you can sweep up to that price.")

    local colQty = T.CreateColumnHeader(hdrBar, 38, 18, "Qty", "RIGHT")
    colQty:SetPoint("RIGHT", colCum, "LEFT", 0, 0)
    attachBookTip(colQty, "Units at This Price", "Number of items listed at this exact unit buyout level.")

    local colUnit = T.CreateColumnHeader(hdrBar, 110, 18, "Ask Price", "LEFT")
    colUnit:SetPoint("TOPLEFT", hdrBar, "TOPLEFT", 0, 0)
    colUnit:SetPoint("RIGHT", colQty, "LEFT", 0, 0)
    attachBookTip(colUnit, "Unit Buyout Price", "Lowest current AH ask prices per unit. Left-click a row to fill Buy Qty; Right-click to match that price in Quick-Post.")

    local widget = {
        frame = root,
        itemID = nil,
        rows = {},
        confirmBuyQty = nil,
        confirmBuyExpiry = 0,
        selectedAsk = nil,
        pendingPurchase = nil,
        lastConfirmedPurchase = nil,
        holdViewMode = "CHARS",
        _holdData = nil,
    }

    local buyHint

    local function estimateOrderBookCost(asks, qty)
        if not asks or #asks == 0 or not qty or qty <= 0 then
            return nil, 0, nil
        end
        local rem = qty
        local total = 0
        local filled = 0
        local worst = 0
        for i = 1, #asks do
            local a = asks[i]
            local avail = a.qty or 0
            if avail > 0 and a.price and a.price > 0 then
                local take = math.min(rem, avail)
                total = total + take * a.price
                filled = filled + take
                rem = rem - take
                worst = a.price
                if rem <= 0 then
                    break
                end
            end
        end
        if filled == 0 then
            return nil, 0, nil
        end
        return total, filled, worst
    end

    local function getFilteredAsks(book)
        local asks = {}
        if not book or not book.asks or #book.asks == 0 then
            return asks
        end
        local selSfx = widget.itemSuffix or 0
        local selHasSfx = (selSfx ~= 0 and selSfx ~= "")
        local selNameLow = (widget.itemName and widget.itemName ~= "") and string.lower(widget.itemName) or nil
        if not selHasSfx or (book.itemSuffix or 0) == selSfx then
            return book.asks
        elseif (book.itemSuffix or 0) == 0 then
            for i = 1, #book.asks do
                local a = book.asks[i]
                local nmMatch = false
                if selNameLow and a.itemLink and ns.Compat and ns.Compat.ExtractItemNameFromLink then
                    local ln = ns.Compat.ExtractItemNameFromLink(a.itemLink, true)
                    if ln and string.lower(ln) == selNameLow then
                        nmMatch = true
                    end
                end
                if a.itemSuffix == selSfx or nmMatch then
                    asks[#asks + 1] = a
                end
            end
        end
        return asks
    end

    local function queryCurrentItem(targetID)
        local qID = targetID or widget.itemID
        if ns.Scanner and ns.Scanner.QueryItem and qID then
            ns.Scanner.QueryItem(qID, widget.itemSuffix, widget.itemLevel, widget.itemName)
        end
    end

    local function updateBuyPreview()
        if not buyHint then
            return
        end
        if widget.pendingPurchase then
            return
        end
        if not widget.itemID then
            buyHint:SetText("2-click safe buy (2% slip guard)")
            return
        end
        local atAH = ns.HouseDetect and ns.HouseDetect.IsAtAH()
        local book = ns.Scanner and ns.Scanner.GetOrderBook(widget.itemID)
        local asks = getFilteredAsks(book)
        local qty = math.max(1, (widget.qtyEdit and tonumber(widget.qtyEdit:GetText())) or 1)
        if book and #asks > 0 then
            if book.isCommodity then
                local total, filled = estimateOrderBookCost(asks, qty)
                if not total or filled < qty then
                    buyHint:SetText(string.format("|cfff0b90bOnly %d listed on AH (need %d)|r", filled or 0, qty))
                else
                    local avg = math.floor(total / qty)
                    local slipPct = math.floor(((ns.DB and ns.DB.settings and ns.DB.settings.maxSlippagePct) or 0.02) * 100)
                    buyHint:SetText(string.format("Est: %s (%s/ea)  •  Slip <=%d%%", ns.FormatMoneyShort(total, true), ns.FormatMoneyShort(avg, false), slipPct))
                end
            else
                local ask = nil
                if widget.selectedAsk and widget.selectedAsk.auctionID then
                    for i = 1, #asks do
                        if asks[i].auctionID == widget.selectedAsk.auctionID then
                            ask = asks[i]
                            break
                        end
                    end
                end
                ask = ask or asks[1]
                if ask and ask.buyoutAmount then
                    buyHint:SetText(string.format("Listing: %s (exact auction lock)", ns.FormatMoneyShort(ask.buyoutAmount, true)))
                else
                    buyHint:SetText("Select a listing above to lock buyout")
                end
            end
        elseif atAH then
            buyHint:SetText("Fetching live AH price...")
        else
            buyHint:SetText("2-click safe buy (2% slip guard)")
        end
    end

    local postBtn
    local postPriceEdit
    local updatePostWarning

    local function formatPriceInput(copper)
        if not copper or copper <= 0 then
            return ""
        end
        local c = math.floor(copper + 0.5)
        if c >= 10000 then
            if c % 10000 == 0 then
                return string.format("%dg", math.floor(c / 10000))
            elseif c % 100 == 0 then
                local s = string.format("%.2fg", c / 10000)
                s = string.gsub(s, "0+$", "")
                s = string.gsub(s, "%.$", "")
                return s
            else
                local g = math.floor(c / 10000)
                local rem = c % 10000
                local sv = math.floor(rem / 100)
                local cp = rem % 100
                return string.format("%dg %ds %dc", g, sv, cp)
            end
        elseif c >= 100 then
            if c % 100 == 0 then
                return string.format("%ds", math.floor(c / 100))
            else
                local s = string.format("%.2fs", c / 100)
                s = string.gsub(s, "0+$", "")
                s = string.gsub(s, "%.$", "")
                return s
            end
        end
        return string.format("%dc", c)
    end

    local function parsePriceInput(text, refCopper)
        if type(text) ~= "string" then
            return nil
        end
        local s = string.lower((string.gsub(text, "^%s*(.-)%s*$", "%1")))
        if s == "" then
            return nil
        end
        if string.find(s, "[gsc]") then
            local total = 0
            local matched = false
            for numStr, unit in string.gmatch(s, "(%d*%.?%d+)%s*([gsc])") do
                local v = tonumber(numStr)
                if v and v > 0 then
                    matched = true
                    if unit == "g" then
                        total = total + v * 10000
                    elseif unit == "s" then
                        total = total + v * 100
                    else
                        total = total + v
                    end
                end
            end
            local leftover = string.gsub(string.gsub(s, "(%d*%.?%d+)%s*([gsc])", ""), "[%s,]", "")
            if not matched or leftover ~= "" then
                return nil
            end
            local out = math.floor(total + 0.5)
            return (out > 0) and out or nil
        end
        local v = tonumber(s)
        if not v or v <= 0 then
            return nil
        end
        local mult = 10000
        if refCopper and refCopper > 0 then
            if refCopper >= 10000 then
                mult = 10000
            elseif refCopper >= 100 then
                mult = 100
            else
                mult = 1
            end
        end
        local out = math.floor(v * mult + 0.5)
        return (out > 0) and out or nil
    end
    local function resetBuyConfirm(skipPreview)
        widget.confirmBuyQty = nil
        widget.confirmBuyExpiry = 0
        widget.pendingPurchase = nil
        widget.pendingPostConfirm = nil
        if ns.Scanner and ns.Scanner.SetWatchPaused then
            ns.Scanner.SetWatchPaused(false)
        end
        if widget.buyBtn then
            widget.buyBtn:SetText("Buy")
            widget.buyBtn:SetActive(false)
        end
        if postBtn then
            postBtn:SetText("Post")
            postBtn:SetActive(false)
        end
        if not skipPreview then
            updateBuyPreview()
        end
    end

    -- 9 recycled ladder rows
    local ladderTop = -64
    local rowH = 15
    for i = 1, LADDER_ROWS do
        local row = CreateFrame("Button", nil, root)
        row:SetPoint("TOPLEFT", root, "TOPLEFT", 6, ladderTop - (i - 1) * rowH)
        row:SetPoint("TOPRIGHT", root, "TOPRIGHT", -6, ladderTop - (i - 1) * rowH)
        row:SetHeight(rowH)
        if row.RegisterForClicks then
            row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        end

        if (i % 2 == 0) and C.rowZebra then
            local zebra = row:CreateTexture(nil, "BACKGROUND", nil, 0)
            zebra:SetAllPoints(row)
            zebra:SetColorTexture(C.rowZebra[1], C.rowZebra[2], C.rowZebra[3], C.rowZebra[4])
        end

        local bar = row:CreateTexture(nil, "BACKGROUND", nil, 1)
        bar:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -1)
        bar:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
        bar:SetWidth(1)
        bar:SetColorTexture(C.bearDim[1], C.bearDim[2], C.bearDim[3], 0.28)
        bar:Hide()
        row.bar = bar

        local pLbl = T.CreateLabel(row, 10, C.bear, "LEFT")
        pLbl:SetPoint("LEFT", row, "LEFT", 2, 0)
        row.pLbl = pLbl

        local qLbl = T.CreateLabel(row, 10, C.text, "RIGHT")
        qLbl:SetPoint("RIGHT", row, "RIGHT", -36, 0)
        row.qLbl = qLbl

        local cLbl = T.CreateLabel(row, 10, C.muted, "RIGHT")
        cLbl:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        row.cLbl = cLbl

        row:SetScript("OnEnter", function(self)
            if self._ask and GameTooltip and widget.itemID then
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                if ns.Compat and ns.Compat.SetTooltipItem then
                    local tipHouse = (ns.HouseDetect.IsAtAH() and ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or ns.HouseDetect.GetActiveHouse()
                    ns.Compat.SetTooltipItem(GameTooltip, widget.itemID, tipHouse, self._ask.itemLink, self._ask.itemSuffix, self._ask.itemLevel)
                else
                    pcall(GameTooltip.SetItemByID, GameTooltip, widget.itemID)
                end
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)

        row:SetScript("OnClick", function(self, button)
            if not self._ask then
                return
            end
            if button == "RightButton" then
                local p = self._ask.price and math.floor(self._ask.price) or 0
                if p > 0 then
                    widget.customPostPrice = p
                    widget.pendingPostConfirm = nil
                    if postBtn then
                        postBtn:SetText("Post")
                        postBtn:SetActive(false)
                    end
                    if postPriceEdit then
                        postPriceEdit:SetText(formatPriceInput(p))
                    end
                    widget:Refresh()
                end
                return
            end
            widget.selectedAsk = self._ask
            if widget.qtyEdit then
                local book = widget.itemID and ns.Scanner and ns.Scanner.GetOrderBook(widget.itemID)
                if book and not book.isCommodity then
                    widget.qtyEdit:SetText("1")
                else
                    widget.qtyEdit:SetText(tostring(self._ask.cumQty or self._ask.qty or 1))
                end
            end
            resetBuyConfirm()
        end)

        row:Hide()
        widget.rows[i] = row
    end

    local offlineBox = CreateFrame("Frame", nil, root)
    offlineBox:SetPoint("TOPLEFT", root, "TOPLEFT", 6, -44)
    offlineBox:SetPoint("TOPRIGHT", root, "TOPRIGHT", -6, -44)
    offlineBox:SetHeight(152)
    T.PaintPanel(offlineBox, C.bg, C.border)
    offlineBox:Hide()

    local offRows = {}
    for k = 1, 5 do
        local r = CreateFrame("Frame", nil, offlineBox)
        r:SetPoint("TOPLEFT", offlineBox, "TOPLEFT", 6, -8 - (k - 1) * 20)
        r:SetPoint("TOPRIGHT", offlineBox, "TOPRIGHT", -6, -8 - (k - 1) * 20)
        r:SetHeight(16)
        r:EnableMouse(true)
        local tipInfo = OFF_ROW_TIPS[k]
        if tipInfo then
            attachBookTip(r, tipInfo[1], tipInfo[2])
        end
        local kl = T.CreateLabel(r, 9, C.muted, "LEFT")
        kl:SetPoint("LEFT", r, "LEFT", 0, 0)
        kl:SetWidth(76)
        kl:SetWordWrap(false)
        local vl = T.CreateLabel(r, 9, C.text, "RIGHT")
        vl:SetPoint("LEFT", kl, "RIGHT", 4, 0)
        vl:SetPoint("RIGHT", r, "RIGHT", 0, 0)
        vl:SetWordWrap(false)
        offRows[k] = { frame = r, key = kl, val = vl }
    end

    local offHintLbl = T.CreateLabel(offlineBox, 9, C.muted, "CENTER")
    offHintLbl:SetPoint("BOTTOMLEFT", offlineBox, "BOTTOMLEFT", 6, 8)
    offHintLbl:SetPoint("BOTTOMRIGHT", offlineBox, "BOTTOMRIGHT", -6, 8)
    offHintLbl:SetWordWrap(true)
    offHintLbl:SetText("Live ask depth loads when AH is open.")

    local emptyBookLbl = T.CreateLabel(offlineBox, 10, C.muted, "CENTER")
    emptyBookLbl:SetPoint("LEFT", offlineBox, "LEFT", 10, 8)
    emptyBookLbl:SetPoint("RIGHT", offlineBox, "RIGHT", -10, 8)
    emptyBookLbl:SetWordWrap(true)
    emptyBookLbl:SetText("Select an item to view cached prices.")
    widget.emptyBookLbl = emptyBookLbl

    itemStrip:SetScript("OnEnter", function(self)
        if GameTooltip and widget.itemID then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            local book = ns.Scanner and ns.Scanner.GetOrderBook and ns.Scanner.GetOrderBook(widget.itemID) or nil
            local tipSfx = (widget.itemSuffix and widget.itemSuffix ~= 0) and widget.itemSuffix or (book and book.minSuffix)
            local tipIlv = (widget.itemLevel and widget.itemLevel ~= 0) and widget.itemLevel or (book and book.minIlvl)
            local tipLnk = widget.itemLink or (book and book.minLink)
            if ns.Compat and ns.Compat.SetTooltipItem then
                ns.Compat.SetTooltipItem(GameTooltip, widget.itemID, ns.HouseDetect.GetActiveHouse(), tipLnk, tipSfx, tipIlv, widget.itemName)
            else
                pcall(GameTooltip.SetItemByID, GameTooltip, widget.itemID)
            end
            GameTooltip:Show()
        end
    end)
    itemStrip:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    -- Quick Buy section
    local buyBox = CreateFrame("Frame", nil, root)
    buyBox:SetPoint("TOPLEFT", root, "TOPLEFT", 6, ladderTop - LADDER_ROWS * rowH - 4)
    buyBox:SetPoint("TOPRIGHT", root, "TOPRIGHT", -6, ladderTop - LADDER_ROWS * rowH - 4)
    buyBox:SetHeight(46)
    T.PaintPanel(buyBox, C.panelAlt, C.border)

    local qtyLbl = T.CreateLabel(buyBox, 10, C.muted, "LEFT")
    qtyLbl:SetPoint("LEFT", buyBox, "TOPLEFT", 8, -16)
    qtyLbl:SetText("Qty:")

    local qtyEdit = T.CreateEditBox(buyBox, 42, 20)
    qtyEdit:SetPoint("LEFT", qtyLbl, "RIGHT", 10, 0)
    qtyEdit:SetText("1")
    qtyEdit:SetNumeric(true)
    qtyEdit:SetScript("OnTextChanged", function()
        resetBuyConfirm()
    end)
    widget.qtyEdit = qtyEdit

    local buyBtn = T.CreateButton(buyBox, 80, 22, "Buy", function()
        if not widget.itemID then
            return
        end
        if not ns.HouseDetect.IsAtAH() or not ns.Compat.IsModernAH() then
            ns.Print("Must be at an Auction House to buy.")
            return
        end
        local physHouse = (ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or ns.HouseDetect.GetActiveHouse()
        local isConfirming = (widget.confirmBuyQty ~= nil and GetTime() < widget.confirmBuyExpiry)
        local book = ns.Scanner.GetOrderBook(widget.itemID)
        local asks = getFilteredAsks(book)
        local age = (book and book.ts) and math.max(0, ns.GetNow() - book.ts) or 9999
        if not book or book.house ~= physHouse or #asks == 0 or (not isConfirming and age > 20) then
            resetBuyConfirm(true)
            queryCurrentItem()
            if buyHint then
                buyHint:SetText("|cfff0b90bRefreshing live price — click Buy again|r")
            end
            return
        end

        local qty = math.max(1, tonumber(qtyEdit:GetText()) or 1)

        if not book.isCommodity then
            local ask = nil
            if widget.selectedAsk and widget.selectedAsk.auctionID then
                for i = 1, #asks do
                    if asks[i].auctionID == widget.selectedAsk.auctionID then
                        ask = asks[i]
                        break
                    end
                end
            end
            ask = ask or asks[1]
            if not ask or not ask.auctionID or not ask.buyoutAmount then
                ns.Print("Select an item listing in the Order Book first.")
                return
            end
            if ask.containsOwnerItem then
                ns.Print("Cannot buy your own auction listing.")
                if buyHint then
                    buyHint:SetText("|cffff5c5cCannot buy your own auction|r")
                end
                return
            end
            if widget.confirmBuyQty == ask.auctionID and GetTime() < widget.confirmBuyExpiry then
                if GetMoney and GetMoney() < ask.buyoutAmount then
                    resetBuyConfirm(true)
                    ns.Print(string.format("Not enough gold to buy (need %s).", ns.FormatMoneyShort(ask.buyoutAmount, true)))
                    if buyHint then
                        buyHint:SetText("|cffff5c5cNot enough gold|r")
                    end
                    return
                end
                if C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
                    widget.confirmBuyExpiry = GetTime() + 8
                    if buyHint then
                        buyHint:SetText("|cfff0b90bAH busy — click OK again|r")
                    end
                    return
                end
                local buyID = widget.itemID
                local boughtQty = 1
                local buyout = math.floor(ask.buyoutAmount)
                local okCall, err = pcall(C_AuctionHouse.PlaceBid, ask.auctionID, buyout)
                resetBuyConfirm(true)
                if not okCall then
                    ns.Print("Buy failed: " .. tostring(err))
                    if buyHint then
                        buyHint:SetText("|cffff5c5cBuy error (see chat)|r")
                    end
                    return
                end
                if buyHint then
                    buyHint:SetText("|cff26a69aBuyout sent: " .. ns.FormatMoneyShort(buyout, false) .. "|r")
                end
                ns.Ledger.RecordBuy(buyID, boughtQty, buyout, physHouse, widget.itemName)
                if C_Timer and C_Timer.After and ns.Scanner then
                    C_Timer.After(0.5, function()
                        if ns.HouseDetect.IsAtAH() and widget.itemID == buyID then
                            queryCurrentItem(buyID)
                        end
                    end)
                end
            else
                widget.selectedAsk = ask
                widget.confirmBuyQty = ask.auctionID
                widget.confirmBuyExpiry = GetTime() + 10
                if ns.Scanner and ns.Scanner.SetWatchPaused then
                    ns.Scanner.SetWatchPaused(true)
                end
                widget.buyBtn:SetText("OK " .. ns.FormatMoneyShort(ask.buyoutAmount, false))
                widget.buyBtn:SetActive(true, C.bull)
                if buyHint then
                    buyHint:SetText("|cff26a69aExact listing locked — click OK to buy|r")
                end
            end
            return
        end

        -- Commodity purchase with server verification + max slippage cap
        if widget.confirmBuyQty == qty and widget.pendingPurchase and GetTime() < widget.confirmBuyExpiry then
            if not widget.pendingPurchase.verifiedTotal then
                if buyHint then
                    buyHint:SetText("|cfff0b90bWaiting for live price verification...|r")
                end
                return
            end
            if GetMoney and GetMoney() < widget.pendingPurchase.verifiedTotal then
                if C_AuctionHouse and C_AuctionHouse.CancelCommoditiesPurchase then
                    pcall(C_AuctionHouse.CancelCommoditiesPurchase)
                end
                resetBuyConfirm(true)
                ns.Print("Not enough gold to confirm commodity purchase.")
                if buyHint then
                    buyHint:SetText("|cffff5c5cNot enough gold|r")
                end
                return
            end
            if C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
                widget.confirmBuyExpiry = GetTime() + 10
                if buyHint then
                    buyHint:SetText("|cfff0b90bAH busy — click OK again|r")
                end
                return
            end
            local buyID = widget.itemID
            widget.lastConfirmedPurchase = {
                itemID = buyID,
                qty = qty,
                total = widget.pendingPurchase.verifiedTotal,
                house = physHouse,
            }
            local okCall, err = pcall(C_AuctionHouse.ConfirmCommoditiesPurchase, buyID, qty)
            resetBuyConfirm(true)
            if not okCall then
                widget.lastConfirmedPurchase = nil
                ns.Print("Purchase failed: " .. tostring(err))
                if buyHint then
                    buyHint:SetText("|cffff5c5cBuy error (see chat)|r")
                end
            elseif buyHint then
                buyHint:SetText("|cff26a69aPurchase sent (" .. tostring(qty) .. "x)...|r")
            end
        else
            local estTotal, filled = estimateOrderBookCost(asks, qty)
            if not estTotal or filled < qty then
                ns.Print(string.format("Not enough listed on AH (available: %d).", filled or 0))
                if buyHint then
                    buyHint:SetText(string.format("|cffff5c5cOnly %d available on AH|r", filled or 0))
                end
                return
            end
            if GetMoney and GetMoney() < estTotal then
                ns.Print(string.format("Not enough gold (need ~%s).", ns.FormatMoneyShort(estTotal, true)))
                if buyHint then
                    buyHint:SetText("|cffff5c5cNot enough gold|r")
                end
                return
            end
            if C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
                if buyHint then
                    buyHint:SetText("|cfff0b90bAH busy — click Buy again|r")
                end
                return
            end
            local slipPct = (ns.DB and ns.DB.settings and ns.DB.settings.maxSlippagePct) or 0.02
            local maxAllowed = math.max(estTotal + 5, math.floor(estTotal * (1 + slipPct) + 0.5))
            widget.pendingPurchase = {
                itemID = widget.itemID,
                qty = qty,
                expectedTotal = estTotal,
                maxAllowedTotal = maxAllowed,
                verifiedTotal = nil,
                verifiedUnit = nil,
                isCommodity = true,
            }
            widget.confirmBuyQty = qty
            widget.confirmBuyExpiry = GetTime() + 10
            if ns.Scanner and ns.Scanner.SetWatchPaused then
                ns.Scanner.SetWatchPaused(true)
            end
            widget.buyBtn:SetText("Checking...")
            widget.buyBtn:SetActive(true, C.gold)
            if buyHint then
                buyHint:SetText("Checking live server price...")
            end
            local okCall, err = pcall(C_AuctionHouse.StartCommoditiesPurchase, widget.itemID, qty)
            if not okCall then
                resetBuyConfirm(true)
                ns.Print("Start purchase failed: " .. tostring(err))
                if buyHint then
                    buyHint:SetText("|cffff5c5cBuy error (see chat)|r")
                end
            end
        end
    end)
    buyBtn:SetPoint("TOPRIGHT", buyBox, "TOPRIGHT", -5, -5)
    attachBookTip(buyBtn, "2-Click Safe Buy (2% Slip Guard)", "Click 1 verifies the live server buyout; Click 2 completes the purchase. Blocks buying automatically if the price jumped >2% while you clicked.")
    widget.buyBtn = buyBtn

    buyHint = T.CreateLabel(buyBox, 9, C.muted, "LEFT")
    buyHint:SetPoint("BOTTOMLEFT", buyBox, "BOTTOMLEFT", 6, 4)
    buyHint:SetPoint("BOTTOMRIGHT", buyBox, "BOTTOMRIGHT", -6, 4)
    buyHint:SetWordWrap(false)
    buyHint:SetText("2-click safe buy (2% slip guard)")

    ns.On("COMMODITY_PRICE_UPDATED", function(unitPrice, totalPrice)
        local p = widget.pendingPurchase
        if not p or not p.isCommodity or p.itemID ~= widget.itemID then
            return
        end
        local uP = tonumber(unitPrice) or 0
        local tP = tonumber(totalPrice) or (uP * p.qty)
        if tP > p.maxAllowedTotal then
            local jumpPct = ((tP - p.expectedTotal) / math.max(1, p.expectedTotal)) * 100
            if C_AuctionHouse and C_AuctionHouse.CancelCommoditiesPurchase then
                pcall(C_AuctionHouse.CancelCommoditiesPurchase)
            end
            local buyID = widget.itemID
            resetBuyConfirm(true)
            if buyHint then
                buyHint:SetText(string.format("|cffff5c5cBLOCKED: +%.0f%% slip (%s)|r", jumpPct, ns.FormatMoneyShort(tP, false)))
            end
            ns.Print(string.format("Slippage guard blocked buy: jumped +%.1f%% to %s (max %s).", jumpPct, ns.FormatMoneyShort(tP, false), ns.FormatMoneyShort(p.maxAllowedTotal, false)))
            if ns.HouseDetect.IsAtAH() then
                queryCurrentItem(buyID)
            end
            return
        end

        p.verifiedTotal = tP
        p.verifiedUnit = (uP > 0) and uP or math.floor(tP / math.max(1, p.qty))
        widget.confirmBuyExpiry = GetTime() + 10
        if widget.buyBtn then
            widget.buyBtn:SetText("OK " .. ns.FormatMoneyShort(tP, false))
            widget.buyBtn:SetActive(true, C.bull)
        end
        if buyHint then
            buyHint:SetText(string.format("|cff26a69aVerified %s (%s/ea) — click OK to buy|r", ns.FormatMoneyShort(tP, false), ns.FormatMoneyShort(p.verifiedUnit, false)))
        end
    end)

    ns.On("COMMODITY_PRICE_UNAVAILABLE", function()
        if widget.pendingPurchase then
            local buyID = widget.itemID
            resetBuyConfirm(true)
            if buyHint then
                buyHint:SetText("|cfff0b90bListing changed — refreshing...|r")
            end
            if ns.HouseDetect.IsAtAH() and buyID then
                queryCurrentItem(buyID)
            end
        end
    end)

    ns.On("COMMODITY_PURCHASE_FAILED", function()
        widget.lastConfirmedPurchase = nil
        resetBuyConfirm(true)
        if buyHint then
            buyHint:SetText("|cffff5c5cPurchase failed — refreshing...|r")
        end
        if ns.HouseDetect.IsAtAH() and widget.itemID then
            queryCurrentItem(widget.itemID)
        end
    end)

    ns.On("COMMODITY_PURCHASE_SUCCEEDED", function()
        widget.lastConfirmedPurchase = nil
        local buyID = widget.itemID
        resetBuyConfirm(true)
        if buyHint then
            buyHint:SetText("|cff26a69aPurchased! Refreshing...|r")
        end
        if C_Timer and C_Timer.After and ns.Scanner and buyID then
            C_Timer.After(0.4, function()
                if ns.HouseDetect.IsAtAH() and widget.itemID == buyID then
                    queryCurrentItem(buyID)
                end
            end)
        end
    end)

    ns.On("AH_ERROR", function(errMsg)
        if widget.pendingPurchase or widget.confirmBuyQty then
            resetBuyConfirm(true)
            if buyHint then
                buyHint:SetText("|cffff5c5cAH error — see chat|r")
            end
            if errMsg and errMsg ~= "" then
                ns.Print("AH Error: " .. tostring(errMsg))
            end
        end
    end)

    ns.On("AH_THROTTLED_DROPPED", function()
        if widget.pendingPurchase and not widget.pendingPurchase.verifiedTotal then
            resetBuyConfirm(true)
            if buyHint then
                buyHint:SetText("|cfff0b90bAH throttled — click Buy again|r")
            end
        end
    end)

    -- Quick Post section
    local postBox = CreateFrame("Frame", nil, root)
    postBox:SetPoint("TOPLEFT", buyBox, "BOTTOMLEFT", 0, -6)
    postBox:SetPoint("TOPRIGHT", buyBox, "BOTTOMRIGHT", 0, -6)
    postBox:SetHeight(68)
    T.PaintPanel(postBox, C.panelAlt, C.border)

    local bagLbl = T.CreateLabel(postBox, 10, C.text, "LEFT")
    bagLbl:SetPoint("TOPLEFT", postBox, "TOPLEFT", 6, -6)
    bagLbl:SetText("In Bags: 0")

    local cutLbl = T.CreateLabel(postBox, 9, C.muted, "RIGHT")
    cutLbl:SetPoint("TOPRIGHT", postBox, "TOPRIGHT", -6, -7)
    cutLbl:SetText("Cut: 5%")

    local postWarn = T.CreateLabel(postBox, 9, C.gold, "LEFT")
    postWarn:SetPoint("TOPLEFT", bagLbl, "BOTTOMLEFT", 0, -2)
    postWarn:SetPoint("TOPRIGHT", postBox, "TOPRIGHT", -6, -19)
    postWarn:SetWordWrap(false)
    postWarn:SetText("")

    local postQtyEdit = T.CreateEditBox(postBox, 34, 20)
    postQtyEdit:SetPoint("BOTTOMLEFT", postBox, "BOTTOMLEFT", 10, 6)
    postQtyEdit:SetText("1")
    postQtyEdit:SetNumeric(true)
    postQtyEdit:SetScript("OnTextChanged", function()
        widget.pendingPostConfirm = nil
        if postBtn then
            postBtn:SetText("Post")
            postBtn:SetActive(false)
        end
    end)

    postBtn = T.CreateButton(postBox, 50, 22, "Post", nil)
    postBtn:SetPoint("BOTTOMRIGHT", postBox, "BOTTOMRIGHT", -6, 6)
    attachBookTip(postBtn, "Quick Post (Undercut & Safety Guard)", "Posts from your bags at the price shown. Warns if posting <70% of 7d median or below Avg Cost Basis. AH cut (5% faction / 15% Blackwater) is deducted from sale mail.")

    local atLbl = T.CreateLabel(postBox, 10, C.muted, "LEFT")
    atLbl:SetPoint("LEFT", postQtyEdit, "RIGHT", 5, 0)
    atLbl:SetText("@")

    postPriceEdit = T.CreateEditBox(postBox, 76, 20)
    postPriceEdit:SetPoint("LEFT", atLbl, "RIGHT", 8, 0)
    postPriceEdit:SetPoint("RIGHT", postBtn, "LEFT", -6, 0)
    postPriceEdit:SetHeight(20)
    postPriceEdit:SetText("")

    local suggestedUnitPrice = 0
    local lastPostQuote = nil
    local lastPostCostBasis = nil
    local lastPostFee = 0.05

    updatePostWarning = function()
        local effP = widget.customPostPrice or suggestedUnitPrice
        local q = lastPostQuote
        local cb = lastPostCostBasis
        local fee = lastPostFee or 0.05
        local warn
        if q and q.m and q.m > 0 and effP > 0 and effP < (q.m * 0.70) then
            warn = "WARN: <70% of 7d median!"
            postWarn:SetTextColor(C.bear[1], C.bear[2], C.bear[3], 1)
        elseif cb and cb.avg and cb.avg > 0 and effP > 0 and math.floor(effP * (1 - fee)) < cb.avg then
            warn = "WARN: Below avg cost (" .. ns.FormatMoneyShort(cb.avg, false) .. ")"
            postWarn:SetTextColor(C.gold[1], C.gold[2], C.gold[3], 1)
        elseif widget.customPostPrice and suggestedUnitPrice > 0 and widget.customPostPrice ~= suggestedUnitPrice then
            warn = "Custom @ " .. ns.FormatMoneyShort(widget.customPostPrice, false) .. " (min " .. ns.FormatMoneyShort(suggestedUnitPrice, false) .. ")"
            postWarn:SetTextColor(C.gold[1], C.gold[2], C.gold[3], 1)
        else
            warn = (q and q.m) and ("7d Med: " .. ns.FormatMoneyShort(q.m, false)) or "No median data yet"
            postWarn:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
        end
        postWarn:SetText(warn)
    end

    postPriceEdit:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText("Custom Post Unit Price", 1, 0.82, 0)
            GameTooltip:AddLine("Auto-matches lowest ask (LIFO sells newest first).", 0.85, 0.88, 0.92, true)
            GameTooltip:AddLine("Type 65s, 1.5g, or 1g 20s 50c. Right-click an ask row above to match it, or clear box to reset.", 0.72, 0.75, 0.80, true)
            GameTooltip:Show()
        end
    end)
    postPriceEdit:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)
    postPriceEdit:SetScript("OnTextChanged", function(self, userInput)
        widget.pendingPostConfirm = nil
        if postBtn then
            postBtn:SetText("Post")
            postBtn:SetActive(false)
        end
        if userInput then
            local raw = self:GetText() or ""
            local trimmed = string.gsub(raw, "^%s*(.-)%s*$", "%1")
            if trimmed == "" then
                widget.customPostPrice = nil
            else
                local parsed = parsePriceInput(trimmed, suggestedUnitPrice)
                if parsed and parsed > 0 then
                    widget.customPostPrice = parsed
                end
            end
            updatePostWarning()
        end
    end)
    local function commitPostPriceEdit(self)
        local raw = self:GetText() or ""
        local trimmed = string.gsub(raw, "^%s*(.-)%s*$", "%1")
        if trimmed == "" then
            widget.customPostPrice = nil
            self:SetText(formatPriceInput(suggestedUnitPrice))
        else
            local parsed = parsePriceInput(trimmed, suggestedUnitPrice)
            if parsed and parsed > 0 then
                widget.customPostPrice = parsed
                self:SetText(formatPriceInput(parsed))
            else
                self:SetText(formatPriceInput(widget.customPostPrice or suggestedUnitPrice))
            end
        end
        updatePostWarning()
    end
    postPriceEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    postPriceEdit:SetScript("OnEditFocusLost", commitPostPriceEdit)

    postBtn:SetScript("OnClick", function()
        if not widget.itemID then
            return
        end
        if not ns.HouseDetect.IsAtAH() or not ns.Compat.IsModernAH() then
            ns.Print("Must be at an Auction House to post.")
            return
        end
        local activeUnitPrice = widget.customPostPrice or suggestedUnitPrice
        if postPriceEdit then
            local txt = string.gsub(postPriceEdit:GetText() or "", "^%s*(.-)%s*$", "%1")
            if txt ~= "" then
                local parsed = parsePriceInput(txt, suggestedUnitPrice)
                if parsed and parsed > 0 then
                    activeUnitPrice = parsed
                    widget.customPostPrice = parsed
                elseif not widget.customPostPrice then
                    activeUnitPrice = 0
                end
            else
                widget.customPostPrice = nil
                activeUnitPrice = suggestedUnitPrice
            end
        end
        if not activeUnitPrice or activeUnitPrice <= 0 then
            ns.Print("No valid post price — enter a price or scan AH first.")
            return
        end
        if C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
            ns.Print("AH is busy — wait a moment and click Post again.")
            return
        end
        local bag, slot, totalCount = ns.Compat.FindItemBagSlot(widget.itemID, widget.itemSuffix, widget.itemName)
        if not bag then
            ns.Print("No auctionable copy of this item found in your bags.")
            return
        end
        local loc = ItemLocation and ItemLocation:CreateFromBagAndSlot(bag, slot)
        if not loc then
            ns.Print("ItemLocation API unavailable on this client.")
            return
        end
        local availCount = totalCount or 1
        if C_AuctionHouse and C_AuctionHouse.GetAvailablePostCount then
            local okAv, av = pcall(C_AuctionHouse.GetAvailablePostCount, loc)
            if okAv and type(av) == "number" and av > 0 then
                availCount = av
            end
        end

        local isCommodity = nil
        if C_AuctionHouse and C_AuctionHouse.GetItemCommodityStatus then
            local okSt, status = pcall(C_AuctionHouse.GetItemCommodityStatus, loc)
            if okSt and status ~= nil then
                local commEnum = (Enum and Enum.ItemCommodityStatus and Enum.ItemCommodityStatus.Commodity) or 2
                local itemEnum = (Enum and Enum.ItemCommodityStatus and Enum.ItemCommodityStatus.Item) or 1
                if status == commEnum then
                    isCommodity = true
                elseif status == itemEnum then
                    isCommodity = false
                end
            end
        end
        local book = ns.Scanner.GetOrderBook(widget.itemID)
        if isCommodity == nil then
            if book then
                isCommodity = (book.isCommodity == true)
            else
                local _, _, _, _, _, _, _, stackCount = ns.Compat.GetItemInfo(widget.itemID)
                isCommodity = (stackCount and stackCount > 1) or false
            end
        end

        local duration = 2 -- 1=12h, 2=24h, 3=48h
        local unitP = math.max(1, math.floor(activeUnitPrice))
        local reqQty = math.max(1, tonumber(postQtyEdit:GetText()) or 1)
        local qty = math.min(availCount, reqQty)

        local pending = widget.pendingPostConfirm
        if pending and pending.itemID == widget.itemID and GetTime() < pending.expiry then
            widget.pendingPostConfirm = nil
            postBtn:SetText("Post")
            postBtn:SetActive(false)
            if pending.isCommodity and C_AuctionHouse.ConfirmPostCommodity then
                local okC, errC = pcall(C_AuctionHouse.ConfirmPostCommodity, pending.loc, pending.duration, pending.qty, pending.unitP)
                if not okC then
                    ns.Print("Confirm post failed: " .. tostring(errC))
                else
                    ns.Print(string.format("Posted %dx @ %s.", pending.qty, ns.FormatMoneyShort(pending.unitP, true)))
                end
            elseif (not pending.isCommodity) and C_AuctionHouse.ConfirmPostItem then
                local okI, errI = pcall(C_AuctionHouse.ConfirmPostItem, pending.loc, pending.duration, pending.qty, nil, pending.unitP)
                if not okI then
                    ns.Print("Confirm post failed: " .. tostring(errI))
                else
                    ns.Print(string.format("Posted %dx @ %s.", pending.qty, ns.FormatMoneyShort(pending.unitP, true)))
                end
            end
            return
        end

        if isCommodity and C_AuctionHouse.PostCommodity then
            local okP, needsConfirm = pcall(C_AuctionHouse.PostCommodity, loc, duration, qty, unitP)
            if not okP then
                ns.Print("Post failed: " .. tostring(needsConfirm))
            elseif needsConfirm == true and C_AuctionHouse.ConfirmPostCommodity then
                widget.pendingPostConfirm = {
                    itemID = widget.itemID,
                    loc = loc,
                    duration = duration,
                    qty = qty,
                    unitP = unitP,
                    isCommodity = true,
                    expiry = GetTime() + 10,
                }
                postBtn:SetText("OK?")
                postBtn:SetActive(true, C.bull)
                ns.Print("Post requires confirmation (price well below market) — click Post again or use Native AH.")
            else
                ns.Print(string.format("Posting %dx @ %s...", qty, ns.FormatMoneyShort(unitP, true)))
            end
        elseif C_AuctionHouse.PostItem then
            local okP, needsConfirm = pcall(C_AuctionHouse.PostItem, loc, duration, qty, nil, unitP)
            if not okP then
                ns.Print("Post failed: " .. tostring(needsConfirm))
            elseif needsConfirm == true and C_AuctionHouse.ConfirmPostItem then
                widget.pendingPostConfirm = {
                    itemID = widget.itemID,
                    loc = loc,
                    duration = duration,
                    qty = qty,
                    unitP = unitP,
                    isCommodity = false,
                    expiry = GetTime() + 10,
                }
                postBtn:SetText("OK?")
                postBtn:SetActive(true, C.bull)
                ns.Print("Post requires confirmation (price well below market) — click Post again or use Native AH.")
            else
                local capNote = (reqQty > qty and totalCount > availCount) and string.format(" (max %d per post)", availCount) or ""
                ns.Print(string.format("Posting %dx @ %s...%s", qty, ns.FormatMoneyShort(unitP, true), capNote))
            end
        end
    end)

    -- Holdings & Item Context Box
    local holdBox = CreateFrame("Frame", nil, root)
    holdBox:SetPoint("TOPLEFT", postBox, "BOTTOMLEFT", 0, -6)
    holdBox:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -6, 6)
    holdBox:EnableMouse(true)
    T.PaintPanel(holdBox, C.bg, C.border)

    local holdHdrBar = CreateFrame("Frame", nil, holdBox)
    holdHdrBar:SetPoint("TOPLEFT", holdBox, "TOPLEFT", 1, -1)
    holdHdrBar:SetPoint("TOPRIGHT", holdBox, "TOPRIGHT", -1, -1)
    holdHdrBar:SetHeight(18)
    holdHdrBar:EnableMouse(true)
    T.PaintPanel(holdHdrBar, C.panelAlt, C.border)

    local holdHdr = T.CreateLabel(holdHdrBar, 10, C.gold, "LEFT")
    holdHdr:SetPoint("LEFT", holdHdrBar, "LEFT", 6, 0)
    holdHdr:SetText("Account Holdings")

    local holdSummaryLbl = T.CreateLabel(holdHdrBar, 9, C.muted, "RIGHT")
    holdSummaryLbl:SetPoint("RIGHT", holdHdrBar, "RIGHT", -6, 0)
    holdSummaryLbl:SetPoint("LEFT", holdHdr, "RIGHT", 4, 0)
    holdSummaryLbl:SetWordWrap(false)
    holdSummaryLbl:SetText("")

    local HOLD_ROWS = 4
    local holdRows = {}
    local showHoldingsTooltip
    local toggleHoldView

    for i = 1, HOLD_ROWS do
        local hr = CreateFrame("Frame", nil, holdBox)
        hr:SetPoint("TOPLEFT", holdBox, "TOPLEFT", 1, -21 - (i - 1) * 14)
        hr:SetPoint("TOPRIGHT", holdBox, "TOPRIGHT", -1, -21 - (i - 1) * 14)
        hr:SetHeight(14)
        hr:EnableMouse(true)
        local bg = hr:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(hr)
        local isEven = (i % 2 == 0)
        if isEven and C.rowZebra then
            bg:SetColorTexture(C.rowZebra[1], C.rowZebra[2], C.rowZebra[3], C.rowZebra[4])
        else
            bg:SetColorTexture(0, 0, 0, 0)
        end
        local nameLbl = T.CreateLabel(hr, 9, C.text, "LEFT")
        nameLbl:SetPoint("LEFT", hr, "LEFT", 6, 0)
        nameLbl:SetWidth(74)
        nameLbl:SetWordWrap(false)
        local locLbl = T.CreateLabel(hr, 9, C.text, "RIGHT")
        locLbl:SetPoint("LEFT", nameLbl, "RIGHT", 4, 0)
        locLbl:SetPoint("RIGHT", hr, "RIGHT", -6, 0)
        locLbl:SetWordWrap(false)

        hr:SetScript("OnEnter", function()
            bg:SetColorTexture(C.rowHover[1], C.rowHover[2], C.rowHover[3], 0.35)
            if showHoldingsTooltip then
                showHoldingsTooltip(holdBox)
            end
        end)
        hr:SetScript("OnLeave", function()
            if isEven and C.rowZebra then
                bg:SetColorTexture(C.rowZebra[1], C.rowZebra[2], C.rowZebra[3], C.rowZebra[4])
            else
                bg:SetColorTexture(0, 0, 0, 0)
            end
            if GameTooltip then GameTooltip:Hide() end
        end)
        hr:SetScript("OnMouseUp", function(_, btn)
            if btn == "LeftButton" and toggleHoldView then
                toggleHoldView()
            end
        end)

        hr:Hide()
        holdRows[i] = { frame = hr, name = nameLbl, loc = locLbl, bg = bg }
    end

    local holdCostRow = CreateFrame("Frame", nil, holdBox)
    holdCostRow:SetPoint("TOPLEFT", holdBox, "TOPLEFT", 1, -77)
    holdCostRow:SetPoint("TOPRIGHT", holdBox, "TOPRIGHT", -1, -77)
    holdCostRow:SetHeight(14)
    local holdCostKey = T.CreateLabel(holdCostRow, 9, C.muted, "LEFT")
    holdCostKey:SetPoint("LEFT", holdCostRow, "LEFT", 6, 0)
    holdCostKey:SetText("Avg Cost")
    local holdCostVal = T.CreateLabel(holdCostRow, 9, C.text, "RIGHT")
    holdCostVal:SetPoint("RIGHT", holdCostRow, "RIGHT", -6, 0)
    holdCostVal:SetPoint("LEFT", holdCostKey, "RIGHT", 4, 0)
    holdCostVal:SetWordWrap(false)
    holdCostRow:Hide()

    local holdCtxBar = CreateFrame("Frame", nil, holdBox)
    holdCtxBar:SetPoint("BOTTOMLEFT", holdBox, "BOTTOMLEFT", 1, 1)
    holdCtxBar:SetPoint("BOTTOMRIGHT", holdBox, "BOTTOMRIGHT", -1, 1)
    holdCtxBar:SetHeight(18)
    T.PaintPanel(holdCtxBar, C.panelAlt, C.border)
    local holdCtxLbl = T.CreateLabel(holdCtxBar, 9, C.gold, "LEFT")
    holdCtxLbl:SetPoint("LEFT", holdCtxBar, "LEFT", 6, 0)
    holdCtxLbl:SetPoint("RIGHT", holdCtxBar, "RIGHT", -6, 0)
    holdCtxLbl:SetWordWrap(false)
    holdCtxBar:Hide()

    showHoldingsTooltip = function(anchor)
        local hd = widget._holdData
        if not GameTooltip or not hd or not hd.itemID then
            return
        end
        GameTooltip:SetOwner(anchor or holdBox, "ANCHOR_LEFT")
        local itemName = (ns.Compat and ns.Compat.GetItemName) and ns.Compat.GetItemName(hd.itemID) or ("Item #" .. tostring(hd.itemID))
        GameTooltip:SetText(itemName, 1, 0.82, 0)
        GameTooltip:AddLine("Account Holdings", 0.65, 0.68, 0.72)

        local totalValStr = (hd.totalOwned > 0 and hd.unitVal > 0)
            and (tostring(hd.totalOwned) .. "  (" .. ns.FormatMoneyShort(hd.totalOwned * hd.unitVal, false) .. ")")
            or tostring(hd.totalOwned or 0)
        GameTooltip:AddDoubleLine("Total Owned", totalValStr, 0.85, 0.87, 0.90, 0.15, 0.85, 0.68)

        local totBags, totBank, totMail, totAh = 0, 0, 0, 0
        local bd = hd.breakdown or {}
        for i = 1, #bd do
            local b = bd[i]
            totBags = totBags + (b.bags or 0)
            totBank = totBank + (b.bank or 0)
            totMail = totMail + (b.mail or 0)
            totAh = totAh + (b.ah or 0)
        end

        GameTooltip:AddDoubleLine(
            "By Location",
            string.format("|cff71d5ffBags %d|r  |cff4fd1c5Bank %d|r  |cffffd100Mail %d|r  |cff4ade80AH %d|r", totBags, totBank, totMail, totAh),
            0.70, 0.72, 0.76, 1, 1, 1
        )

        if #bd > 0 then
            GameTooltip:AddLine(" ")
            for i = 1, #bd do
                local b = bd[i]
                local dispName = ns.GetCharDisplayName and ns.GetCharDisplayName(b.char) or (b.char or "")
                local nameCol = (b.className and ns.GetClassColorHex)
                    and ns.GetClassColorHex(b.className)
                    or ((b.faction == "Horde") and "|cffff5c5c" or "|cff4da3ff")
                local parts = {}
                if (b.bags or 0) > 0 then parts[#parts + 1] = "|cff71d5ffBags " .. b.bags .. "|r" end
                if (b.bank or 0) > 0 then parts[#parts + 1] = "|cff4fd1c5Bank " .. b.bank .. "|r" end
                if (b.mail or 0) > 0 then parts[#parts + 1] = "|cffffd100Mail " .. b.mail .. "|r" end
                if (b.ah or 0) > 0 then parts[#parts + 1] = "|cff4ade80AH " .. b.ah .. "|r" end
                GameTooltip:AddDoubleLine(nameCol .. dispName .. "|r", table.concat(parts, "  "), 1, 1, 1, 1, 1, 1)
            end
        end

        if hd.cb and hd.cb.avg and hd.cb.avg > 0 then
            GameTooltip:AddLine(" ")
            local costTxt = ns.FormatMoneyShort(hd.cb.avg, false) .. "/ea"
            if hd.minAsk and hd.minAsk > 0 then
                local netEach = math.floor(hd.minAsk * (1 - (hd.fee or 0.05))) - hd.cb.avg
                costTxt = costTxt .. (netEach >= 0
                    and ("  |cff26a69a(+" .. ns.FormatMoneyShort(netEach, false) .. "/ea)|r")
                    or ("  |cffff5c5c(-" .. ns.FormatMoneyShort(-netEach, false) .. "/ea)|r"))
            end
            GameTooltip:AddDoubleLine("Avg Cost Basis", costTxt, 0.70, 0.72, 0.76, 1, 1, 1)
        end

        GameTooltip:AddLine(" ")
        if totMail == 0 then
            GameTooltip:AddLine("Mail counts sync when you open a mailbox. Click to toggle view.", 0.55, 0.58, 0.64, true)
        else
            GameTooltip:AddLine("Click box to toggle By-Character / By-Location view.", 0.55, 0.58, 0.64, true)
        end
        GameTooltip:Show()
    end

    local function formatCharHoldLocs(b)
        local entries = {}
        if (b.bags or 0) > 0 then entries[#entries + 1] = { full = "|cff71d5ffBags|r " .. b.bags, short = "|cff71d5ffB:|r" .. b.bags } end
        if (b.bank or 0) > 0 then entries[#entries + 1] = { full = "|cff4fd1c5Bank|r " .. b.bank, short = "|cff4fd1c5Bk:|r" .. b.bank } end
        if (b.mail or 0) > 0 then entries[#entries + 1] = { full = "|cffffd100Mail|r " .. b.mail, short = "|cffffd100M:|r" .. b.mail } end
        if (b.ah or 0) > 0 then entries[#entries + 1] = { full = "|cff4ade80AH|r " .. b.ah, short = "|cff4ade80AH:|r" .. b.ah } end
        if #entries == 0 then
            return ""
        elseif #entries == 1 then
            return entries[1].full
        end
        local parts = {}
        for i = 1, #entries do
            parts[i] = entries[i].short
        end
        return table.concat(parts, " ")
    end

    local function renderHoldingsRows()
        local hd = widget._holdData
        if not hd or not hd.itemID then
            holdHdr:SetText("Account Holdings")
            holdSummaryLbl:SetText("")
            for i = 1, HOLD_ROWS do holdRows[i].frame:Hide() end
            holdCostRow:Hide()
            return
        end

        local totalOwned = hd.totalOwned or 0
        local unitVal = hd.unitVal or 0
        local breakdown = hd.breakdown or {}
        local shownRows = 0

        if widget.holdViewMode == "LOCS" then
            holdHdr:SetText("By Location")
            local totBags, totBank, totMail, totAh = 0, 0, 0, 0
            for i = 1, #breakdown do
                local b = breakdown[i]
                totBags = totBags + (b.bags or 0)
                totBank = totBank + (b.bank or 0)
                totMail = totMail + (b.mail or 0)
                totAh = totAh + (b.ah or 0)
            end
            local locList = {
                { label = "|cff71d5ffBags|r",     qty = totBags },
                { label = "|cff4fd1c5Bank|r",     qty = totBank },
                { label = "|cffffd100Mail|r",     qty = totMail },
                { label = "|cff4ade80Auctions|r", qty = totAh },
            }
            for i = 1, HOLD_ROWS do
                local hr = holdRows[i]
                local entry = locList[i]
                hr.name:SetWidth(74)
                hr.name:SetText(entry.label)
                if entry.qty > 0 and unitVal > 0 then
                    hr.loc:SetText(string.format("%d  |cff8b949e(%s)|r", entry.qty, ns.FormatMoneyShort(entry.qty * unitVal, false)))
                elseif entry.qty > 0 then
                    hr.loc:SetText(tostring(entry.qty))
                else
                    hr.loc:SetText("|cff6e76810|r")
                end
                hr.frame:Show()
            end
            shownRows = HOLD_ROWS
        else
            holdHdr:SetText("Account Holdings")
            if totalOwned == 0 or #breakdown == 0 then
                holdRows[1].name:SetWidth(180)
                holdRows[1].name:SetText("|cff8b949eNone on account|r")
                holdRows[1].loc:SetText("")
                holdRows[1].frame:Show()
                for i = 2, HOLD_ROWS do holdRows[i].frame:Hide() end
                shownRows = 1
            elseif #breakdown <= HOLD_ROWS then
                shownRows = #breakdown
                for i = 1, HOLD_ROWS do
                    local hr = holdRows[i]
                    if i <= shownRows then
                        local b = breakdown[i]
                        local displayName = ns.GetCharDisplayName and ns.GetCharDisplayName(b.char) or (b.char or "")
                        local nameCol = (b.className and ns.GetClassColorHex)
                            and ns.GetClassColorHex(b.className)
                            or ((b.faction == "Horde") and "|cffff5c5c" or "|cff4da3ff")
                        hr.name:SetWidth(74)
                        hr.name:SetText(nameCol .. displayName .. "|r")
                        hr.loc:SetText(formatCharHoldLocs(b))
                        hr.frame:Show()
                    else
                        hr.frame:Hide()
                    end
                end
            else
                shownRows = HOLD_ROWS
                for i = 1, HOLD_ROWS - 1 do
                    local hr = holdRows[i]
                    local b = breakdown[i]
                    local displayName = ns.GetCharDisplayName and ns.GetCharDisplayName(b.char) or (b.char or "")
                    local nameCol = (b.className and ns.GetClassColorHex)
                        and ns.GetClassColorHex(b.className)
                        or ((b.faction == "Horde") and "|cffff5c5c" or "|cff4da3ff")
                    hr.name:SetWidth(74)
                    hr.name:SetText(nameCol .. displayName .. "|r")
                    hr.loc:SetText(formatCharHoldLocs(b))
                    hr.frame:Show()
                end
                local remCount = #breakdown - (HOLD_ROWS - 1)
                local remQty = 0
                for i = HOLD_ROWS, #breakdown do
                    remQty = remQty + (breakdown[i].total or 0)
                end
                local lastHr = holdRows[HOLD_ROWS]
                lastHr.name:SetWidth(94)
                lastHr.name:SetText(string.format("|cff8b949e+%d more alts|r", remCount))
                lastHr.loc:SetText(string.format("|cff00d4aa+%d|r |cff8b949e(hover)|r", remQty))
                lastHr.frame:Show()
            end
        end

        local cb = hd.cb
        local boxH = holdBox:GetHeight() or 0
        if cb and cb.avg and cb.avg > 0 and (shownRows < HOLD_ROWS or not hd.hasCtx or boxH >= 114) then
            local costY = -21 - shownRows * 14
            holdCostRow:ClearAllPoints()
            holdCostRow:SetPoint("TOPLEFT", holdBox, "TOPLEFT", 1, costY)
            holdCostRow:SetPoint("TOPRIGHT", holdBox, "TOPRIGHT", -1, costY)
            local valTxt = ns.FormatMoneyShort(cb.avg, true)
            if hd.minAsk and hd.minAsk > 0 then
                local netEach = math.floor(hd.minAsk * (1 - (hd.fee or 0.05))) - cb.avg
                valTxt = valTxt .. (netEach >= 0
                    and ("  |cff26a69a(+" .. ns.FormatMoneyShort(netEach, false) .. "/ea)|r")
                    or ("  |cffff5c5c(-" .. ns.FormatMoneyShort(-netEach, false) .. "/ea)|r"))
            end
            holdCostVal:SetText(valTxt)
            holdCostRow:Show()
        else
            holdCostRow:Hide()
        end
    end

    toggleHoldView = function()
        widget.holdViewMode = (widget.holdViewMode == "CHARS") and "LOCS" or "CHARS"
        renderHoldingsRows()
    end

    local function attachHoldHandlers(frameObj)
        frameObj:SetScript("OnEnter", function()
            if showHoldingsTooltip then showHoldingsTooltip(holdBox) end
        end)
        frameObj:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        frameObj:SetScript("OnMouseUp", function(_, btn)
            if btn == "LeftButton" and toggleHoldView then
                toggleHoldView()
            end
        end)
    end
    attachHoldHandlers(holdBox)
    attachHoldHandlers(holdHdrBar)

    function widget:SetItem(itemID, itemSuffix, itemLevel, itemLink, itemName)
        local sfx = itemSuffix or 0
        if self.itemID ~= itemID or (self.itemSuffix or 0) ~= sfx then
            resetBuyConfirm()
            self.selectedAsk = nil
            self.pendingPostConfirm = nil
            self.customPostPrice = nil
            if postBtn then
                postBtn:SetText("Post")
                postBtn:SetActive(false)
            end
            if postQtyEdit then
                postQtyEdit:SetText("1")
            end
            if postPriceEdit then
                postPriceEdit:SetText("")
            end
        end
        self.itemID = itemID
        self.itemSuffix = sfx
        self.itemLevel = itemLevel or 0
        self.itemLink = itemLink
        self.itemName = itemName
        self:Refresh()
    end

    local function updateStatusFreshness()
        local viewHouse = ns.HouseDetect.GetActiveHouse()
        local physHouse = (ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or viewHouse
        local atAH = ns.HouseDetect.IsAtAH()
        if not atAH then
            statusLbl:SetText("Cached")
            return
        end
        local hCol = ns.HOUSE_COLOR[physHouse] or ""
        local hName = ns.HOUSE_NAME[physHouse] or physHouse
        local book = widget.itemID and ns.Scanner.GetOrderBook(widget.itemID)
        local bookMatch = book and ((widget.itemSuffix or 0) == 0 or (book.itemSuffix or 0) == widget.itemSuffix)
        if bookMatch and book.ts then
            local age = math.max(0, ns.GetNow() - book.ts)
            if age <= 5 then
                statusLbl:SetText(string.format("%s%s|r |cff26a69aLive|r", hCol, hName))
            else
                local ageCol = (age <= 15) and "|cff26a69a" or ((age <= 45) and "|cfff0b90b" or "|cff8b949e")
                statusLbl:SetText(string.format("%s%s|r %s%s|r", hCol, hName, ageCol, ns.FormatAge(age)))
            end
        elseif widget.itemID then
            statusLbl:SetText(string.format("%s%s|r |cff8b949e•|r", hCol, hName))
        else
            statusLbl:SetText(hCol .. hName .. "|r")
        end
    end

    local ageElapsed = 0
    root:SetScript("OnUpdate", function(_, elapsed)
        ageElapsed = ageElapsed + (elapsed or 0)
        if ageElapsed >= 1.0 then
            ageElapsed = 0
            updateStatusFreshness()
        end
    end)

    function widget:Refresh()
        local house = ns.HouseDetect.GetActiveHouse()
        local isBest = ns.HouseDetect.IsBestMode and ns.HouseDetect.IsBestMode()
        local physHouse = (ns.HouseDetect.GetPhysicalHouse and ns.HouseDetect.GetPhysicalHouse()) or house
        local atAH = ns.HouseDetect.IsAtAH()
        local canLiveInteract = atAH
        local feeHouse = atAH and physHouse or house
        local fee = ns.HOUSE_FEE[feeHouse] or 0.05
        updateStatusFreshness()
        cutLbl:SetText(string.format("Cut: %d%%", math.floor(fee * 100)))

        buyBtn:SetAlpha(canLiveInteract and 1.0 or 0.45)
        postBtn:SetAlpha(canLiveInteract and 1.0 or 0.45)

        if not self.itemID then
            itemIcon:Hide()
            itemNameLbl:SetText("Select an item")
            itemNameLbl:SetTextColor(C.muted[1], C.muted[2], C.muted[3], 1)
            hdrBar:Hide()
            offlineBox:Show()
            for k = 1, 5 do offRows[k].frame:Hide() end
            offHintLbl:Hide()
            for i = 1, LADDER_ROWS do
                self.rows[i]:Hide()
            end
            if self.emptyBookLbl then
                self.emptyBookLbl:SetText("Select an item to view prices & depth.")
                self.emptyBookLbl:Show()
            end
            self._holdData = nil
            holdHdr:SetText("Account Holdings")
            holdSummaryLbl:SetText("")
            for i = 1, HOLD_ROWS do holdRows[i].frame:Hide() end
            holdCostRow:Hide()
            holdCtxBar:Hide()
            updateBuyPreview()
            return
        end

        local iName, _, iQual, _, _, _, _, _, _, iTex, vendorSell = ns.Compat.GetItemInfo(self.itemID)
        if not iName or iName == "" then
            iName = ns.Compat.GetItemName(self.itemID) or ("Item #" .. tostring(self.itemID))
        end
        if not iTex and ns.Compat.GetItemIcon then
            iTex = ns.Compat.GetItemIcon(self.itemID)
        end
        if iTex then
            itemIcon:SetTexture(iTex)
            itemIcon:Show()
        else
            itemIcon:Hide()
        end
        local qr, qg, qb = ns.Compat.GetItemQualityColor(iQual)
        itemNameLbl:SetTextColor(qr, qg, qb, 1)
        itemNameLbl:SetText((self.itemName and self.itemName ~= "") and self.itemName or iName)

        local book = ns.Scanner.GetOrderBook(self.itemID)
        local selSfx = self.itemSuffix or 0
        local selHasSfx = (selSfx ~= 0 and selSfx ~= "")
        local asks = {}
        if canLiveInteract and book and book.house == physHouse and book.asks and #book.asks > 0 then
            asks = getFilteredAsks(book)
        end
        local maxCum = (asks[#asks] and asks[#asks].cumQty) or 1

        for i = 1, LADDER_ROWS do
            local row = self.rows[i]
            local ask = asks[i]
            if ask then
                row._ask = ask
                row.pLbl:SetText(ns.FormatMoneyShort(ask.price, true))
                row.qLbl:SetText(tostring(ask.qty))
                row.cLbl:SetText(tostring(ask.cumQty))
                local bw = math.max(2, math.floor((ask.cumQty / math.max(1, maxCum)) * (row:GetWidth() > 0 and row:GetWidth() or 180)))
                row.bar:SetWidth(bw)
                row.bar:Show()
                row:Show()
            else
                row._ask = nil
                row:Hide()
            end
        end

        local q, qHouse
        local useSuffix = (selHasSfx and ns.DB and ns.DB.GetSuffixQuote) and true or false
        local targetHouse = atAH and physHouse or house
        if useSuffix then
            if (not atAH) and isBest then
                q, qHouse = ns.DB.GetSuffixQuote(self.itemID, "BEST", selSfx, self.itemName)
            else
                qHouse = targetHouse
                q = ns.DB.GetSuffixQuote(self.itemID, targetHouse, selSfx, self.itemName)
            end
        elseif (not atAH) and isBest and ns.DB.GetBestQuote then
            q, qHouse = ns.DB.GetBestQuote(self.itemID, "BEST")
        else
            qHouse = targetHouse
            q = ns.DB.GetQuote(self.itemID, targetHouse)
        end
        qHouse = qHouse or targetHouse
        if #asks == 0 then
            hdrBar:Hide()
            offlineBox:Show()

            local vInfo = ns.VendorItems and ns.VendorItems.GetVendorInfo(string.lower(iName or ""), self.itemID) or nil
            local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(self.itemID) or nil
            local deInfo = (ns.Pricing and ns.Pricing.ComputeDisenchantValue) and ns.Pricing.ComputeDisenchantValue(self.itemID, qHouse, self.itemLink) or nil
            local hasAnyMarket = (q and q.p) or (vInfo and vInfo.price and vInfo.price > 0) or (vendorSell and vendorSell > 0) or closestV or (deInfo and deInfo.value and deInfo.value > 0)

            if hasAnyMarket then
                if self.emptyBookLbl then self.emptyBookLbl:Hide() end
                local hShort = ns.HOUSE_SHORT[qHouse] or qHouse
                local ahStr = "--"
                if q and q.p and q.p > 0 then
                    ahStr = string.format("%s (%d, %s)", ns.FormatMoneyShort(q.p, true), q.q or 0, ns.FormatAge(ns.GetNow() - (q.t or 0)))
                end
                offRows[1].key:SetText("AH (" .. hShort .. " Min)")
                offRows[1].val:SetText(ahStr)
                offRows[1].frame:Show()

                local medStr = "--"
                local medKey = "7d Median"
                if q and q.m and q.m > 0 then
                    local diffStr = ""
                    if q.p and q.p > 0 then
                        local pct = ((q.p - q.m) / q.m) * 100
                        local col = (pct <= -5) and "|cff26a69a" or ((pct >= 10) and "|cffff5c5c" or "|cff8b949e")
                        diffStr = string.format(" %s(%s%.0f%%)|r", col, pct > 0 and "+" or "", pct)
                    end
                    medStr = ns.FormatMoneyShort(q.m, true) .. diffStr
                end
                if q and q.bm and q.bm > 0 and (q.bm ~= q.p or (q.d5 and q.d5 > 0)) then
                    local bmPart = "Book " .. ns.FormatMoneyShort(q.bm, true)
                    if q.d5 and q.d5 > 0 then
                        bmPart = bmPart .. string.format(" (%d@+5%%)", q.d5)
                    end
                    if medStr == "--" then
                        medKey = "Book Med"
                        medStr = bmPart
                    else
                        medStr = medStr .. " • " .. bmPart
                    end
                end
                offRows[2].key:SetText(medKey)
                offRows[2].val:SetText(medStr)
                offRows[2].frame:Show()

                local otherParts = {}
                local accHouses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
                for i = 1, #accHouses do
                    local hc = accHouses[i]
                    if hc ~= qHouse then
                        local oq = useSuffix and ns.DB.GetSuffixQuote(self.itemID, hc, selSfx, self.itemName) or ns.DB.GetQuote(self.itemID, hc)
                        if oq and oq.p and oq.p > 0 then
                            otherParts[#otherParts + 1] = string.format("%s:%s", hc, ns.FormatMoneyShort(oq.p, false))
                        end
                    end
                end
                offRows[3].key:SetText("Other AH")
                offRows[3].val:SetText(#otherParts > 0 and table.concat(otherParts, " ") or "--")
                offRows[3].frame:Show()

                local vendStr = "--"
                if vInfo and vInfo.price and vInfo.price > 0 and vendorSell and vendorSell > 0 then
                    vendStr = string.format("Buy %s / Sell %s", ns.FormatMoneyShort(vInfo.price, false), ns.FormatMoneyShort(vendorSell, false))
                elseif vInfo and vInfo.price and vInfo.price > 0 then
                    vendStr = "Buy " .. ns.FormatMoneyShort(vInfo.price, true)
                elseif vendorSell and vendorSell > 0 then
                    vendStr = "Sell " .. ns.FormatMoneyShort(vendorSell, true)
                end
                if deInfo and deInfo.value and deInfo.value > 0 then
                    offRows[4].key:SetText("Vendor / DE")
                    if vendStr == "--" then
                        vendStr = "|cffbd8affDE " .. ns.FormatMoneyShort(deInfo.value, true) .. "|r"
                    else
                        vendStr = vendStr .. " • |cffbd8affDE " .. ns.FormatMoneyShort(deInfo.value, false) .. "|r"
                    end
                else
                    offRows[4].key:SetText("NPC Vendor")
                end
                offRows[4].val:SetText(vendStr)
                offRows[4].frame:Show()

                local srcStr = "Auction / Drop"
                if closestV then
                    local dStr = (ns.VendorItems.FormatDistance and ns.VendorItems.FormatDistance(closestV.yards, closestV.sameContinent)) or ""
                    srcStr = string.format("%s (%s%s)", closestV.npcName, closestV.zoneName, dStr ~= "" and (", " .. dStr) or "")
                elseif vInfo and vInfo.price and vInfo.price > 0 then
                    srcStr = vInfo.limited and "Limited Vendor" or "Unlimited Vendor"
                end
                offRows[5].key:SetText("Source")
                offRows[5].val:SetText(srcStr)
                offRows[5].frame:Show()

                if atAH then
                    if book and book.house == physHouse and book.ts then
                        offHintLbl:SetText(string.format("No listings on %s (click row to refresh).", ns.HOUSE_NAME[physHouse] or physHouse))
                    else
                        offHintLbl:SetText("Click row on left to fetch live ask ladder.")
                    end
                else
                    offHintLbl:SetText("Live ask ladder available when standing at AH.")
                end
                offHintLbl:Show()
            else
                for k = 1, 5 do offRows[k].frame:Hide() end
                offHintLbl:Hide()
                if self.emptyBookLbl then
                    self.emptyBookLbl:SetText(atAH and "Click item row to fetch live depth." or "No cached AH or vendor price yet.")
                    self.emptyBookLbl:Show()
                end
            end
        else
            hdrBar:Show()
            offlineBox:Hide()
            if self.emptyBookLbl then
                self.emptyBookLbl:Hide()
            end
        end

        local char = ns.DB.GetCharRecord()
        local inBags = (char and char.bags and char.bags[self.itemID]) or 0
        bagLbl:SetText(string.format("In Bags: |cff00d4aa%d|r", inBags))

        local minAsk = (asks[1] and asks[1].price) or (q and q.p) or 0
        suggestedUnitPrice = minAsk
        if postPriceEdit and not self.customPostPrice and not (postPriceEdit.HasFocus and postPriceEdit:HasFocus()) then
            postPriceEdit:SetText(formatPriceInput(suggestedUnitPrice))
        end

        local cb = ns.Ledger.GetCostBasis(self.itemID)
        lastPostQuote = q
        lastPostCostBasis = cb
        lastPostFee = fee
        updatePostWarning()

        local totalOwned, breakdown = ns.Inventory.GetItemHoldings(self.itemID)
        local unitVal = (minAsk and minAsk > 0) and minAsk or ((vendorSell and vendorSell > 0) and vendorSell or 0)
        if totalOwned > 0 then
            if unitVal > 0 then
                holdSummaryLbl:SetText(string.format("|cff00d4aa%d owned|r  •  %s", totalOwned, ns.FormatMoneyShort(totalOwned * unitVal, true)))
            else
                holdSummaryLbl:SetText(string.format("|cff00d4aa%d owned|r", totalOwned))
            end
        else
            holdSummaryLbl:SetText("|cff8b949e0 owned|r")
        end

        local catLabelMap = { LEVEL = "Staple", RAID = "Raid", QUEST = "Quest", DUNGEON = "Dungeon" }
        local ctxTxt = nil
        local meta = ns.DemandCatalog and ns.DemandCatalog.GetItemMeta(self.itemID)
        if meta then
            local niceCat = catLabelMap[meta.cat] or meta.cat or "Tag"
            if meta.quest then
                ctxTxt = string.format("|cffffd100Quest:|r %s (%s)", meta.quest, meta.zone or meta.sub or "")
            else
                ctxTxt = string.format("|cffffd100%s:|r %s", niceCat, meta.sub or "")
            end
        end
        local learned = ns.DB and ns.DB.raw and ns.DB.raw.learnedRecipes and ns.DB.raw.learnedRecipes[self.itemID]
        if learned and ns.RecipeCalc then
            local ev = ns.RecipeCalc.Evaluate(self.itemID, learned, house)
            if ev then
                local rTxt
                if ev.isBoP then
                    rTxt = string.format("Craft %s |cffff5c5c[BoP]|r", ns.FormatMoneyShort(ev.totalCost, false))
                elseif ev.profit then
                    local pCol = ev.profit >= 0 and "|cff26a69a+" or "|cffff5c5c"
                    rTxt = string.format("Craft %s (%s%s|r)", ns.FormatMoneyShort(ev.totalCost, false), pCol, ns.FormatMoneyShort(ev.profit, false))
                else
                    rTxt = string.format("Craft %s (%d/%d)", ns.FormatMoneyShort(ev.totalCost, true), ev.pricedCount, ev.totalCount)
                end
                ctxTxt = ctxTxt and (ctxTxt .. "  •  " .. rTxt) or rTxt
            end
        end
        if ctxTxt then
            holdCtxLbl:SetText(ctxTxt)
            holdCtxBar:Show()
        else
            holdCtxBar:Hide()
        end

        self._holdData = {
            itemID = self.itemID,
            totalOwned = totalOwned,
            unitVal = unitVal,
            breakdown = breakdown,
            cb = cb,
            fee = fee,
            minAsk = minAsk,
            hasCtx = (ctxTxt ~= nil),
        }
        renderHoldingsRows()

        updateBuyPreview()
    end

    return widget
end
