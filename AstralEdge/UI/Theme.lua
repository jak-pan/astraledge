local _, ns = ...

local Theme = {}
ns.Theme = Theme

Theme.C = {
    bg         = { 0.055, 0.067, 0.090, 0.92 }, -- dark chart plot background
    panel      = { 0.086, 0.106, 0.133, 0.85 },
    panelAlt   = { 0.100, 0.120, 0.150, 0.88 },
    pillBg     = { 0.105, 0.115, 0.140, 0.95 },
    pillActive = { 0.210, 0.165, 0.070, 0.98 },
    pillHover  = { 0.165, 0.175, 0.210, 0.96 },
    border     = { 0.300, 0.275, 0.235, 0.95 },
    borderHi   = { 1.000, 0.820, 0.000, 0.90 }, -- Blizzard gold
    accent     = { 0.000, 0.831, 0.667, 1.00 },
    bull       = { 0.145, 0.720, 0.565, 1.00 },
    bullHi     = { 0.250, 0.860, 0.700, 1.00 },
    bullDim    = { 0.145, 0.720, 0.565, 0.26 },
    bear       = { 0.905, 0.305, 0.335, 1.00 },
    bearHi     = { 0.980, 0.460, 0.480, 1.00 },
    bearDim    = { 0.905, 0.305, 0.335, 0.26 },
    gold       = { 1.000, 0.820, 0.000, 1.00 },
    alliance   = { 0.302, 0.639, 1.000, 1.00 },
    horde      = { 1.000, 0.361, 0.361, 1.00 },
    blackwater = { 1.000, 0.820, 0.000, 1.00 },
    text       = { 1.000, 1.000, 1.000, 1.00 },
    muted      = { 0.640, 0.660, 0.700, 1.00 },
    rowHover   = { 0.250, 0.320, 0.420, 0.40 },
    rowSelect  = { 1.000, 0.820, 0.000, 0.22 },
    rowZebra   = { 1.000, 1.000, 1.000, 0.022 },
    grid       = { 0.200, 0.230, 0.280, 0.32 },
}

local FONT_PATH = (GameFontHighlightSmall and select(1, GameFontHighlightSmall:GetFont())) or "Fonts\\FRIZQT__.TTF"

function Theme.ApplyFont(fs, size, flags)
    fs:SetFont(FONT_PATH, size or 11, flags or "")
end

function Theme.ApplyVerticalGradient(tex, botCol, topCol)
    if not tex then
        return
    end
    if CreateColor and tex.SetGradient then
        tex:SetColorTexture(1, 1, 1, 1)
        local c1 = CreateColor(botCol[1], botCol[2], botCol[3], botCol[4] or 1)
        local c2 = CreateColor(topCol[1], topCol[2], topCol[3], topCol[4] or 1)
        local ok = pcall(tex.SetGradient, tex, "VERTICAL", c1, c2)
        if ok then
            return
        end
    end
    tex:SetColorTexture(topCol[1], topCol[2], topCol[3], topCol[4] or 1)
end

function Theme.PaintPanel(frame, bgColor, borderColor)
    bgColor = bgColor or Theme.C.panel
    borderColor = borderColor or Theme.C.border

    local bg = frame._aeBg
    if not bg then
        bg = frame:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(frame)
        frame._aeBg = bg
    end
    bg:SetColorTexture(bgColor[1], bgColor[2], bgColor[3], bgColor[4] or 1)

    if not frame._aeBorders then
        local t = frame:CreateTexture(nil, "BORDER")
        t:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        t:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
        t:SetHeight(1)

        local b = frame:CreateTexture(nil, "BORDER")
        b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
        b:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        b:SetHeight(1)

        local l = frame:CreateTexture(nil, "BORDER")
        l:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        l:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
        l:SetWidth(1)

        local r = frame:CreateTexture(nil, "BORDER")
        r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
        r:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        r:SetWidth(1)

        frame._aeBorders = { t, b, l, r }
    end

    for i = 1, 4 do
        frame._aeBorders[i]:SetColorTexture(borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1)
    end
end

function Theme.CreateInset(parent, bgAlpha)
    local ok, inset = pcall(CreateFrame, "Frame", nil, parent, "InsetFrameTemplate4")
    if ok and inset then
        local bg = inset:CreateTexture(nil, "BACKGROUND", nil, 1)
        bg:SetPoint("TOPLEFT", inset, "TOPLEFT", 3, -3)
        bg:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -3, 3)
        bg:SetColorTexture(0.05, 0.06, 0.08, bgAlpha or 0.72)
        inset._innerBg = bg
        return inset
    end
    local fallback = CreateFrame("Frame", nil, parent)
    Theme.PaintPanel(fallback, Theme.C.panel, Theme.C.border)
    return fallback
end

function Theme.CreateLabel(parent, size, color, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    if size then
        Theme.ApplyFont(fs, size)
    end
    color = color or Theme.C.text
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    if justify then
        fs:SetJustifyH(justify)
    end
    return fs
end

-- Primary WoW action button (UIPanelButtonTemplate): reserved for Scan, Buy, Post, Search, RL, Native AH
function Theme.CreateButton(parent, width, height, text, onClick)
    local ok, btn = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
    if not ok or not btn then
        btn = CreateFrame("Button", nil, parent)
        Theme.PaintPanel(btn, Theme.C.panelAlt, Theme.C.border)
        local lbl = Theme.CreateLabel(btn, 11, Theme.C.gold, "CENTER")
        lbl:SetPoint("CENTER", btn, "CENTER", 0, 0)
        btn.label = lbl
        function btn:SetText(t)
            self.label:SetText(t or "")
        end
    else
        btn.label = btn:GetFontString()
        if not btn.label then
            btn:SetText(text or "")
            btn.label = btn:GetFontString()
        end
    end

    btn:SetSize(width, height)
    btn:SetText(text or "")
    if btn.label then
        Theme.ApplyFont(btn.label, 11)
        btn.label:SetWordWrap(false)
        btn.label:SetTextColor(1, 0.82, 0, 1)
    end

    if onClick then
        btn:SetScript("OnClick", onClick)
    end

    function btn:SetActive(active, accentColor)
        self._active = active
        if self.LockHighlight and self.UnlockHighlight then
            if active then
                self:LockHighlight()
            else
                self:UnlockHighlight()
            end
        end
        if self.label then
            if active then
                local c = accentColor or Theme.C.gold
                self.label:SetTextColor(c[1], c[2], c[3], 1)
            else
                self.label:SetTextColor(1, 0.82, 0, 1)
            end
        end
    end

    return btn
end

-- Native Blizzard stretch menu button (UIMenuButtonStretchTemplate) for filter pills & toggles
function Theme.CreatePill(parent, width, height, text, onClick, isSecure)
    local tmpl = isSecure and "UIMenuButtonStretchTemplate,SecureActionButtonTemplate" or "UIMenuButtonStretchTemplate"
    local ok, btn = pcall(CreateFrame, "Button", nil, parent, tmpl)
    if ok and btn then
        btn:SetSize(width, height)
        if isSecure then
            if btn.RegisterForClicks then btn:RegisterForClicks("AnyUp") end
            if btn.SetAttribute then btn:SetAttribute("useOnKeyDown", false) end
        end
        btn:SetText(text or "")
        local lbl = btn:GetFontString()
        if not lbl then
            lbl = Theme.CreateLabel(btn, 10, Theme.C.gold, "CENTER")
            lbl:SetAllPoints(btn)
        else
            Theme.ApplyFont(lbl, 10)
            lbl:ClearAllPoints()
            lbl:SetPoint("LEFT", btn, "LEFT", 5, 0)
            lbl:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
        end
        lbl:SetWordWrap(false)
        btn.label = lbl

        local nativeTex = {}
        local hlTex = btn.GetHighlightTexture and btn:GetHighlightTexture() or nil
        local pushedTex = btn.GetPushedTexture and btn:GetPushedTexture() or nil
        if btn.GetRegions then
            local regions = { btn:GetRegions() }
            for i = 1, #regions do
                local r = regions[i]
                if r and r.IsObjectType and r:IsObjectType("Texture") and r ~= hlTex and r ~= pushedTex then
                    local layer = r.GetDrawLayer and r:GetDrawLayer() or nil
                    if layer == "BACKGROUND" or layer == "BORDER" then
                        nativeTex[#nativeTex + 1] = r
                    end
                end
            end
        end

        function btn:SetText(t)
            self.label:SetText(t or "")
        end

        function btn:SetActive(active, accentColor)
            self._active = active
            self._accent = accentColor
            if self.UnlockHighlight then
                self:UnlockHighlight()
            end
            if active then
                local c = accentColor or Theme.C.gold
                local tr = 0.45 + (c[1] or 1) * 0.55
                local tg = 0.45 + (c[2] or 0.82) * 0.55
                local tb = 0.45 + (c[3] or 0) * 0.55
                for i = 1, #nativeTex do
                    if nativeTex[i].SetVertexColor then
                        nativeTex[i]:SetVertexColor(tr, tg, tb, 1)
                    end
                end
                self.label:SetTextColor(1, 1, 1, 1)
            else
                for i = 1, #nativeTex do
                    if nativeTex[i].SetVertexColor then
                        nativeTex[i]:SetVertexColor(0.68, 0.68, 0.72, 1)
                    end
                end
                self.label:SetTextColor(0.88, 0.76, 0.44, 1)
            end
        end

        btn:SetActive(false)
        if onClick then
            btn:SetScript(isSecure and "PostClick" or "OnClick", onClick)
        end
        return btn
    end

    -- Fallback when template unavailable
    local okFb, fb = false, nil
    if isSecure then
        okFb, fb = pcall(CreateFrame, "Button", nil, parent, "SecureActionButtonTemplate")
    end
    if not okFb or not fb then
        fb = CreateFrame("Button", nil, parent)
    end
    if isSecure then
        if fb.RegisterForClicks then fb:RegisterForClicks("AnyUp") end
        if fb.SetAttribute then fb:SetAttribute("useOnKeyDown", false) end
    end
    fb:SetSize(width, height)
    Theme.PaintPanel(fb, Theme.C.pillBg, Theme.C.border)
    local lbl = Theme.CreateLabel(fb, 10, Theme.C.gold, "CENTER")
    lbl:SetPoint("CENTER", fb, "CENTER", 0, 0)
    lbl:SetWordWrap(false)
    lbl:SetText(text or "")
    fb.label = lbl
    function fb:SetText(t) self.label:SetText(t or "") end
    function fb:SetActive(active, accentColor)
        self._active = active
        self._accent = accentColor
        if active then
            local c = accentColor or Theme.C.gold
            Theme.PaintPanel(self, Theme.C.pillActive, c)
            self.label:SetTextColor(1, 1, 1, 1)
        else
            Theme.PaintPanel(self, Theme.C.pillBg, Theme.C.border)
            self.label:SetTextColor(Theme.C.muted[1], Theme.C.muted[2], Theme.C.muted[3], 1)
        end
    end
    if onClick then
        fb:SetScript(isSecure and "PostClick" or "OnClick", onClick)
    end
    return fb
end

-- Compact group of native Blizzard stretch buttons (e.g., A | H | BW or Live | 1H | 4H | 1D)
function Theme.CreateSegmentedBar(parent, height, items)
    local bar = CreateFrame("Frame", nil, parent)
    local gap = 2
    local totalW = 0
    for i = 1, #items do
        totalW = totalW + (items[i].w or 28)
        if i < #items then
            totalW = totalW + gap
        end
    end
    bar:SetSize(math.max(10, totalW), height)

    local btns = {}
    local x = 0
    for i = 1, #items do
        local spec = items[i]
        local segW = spec.w or 28
        local seg = Theme.CreatePill(bar, segW, height, spec.label or spec.key or "", spec.onClick)
        seg:SetPoint("LEFT", bar, "LEFT", x, 0)
        btns[spec.key] = seg
        x = x + segW + gap
    end

    return bar, btns
end

-- Native Blizzard column header button (ColumnDisplayButtonShortTemplate) with native sort arrow
function Theme.CreateColumnHeader(parent, width, height, text, justify, onClick)
    local ok, btn = pcall(CreateFrame, "Button", nil, parent, "ColumnDisplayButtonShortTemplate")
    if not ok or not btn then
        btn = CreateFrame("Button", nil, parent)
        Theme.PaintPanel(btn, Theme.C.panelAlt, Theme.C.border)
    end
    btn:SetSize(width, height)

    local fs = btn.Text or (btn.GetFontString and btn:GetFontString())
    if not fs then
        btn:SetText(text or "")
        fs = btn.Text or (btn.GetFontString and btn:GetFontString())
    end
    if not fs then
        fs = Theme.CreateLabel(btn, 9, Theme.C.gold, justify or "LEFT")
    end
    Theme.ApplyFont(fs, 9)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    fs:SetText(text or "")
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", btn, "LEFT", 6, 0)
    fs:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    fs:SetTextColor(1, 0.82, 0, 1)
    btn.label = fs
    btn._justify = justify or "LEFT"

    local arrow = btn:CreateTexture(nil, "OVERLAY")
    local okAtlas = pcall(arrow.SetAtlas, arrow, "auctionhouse-ui-sortarrow", true)
    if okAtlas then
        btn.hasNativeArrow = true
        arrow:SetSize(10, 8)
    else
        btn.hasNativeArrow = false
        arrow:SetSize(8, 8)
        arrow:SetColorTexture(1, 0.82, 0, 0.85)
    end
    arrow:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
    arrow:Hide()
    btn.sortArrow = arrow

    local origSetWidth = btn.SetWidth
    function btn:SetWidth(w)
        if origSetWidth then
            origSetWidth(self, w)
        end
    end

    function btn:SetText(t)
        self.label:SetText(t or "")
    end

    function btn:SetSortState(dir)
        self.label:ClearAllPoints()
        self.label:SetPoint("LEFT", self, "LEFT", 6, 0)
        if dir == "ASC" or dir == "DESC" then
            if self.hasNativeArrow then
                self.sortArrow:SetTexCoord(0, 1, dir == "DESC" and 1 or 0, dir == "DESC" and 0 or 1)
                self.sortArrow:Show()
                self.label:SetPoint("RIGHT", self, "RIGHT", -16, 0)
            else
                self.sortArrow:Hide()
                self.label:SetPoint("RIGHT", self, "RIGHT", -6, 0)
            end
            self.label:SetTextColor(1, 1, 1, 1)
        else
            self.sortArrow:Hide()
            self.label:SetPoint("RIGHT", self, "RIGHT", -6, 0)
            self.label:SetTextColor(1, 0.82, 0, 1)
        end
    end

    if onClick then
        btn:SetScript("OnClick", onClick)
    end
    return btn
end

-- Native Blizzard RefreshButtonTemplate (with fallback) for the titlebar Reload UI button
function Theme.CreateIconButton(parent, size, iconTexture, onClick)
    if iconTexture == "Interface\\Buttons\\UI-RefreshButton" then
        local ok, btn = pcall(CreateFrame, "Button", nil, parent, "RefreshButtonTemplate")
        if ok and btn then
            btn:SetSize(size, size)
            if btn.Icon then
                local icoSz = math.max(10, size - 9)
                btn.Icon:SetSize(icoSz, icoSz)
            end
            if onClick then
                btn:SetScript("OnClick", onClick)
            end
            return btn
        end
    end

    local btn = Theme.CreatePill(parent, size, size, "", onClick)
    local ico = btn:CreateTexture(nil, "ARTWORK", nil, 1)
    ico:SetPoint("CENTER", btn, "CENTER", 0, 0)
    local icoSz = math.max(10, size - 7)
    ico:SetSize(icoSz, icoSz)
    ico:SetTexture(iconTexture)
    btn.icon = ico
    return btn
end

-- Native WoW Checkbox (UICheckButtonTemplate)
function Theme.CreateCheckBox(parent, labelText, initialChecked, onToggle)
    local ok, cb = pcall(CreateFrame, "CheckButton", nil, parent, "UICheckButtonTemplate")
    if not ok or not cb then
        cb = CreateFrame("CheckButton", nil, parent)
        cb:SetSize(18, 18)
        Theme.PaintPanel(cb, Theme.C.bg, Theme.C.border)
    else
        cb:SetSize(22, 22)
    end
    cb:SetChecked(initialChecked == true)

    local lbl = Theme.CreateLabel(cb, 10, Theme.C.text, "LEFT")
    lbl:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    lbl:SetText(labelText or "")
    cb.label = lbl

    cb:SetScript("OnClick", function(self)
        if onToggle then
            onToggle(self:GetChecked() == true)
        end
    end)

    return cb
end

-- Native WoW Bottom Folder Tab (PanelTabButtonTemplate)
function Theme.CreateBottomTab(parent, id, text, onClick, isSecure)
    local name = parent:GetName() and (parent:GetName() .. "Tab" .. tostring(id)) or nil
    local tmpl = isSecure and "PanelTabButtonTemplate,SecureActionButtonTemplate" or "PanelTabButtonTemplate"
    local ok, tab = pcall(CreateFrame, "Button", name, parent, tmpl)
    if ok and tab then
        tab:SetID(id)
        tab:SetText(text or "")
        if PanelTemplates_TabResize then
            PanelTemplates_TabResize(tab, 6)
        end
        tab.label = tab:GetFontString()
        if isSecure then
            if tab.RegisterForClicks then tab:RegisterForClicks("AnyUp") end
            if tab.SetAttribute then tab:SetAttribute("useOnKeyDown", false) end
        end
        if onClick then
            tab:SetScript(isSecure and "PostClick" or "OnClick", onClick)
        end
        function tab:SetSelected(sel)
            if sel and PanelTemplates_SelectTab then
                PanelTemplates_SelectTab(self)
            elseif not sel and PanelTemplates_DeselectTab then
                PanelTemplates_DeselectTab(self)
            end
        end
        return tab
    end

    -- Fallback pill if PanelTabButtonTemplate unavailable
    local pill = Theme.CreatePill(parent, 74, 22, text, onClick, isSecure)
    function pill:SetSelected(sel)
        self:SetActive(sel, Theme.C.gold)
    end
    return pill
end

function Theme.CreateEditBox(parent, width, height, placeholder)
    local ok, eb = pcall(CreateFrame, "EditBox", nil, parent, "InputBoxTemplate")
    if not ok or not eb then
        eb = CreateFrame("EditBox", nil, parent)
        Theme.PaintPanel(eb, Theme.C.bg, Theme.C.border)
        eb:SetTextInsets(6, 6, 0, 0)
    end
    eb:SetSize(width, height)
    eb:SetAutoFocus(false)
    eb:SetTextInsets(6, 6, 0, 0)
    Theme.ApplyFont(eb, 11)
    eb:SetTextColor(1, 1, 1, 1)

    if placeholder then
        local ph = Theme.CreateLabel(eb, 10, Theme.C.muted, "LEFT")
        ph:SetPoint("LEFT", eb, "LEFT", 8, 0)
        ph:SetText(placeholder)
        eb._placeholder = ph
        eb:SetScript("OnTextChanged", function(self)
            if self._placeholder then
                self._placeholder:SetShown(self:GetText() == "")
            end
        end)
    end

    eb:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)

    return eb
end
