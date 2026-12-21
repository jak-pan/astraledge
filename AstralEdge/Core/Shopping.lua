local _, ns = ...

local Shopping = {}
ns.Shopping = Shopping

local UNFILTERED_ID = "unfiltered"
local UNFILTERED_NAME = "Unfiltered"

local function trim(s)
    if type(s) ~= "string" then
        return ""
    end
    return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end

local function cleanListName(name)
    if type(name) ~= "string" then
        return ""
    end
    local s = name
    local linkText = string.match(s, "|H[^|]+|h%[(.-)%]|h")
    if linkText and linkText ~= "" then
        s = linkText
    end
    s = string.gsub(s, "|c%x%x%x%x%x%x%x%x", "")
    s = string.gsub(s, "|r", "")
    return trim(s)
end

local function ensureStore()
    local root = (ns.DB and ns.DB.raw) or AstralEdgeDB
    if not root then
        AstralEdgeDB = {}
        root = AstralEdgeDB
    end
    root.shopping = root.shopping or {}
    local store = root.shopping
    store.lists = store.lists or {}
    store.nextId = tonumber(store.nextId) or 1

    local hasUnfiltered = false
    for i = 1, #store.lists do
        local l = store.lists[i]
        if l and l.id == UNFILTERED_ID then
            hasUnfiltered = true
            l.name = l.name or UNFILTERED_NAME
            l.items = l.items or {}
            break
        end
    end
    if not hasUnfiltered then
        table.insert(store.lists, 1, {
            id = UNFILTERED_ID,
            name = UNFILTERED_NAME,
            items = {},
        })
    end

    if not store.activeListId or store.activeListId == "" then
        store.activeListId = UNFILTERED_ID
    end
    local activeOk = false
    for i = 1, #store.lists do
        if store.lists[i] and store.lists[i].id == store.activeListId then
            activeOk = true
            break
        end
    end
    if not activeOk then
        store.activeListId = UNFILTERED_ID
    end
    return store
end

function Shopping.GetLists()
    local store = ensureStore()
    return store.lists
end

function Shopping.GetActiveListId()
    local store = ensureStore()
    return store.activeListId or UNFILTERED_ID
end

function Shopping.SetActiveListId(listId)
    local store = ensureStore()
    for i = 1, #store.lists do
        if store.lists[i] and store.lists[i].id == listId then
            store.activeListId = listId
            return true
        end
    end
    store.activeListId = UNFILTERED_ID
    return false
end

function Shopping.GetList(listId)
    local store = ensureStore()
    local target = listId or store.activeListId or UNFILTERED_ID
    for i = 1, #store.lists do
        if store.lists[i] and store.lists[i].id == target then
            return store.lists[i], i
        end
    end
    return store.lists[1], 1
end

function Shopping.GetListCount(listId)
    local list = Shopping.GetList(listId)
    local n = 0
    if list and list.items then
        for _ in pairs(list.items) do
            n = n + 1
        end
    end
    return n
end

function Shopping.GetOrCreateListByName(name)
    local clean = cleanListName(name)
    if clean == "" then
        return Shopping.GetList(UNFILTERED_ID), false
    end
    local store = ensureStore()
    local low = string.lower(clean)
    for i = 1, #store.lists do
        local l = store.lists[i]
        if l and l.name and string.lower(l.name) == low then
            store.activeListId = l.id
            return l, false
        end
    end
    local created = Shopping.CreateList(clean)
    if created then
        return created, true
    end
    return Shopping.GetList(UNFILTERED_ID), false
end

function Shopping.CreateList(name)
    local clean = trim(name)
    if clean == "" then
        return nil, "List name cannot be empty."
    end
    local store = ensureStore()
    local low = string.lower(clean)
    for i = 1, #store.lists do
        local l = store.lists[i]
        if l and l.name and string.lower(l.name) == low then
            return nil, "A list named '" .. l.name .. "' already exists."
        end
    end
    local id = "list_" .. tostring(store.nextId)
    store.nextId = store.nextId + 1
    local newList = {
        id = id,
        name = clean,
        items = {},
    }
    store.lists[#store.lists + 1] = newList
    store.activeListId = id
    ns.Emit("SHOPPING_UPDATED", id)
    return newList
end

function Shopping.RenameList(listId, newName)
    if not listId or listId == UNFILTERED_ID then
        return false, "Unfiltered cannot be renamed."
    end
    local clean = trim(newName)
    if clean == "" then
        return false, "List name cannot be empty."
    end
    local store = ensureStore()
    local low = string.lower(clean)
    local target = nil
    for i = 1, #store.lists do
        local l = store.lists[i]
        if l then
            if l.id == listId then
                target = l
            elseif l.name and string.lower(l.name) == low then
                return false, "A list named '" .. l.name .. "' already exists."
            end
        end
    end
    if not target then
        return false, "List not found."
    end
    target.name = clean
    ns.Emit("SHOPPING_UPDATED", listId)
    return true
end

function Shopping.DeleteList(listId)
    if not listId or listId == UNFILTERED_ID then
        return false, "Unfiltered cannot be deleted."
    end
    local store = ensureStore()
    for i = 1, #store.lists do
        local l = store.lists[i]
        if l and l.id == listId then
            table.remove(store.lists, i)
            if store.activeListId == listId then
                store.activeListId = UNFILTERED_ID
            end
            ns.Emit("SHOPPING_UPDATED", UNFILTERED_ID)
            return true
        end
    end
    return false, "List not found."
end

local function resolveBestDisplayName(itemID, opts)
    local nm = opts and opts.name
    if type(nm) == "string" and nm ~= "" then
        return nm
    end
    local lnk = opts and opts.link
    if lnk and ns.Compat and ns.Compat.ExtractItemNameFromLink then
        local lnm = ns.Compat.ExtractItemNameFromLink(lnk)
        if lnm and lnm ~= "" then
            return lnm
        end
    end
    if ns.Compat and ns.Compat.GetItemName then
        local cnm = ns.Compat.GetItemName(itemID, lnk)
        if cnm and cnm ~= "" then
            return cnm
        end
    end
    return "Item #" .. tostring(itemID)
end

function Shopping.AddItem(listId, itemID, opts)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 then
        return nil, false
    end
    local list = Shopping.GetList(listId or UNFILTERED_ID)
    if not list then
        return nil, false
    end
    list.items = list.items or {}

    local name = resolveBestDisplayName(itemID, opts)
    local existing = list.items[itemID]
    if existing then
        if (not existing.name or string.find(existing.name, "^Item #")) and name and not string.find(name, "^Item #") then
            existing.name = name
        end
        if opts and opts.link and (not existing.link or existing.link == "") then
            existing.link = opts.link
        end
        if opts and opts.suffix and opts.suffix ~= 0 and (not existing.suffix or existing.suffix == 0) then
            existing.suffix = opts.suffix
        end
        if opts and opts.addQty and opts.addQty > 0 then
            existing.qty = math.max(1, (existing.qty or 1) + math.floor(opts.addQty))
            if not opts.silent then
                ns.Emit("SHOPPING_UPDATED", list.id)
            end
        end
        return existing, true
    end

    local qty = math.max(1, math.floor(tonumber(opts and opts.qty) or 1))
    local maxP = opts and tonumber(opts.maxPrice)
    if maxP and maxP <= 0 then
        maxP = nil
    end
    local entry = {
        id = itemID,
        name = name,
        qty = qty,
        maxPrice = maxP and math.floor(maxP) or nil,
        suffix = (opts and tonumber(opts.suffix)) or 0,
        link = opts and opts.link or nil,
        addedAt = ns.GetNow and ns.GetNow() or time(),
    }
    list.items[itemID] = entry
    if not (opts and opts.silent) then
        ns.Emit("SHOPPING_UPDATED", list.id)
    end
    return entry, false
end

function Shopping.QuickAdd(itemID, opts)
    local entry, existed = Shopping.AddItem(UNFILTERED_ID, itemID, opts)
    if not entry then
        return nil, false
    end
    local disp = entry.link or entry.name or ("Item #" .. tostring(itemID))
    if existed then
        ns.Print("Already in Shopping List (" .. UNFILTERED_NAME .. "): " .. disp)
    else
        ns.Print("Added " .. disp .. " to Shopping List (" .. UNFILTERED_NAME .. ").")
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
            pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end
    end
    return entry, existed
end

function Shopping.GetCraftMatsForItem(itemID, house)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 then
        return nil
    end
    local h = house or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse()) or "H"
    if ns.VendorItems and ns.VendorItems.FindCraftSource then
        local craftSrc = ns.VendorItems.FindCraftSource(itemID, h)
        if craftSrc and craftSrc.matsDetail and #craftSrc.matsDetail > 0 then
            return craftSrc.matsDetail
        end
    end
    if ns.WritsData then
        if ns.WritsData.GetWritByScrollID then
            local w = ns.WritsData.GetWritByScrollID(itemID)
            if w and w.reqItemID and w.reqItemID > 0 then
                local rName = w.shortName or (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(w.reqItemID)) or nil
                return {
                    { itemID = w.reqItemID, name = rName, qty = math.max(1, w.reqQty or 1) },
                }
            end
        end
        if ns.WritsData.GetLearnedCrateByID then
            local cr = ns.WritsData.GetLearnedCrateByID(itemID)
            if cr and cr.bundles and #cr.bundles > 0 then
                for b = 1, #cr.bundles do
                    local opt = cr.bundles[b]
                    local bid = opt and (opt.itemID or (opt.name and ns.Compat and ns.Compat.ResolveItemIDByName and ns.Compat.ResolveItemIDByName(opt.name))) or nil
                    if bid and bid > 0 then
                        local bName = (ns.Compat and ns.Compat.GetItemName and ns.Compat.GetItemName(bid)) or opt.name
                        return {
                            { itemID = bid, name = bName, qty = math.max(1, opt.qty or 1) },
                        }
                    end
                end
            end
        end
    end
    if ns.DemandCatalog and ns.DemandCatalog.ResolveQuestItemGraph then
        local depGraph = ns.DemandCatalog.ResolveQuestItemGraph(itemID, nil, h)
        if depGraph and (depGraph.kind == "CRAFT" or depGraph.kind == "SUBQUEST") and depGraph.nodes and #depGraph.nodes > 0 then
            local mats = {}
            for i = 1, #depGraph.nodes do
                local nd = depGraph.nodes[i]
                if nd and nd.itemID and nd.itemID > 0 then
                    if depGraph.kind ~= "CRAFT" or nd.depth == 1 then
                        mats[#mats + 1] = {
                            itemID = nd.itemID,
                            name = nd.name,
                            qty = math.max(1, nd.qty or 1),
                        }
                    end
                end
            end
            if #mats > 0 then
                return mats
            end
        end
    end
    return nil
end

function Shopping.AddMats(listId, matsList, sourceLabel)
    if type(matsList) ~= "table" or #matsList == 0 then
        return 0, nil
    end
    local list = Shopping.GetList(listId or UNFILTERED_ID)
    if not list then
        return 0, nil
    end
    local addedCount = 0
    for i = 1, #matsList do
        local m = matsList[i]
        if m then
            local mid = tonumber(m.itemID or m.id)
            local resolvedName = m.name
            if (not mid or mid <= 0) and type(m.name) == "string" and m.name ~= "" then
                local rid, rName = Shopping.ResolveItemInput(m.name)
                if rid and rid > 0 then
                    mid = rid
                    resolvedName = resolvedName or rName
                end
            end
            if mid and mid > 0 then
                local q = math.max(1, math.floor(tonumber(m.qty) or 1))
                local entry = Shopping.AddItem(list.id, mid, {
                    name = resolvedName,
                    qty = q,
                    addQty = q,
                    silent = true,
                })
                if entry then
                    addedCount = addedCount + 1
                end
            end
        end
    end
    if addedCount > 0 then
        ns.Emit("SHOPPING_UPDATED", list.id)
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
            pcall(PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end
        local cleanLabel = cleanListName(sourceLabel)
        local listName = list.name or UNFILTERED_NAME
        local sameAsList = (cleanLabel ~= "" and string.lower(cleanLabel) == string.lower(listName))
        ns.Print(string.format(
            "Added %d crafting mat%s%s to Shopping List (%s).",
            addedCount,
            addedCount == 1 and "" or "s",
            (not sameAsList and cleanLabel ~= "") and (" for " .. cleanLabel) or "",
            listName
        ))
    end
    return addedCount, list
end

function Shopping.QuickAddMats(matsList, sourceLabel)
    if type(matsList) ~= "table" or #matsList == 0 then
        return 0, nil
    end
    local cleanLabel = cleanListName(sourceLabel)
    local targetList = (cleanLabel ~= "") and Shopping.GetOrCreateListByName(cleanLabel) or Shopping.GetList(UNFILTERED_ID)
    return Shopping.AddMats(targetList and targetList.id or UNFILTERED_ID, matsList, sourceLabel)
end

function Shopping.RemoveItem(listId, itemID)
    itemID = tonumber(itemID)
    if not itemID then
        return false
    end
    local list = Shopping.GetList(listId)
    if list and list.items and list.items[itemID] then
        list.items[itemID] = nil
        ns.Emit("SHOPPING_UPDATED", list.id)
        return true
    end
    return false
end

function Shopping.MoveItem(fromListId, toListId, itemID)
    itemID = tonumber(itemID)
    if not itemID or not fromListId or not toListId or fromListId == toListId then
        return false
    end
    local srcList = Shopping.GetList(fromListId)
    local dstList = Shopping.GetList(toListId)
    if not srcList or not dstList or srcList.id == dstList.id then
        return false
    end
    local entry = srcList.items and srcList.items[itemID]
    if not entry then
        return false
    end
    dstList.items = dstList.items or {}
    local targetExisting = dstList.items[itemID]
    if targetExisting then
        targetExisting.qty = math.max(targetExisting.qty or 1, entry.qty or 1)
        if not targetExisting.maxPrice and entry.maxPrice then
            targetExisting.maxPrice = entry.maxPrice
        end
        if (not targetExisting.link or targetExisting.link == "") and entry.link then
            targetExisting.link = entry.link
        end
        if (not targetExisting.name or string.find(targetExisting.name, "^Item #")) and entry.name then
            targetExisting.name = entry.name
        end
    else
        dstList.items[itemID] = {
            id = entry.id or itemID,
            name = entry.name,
            qty = entry.qty or 1,
            maxPrice = entry.maxPrice,
            suffix = entry.suffix or 0,
            link = entry.link,
            addedAt = entry.addedAt or (ns.GetNow and ns.GetNow() or time()),
        }
    end
    srcList.items[itemID] = nil
    ns.Emit("SHOPPING_UPDATED", dstList.id)
    return true
end

function Shopping.SetQty(listId, itemID, qty)
    itemID = tonumber(itemID)
    local q = math.floor(tonumber(qty) or 0)
    if not itemID or q <= 0 then
        return false
    end
    local list = Shopping.GetList(listId)
    local entry = list and list.items and list.items[itemID]
    if not entry then
        return false
    end
    entry.qty = math.max(1, q)
    ns.Emit("SHOPPING_UPDATED", list.id)
    return true
end

function Shopping.SetMaxPrice(listId, itemID, copper)
    itemID = tonumber(itemID)
    if not itemID then
        return false
    end
    local list = Shopping.GetList(listId)
    local entry = list and list.items and list.items[itemID]
    if not entry then
        return false
    end
    local val = tonumber(copper)
    if val and val > 0 then
        entry.maxPrice = math.floor(val)
    else
        entry.maxPrice = nil
    end
    ns.Emit("SHOPPING_UPDATED", list.id)
    return true
end

function Shopping.GetItemLists(itemID)
    itemID = tonumber(itemID)
    if not itemID then
        return {}, {}
    end
    local store = ensureStore()
    local names = {}
    local ids = {}
    for i = 1, #store.lists do
        local l = store.lists[i]
        if l and l.items and l.items[itemID] then
            names[#names + 1] = l.name or UNFILTERED_NAME
            ids[#ids + 1] = l.id
        end
    end
    return names, ids
end

function Shopping.IsInAnyList(itemID)
    local _, ids = Shopping.GetItemLists(itemID)
    return #ids > 0
end

function Shopping.ResolveItemInput(text)
    local clean = trim(text)
    if clean == "" then
        return nil, nil, nil
    end
    if ns.Compat and ns.Compat.GetItemIDFromLink then
        local lid = ns.Compat.GetItemIDFromLink(clean)
        if lid and lid > 0 then
            local nm = resolveBestDisplayName(lid, { link = clean })
            local fullLink = string.find(clean, "|Hitem:") and clean or nil
            return lid, nm, fullLink
        end
    end
    local num = tonumber(clean)
    if num and num > 0 then
        local nm = resolveBestDisplayName(num)
        return math.floor(num), nm, nil
    end
    if ns.Compat and ns.Compat.ResolveItemIDByName then
        local rid = ns.Compat.ResolveItemIDByName(clean)
        if rid and rid > 0 then
            return rid, resolveBestDisplayName(rid, { name = clean }), nil
        end
    end
    if ns.VendorItems and ns.VendorItems.GetVendorInfo then
        local vi = ns.VendorItems.GetVendorInfo(string.lower(clean))
        if vi and vi.id and vi.id > 0 then
            return vi.id, vi.name or clean, nil
        end
    end
    if ns.DB and ns.DB.raw and ns.DB.raw.itemNames then
        local low = string.lower(clean)
        for id, nm in pairs(ns.DB.raw.itemNames) do
            if type(nm) == "string" and string.lower(nm) == low then
                return tonumber(id), nm, nil
            end
        end
    end
    return nil, nil, nil
end

local function lookupAHPrice(itemID, suffix, house)
    if not ns.DB then
        return nil
    end
    if suffix and suffix ~= 0 and ns.DB.GetSuffixQuote then
        return ns.DB.GetSuffixQuote(itemID, house, suffix)
    end
    if ns.DB.GetQuote then
        return ns.DB.GetQuote(itemID, house)
    end
    return nil
end

function Shopping.EvaluateList(listId, activeHouse)
    local list = Shopping.GetList(listId)
    local house = activeHouse or (ns.HouseDetect and ns.HouseDetect.GetActiveHouse and ns.HouseDetect.GetActiveHouse()) or "H"
    local viewMode = (ns.HouseDetect and ns.HouseDetect.GetViewMode and ns.HouseDetect.GetViewMode()) or house
    local entries = {}
    local meta = {
        listId = list.id,
        listName = list.name,
        itemCount = 0,
        doneCount = 0,
        totalEst = 0,
        remainEst = 0,
    }
    if not list or not list.items then
        return entries, meta
    end

    for itemID, rawEntry in pairs(list.items) do
        local id = tonumber(rawEntry.id or itemID)
        if id and id > 0 then
            meta.itemCount = meta.itemCount + 1
            local sfx = rawEntry.suffix or 0
            local qty = math.max(1, rawEntry.qty or 1)
            local owned = (ns.Inventory and ns.Inventory.GetTotalOwned) and ns.Inventory.GetTotalOwned(id) or 0
            local need = math.max(0, qty - owned)
            if need == 0 then
                meta.doneCount = meta.doneCount + 1
            end

            local name = resolveBestDisplayName(id, { name = rawEntry.name, link = rawEntry.link })
            if (not rawEntry.name or string.find(rawEntry.name, "^Item #")) and name and not string.find(name, "^Item #") then
                rawEntry.name = name
            end

            local accHouses = (ns.HouseDetect and ns.HouseDetect.GetAccessibleHouses and ns.HouseDetect.GetAccessibleHouses()) or { "H", "BW" }
            local bestAhPrice = nil
            local bestAhHouse = nil
            local bestAhQuote = nil
            if viewMode == "BEST" then
                for _, h in ipairs(accHouses) do
                    local q = lookupAHPrice(id, sfx, h)
                    if q and q.p and q.p > 0 and (not bestAhPrice or q.p < bestAhPrice) then
                        bestAhPrice = q.p
                        bestAhHouse = h
                        bestAhQuote = q
                    end
                end
            else
                local q = lookupAHPrice(id, sfx, house)
                if q and q.p and q.p > 0 then
                    bestAhPrice = q.p
                    bestAhHouse = house
                    bestAhQuote = q
                else
                    for _, h in ipairs(accHouses) do
                        if h ~= house then
                            local q2 = lookupAHPrice(id, sfx, h)
                            if q2 and q2.p and q2.p > 0 and (not bestAhPrice or q2.p < bestAhPrice) then
                                bestAhPrice = q2.p
                                bestAhHouse = h
                                bestAhQuote = q2
                            end
                        end
                    end
                end
            end

            local vInfo = (ns.VendorItems and ns.VendorItems.GetVendorInfo) and ns.VendorItems.GetVendorInfo(nil, id) or nil
            local closestV = (ns.VendorItems and ns.VendorItems.FindClosestVendor) and ns.VendorItems.FindClosestVendor(id) or nil
            local craftSrc = (ns.VendorItems and ns.VendorItems.FindCraftSource) and ns.VendorItems.FindCraftSource(id, house) or nil
            local vendPrice = (vInfo and vInfo.price and vInfo.price > 0) and vInfo.price or nil
            local craftPrice = (craftSrc and craftSrc.craftCost and craftSrc.craftCost > 0) and craftSrc.craftCost or nil

            local bestUnitPrice = nil
            local bestSource = "--"
            if vendPrice and (not bestAhPrice or vendPrice <= bestAhPrice) then
                bestUnitPrice = vendPrice
                bestSource = (vInfo and vInfo.limited) and "Vend*" or "Vend"
            elseif bestAhPrice then
                bestUnitPrice = bestAhPrice
                bestSource = (ns.HOUSE_SHORT and ns.HOUSE_SHORT[bestAhHouse]) or bestAhHouse or "AH"
            end

            local estTotal = bestUnitPrice and (bestUnitPrice * qty) or 0
            local remainTotal = bestUnitPrice and (bestUnitPrice * need) or 0
            meta.totalEst = meta.totalEst + estTotal
            meta.remainEst = meta.remainEst + remainTotal

            local maxP = (rawEntry.maxPrice and rawEntry.maxPrice > 0) and rawEntry.maxPrice or nil
            local underMax = (maxP and bestUnitPrice and bestUnitPrice <= maxP) or false
            local overMax = (maxP and bestUnitPrice and bestUnitPrice > maxP) or false

            entries[#entries + 1] = {
                itemID = id,
                name = name,
                link = rawEntry.link or (bestAhQuote and bestAhQuote.lnk),
                suffix = sfx,
                qty = qty,
                owned = owned,
                need = need,
                maxPrice = maxP,
                bestUnitPrice = bestUnitPrice,
                bestSource = bestSource,
                ahPrice = bestAhPrice,
                ahHouse = bestAhHouse,
                vendPrice = vendPrice,
                vInfo = vInfo,
                closestVendor = closestV,
                craftSrc = craftSrc,
                craftPrice = craftPrice,
                estTotal = estTotal,
                remainTotal = remainTotal,
                underMax = underMax,
                overMax = overMax,
                addedAt = rawEntry.addedAt or 0,
            }
        end
    end

    table.sort(entries, function(a, b)
        local aDone = (a.need == 0)
        local bDone = (b.need == 0)
        if aDone ~= bDone then
            return not aDone
        end
        return string.lower(a.name or "") < string.lower(b.name or "")
    end)

    return entries, meta
end

-- Blizzard Keybindings Integration
BINDING_HEADER_ASTRALEDGE = "AstralEdge"
BINDING_NAME_ASTRALEDGE_SHOPPING_ADD = "Quick-Add Hovered Item to Shopping List"
BINDING_NAME_ASTRALEDGE_SHOPPING_ADD_MATS = "Quick-Add Crafting Mats of Hovered Item/Recipe"

function AstralEdge_QuickAddHoveredToShopping()
    local h = ns.TooltipHover
    local itemID = h and h.itemID
    local link = h and h.link
    local name = h and h.name
    local suffix = (h and h.suffix) or 0
    if (not itemID or itemID <= 0) and GameTooltip and GameTooltip:IsShown() and GameTooltip.GetItem then
        local gName, gLink = GameTooltip:GetItem()
        if gLink then
            itemID = ns.Compat and ns.Compat.GetItemIDFromLink and ns.Compat.GetItemIDFromLink(gLink)
            link = gLink
            name = gName
            if ns.Compat and ns.Compat.GetItemSuffixFromLink then
                suffix = ns.Compat.GetItemSuffixFromLink(gLink) or 0
            end
        end
    end
    if itemID and itemID > 0 then
        if h and h.itemID == itemID and h.canBuy == false then
            ns.Print("Cannot add Soulbound/BoP item to Shopping List.")
            return
        end
        Shopping.QuickAdd(itemID, { name = name, link = link, suffix = suffix })
    else
        ns.Print("Hover over an item (vendor, AH, bags, or AstralEdge) to Quick-Add it to your Shopping List.")
    end
end

function AstralEdge_QuickAddHoveredMatsToShopping()
    local h = ns.TooltipHover
    local mats = h and h.mats
    local label = (h and (h.matsLabel or h.name)) or nil
    if (not mats or #mats == 0) and h and h.itemID and h.itemID > 0 then
        mats = Shopping.GetCraftMatsForItem(h.itemID)
    end
    if mats and #mats > 0 then
        Shopping.QuickAddMats(mats, label)
    else
        ns.Print("No crafting materials found for the hovered item.")
    end
end
