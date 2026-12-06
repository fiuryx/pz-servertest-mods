-----------------------------------------------------------------------------------------------
-- Nested Containers B42 - Multi-move Fix
-- Moving several items into (or out of) a bag that sits inside a shelf, crate, trunk or another
-- bag only moved the first one; the rest stopped with "Take it out of the bag first".
--
-- Why: for those bags Nested Containers moves the item on the server and then re-sends the whole
-- bag to the clients. The client gets a new copy of the bag, but the transfer still in progress
-- keeps the old copy, which no longer sits in any container. For the next item Nested Containers
-- can no longer say where that old bag is, so it refuses the move.
--
-- Fix: before every check of a transfer, an old (orphaned) bag container is swapped for the
-- current copy of the same bag (same item ID) in the player's inventory or around them. Nothing
-- else changes: Nested Containers and the server still check and do every move.
-----------------------------------------------------------------------------------------------

require "TimedActions/ISInventoryTransferAction"

local RADIUS = 3

-- True when the container belongs to a bag that is no longer inside anything (an old copy).
local function isOrphan(container)
    if container == nil then return false end
    local bag = container:getContainingItem()
    if bag == nil then return false end
    if bag:getWorldItem() ~= nil then return false end
    local parent = bag:getContainer()
    if parent == nil then return true end
    if not parent:contains(bag) then return true end
    return isOrphan(parent)
end

local function findInContainer(container, id)
    if container == nil then return nil end
    return container:getItemWithIDRecursiv(id)
end

-- The current copy of the item with this ID in the player's inventory, vehicle or around them.
local function findItem(player, id)
    local found = findInContainer(player:getInventory(), id)
    if found then return found end
    local vehicle = player:getVehicle()
    if vehicle then
        for p = 0, vehicle:getPartCount() - 1 do
            local part = vehicle:getPartByIndex(p)
            found = part and findInContainer(part:getItemContainer(), id)
            if found then return found end
        end
    end
    local cell = getCell()
    local px, py, pz = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    for x = px - RADIUS, px + RADIUS do
        for y = py - RADIUS, py + RADIUS do
            local sq = cell:getGridSquare(x, y, pz)
            if sq then
                local wobs = sq:getWorldObjects()
                for i = 0, wobs:size() - 1 do
                    local it = wobs:get(i):getItem()
                    if it then
                        if it:getID() == id then return it end
                        if instanceof(it, "InventoryContainer") then
                            found = findInContainer(it:getInventory(), id)
                            if found then return found end
                        end
                    end
                end
                local objs = sq:getObjects()
                for i = 0, objs:size() - 1 do
                    local obj = objs:get(i)
                    for c = 0, obj:getContainerCount() - 1 do
                        found = findInContainer(obj:getContainerByIndex(c), id)
                        if found then return found end
                    end
                end
                local bodies = sq:getStaticMovingObjects()
                for i = 0, bodies:size() - 1 do
                    local body = bodies:get(i)
                    if instanceof(body, "IsoDeadBody") then
                        found = findInContainer(body:getContainer(), id)
                        if found then return found end
                    end
                end
            end
        end
    end
    return nil
end

-- Returns the current container for an orphaned bag container, or the same container.
local function current(container, player)
    if not isOrphan(container) then return container end
    local bag = container:getContainingItem()
    local live = findItem(player, bag:getID())
    if live and live ~= bag and instanceof(live, "InventoryContainer") then
        return live:getInventory()
    end
    return container
end

local function refresh(action)
    if not isClient() or not action.character then return end
    local ok, err = pcall(function()
        local src = current(action.srcContainer, action.character)
        local dst = current(action.destContainer, action.character)
        if src ~= action.srcContainer or dst ~= action.destContainer then
            action.srcContainer = src
            action.destContainer = dst
            action.ncb42Route = nil -- let Nested Containers work out the route again
            action.ncb42Warned = nil
        end
    end)
    if not ok then print("[NestedContainersMultiMoveFix] " .. tostring(err)) end
end

-- Wrapped when the game starts, so this runs before every other mod's checks on the transfer.
Events.OnGameStart.Add(function()
    local origIsValid = ISInventoryTransferAction.isValid
    function ISInventoryTransferAction:isValid(...)
        refresh(self)
        return origIsValid(self, ...)
    end
    local origPerform = ISInventoryTransferAction.perform
    function ISInventoryTransferAction:perform(...)
        refresh(self)
        return origPerform(self, ...)
    end
end)
