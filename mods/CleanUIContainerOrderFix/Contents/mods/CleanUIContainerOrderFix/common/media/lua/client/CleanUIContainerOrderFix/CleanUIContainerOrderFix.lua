-- CleanUI - Container Order Fix (B42)
-- CleanUI saves the position you drag each bag to in the bag itself (item mod data) and asks the server to save it
-- there too. On a dedicated server that copy is not kept, so after leaving and joining again the bags go back to the
-- game's order. The position of the main inventory, saved in the player's own mod data, was kept.
-- This mod also saves the position of the containers you carry in the player's mod data (by item id, and by item
-- type as a fallback), which the server keeps, and reads it from there first.

local ok, Service = pcall(require, "CleanUI/ContainerOrder/CleanUI_ContainerOrderService")
if not ok or type(Service) ~= "table" or not Service.getPriorityState or not Service.setPriority then
    print("[CleanUIContainerOrderFix] CleanUI container order service not found")
    return
end
if Service.cuiOrderFixPatched then return end
Service.cuiOrderFixPatched = true

local KEY = "CleanUIContainerOrderFix"
local dirty = {}

local function carriedItem(page, container)
    if not page or not container then return nil, nil end
    local player = getSpecificPlayer(page.player or 0)
    if not player or container == player:getInventory() then return nil, player end
    local item = container.getContainingItem and container:getContainingItem() or nil
    if not item or not instanceof(item, "InventoryItem") then return nil, player end
    local holder = item:getContainer()
    if not holder or not holder:isInCharacterInventory(player) then return nil, player end
    return item, player
end

local function store(player, create)
    local md = player:getModData()
    local t = md[KEY]
    if type(t) ~= "table" then
        if not create then return nil end
        t = {}
        md[KEY] = t
    end
    if type(t.ids) ~= "table" then t.ids = {} end
    if type(t.types) ~= "table" then t.types = {} end
    return t
end

local function saved(item, player)
    local t = store(player, false)
    if not t then return nil end
    local e = t.ids[tostring(item:getID())]
    if type(e) ~= "table" then e = t.types[item:getFullType()] end
    if type(e) == "table" and tonumber(e.p) then return e end
    return nil
end

local origGetState = Service.getPriorityState
Service.getPriorityState = function(page, container, defaultPriority)
    local item, player = carriedItem(page, container)
    if item then
        local e = saved(item, player)
        if e then
            local _, _, _, descriptor = origGetState(page, container, defaultPriority)
            return tonumber(e.p), e.m == true, true, descriptor
        end
    end
    return origGetState(page, container, defaultPriority)
end

local origSet = Service.setPriority
Service.setPriority = function(page, container, priority, manual)
    local changed, descriptor = origSet(page, container, priority, manual)
    local item, player = carriedItem(page, container)
    local p = tonumber(priority)
    if item and p then
        local t = store(player, true)
        local e = { p = p, m = manual == true }
        local old = t.ids[tostring(item:getID())]
        t.ids[tostring(item:getID())] = e
        t.types[item:getFullType()] = e
        if type(old) ~= "table" or old.p ~= e.p or (old.m == true) ~= e.m then
            dirty[player] = true
            changed = true
        end
    end
    return changed, descriptor
end

-- Send the player's mod data once, after CleanUI has finished saving a reorder.
Events.OnTick.Add(function()
    for player in pairs(dirty) do
        dirty[player] = nil
        if player and player.transmitModData and isClient() then pcall(player.transmitModData, player) end
    end
end)
