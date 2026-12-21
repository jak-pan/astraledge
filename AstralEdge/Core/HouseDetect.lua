local _, ns = ...

local HouseDetect = {}
ns.HouseDetect = HouseDetect

local HORDE_ZONES = {
    ["orgrimmar"] = true,
    ["thunder bluff"] = true,
    ["undercity"] = true,
}

local ALLIANCE_ZONES = {
    ["stormwind city"] = true,
    ["ironforge"] = true,
    ["darnassus"] = true,
}

local BW_SUBZONES = {
    ["booty bay"] = true,
    ["gadgetzan"] = true,
    ["everlook"] = true,
    ["ratchet"] = true,
}

local BW_NPCS = {
    ["auctioneer o'reely"] = true,
    ["auctioneer beardo"] = true,
    ["auctioneer graves"] = true,
    ["auctioneer kresky"] = true,
    ["auctioneer grizzlin"] = true,
}

local atAH = false
local activeHouse = nil
local overrideHouse = nil
local viewMode = "BEST" -- "A" | "H" | "BW" | "BEST" | nil

function HouseDetect.DetectPhysicalHouse()
    local subzone = GetSubZoneText and string.lower(GetSubZoneText() or "") or ""
    local zone = GetZoneText and string.lower(GetZoneText() or "") or ""
    local npc = UnitName and string.lower(UnitName("npc") or "") or ""

    if HORDE_ZONES[zone] or HORDE_ZONES[subzone] then
        return "H"
    end
    if ALLIANCE_ZONES[zone] or ALLIANCE_ZONES[subzone] then
        return "A"
    end

    if BW_SUBZONES[subzone] or BW_SUBZONES[zone] or BW_NPCS[npc] then
        return "BW"
    end

    local custom = ns.DB and ns.DB.settings and ns.DB.settings.customBWHubs
    if custom then
        if custom[subzone] or custom[zone] then
            return "BW"
        end
    end

    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if faction == "Horde" then
        return "H"
    end
    return "A"
end

function HouseDetect.DetectCurrentHouse()
    return HouseDetect.DetectPhysicalHouse()
end

function HouseDetect.GetPhysicalHouse()
    if atAH and activeHouse then
        return activeHouse
    end
    return HouseDetect.DetectPhysicalHouse()
end

function HouseDetect.GetActiveHouse()
    if overrideHouse then
        return overrideHouse
    end
    if atAH and activeHouse then
        return activeHouse
    end
    return HouseDetect.GetPreferredHouse()
end

function HouseDetect.IsBestMode()
    return viewMode == "BEST"
end

function HouseDetect.GetViewMode()
    if viewMode == "BEST" then
        return "BEST"
    end
    return HouseDetect.GetActiveHouse()
end

function HouseDetect.GetAccessibleHouses()
    local pref = HouseDetect.GetFactionHouse()
    local other = (pref == "H") and "A" or "H"
    if ns.DB and ns.DB.settings and ns.DB.settings.arbMode == "transfer" then
        return { pref, "BW", other }
    end
    return { pref, "BW" }
end

function HouseDetect.GetFactionHouse()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    return (faction == "Horde") and "H" or "A"
end

function HouseDetect.GetBestSellHouse()
    if not (ns.DB and ns.DB.settings and ns.DB.settings.preferFactionSellInBest == false) then
        return HouseDetect.GetFactionHouse()
    end
    return HouseDetect.GetPreferredHouse()
end

function HouseDetect.GetPreferredHouse()
    if atAH and activeHouse then
        return activeHouse
    end
    return HouseDetect.GetFactionHouse()
end

function HouseDetect.IsAtAH()
    return atAH
end

function HouseDetect.SetOverrideHouse(house)
    if house == "BEST" then
        viewMode = "BEST"
        overrideHouse = nil
    elseif house == "A" or house == "H" or house == "BW" then
        viewMode = house
        overrideHouse = house
    else
        viewMode = nil
        overrideHouse = nil
    end
    ns.Emit("HOUSE_CHANGED", HouseDetect.GetViewMode())
end

function HouseDetect.AddCustomBWHub(name)
    if not name or name == "" then
        name = GetSubZoneText and GetSubZoneText() or ""
    end
    local key = string.lower(name)
    if key == "" then
        return nil
    end
    ns.DB.settings.customBWHubs[key] = true
    return key
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        atAH = true
        activeHouse = HouseDetect.DetectPhysicalHouse()
        if viewMode ~= "BEST" and overrideHouse and overrideHouse ~= activeHouse then
            overrideHouse = nil
            viewMode = activeHouse
        end
        ns.Emit("AH_OPENED", activeHouse)
    elseif event == "AUCTION_HOUSE_CLOSED" then
        atAH = false
        activeHouse = nil
        ns.Emit("AH_CLOSED")
    end
end)
