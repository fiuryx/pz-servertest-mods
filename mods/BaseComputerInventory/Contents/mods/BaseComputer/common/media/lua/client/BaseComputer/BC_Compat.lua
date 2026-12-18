-- Base Computer - working together with other mods, all optional:
--  * Extended Categories (CAExtendedCategories): it gives items finer display categories. Most are set on
--    the item scripts, so getDisplayCategory() already returns them; some depend on the item itself and are
--    only set when a container is refreshed, so before counting a container we ask it to categorise that
--    container through its public function (CAEC.categorizeItemContainer). Nothing of it is copied here.
--  * Manage Containers (ManageContainers): it saves, on each piece of furniture, its name and which
--    categories and item types it accepts. The computer uses exactly that data as its storage settings: it
--    reads it, edits it in the same format and sends it the same way (transmitModData), so what is set in
--    one mod shows and can be changed in the other. Without Manage Containers the computer still keeps its
--    storage settings in that format, ready for when it is added.
require "BaseComputer/BC_Shared"

local BC = BaseComputer
local Compat = {}
BC.Compat = Compat

-- Each mod is detected by what it defines, not by its id (ids can be listed with or without a leading "\").

---------------------------------------------------------------------------------------------------
-- Extended Categories
---------------------------------------------------------------------------------------------------
local caec
function Compat.hasExtendedCategories()
    if caec == nil then
        caec = false
        if CAEC_Global ~= nil then
            local ok, mod = pcall(require, "CAExtendedCategories/CAEC")
            if ok and type(mod) == "table" and mod.categorizeItemContainer then caec = mod end
        end
    end
    return caec ~= false
end

function Compat.categorize(container)
    if not Compat.hasExtendedCategories() or not container then return end
    pcall(caec.categorizeItemContainer, container, "BaseComputer")
end

---------------------------------------------------------------------------------------------------
-- Manage Containers
---------------------------------------------------------------------------------------------------
local MC_KEY = "manageContainerData"

function Compat.hasManageContainers()
    return MCContainerDataKey ~= nil or ISConfigureContainerWindow ~= nil
end

local function set(list)
    local out, n = {}, 0
    if list then
        for k, v in pairs(list) do
            if type(k) == "number" and type(v) == "string" then out[v] = true; n = n + 1
            elseif type(k) == "string" and v then out[k] = true; n = n + 1 end
        end
    end
    return out, n
end

-- Its saved settings for one container of an object, or nil.
-- Reads the object's mod data without writing anything to it.
-- The name given to a piece of furniture (Manage Containers keeps one per object), with or without
-- storage settings; nil when it has none.
function Compat.mcName(object)
    if not object or not object.getModData then return nil end
    local data = object:getModData()[(MCContainerDataKey or MC_KEY)]
    local name = type(data) == "table" and data.containerName or nil
    if type(name) ~= "string" or name == "" then return nil end
    return name
end

function Compat.mcRule(object, container)
    if not object then return nil end
    local data = object:getModData()[(MCContainerDataKey or MC_KEY)]
    if type(data) ~= "table" then return nil end
    local ok, idx = pcall(function() return object:getContainerIndex(container) + 1 end)
    if not ok or not idx then return nil end
    local filters = data.containersFilters and data.containersFilters[idx]
    local sel = data.exclusiveSelection and data.exclusiveSelection[idx]
    local cats, nCats = set(filters)
    local include, nInc = set(sel and sel.Include)
    local exclude, nEx = set(sel and sel.Exclude)
    -- a furniture with only "never" exceptions still shows them (it just accepts nothing)
    if nCats == 0 and nInc == 0 and nEx == 0 then return nil end
    local name = data.containerName
    if type(name) ~= "string" or name == "" then name = nil end
    return { cats = cats, include = include, exclude = exclude, name = name, specific = nCats + nInc }
end

function Compat.mcAccepts(rule, item, category)
    local t = item:getFullType()
    if rule.include[t] then return true end
    return rule.cats[category] == true and not rule.exclude[t]
end

local function idxOf(object, container)
    local ok, idx = pcall(function() return object:getContainerIndex(container) + 1 end)
    if ok then return idx end
end

-- Writes the settings of one container of an object, in Manage Containers' format, keeping the other
-- containers of that object (a fridge and its freezer) as they are. rule = { cats = {cat=true},
-- include = {type=true}, exclude = {type=true}, name = string|nil }. A rule with nothing accepted clears it.
function Compat.mcWrite(object, container, rule)
    local idx = object and idxOf(object, container)
    if not idx then return false end
    local md = object:getModData()
    local key = MCContainerDataKey or MC_KEY
    local data = md[key]
    if type(data) ~= "table" then data = {} end
    data.containersFilters = data.containersFilters or {}
    data.exclusiveSelection = data.exclusiveSelection or {}
    local list = {}
    for cat, on in pairs(rule.cats or {}) do if on then list[#list + 1] = cat end end
    table.sort(list)
    local inc, exc = {}, {}
    for t, on in pairs(rule.include or {}) do if on then inc[t] = true end end
    for t, on in pairs(rule.exclude or {}) do if on then exc[t] = true end end
    data.containersFilters[idx] = list
    data.exclusiveSelection[idx] = { Include = inc, Exclude = exc }
    if rule.name ~= nil then data.containerName = rule.name end
    if data.containerName == nil then data.containerName = "" end
    md[key] = data
    object:transmitModData()
    return true
end

-- Opens Manage Containers' own settings window for that piece of furniture.
function Compat.openMcWindow(player, object)
    if not object or not ISConfigureContainerAction then return false end
    local containers = ArrayList.new()
    for i = 0, object:getContainerCount() - 1 do
        local c = object:getContainerByIndex(i)
        if c then containers:add(c) end
    end
    if containers:isEmpty() then return false end
    -- Manage Containers closes its window when the player is more than 10 tiles from the furniture;
    -- opened from the computer the furniture can be anywhere in the base, so that distance is lifted
    -- for this window (and put back the next time the window is opened the usual way).
    if not Compat.mcPerformWrapped and ISConfigureContainerAction.perform then
        Compat.mcPerformWrapped = true
        local original = ISConfigureContainerAction.perform
        ISConfigureContainerAction.perform = function(action, ...)
            local w = ISConfigureContainerWindow and ISConfigureContainerWindow.windows
                and ISConfigureContainerWindow.windows[action.character]
            if w and w.bcRemote and not Compat.mcOpening then
                w.closeWinDistance = w.bcDistance or 10
                w.bcRemote = nil
            end
            return original(action, ...)
        end
    end
    Compat.mcOpening = true
    local ok = pcall(function() ISConfigureContainerAction:new(player, containers):perform() end)
    Compat.mcOpening = false
    local w = ok and ISConfigureContainerWindow and ISConfigureContainerWindow.windows
        and ISConfigureContainerWindow.windows[player]
    if w then
        if not w.bcRemote then w.bcDistance = w.closeWinDistance end
        w.bcRemote = true
        w.closeWinDistance = 100000
    end
    return ok
end
