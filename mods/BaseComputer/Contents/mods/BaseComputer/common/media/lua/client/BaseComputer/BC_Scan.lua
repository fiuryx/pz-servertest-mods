-- Base Computer - counting what the base holds.
-- Only loaded squares can be read; squares that are not loaded are counted as "missing" and the window
-- warns about them. The scan runs when the window opens or on Refresh, never in the background.
require "BaseComputer/BC_Shared"
require "BaseComputer/BC_Compat"

local BC = BaseComputer
local Scan = {}
BC.Scan = Scan

Scan.MAX_SQUARES = 60000
Scan.MAX_NEST = 5
local ALL_MIN_Z, ALL_MAX_Z = -3, 8

local function try(fn, ...)
    if not fn then return nil end
    local ok, res = pcall(fn, ...)
    if ok then return res end
    return nil
end
Scan.try = try

---------------------------------------------------------------------------------------------------
-- Which squares belong to the base
---------------------------------------------------------------------------------------------------
-- Returns { boxes = { {x1,y1,x2,y2,z1,z2, test = fn|nil}, ... } } or nil, reasonKey
function Scan.boxes(profile, computer)
    local sq = computer and computer:getSquare()
    if profile.zoneMode == "building" then
        local building = sq and sq:getBuilding()
        local def = building and building:getDef()
        if not def then return nil, "UI_BC_NoBuilding" end
        return { { x1 = def:getX(), y1 = def:getY(), x2 = def:getX2() - 1, y2 = def:getY2() - 1,
            z1 = def:getMinLevel(), z2 = def:getMaxLevel(),
            test = function(x, y, z) return def:containsXYZ(x, y, z) end } }
    elseif profile.zoneMode == "safehouse" then
        local house = sq and SafeHouse and SafeHouse.getSafeHouse(sq)
        if not house then return nil, "UI_BC_NoSafehouse" end
        return { { x1 = house:getX(), y1 = house:getY(), x2 = house:getX2() - 1, y2 = house:getY2() - 1,
            z1 = ALL_MIN_Z, z2 = ALL_MAX_Z } }
    end
    local boxes = {}
    for _, a in ipairs(profile.areas or {}) do
        boxes[#boxes + 1] = { x1 = a.x1, y1 = a.y1, x2 = a.x2, y2 = a.y2, z1 = a.z1, z2 = a.z2 }
    end
    if #boxes == 0 then return nil, "UI_BC_NoAreas" end
    return boxes
end

function Scan.inside(boxes, x, y, z)
    for _, b in ipairs(boxes or {}) do
        if x >= b.x1 and x <= b.x2 and y >= b.y1 and y <= b.y2 and z >= b.z1 and z <= b.z2
            and (not b.test or b.test(x, y, z)) then return true end
    end
    return false
end

-- Calls visit(square) once for every loaded square of the base; returns squares, missing.
function Scan.eachSquare(boxes, visit)
    local cell, seen = getCell(), {}
    local squares, missing = 0, 0
    for _, b in ipairs(boxes) do
        for z = b.z1, b.z2 do
            local levelMissing = 0
            for x = b.x1, b.x2 do
                for y = b.y1, b.y2 do
                    if not b.test or b.test(x, y, z) then
                        local k = x .. "," .. y .. "," .. z
                        if not seen[k] then
                            seen[k] = true
                            squares = squares + 1
                            if squares > Scan.MAX_SQUARES then return squares, missing, true end
                            local sq = cell:getGridSquare(x, y, z)
                            if sq then visit(sq) else levelMissing = levelMissing + 1 end
                        end
                    end
                end
            end
            -- floors above / below an area are often empty air: only the area's own floors count as missing
            if z == b.z1 or b.test then missing = missing + levelMissing end
        end
    end
    return squares, missing, false
end

---------------------------------------------------------------------------------------------------
-- Labels
---------------------------------------------------------------------------------------------------
local catNames = {}
function Scan.categoryName(cat)
    if not catNames[cat] then
        local key = "IGUI_ItemCat_" .. cat
        local tr = getText(key)
        catNames[cat] = (tr and tr ~= key) and tr or cat
    end
    return catNames[cat]
end

function Scan.category(item)
    local cat = try(item.getDisplayCategory, item)
    if not cat or cat == "" then cat = try(item.getCategory, item) end
    if not cat or cat == "" then cat = "Other" end
    return cat
end

function Scan.containerName(container)
    local t = try(container.getType, container) or "container"
    local key = "IGUI_ContainerTitle_" .. t
    local tr = getText(key)
    if tr and tr ~= key then return tr end
    return t
end

local TRASH = { bin = true, dumpster = true, garbagebin = true, trashcan = true, trash = true,
    wheeliebin = true, recyclingbin = true, binbag = true }
function Scan.isTrash(container)
    local t = try(container.getType, container)
    if not t then return false end
    t = string.lower(t)
    return TRASH[t] or string.find(t, "dumpster", 1, true) ~= nil or string.find(t, "trash", 1, true) ~= nil
        or string.find(t, "garbage", 1, true) ~= nil
end

-- A stable name for one container of one square: position, type and which one of that type it is.
function Scan.containerKey(square, container, nth)
    return BC.key(square:getX(), square:getY(), square:getZ()) .. "," .. tostring(container:getType()) .. "," .. tostring(nth)
end

-- Every container of a square, with its key: visit(object, container, key)
function Scan.eachContainer(square, visit)
    local counts = {}
    local objects = square:getObjects()
    for i = 0, objects:size() - 1 do
        local obj = objects:get(i)
        local n = try(obj.getContainerCount, obj) or 0
        for c = 0, n - 1 do
            local cont = try(obj.getContainerByIndex, obj, c)
            if cont then
                local t = tostring(cont:getType())
                counts[t] = (counts[t] or 0) + 1
                visit(obj, cont, Scan.containerKey(square, cont, counts[t]))
            end
        end
    end
end

-- The live container for a key, if loaded.
function Scan.resolve(ckey)
    local x, y, z, ctype, nth = string.match(tostring(ckey), "^(%-?%d+),(%-?%d+),(%-?%d+),(.+),(%d+)$")
    if not x then return nil end
    local sq = getCell():getGridSquare(tonumber(x), tonumber(y), tonumber(z))
    if not sq then return nil end
    local found
    Scan.eachContainer(sq, function(obj, cont, key)
        if not found and key == ckey then found = { object = obj, container = cont, square = sq } end
    end)
    return found
end

---------------------------------------------------------------------------------------------------
-- The scan
---------------------------------------------------------------------------------------------------
-- result = {
--   entries = { [key] = { key, fullType, name, cat, count, weight, item, places = { [placeKey] = place } } },
--   cats    = { [cat] = { cat, name, count, kinds } },
--   containers = { [ckey] = { key, name, x, y, z, items } },     -- every world container of the base
--   total, squares, missing, truncated, reason
-- }
-- place = { label, count, x, y, z, ckey (world container) | vehicleId | floor = true }

local function newResult()
    return { entries = {}, cats = {}, containers = {}, total = 0, squares = 0, missing = 0, kinds = 0 }
end

local function addItem(res, item, place)
    local fullType = try(item.getFullType, item) or "?"
    local name = try(item.getDisplayName, item) or fullType
    local key = fullType .. "|" .. name
    local e = res.entries[key]
    if not e then
        local cat = Scan.category(item)
        e = { key = key, fullType = fullType, name = name, cat = cat, count = 0, weight = 0, item = item, places = {} }
        res.entries[key] = e
        res.kinds = res.kinds + 1
        local c = res.cats[cat]
        if not c then
            c = { cat = cat, name = Scan.categoryName(cat), count = 0, kinds = 0 }
            res.cats[cat] = c
        end
        c.kinds = c.kinds + 1
    end
    e.count = e.count + 1
    e.weight = e.weight + (try(item.getUnequippedWeight, item) or 0)
    local p = e.places[place.id]
    if not p then
        p = { label = place.label, count = 0, x = place.x, y = place.y, z = place.z,
            ckey = place.ckey, floor = place.floor, vehicle = place.vehicle }
        e.places[place.id] = p
    end
    p.count = p.count + 1
    res.cats[e.cat].count = res.cats[e.cat].count + 1
    res.total = res.total + 1
end

local scanContainer
local function scanItem(res, item, place, depth)
    addItem(res, item, place)
    if depth < Scan.MAX_NEST and try(item.IsInventoryContainer, item) then
        local inv = try(item.getInventory, item)
        if inv then scanContainer(res, inv, place, depth + 1) end
    end
end

scanContainer = function(res, container, place, depth)
    local items = try(container.getItems, container)
    if not items then return end
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if item then scanItem(res, item, place, depth) end
    end
end

local function vehicleName(v)
    local script = try(v.getScript, v)
    local model = script and try(script.getCarModelName, script)
    local key = model and ("IGUI_VehicleName" .. model)
    local tr = key and getText(key)
    if tr and tr ~= key then return tr end
    return model or getText("UI_BC_Vehicle")
end

function Scan.run(profile, computer)
    local res = newResult()
    local boxes, reason = Scan.boxes(profile, computer)
    if not boxes then
        res.reason = reason
        return res
    end
    res.boxes = boxes
    local opts = profile.opts or {}
    local vehicles = {}
    local squares, missing, truncated = Scan.eachSquare(boxes, function(sq)
        local x, y, z = sq:getX(), sq:getY(), sq:getZ()
        Scan.eachContainer(sq, function(obj, cont, ckey)
            if opts.skipTrash ~= false and Scan.isTrash(cont) then return end
            local mc = BC.Compat.mcRule(obj, cont)
            local label = (mc and mc.name) or Scan.containerName(cont)
            BC.Compat.categorize(cont)
            res.containers[ckey] = { key = ckey, name = label, x = x, y = y, z = z, mc = mc,
                items = try(cont.getItems, cont) and cont:getItems():size() or 0 }
            scanContainer(res, cont, { id = ckey, label = label, x = x, y = y, z = z, ckey = ckey }, 0)
        end)
        if opts.floor ~= false then
            local wobs = try(sq.getWorldObjects, sq)
            if wobs then
                for i = 0, wobs:size() - 1 do
                    local wo = wobs:get(i)
                    local item = wo and try(wo.getItem, wo)
                    if item then
                        scanItem(res, item, { id = "floor:" .. BC.key(x, y, z), label = getText("UI_BC_Floor"),
                            x = x, y = y, z = z, floor = true }, 0)
                    end
                end
            end
        end
        if opts.vehicles then
            local v = try(sq.getVehicleContainer, sq)
            if v then vehicles[try(v.getId, v) or tostring(v)] = v end
        end
    end)
    for id, v in pairs(vehicles) do
        local vname = vehicleName(v)
        local vx, vy, vz = math.floor(v:getX()), math.floor(v:getY()), math.floor(v:getZ())
        for p = 0, (try(v.getPartCount, v) or 0) - 1 do
            local part = try(v.getPartByIndex, v, p)
            local cont = part and try(part.getItemContainer, part)
            if cont then
                BC.Compat.categorize(cont)
                local ctype = try(cont.getType, cont)
                local plabel = ctype and getText("IGUI_VehiclePart" .. ctype)
                if not plabel or plabel == "IGUI_VehiclePart" .. tostring(ctype) then plabel = ctype or "?" end
                scanContainer(res, cont, { id = "veh:" .. tostring(id) .. ":" .. tostring(p),
                    label = vname .. " (" .. plabel .. ")", x = vx, y = vy, z = vz, vehicle = true }, 0)
            end
        end
    end
    res.squares, res.missing, res.truncated = squares, missing, truncated
    return res
end

-- Entries as a sorted list, filtered by text and category.
function Scan.list(res, search, cat, sortBy)
    local out = {}
    search = search and string.lower(search) or ""
    for _, e in pairs(res.entries or {}) do
        if (not cat or cat == "" or e.cat == cat)
            and (search == "" or string.find(string.lower(e.name), search, 1, true)) then
            out[#out + 1] = e
        end
    end
    if sortBy == "count" then
        table.sort(out, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            return a.name < b.name
        end)
    elseif sortBy == "weight" then
        table.sort(out, function(a, b)
            if a.weight ~= b.weight then return a.weight > b.weight end
            return a.name < b.name
        end)
    else
        table.sort(out, function(a, b) return a.name < b.name end)
    end
    return out
end

-- Places of an entry, nearest to (x, y) first.
function Scan.places(entry, x, y)
    local out = {}
    for _, p in pairs(entry.places or {}) do out[#out + 1] = p end
    table.sort(out, function(a, b)
        local da = (a.x - x) * (a.x - x) + (a.y - y) * (a.y - y)
        local db = (b.x - x) * (b.x - x) + (b.y - y) * (b.y - y)
        if da ~= db then return da < db end
        return a.label < b.label
    end)
    return out
end
