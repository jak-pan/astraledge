local addonName, ns = ...
AstralEdge = ns

ns.ADDON_NAME = addonName
ns.VERSION = "0.1.1"

ns.HOUSES = { "A", "H", "BW" }

ns.HOUSE_NAME = {
    A = "Alliance",
    H = "Horde",
    BW = "Blackwater",
}

ns.HOUSE_SHORT = {
    A = "A",
    H = "H",
    BW = "N",
}

ns.HOUSE_FEE = {
    A = 0.05,
    H = 0.05,
    BW = 0.15,
}

ns.HOUSE_COLOR = {
    A = "|cff4da3ff",
    H = "|cffff5c5c",
    BW = "|cfff0b90b",
}

ns.HOUSE_RGB = {
    A = { 0.30, 0.64, 1.00 },
    H = { 1.00, 0.36, 0.36 },
    BW = { 0.94, 0.73, 0.04 },
}

ns.HOUSE_ICON = {
    A = "Interface\\Icons\\INV_BannerPVP_02",
    H = "Interface\\Icons\\INV_BannerPVP_01",
    BW = "Interface\\Icons\\INV_Misc_Coin_02",
}

function ns.FormatHouseIcon(code, size)
    local tex = code and ns.HOUSE_ICON[code]
    if not tex then
        return ""
    end
    local sz = size or 12
    return string.format("|T%s:%d:%d:0:0:64:64:6:58:6:58|t", tex, sz, sz)
end

function ns.FormatHouseTag(code, useFullName, iconSize)
    if not code then
        return ""
    end
    local col = ns.HOUSE_COLOR[code] or "|cffffffff"
    local lbl = useFullName and (ns.HOUSE_NAME[code] or code) or (ns.HOUSE_SHORT[code] or code)
    local ico = ns.FormatHouseIcon(code, iconSize or 12)
    if ico ~= "" then
        return string.format("%s %s%s|r", ico, col, lbl)
    end
    return string.format("%s%s|r", col, lbl)
end

function ns.FormatHouseShortColored(code)
    if not code then
        return ""
    end
    local lbl = ns.HOUSE_SHORT[code] or code
    local col = ns.HOUSE_COLOR[code]
    if col then
        return col .. lbl .. "|r"
    end
    return lbl
end

function ns.FormatArrow(size)
    local sz = size or 10
    return string.format("|TInterface\\ChatFrame\\ChatFrameExpandArrow:%d:%d:0:0:16:16:3:13:2:14|t", sz, sz)
end

function ns.SafeNumber(v, default)
    local n = tonumber(v)
    if n == nil or n ~= n then
        return default or 0
    end
    return n
end

function ns.GetNow()
    if GetServerTime then
        return GetServerTime()
    end
    return time()
end

function ns.GetCharKey()
    if RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() then
        local name, surname = UnitName("player")
        local sep = (Constants and Constants.CharacterNameSeparatorConsts and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR) or " "
        if surname and surname ~= "" then
            return (name or "Unknown") .. sep .. surname
        end
        return name or "Unknown"
    end
    local name = UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or ""
    if realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function ns.GetCharDisplayName(charKey)
    if type(charKey) ~= "string" then
        return ""
    end
    local base = string.match(charKey, "^([^%-]+)")
    return base or charKey
end

function ns.GetClassColorHex(classFile)
    if type(classFile) == "string" and classFile ~= "" then
        local map = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
        local col = map and map[classFile]
        if col then
            if col.colorStr and col.colorStr ~= "" then
                return "|c" .. col.colorStr
            elseif col.r and col.g and col.b then
                return string.format(
                    "|cff%02x%02x%02x",
                    math.floor(col.r * 255 + 0.5),
                    math.floor(col.g * 255 + 0.5),
                    math.floor(col.b * 255 + 0.5)
                )
            end
        end
    end
    return "|cffffffff"
end

ns.ICON_GOLD   = "|TInterface\\MoneyFrame\\UI-GoldIcon:11:11:0:0|t"
ns.ICON_SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:11:11:0:0|t"
ns.ICON_COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:11:11:0:0|t"

function ns.UseCoinIcons()
    return ns.DB and ns.DB.settings and ns.DB.settings.useCoinIcons == true
end

function ns.FormatMoney(copper, colored)
    copper = math.floor(ns.SafeNumber(copper, 0))
    local neg = copper < 0
    if neg then
        copper = -copper
    end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local prefix = neg and "-" or ""

    if ns.UseCoinIcons() then
        if colored then
            if g > 0 then
                return string.format("%s|cffffffff%d|r%s |cffffffff%02d|r%s |cffffffff%02d|r%s", prefix, g, ns.ICON_GOLD, s, ns.ICON_SILVER, c, ns.ICON_COPPER)
            elseif s > 0 then
                return string.format("%s|cffffffff%d|r%s |cffffffff%02d|r%s", prefix, s, ns.ICON_SILVER, c, ns.ICON_COPPER)
            else
                return string.format("%s|cffffffff%d|r%s", prefix, c, ns.ICON_COPPER)
            end
        else
            if g > 0 then
                return string.format("%s%d%s %02d%s %02d%s", prefix, g, ns.ICON_GOLD, s, ns.ICON_SILVER, c, ns.ICON_COPPER)
            elseif s > 0 then
                return string.format("%s%d%s %02d%s", prefix, s, ns.ICON_SILVER, c, ns.ICON_COPPER)
            else
                return string.format("%s%d%s", prefix, c, ns.ICON_COPPER)
            end
        end
    end

    if colored then
        if g > 0 then
            return string.format("%s|cffffd700%dg|r |cffc7c7cf%02ds|r |cffeda55f%02dc|r", prefix, g, s, c)
        elseif s > 0 then
            return string.format("%s|cffc7c7cf%ds|r |cffeda55f%02dc|r", prefix, s, c)
        else
            return string.format("%s|cffeda55f%dc|r", prefix, c)
        end
    else
        if g > 0 then
            return string.format("%s%dg %02ds %02dc", prefix, g, s, c)
        elseif s > 0 then
            return string.format("%s%ds %02dc", prefix, s, c)
        else
            return string.format("%s%dc", prefix, c)
        end
    end
end

function ns.FormatMoneyShort(copper, colored)
    copper = math.floor(ns.SafeNumber(copper, 0))
    local neg = copper < 0
    if neg then
        copper = -copper
    end
    local prefix = neg and "-" or ""
    if ns.UseCoinIcons() then
        if copper >= 10000 then
            local g = copper / 10000
            local fmt = (g >= 100) and "%.0f" or ((g >= 10) and "%.1f" or "%.2f")
            local numStr = string.format(fmt, g)
            return colored and (prefix .. "|cffffffff" .. numStr .. "|r" .. ns.ICON_GOLD) or (prefix .. numStr .. ns.ICON_GOLD)
        elseif copper >= 100 then
            local s = copper / 100
            local fmt = (s >= 10) and "%.1f" or "%.2f"
            local numStr = string.format(fmt, s)
            return colored and (prefix .. "|cffffffff" .. numStr .. "|r" .. ns.ICON_SILVER) or (prefix .. numStr .. ns.ICON_SILVER)
        else
            return colored and string.format("%s|cffffffff%d|r%s", prefix, copper, ns.ICON_COPPER) or string.format("%s%d%s", prefix, copper, ns.ICON_COPPER)
        end
    end
    if copper >= 10000 then
        local g = copper / 10000
        if g >= 100 then
            return colored and string.format("%s|cffffd700%.0fg|r", prefix, g) or string.format("%s%.0fg", prefix, g)
        elseif g >= 10 then
            return colored and string.format("%s|cffffd700%.1fg|r", prefix, g) or string.format("%s%.1fg", prefix, g)
        else
            return colored and string.format("%s|cffffd700%.2fg|r", prefix, g) or string.format("%s%.2fg", prefix, g)
        end
    elseif copper >= 100 then
        local s = copper / 100
        if s >= 10 then
            return colored and string.format("%s|cffc7c7cf%.1fs|r", prefix, s) or string.format("%s%.1fs", prefix, s)
        else
            return colored and string.format("%s|cffc7c7cf%.2fs|r", prefix, s) or string.format("%s%.2fs", prefix, s)
        end
    else
        return colored and string.format("%s|cffeda55f%dc|r", prefix, copper) or string.format("%s%dc", prefix, copper)
    end
end

function ns.ParseGoldInput(text)
    if type(text) ~= "string" then
        return nil
    end
    local s = string.lower((string.gsub(text, "^%s*(.-)%s*$", "%1")))
    if s == "" then
        return nil
    end
    if s == "0" then
        return 0
    end
    if string.find(s, "[gsc]") then
        local total = 0
        local matched = false
        for numStr, unit in string.gmatch(s, "(%d*%.?%d+)%s*([gsc])") do
            local v = tonumber(numStr)
            if v and v >= 0 then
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
        return math.floor(total + 0.5)
    end
    local v = tonumber(s)
    if not v or v < 0 then
        return nil
    end
    return math.floor(v * 10000 + 0.5)
end

function ns.FormatAge(seconds)
    seconds = math.floor(ns.SafeNumber(seconds, 0))
    if seconds < 0 then
        seconds = 0
    end
    if seconds < 60 then
        return seconds .. "s"
    elseif seconds < 3600 then
        return math.floor(seconds / 60) .. "m"
    elseif seconds < 86400 then
        return math.floor(seconds / 3600) .. "h"
    else
        return math.floor(seconds / 86400) .. "d"
    end
end

function ns.FormatPct(ratio)
    ratio = ns.SafeNumber(ratio, 0)
    local pct = ratio * 100
    if pct >= 0 then
        return string.format("+%.0f%%", pct)
    end
    return string.format("%.0f%%", pct)
end

function ns.FormatPctAbs(ratio)
    local pct = math.abs(ns.SafeNumber(ratio, 0) * 100)
    return string.format("%.0f%%", pct)
end

function ns.Print(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00d4aa[AstralEdge]|r " .. tostring(msg))
    end
end

-- Simple internal callback bus with zero closure bloat
local listeners = {}
function ns.On(eventName, fn)
    if not listeners[eventName] then
        listeners[eventName] = {}
    end
    local list = listeners[eventName]
    list[#list + 1] = fn
end

function ns.Emit(eventName, a, b, c, d, e, f)
    local list = listeners[eventName]
    if not list then
        return
    end
    for i = 1, #list do
        local ok, err = pcall(list[i], a, b, c, d, e, f)
        if not ok and geterrorhandler then
            geterrorhandler()(err)
        end
    end
end
