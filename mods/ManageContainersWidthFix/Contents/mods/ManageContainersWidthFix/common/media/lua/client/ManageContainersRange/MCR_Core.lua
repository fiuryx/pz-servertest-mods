-- Manage Containers - Plus (B42): range part (was the mod Manage Containers - Range). Shared helpers.
ManageContainersRange = ManageContainersRange or {}
local R = ManageContainersRange

local function sv()
    return SandboxVars and SandboxVars.ManageContainersRange or {}
end

function R.radius()
    local r = tonumber(sv().Radius) or 8
    if r < 1 then r = 1 elseif r > 20 then r = 20 end
    return math.floor(r)
end

function R.enabled(which)
    local v = sv()[which]
    return v ~= false
end

-- Makes sure the client has the contents of a container it has never opened.
function R.checkExplored(inv, player)
    if inv:isExplored() then return end
    if isClient() then
        inv:requestServerItemsForContainer()
    else
        ItemPicker.fillContainer(inv, player)
    end
    inv:setExplored(true)
end

-- World containers (furniture, appliances...) within the radius, on the player's floor,
-- nearest first. Returns a Lua list of { inv = ItemContainer, obj = IsoObject, dist = number }.
function R.nearbyContainers(player, explore)
    local out = {}
    local sq0 = player and player:getCurrentSquare()
    if not sq0 then return out end
    local cell = getCell()
    local px, py, pz = sq0:getX(), sq0:getY(), sq0:getZ()
    local r = R.radius()
    for x = px - r, px + r do
        for y = py - r, py + r do
            local sq = cell:getGridSquare(x, y, pz)
            if sq then
                local objs = sq:getObjects()
                for i = 0, objs:size() - 1 do
                    local obj = objs:get(i)
                    local n = obj:getContainerCount()
                    if n and n > 0 and not (instanceof(obj, "IsoThumpable") and obj:isLockedToCharacter(player)) then
                        for c = 0, n - 1 do
                            local inv = obj:getContainerByIndex(c)
                            if inv then
                                if explore then R.checkExplored(inv, player) end
                                local dx, dy = x - px, y - py
                                table.insert(out, { inv = inv, obj = obj, dist = math.sqrt(dx * dx + dy * dy) })
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.dist < b.dist end)
    return out
end

-- Containers the player reaches without walking (inventory, bags, adjacent loot).
-- getFn: the unwrapped getContainers (AutoCook swaps it while choosing ingredients)
function R.reachable(player, getFn)
    local set = {}
    local list = (getFn or R.origGetContainers or ISInventoryPaneContextMenu.getContainers)(player)
    if list then
        for i = 0, list:size() - 1 do set[list:get(i)] = true end
    end
    return set, list
end

-- Walking to a container is decided when the character gets to that point of the queue, not when
-- the actions are queued (by then it may already be in reach). luautils.walkToContainer can't be
-- used: it clears the whole action queue before walking, which wiped the transfers queued for the
-- previous containers (the character stopped after each one).
require "TimedActions/ISBaseTimedAction"
MCRGoToContainer = ISBaseTimedAction:derive("MCRGoToContainer")
function MCRGoToContainer:isValid() return true end
function MCRGoToContainer:update() end
function MCRGoToContainer:start() end
function MCRGoToContainer:stop() ISBaseTimedAction.stop(self) end
function MCRGoToContainer:perform()
    local player, inv = self.character, self.inv
    pcall(function()
        local parent = inv and inv:getParent()
        local sq = parent and parent.getSquare and parent:getSquare()
        local here = player:getCurrentSquare()
        if not sq or not here or inv:isInCharacterInventory(player) then return end
        if sq:DistToProper(here) < 2 then return end
        local adjacent = AdjacentFreeTileFinder.Find(sq, player)
        if not adjacent or adjacent == here then return end
        local walk = ISWalkToTimedAction:new(player, adjacent)
        walk.allowedWhileDraggingCorpses = true
        ISTimedActionQueue.addAfter(self, walk)
    end)
    ISBaseTimedAction.perform(self)
end
function MCRGoToContainer:new(character, inv)
    local o = ISBaseTimedAction.new(self, character)
    o.inv = inv
    o.maxTime = 1
    o.stopOnWalk, o.stopOnRun = false, false
    o.allowedWhileDraggingCorpses = true
    return o
end

-- Queues a "go to this container if it is out of reach" step. Returns false if it can't be reached.
function R.walkTo(player, inv)
    if not inv or inv:isInCharacterInventory(player) then return true end
    local parent = inv:getParent()
    if not parent or not parent.getSquare or not parent:getSquare() then return true end
    if instanceof(parent, "BaseVehicle") then return luautils.walkToContainer(inv, player:getPlayerNum()) end
    ISTimedActionQueue.add(MCRGoToContainer:new(player, inv))
    return true
end
