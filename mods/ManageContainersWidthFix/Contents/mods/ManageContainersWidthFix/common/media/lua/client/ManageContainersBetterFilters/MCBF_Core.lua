-- Manage Containers - Better Filters: category logic.
-- With Extended Categories every player can pick a detail level (Hoarder, Balanced, Lite), and the item categories
-- change with it. Manage Containers stores the category keys the player saw, so a container configured at one level
-- did not match the items (nor showed its categories) for a player at another level.
-- Here containers always store the full-detail (Hoarder) keys, and every player sees and uses them at their level.
-- Extended Categories is only called at runtime (its public modules); nothing of it is copied here.
ManageContainersBetterFilters = ManageContainersBetterFilters or {}
local M = ManageContainersBetterFilters

local NONE = "__NONE__"
local Modes, Core
local built = false
local hoarder = {}   -- full-detail keys
local targets = {}   -- Balanced/Lite key -> list of full-detail keys it groups
local groupOf = {}   -- key at this player's level -> list of full-detail keys shown as that key
local curOf = {}     -- full-detail key -> key at this player's level

local function add(t, k, v)
    local l = t[k]
    if not l then l = {}; t[k] = l end
    for _, x in ipairs(l) do if x == v then return end end
    table.insert(l, v)
end

function M.caec()
    if Modes == nil then
        local ok1, modes = pcall(require, "CAExtendedCategories/Data/CAEC_CategoryModes")
        local ok2, core = pcall(require, "CAExtendedCategories/CAEC_Core")
        if ok1 and type(modes) == "table" and ok2 and type(core) == "table" and core.applyCategoryMode then
            Modes, Core = modes, core
        else
            Modes = false
        end
    end
    return Modes ~= false
end

-- key at this player's level
function M.cur(k)
    if not M.caec() or k == nil then return k end
    local c = curOf[k]
    if c then return c end
    local ok, r = pcall(Core.applyCategoryMode, k)
    c = (ok and type(r) == "string") and r or k
    curOf[k] = c
    return c
end

local function build()
    if built or not M.caec() then return end
    built = true
    for k, e in pairs(Modes) do
        hoarder[k] = true
        local b = e[1]
        local l = e[2] or e[1]
        if b then add(targets, b, k) end
        if l then add(targets, l, k) end
    end
    if type(Core.ItemTweaks) == "table" then
        for _, v in pairs(Core.ItemTweaks) do
            if type(v) == "string" and v ~= NONE then hoarder[v] = true end
        end
    end
    for k in pairs(hoarder) do add(groupOf, M.cur(k), k) end
end

-- every key this player can see in the category list (for categories only set on item instances)
function M.allCurrentKeys()
    build()
    local out = {}
    for k in pairs(groupOf) do table.insert(out, k) end
    return out
end

-- full-detail key of an item (script Item or InventoryItem), nil when Extended Categories does not know it
function M.hoarderOf(item)
    if not M.caec() or not item or type(Core.ItemTweaks) ~= "table" then return nil end
    local name
    if instanceof(item, "InventoryItem") then name = item:getFullType()
    elseif item.getFullName then name = item:getFullName() end
    local v = name and Core.ItemTweaks[name]
    if type(v) == "string" and v ~= NONE then return v end
    return nil
end

-- stored list (any level, old or new) -> set of full-detail keys
function M.toCanon(list)
    local out = {}
    if type(list) ~= "table" then return out end
    build()
    for _, k in ipairs(list) do
        if type(k) == "string" and k ~= "" then
            if not M.caec() or hoarder[k] or not targets[k] then
                out[k] = true
            else
                for _, h in ipairs(targets[k]) do out[h] = true end
            end
        end
    end
    return out
end

-- set of full-detail keys -> list of keys at this player's level
function M.project(set)
    local out, seen = {}, {}
    for k in pairs(set or {}) do
        local c = M.cur(k)
        if not seen[c] then seen[c] = true; table.insert(out, c) end
    end
    return out
end

-- keys selected at this player's level -> set of full-detail keys.
-- A selected key keeps the finer keys it already had (base), so a Lite player does not widen a Hoarder setup.
function M.fromSelection(rows, base)
    local out = {}
    build()
    for _, r in ipairs(rows or {}) do
        local g = M.caec() and groupOf[r] or { r }
        local any = false
        if base then
            for _, h in ipairs(g) do
                if base[h] then out[h] = true; any = true end
            end
        end
        if not any then for _, h in ipairs(g) do out[h] = true end end
    end
    return out
end

function M.setToList(set)
    local out = {}
    for k in pairs(set or {}) do table.insert(out, k) end
    table.sort(out)
    return out
end

function M.sameSet(a, b)
    for k in pairs(a) do if not b[k] then return false end end
    for k in pairs(b) do if not a[k] then return false end end
    return true
end

-- does a container whose full-detail set is H take this item?
function M.itemInSet(H, item)
    local h = M.hoarderOf(item)
    if h then return H[h] == true end
    local cat = item:getDisplayCategory() or (item.getCategory and item:getCategory())
    if cat == nil then return false end
    if H[cat] then return true end
    -- category only set on the instance: compare at this player's level
    for k in pairs(H) do if M.cur(k) == cat then return true end end
    return false
end

function M.label(k)
    local key = "IGUI_ItemCat_" .. tostring(k)
    local t = getText(key)
    if t == key then return tostring(k) end
    return t
end
