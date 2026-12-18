-- Manage Containers - Better Filters: reading and writing container setups, nearby containers, summaries.
require "ManageContainersBetterFilters/MCBF_Core"
local M = ManageContainersBetterFilters

local function key() return MCContainerDataKey or "manageContainers" end

-- the item containers of a world object, as Manage Containers lists them (fridge + freezer...)
function M.objContainers(obj)
    local list = ArrayList.new()
    local first = obj and obj:getContainer()
    if not first then return list end
    list:add(first)
    local i = 1
    while true do
        local c = obj:getContainerByIndex(i)
        if c == nil then break end
        list:add(c)
        i = i + 1
    end
    return list
end

function M.objData(obj)
    local md = obj and obj:hasModData() and obj:getModData()
    return md and md[key()] or nil
end

-- setup of one container of an object: { filters = list (full detail), include = set, exclude = set }
function M.readConfig(obj, idx)
    local d = M.objData(obj)
    local cfg = { filters = {}, include = {}, exclude = {} }
    if not d then return cfg end
    local f = d.containersFilters and d.containersFilters[idx]
    cfg.filters = M.setToList(M.toCanon(f))
    local sel = d.exclusiveSelection and d.exclusiveSelection[idx]
    if sel then
        for k in pairs(sel.Include or {}) do cfg.include[k] = true end
        for k in pairs(sel.Exclude or {}) do cfg.exclude[k] = true end
    end
    return cfg
end

-- the game's Lua has no "next" function: this tells whether a table has any key
local function hasAny(t)
    for _ in pairs(t or {}) do return true end
    return false
end
M.hasAny = hasAny

local function count(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end
M.count = count

function M.isEmptyConfig(cfg)
    return #cfg.filters == 0 and not hasAny(cfg.include) and not hasAny(cfg.exclude)
end

function M.isConfigured(obj)
    local d = M.objData(obj)
    if not d then return false end
    for _, f in pairs(d.containersFilters or {}) do if type(f) == "table" and #f > 0 then return true end end
    for _, s in pairs(d.exclusiveSelection or {}) do
        if type(s) == "table" and (hasAny(s.Include) or hasAny(s.Exclude)) then return true end
    end
    return false
end

local function copySet(t)
    local o = {}
    for k in pairs(t or {}) do o[k] = true end
    return o
end

-- writes one container's setup, keeping the object's name and its other containers
function M.writeConfig(obj, idx, cfg)
    local md = obj:getModData()
    local d = md[key()]
    if not d then d = {}; md[key()] = d end
    d.containerName = d.containerName or ""
    d.containersFilters = d.containersFilters or {}
    d.exclusiveSelection = d.exclusiveSelection or {}
    local list = {}
    for _, k in ipairs(cfg.filters or {}) do table.insert(list, k) end
    d.containersFilters[idx] = list
    d.exclusiveSelection[idx] = { Include = copySet(cfg.include), Exclude = copySet(cfg.exclude) }
end

function M.transmit(obj)
    if obj and obj.transmitModData then obj:transmitModData() end
end

function M.containerTitle(inv)
    if not inv then return "?" end
    local t = inv:getType()
    return getTextOrNull("IGUI_ContainerTitle_" .. tostring(t)) or tostring(t)
end

-- name shown for an object: the name given in Manage Containers, else its container type
function M.objName(obj)
    local d = M.objData(obj)
    if d and type(d.containerName) == "string" and d.containerName ~= "" then return d.containerName end
    return M.containerTitle(obj and obj:getContainer())
end

function M.spriteName(obj)
    local s = obj and obj:getSprite()
    return s and s:getName() or nil
end

-- world objects with containers near the player: the radius of Manage Containers - Range when it is active,
-- else the containers of the loot window. List of { obj, dist }, nearest first, one entry per object.
function M.nearbyObjects(player)
    local out, seen = {}, {}
    local R = ManageContainersRange
    if R and R.nearbyContainers and (not R.enabled or R.enabled("Enabled")) then
        for _, c in ipairs(R.nearbyContainers(player, false)) do
            if c.obj and not seen[c.obj] then
                seen[c.obj] = true
                table.insert(out, { obj = c.obj, dist = c.dist })
            end
        end
        return out
    end
    local loot = getPlayerLoot(player:getPlayerNum())
    for _, b in ipairs((loot and loot.backpacks) or {}) do
        local inv = b.inventory
        local obj = inv and inv:getType() ~= "floor" and inv:getParent()
        if obj and instanceof(obj, "IsoObject") and not seen[obj] then
            seen[obj] = true
            table.insert(out, { obj = obj, dist = player:DistTo(obj:getX(), obj:getY()) })
        end
    end
    table.sort(out, function(a, b) return a.dist < b.dist end)
    return out
end

-- one line per container of the object with a setup ("Fridge: 4 categories, 1 incl., 0 excl.")
function M.summaryLines(obj, maxCats)
    local lines = {}
    local list = M.objContainers(obj)
    for i = 0, list:size() - 1 do
        local cfg = M.readConfig(obj, i + 1)
        if not M.isEmptyConfig(cfg) then
            local labels = {}
            for _, k in ipairs(M.project(M.toCanon(cfg.filters))) do table.insert(labels, M.label(k)) end
            table.sort(labels)
            local head = (list:size() > 1 and (M.containerTitle(list:get(i)) .. ": ") or "")
                .. getText("IGUI_MCBF_Summary", #labels, count(cfg.include), count(cfg.exclude))
            table.insert(lines, head)
            if maxCats and maxCats > 0 and #labels > 0 then
                local shown = {}
                for n = 1, math.min(#labels, maxCats) do table.insert(shown, labels[n]) end
                local t = table.concat(shown, ", ")
                if #labels > maxCats then t = t .. ", " .. getText("IGUI_MCBF_More", #labels - maxCats) end
                table.insert(lines, t)
            end
        end
    end
    return lines
end
