-- Base Computer - counting what the base holds.
-- Loaded squares are read live. What was seen before in squares that are not loaded now comes from the
-- computer's memory (kept on the server), which every scan updates. Nothing is read while the computer
-- is not in use: the scan runs only when its window opens, on Refresh and when its settings change.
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
    local sq = computer and BC.squareOf(computer)
    if profile.zoneMode == "building" then
        local building = sq and sq:getBuilding()
        local def = building and building:getDef()
        if not def then return nil, "UI_BC_NoBuilding" end
        return { { x1 = def:getX(), y1 = def:getY(), x2 = def:getX2() - 1, y2 = def:getY2() - 1,
            z1 = def:getMinLevel(), z2 = def:getMaxLevel(), def = def,
            test = function(x, y, z) return def:containsXYZ(x, y, z) end } }
    elseif profile.zoneMode == "safehouse" then
        local house = sq and SafeHouse and SafeHouse.getSafeHouse(sq)
        if not house then return nil, "UI_BC_NoSafehouse" end
        return { { x1 = house:getX(), y1 = house:getY(), x2 = house:getX2() - 1, y2 = house:getY2() - 1,
            z1 = ALL_MIN_Z, z2 = ALL_MAX_Z, safehouse = true } }
    end
    local boxes = {}
    for _, a in ipairs(profile.areas or {}) do
        boxes[#boxes + 1] = { x1 = a.x1, y1 = a.y1, x2 = a.x2, y2 = a.y2, z1 = a.z1, z2 = a.z2 }
    end
    if #boxes == 0 then return nil, "UI_BC_NoAreas" end
    return boxes
end

-- Near or inside the base: its rectangles grown by `margin` tiles, on any of its floors (walls, yard
-- and roofs count too). Used to let the player walk around the base with the computer's window open.
function Scan.near(boxes, x, y, z, margin)
    margin = margin or 0
    for _, b in ipairs(boxes or {}) do
        if x >= b.x1 - margin and x <= b.x2 + margin and y >= b.y1 - margin and y <= b.y2 + margin
            and z >= b.z1 and z <= b.z2 then return true end
    end
    return false
end

-- Inside the rectangle that holds all the base's areas, grown by `margin` (any floor): walking from one
-- area to another, across the yard or the road between them, still counts as being in the base.
function Scan.withinAll(boxes, x, y, margin)
    local x1, y1, x2, y2
    for _, b in ipairs(boxes or {}) do
        x1 = x1 and math.min(x1, b.x1) or b.x1
        y1 = y1 and math.min(y1, b.y1) or b.y1
        x2 = x2 and math.max(x2, b.x2) or b.x2
        y2 = y2 and math.max(y2, b.y2) or b.y2
    end
    if not x1 then return false end
    margin = margin or 0
    return x >= x1 - margin and x <= x2 + margin and y >= y1 - margin and y <= y2 + margin
end

function Scan.inside(boxes, x, y, z)
    for _, b in ipairs(boxes or {}) do
        if x >= b.x1 and x <= b.x2 and y >= b.y1 and y <= b.y2 and z >= b.z1 and z <= b.z2
            and (not b.test or b.test(x, y, z)) then return true end
    end
    return false
end

-- The squares of a building's rooms (only rooms count; walls, gaps and air are skipped), optionally
-- only the rooms not on floor `skipZ` and only inside a rectangle. visitRoomSquare(square) per loaded
-- square; returns the area of rooms that are not loaded.
local function eachRoomSquare(def, skipZ, rect, visitRoomSquare)
    local missing = 0
    local rooms = try(def.getRooms, def)
    if not rooms then return 0 end
    for r = 0, rooms:size() - 1 do
        local roomDef = rooms:get(r)
        local z = roomDef:getZ()
        local inRect = not rect or (roomDef:getX2() > rect.x1 and roomDef:getX() <= rect.x2
            and roomDef:getY2() > rect.y1 and roomDef:getY() <= rect.y2)
        if z ~= skipZ and inRect then
            local room = roomDef:getIsoRoom()
            local list = room and room:getSquares()
            if list and list:size() > 0 then
                for i = 0, list:size() - 1 do
                    local sq = list:get(i)
                    if not rect or (sq:getX() >= rect.x1 and sq:getX() <= rect.x2 and sq:getY() >= rect.y1 and sq:getY() <= rect.y2) then
                        visitRoomSquare(sq)
                    end
                end
            else
                missing = missing + (roomDef:getArea() or 0)
            end
        end
    end
    return missing
end

-- Calls visit(square) once for every loaded square of the base; returns squares, missing.
-- A building is read room by room; a safehouse is its ground floor plus the rooms of its buildings on
-- other floors; marked areas square by square.
function Scan.eachSquare(boxes, visit)
    local cell, seen = getCell(), {}
    local squares, missing = 0, 0
    local function once(sq)
        local k = sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ()
        if seen[k] then return true end
        seen[k] = true
        squares = squares + 1
        if squares > Scan.MAX_SQUARES then return false end
        visit(sq)
        return true
    end
    local full = false
    for _, b in ipairs(boxes) do
        if b.def then
            missing = missing + eachRoomSquare(b.def, nil, nil, function(sq) if not once(sq) then full = true end end)
            if full then return squares, missing, true end
        elseif b.safehouse then
            local buildings = {}
            local levelMissing = 0
            for x = b.x1, b.x2 do
                for y = b.y1, b.y2 do
                    local sq = cell:getGridSquare(x, y, 0)
                    if sq then
                        if not once(sq) then return squares, missing, true end
                        local building = sq:getBuilding()
                        local def = building and building:getDef()
                        if def then buildings[def] = true end
                    else
                        levelMissing = levelMissing + 1
                    end
                end
            end
            missing = missing + levelMissing
            for def in pairs(buildings) do
                missing = missing + eachRoomSquare(def, 0, b, function(sq) if not once(sq) then full = true end end)
                if full then return squares, missing, true end
            end
        else
            b.floors = {}      -- the floors of the area that really have something (for the window)
            for z = b.z1, b.z2 do
                local levelMissing = 0
                for x = b.x1, b.x2 do
                    for y = b.y1, b.y2 do
                        if not b.test or b.test(x, y, z) then
                            local sq = cell:getGridSquare(x, y, z)
                            if sq then
                                if not b.floors[z] and sq:getFloor() then b.floors[z] = true end
                                if not once(sq) then return squares, missing, true end
                            else
                                levelMissing = levelMissing + 1
                            end
                        end
                    end
                end
                -- floors above / below an area are often empty air: only the area's own floor counts as missing
                if z == b.z1 or b.test then missing = missing + levelMissing end
            end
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
--   entries = { [key] = { key, fullType, name, cat, count, weight, item|nil, places = { [placeId] = place } } },
--   cats    = { [cat] = { cat, name, count, kinds } },
--   containers = { [ckey] = { key, name, x, y, z, mc, items } },   -- world containers loaded right now
--   snapshots  = { [ckey] = snapshot },                             -- what they hold, for the memory
--   total, kinds, squares, missing, truncated, reason, boxes, cached (containers read from memory)
-- }
-- place = { id, label, count, x, y, z, ckey | vehicle | floor | mine, cached, t }

local function newResult()
    return { entries = {}, cats = {}, containers = {}, snapshots = {}, total = 0, squares = 0, missing = 0,
        kinds = 0, cached = 0 }
end

local function worldHours()
    local gt = getGameTime()
    return gt and gt:getWorldAgeHours() or 0
end
Scan.worldHours = worldHours

local function catOf(res, cat)
    local c = res.cats[cat]
    if not c then
        c = { cat = cat, name = Scan.categoryName(cat), count = 0, kinds = 0 }
        res.cats[cat] = c
    end
    return c
end

local function addEntry(res, fullType, name, cat, count, weight, item, place)
    local key = fullType .. "|" .. name
    local e = res.entries[key]
    if not e then
        e = { key = key, fullType = fullType, name = name, cat = cat, count = 0, weight = 0, item = item, places = {} }
        res.entries[key] = e
        res.kinds = res.kinds + 1
        catOf(res, cat).kinds = catOf(res, cat).kinds + 1
    end
    -- the same kind of item can come with another category (Extended Categories sorting one container
    -- and not yet another, or the memory of an older count): it is counted under the first one seen
    cat = e.cat
    if not e.item and item then e.item = item end
    e.count = e.count + count
    e.weight = e.weight + weight
    local p = e.places[place.id]
    if not p then
        p = { id = place.id, label = place.label, count = 0, x = place.x, y = place.y, z = place.z,
            ckey = place.ckey, floor = place.floor, vehicle = place.vehicle, mine = place.mine,
            cached = place.cached, t = place.t }
        e.places[place.id] = p
    end
    p.count = p.count + count
    local c = catOf(res, cat)
    c.count = c.count + count
    res.total = res.total + count
end

-- A number for each kind of item (computed once per kind), so a container's contents can be compared
-- by adding numbers while it is read, instead of building and sorting text afterwards.
local kindHashes = {}
local function kindHash(k)
    local h = kindHashes[k]
    if not h then
        h = 7
        for i = 1, #k do h = (h * 31 + string.byte(k, i)) % 2147483647 end
        kindHashes[k] = h
    end
    return h
end
local HASH_MOD = 2147483647

local function addItem(res, item, place)
    local fullType = try(item.getFullType, item) or "?"
    local name = try(item.getDisplayName, item) or fullType
    local cat = Scan.category(item)
    local w = try(item.getUnequippedWeight, item) or 0
    addEntry(res, fullType, name, cat, 1, w, item, place)
    local snap = place.snap
    if snap then
        local k = fullType .. "|" .. name
        local s = snap.map[k]
        if not s then
            s = { fullType, name, cat, 0, 0 }
            snap.map[k] = s
            snap.i[#snap.i + 1] = s
        end
        s[4] = s[4] + 1
        s[5] = s[5] + w
        snap.h = (snap.h + kindHash(k)) % HASH_MOD
    end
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

-- What one container holds, in the memory's format.
local function newSnap(name, x, y, z)
    return { n = name, x = x, y = y, z = z, t = worldHours(), i = {}, map = {}, h = 0 }
end

local function finishSnap(snap)
    snap.map = nil
    if #snap.i > BC.MAX_CACHE_ITEMS then
        table.sort(snap.i, function(a, b) return a[4] > b[4] end)
        for k = #snap.i, BC.MAX_CACHE_ITEMS + 1, -1 do snap.i[k] = nil end
    end
    return snap
end

function Scan.snapshot(container, name, x, y, z)
    local res = newResult()
    local snap = newSnap(name, x, y, z)
    scanContainer(res, container, { id = "s", label = name, x = x, y = y, z = z, snap = snap }, 0)
    return finishSnap(snap)
end

-- The contents' number of a snapshot (worked out again only for memories saved without it).
local function contentsHash(snap)
    if snap.h then return snap.h end
    local h = 0
    for _, it in ipairs(snap.i or {}) do
        h = (h + kindHash(tostring(it[1]) .. "|" .. tostring(it[2])) * (tonumber(it[4]) or 1)) % HASH_MOD
    end
    snap.h = h
    return h
end

-- Same contents? (the time it was seen does not count)
local function sameContents(a, b)
    -- names are compared as the server keeps them (cut to the longest name it stores)
    local na, nb = string.sub(tostring(a.n or ""), 1, BC.MAX_NAME), string.sub(tostring(b.n or ""), 1, BC.MAX_NAME)
    return na == nb and #(a.i or {}) == #(b.i or {}) and contentsHash(a) == contentsHash(b)
end
Scan.sameContents = sameContents

---------------------------------------------------------------------------------------------------
-- Running it
---------------------------------------------------------------------------------------------------
-- opts: { player, cache = { [ckey] = snapshot } }
function Scan.run(profile, computer, player, cache)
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
            local label = BC.Compat.mcName(obj) or Scan.containerName(cont)
            BC.Compat.categorize(cont)
            res.containers[ckey] = { key = ckey, name = label, x = x, y = y, z = z, mc = mc,
                items = try(cont.getItems, cont) and cont:getItems():size() or 0 }
            local snap = newSnap(label, x, y, z)
            scanContainer(res, cont, { id = ckey, label = label, x = x, y = y, z = z, ckey = ckey, snap = snap }, 0)
            res.snapshots[ckey] = finishSnap(snap)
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
    if opts.playerInv and player then
        local px, py, pz = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
        scanContainer(res, player:getInventory(), { id = "mine", label = getText("UI_BC_MyInventory"),
            x = px, y = py, z = pz, mine = true }, 0)
    end
    res.squares, res.missing, res.truncated = squares, missing, truncated
    Scan.useMemory(res, cache or {})
    return res
end

-- Adds what the memory says about containers that are not loaded,
-- and works out what the memory should learn: res.put = { [ckey] = snapshot }, res.drop = { ckey, ... }.
function Scan.useMemory(res, cache)
    res.put, res.drop = {}, {}
    local cell = getCell()
    local function loaded(snap) return cell:getGridSquare(snap.x, snap.y, snap.z) ~= nil end
    -- live containers: remember them when they changed
    for ckey, snap in pairs(res.snapshots) do
        local old = cache[ckey]
        if not old or not sameContents(old, snap) then res.put[ckey] = snap end
    end
    local known = {}
    for ckey, snap in pairs(cache) do
        if not known[ckey] and not res.containers[ckey] and Scan.inside(res.boxes, snap.x, snap.y, snap.z) then
            if loaded(snap) then
                -- the square is here and the container is not: it was moved, emptied away or skipped
                res.drop[#res.drop + 1] = ckey
            else
                known[ckey] = snap
            end
        end
    end
    for ckey, snap in pairs(known) do
        res.cached = res.cached + 1
        local place = { id = ckey, label = snap.n or "?", x = snap.x, y = snap.y, z = snap.z, ckey = ckey,
            cached = true, t = tonumber(snap.t) or 0 }
        for _, it in ipairs(snap.i or {}) do
            addEntry(res, tostring(it[1]), tostring(it[2]), tostring(it[3] or "Other"), tonumber(it[4]) or 1,
                tonumber(it[5]) or 0, nil, place)
        end
    end
end

-- The icon of an entry (from the item, or from its script when only the memory knows it).
function Scan.icon(e)
    if e.tex == nil then
        local tex = e.item and try(e.item.getTex, e.item)
        if not tex then
            local script = getScriptManager():FindItem(e.fullType)
            tex = script and try(script.getNormalTexture, script)
        end
        e.tex = tex or false
    end
    return e.tex or nil
end

---------------------------------------------------------------------------------------------------
-- Areas
---------------------------------------------------------------------------------------------------
-- Index of the marked area that holds a point (areas mode), or nil.
function Scan.areaAt(profile, x, y, z)
    if not profile or profile.zoneMode ~= "areas" then return nil end
    for i, a in ipairs(profile.areas or {}) do
        if x >= a.x1 and x <= a.x2 and y >= a.y1 and y <= a.y2 and z >= a.z1 and z <= a.z2 then return i end
    end
    return nil
end

-- Names of every marked area that holds a point (areas may overlap), joined; nil if none.
function Scan.areaNames(profile, x, y, z)
    if not profile or profile.zoneMode ~= "areas" then return nil end
    local names = {}
    for i, a in ipairs(profile.areas or {}) do
        if x >= a.x1 and x <= a.x2 and y >= a.y1 and y <= a.y2 and z >= a.z1 and z <= a.z2 then
            names[#names + 1] = Scan.areaName(profile, i)
        end
    end
    if #names == 0 then return nil end
    return table.concat(names, ", ")
end

function Scan.areaName(profile, i)
    local a = profile and profile.areas and profile.areas[i]
    if not a then return nil end
    if a.name and a.name ~= "" then return a.name end
    return getText("UI_BC_AreaN", i)
end

---------------------------------------------------------------------------------------------------
-- Views for the window
---------------------------------------------------------------------------------------------------
-- filter = { search, cat, sortBy, hidden = { [cat] = true }, area = index|nil, profile }
-- Returns a list of views { e, key, fullType, name, cat, count, weight, places = {list}, areas = {set} }.
function Scan.list(res, filter)
    filter = filter or {}
    local out = {}
    local search = filter.search and string.lower(filter.search) or ""
    local hidden = filter.hidden or {}
    for _, e in pairs(res.entries or {}) do
        local catOk
        if filter.cat and filter.cat ~= "" then catOk = (e.cat == filter.cat) else catOk = not hidden[e.cat] end
        if catOk and (search == "" or string.find(string.lower(e.name), search, 1, true)) then
            local v = { e = e, key = e.key, fullType = e.fullType, name = e.name, cat = e.cat, item = e.item,
                count = 0, places = {}, areas = {}, nAreas = 0 }
            for _, p in pairs(e.places) do
                local ai = Scan.areaAt(filter.profile, p.x, p.y, p.z)
                if not filter.area or ai == filter.area then
                    v.places[#v.places + 1] = p
                    v.count = v.count + p.count
                    if ai and not v.areas[ai] then
                        v.areas[ai] = true
                        v.nAreas = v.nAreas + 1
                        v.area = ai
                    end
                end
            end
            if v.count > 0 then
                v.weight = e.count > 0 and e.weight * v.count / e.count or 0
                out[#out + 1] = v
            end
        end
    end
    local sortBy = filter.sortBy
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

-- Totals of a list of views.
function Scan.totals(views)
    local items, kinds = 0, 0
    for _, v in ipairs(views) do
        items = items + v.count
        kinds = kinds + 1
    end
    return items, kinds
end

-- Places of a view, nearest to (x, y, z) first (same floor before other floors).
function Scan.places(view, x, y, z)
    local out = {}
    for _, p in ipairs(view.places or {}) do out[#out + 1] = p end
    local function d(p)
        local dx, dy = p.x - x, p.y - y
        return dx * dx + dy * dy + ((p.z ~= z) and 1000000 or 0)
    end
    table.sort(out, function(a, b)
        local da, db = d(a), d(b)
        if da ~= db then return da < db end
        return a.label < b.label
    end)
    return out
end
