-- AutoCook: a pot (or any base item) that needs water for its recipe (soup, stew...) is filled first at the
-- nearest water source within the radius: sink, rain barrel, well, river... The character takes the pot if it is
-- in a container, walks to the water, fills it and AutoCook goes on.
require "CookAndSortRange/CookAndSortRange_Core"
local R = CookAndSortRange

local function call(obj, name, ...)
    local f = obj and obj[name]
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, obj, ...)
    if ok then return v end
    return nil
end

local function isWater(fluid)
    return fluid ~= nil and (fluid == Fluid.Water or fluid == Fluid.TaintedWater)
end

-- the base item can take water: it has a fluid container that is empty or holds water only
local function baseFluid(baseItem)
    local fc = call(baseItem, "getFluidContainer")
    if not fc then return nil end
    if call(fc, "isEmpty") then return fc end
    if call(fc, "isMixture") then return nil end
    if isWater(call(fc, "getPrimaryFluid")) then return fc end
    return nil
end

-- the recipe needs water that the base item does not have yet (before the first ingredient)
function R.needsWater(recipe, baseItem)
    if not recipe or not baseItem then return false end
    if call(baseItem, "haveExtraItems") then return false end
    local minWater = call(recipe, "getMinimumWater") or 0
    if minWater <= 0 then return false end
    if call(recipe, "hasMinimumWater", baseItem) then return false end
    return baseFluid(baseItem) ~= nil
end

-- a world object that gives water (not another fluid) and has enough for `need` litres
local function waterAmount(obj)
    if instanceof(obj, "IsoWorldInventoryObject") or instanceof(obj, "IsoDeadBody") or instanceof(obj, "IsoMovingObject") then return nil end
    if not call(obj, "hasFluid") then return nil end
    local amount = call(obj, "getFluidAmount") or 0
    if amount <= 0 then return nil end
    local fc = call(obj, "getFluidContainer")
    if fc then -- rain barrel, collector, barrel...: water only, never petrol or anything else
        if call(fc, "isMixture") or not isWater(call(fc, "getPrimaryFluid")) then return nil end
    end
    return amount
end

-- nearest water source within the radius, same floor. Clean water and anything that is not a toilet first.
function R.findWater(player, need)
    local sq0 = player and player:getCurrentSquare()
    if not sq0 then return nil end
    local cell = getCell()
    local px, py, pz = sq0:getX(), sq0:getY(), sq0:getZ()
    local r = R.radius()
    local best, bestScore
    for x = px - r, px + r do
        for y = py - r, py + r do
            local sq = cell:getGridSquare(x, y, pz)
            if sq then
                local objs = sq:getObjects()
                for i = 0, objs:size() - 1 do
                    local obj = objs:get(i)
                    local amount = waterAmount(obj)
                    if amount and amount >= need then
                        local dx, dy = x - px, y - py
                        local score = math.sqrt(dx * dx + dy * dy)
                        if call(obj, "isTaintedWater") then score = score + 6 end
                        local props = call(obj, "getProperties")
                        if props and call(props, "get", "CustomName") == "Toilet" then score = score + 12 end
                        if not bestScore or score < bestScore then best, bestScore = obj, score end
                    end
                end
            end
        end
    end
    return best
end

local function freeLitres(fc)
    local cap = call(fc, "getCapacity") or 0
    local amount = call(fc, "getAmount") or 0
    return math.max(0, cap - amount)
end

-- walks next to the water source when the character gets to this point of the queue (it may be fetching the
-- pot from a container first), without clearing the actions already queued
require "TimedActions/ISBaseTimedAction"
CSRGoToWater = ISBaseTimedAction:derive("CSRGoToWater")
function CSRGoToWater:isValid() return true end
function CSRGoToWater:update() end
function CSRGoToWater:start() end
function CSRGoToWater:stop() ISBaseTimedAction.stop(self) end
function CSRGoToWater:perform()
    local player, obj = self.character, self.source
    pcall(function()
        local sq = obj and obj:getSquare()
        if not sq or not player:getCurrentSquare() then return end
        local target = luautils.getCorrectSquareForWall(player, sq)
        local dx = math.abs(target:getX() + 0.5 - player:getX())
        local dy = math.abs(target:getY() + 0.5 - player:getY())
        if dx <= 1.6 and dy <= 1.6 and player:getSquare():canReachTo(target) then return end
        local action = ISPathFindAction:pathAdjacentToMultiTileObject(player, obj, true)
        if action then ISTimedActionQueue.addAfter(self, action) end
    end)
    ISBaseTimedAction.perform(self)
end
function CSRGoToWater:new(character, source)
    local o = ISBaseTimedAction.new(self, character)
    o.source = source
    o.maxTime = 1
    o.stopOnWalk, o.stopOnRun = false, false
    return o
end

local function say(player, text)
    if HaloTextHelper and HaloTextHelper.addText then
        HaloTextHelper.addText(player, text, "", HaloTextHelper.getColorWhite())
    else
        player:setHaloNote(text, 255, 255, 255, 300)
    end
end

-- Queues: take the pot (if it is in a container), walk to the water, fill it, then AutoCook again.
-- Returns true if it queued the filling (AutoCook goes on afterwards by itself).
function R.queueFillWater(ac)
    local player, baseItem, recipe = ac.playerObj, ac.baseItem, ac.recipe
    if not R.needsWater(recipe, baseItem) then return false end
    ac.csrWaterTried = true -- only once per AutoCook: if it still lacks water, AutoCook stops as before
    local fc = baseFluid(baseItem)
    -- a little less than the free room: the source only has to be able to fill it enough
    local need = math.max(0.1, freeLitres(fc) * 0.9 - 0.05)
    local source = R.findWater(player, need)
    if not source then
        say(player, getText("IGUI_CSR_NoWater"))
        return false
    end
    local from = baseItem:getContainer()
    if from and not from:isInCharacterInventory(player) then
        R.walkTo(player, from)
    end
    ISInventoryPaneContextMenu.transferIfNeeded(player, baseItem)
    ISTimedActionQueue.add(CSRGoToWater:new(player, source))
    ISTimedActionQueue.add(ISTakeWaterAction:new(player, baseItem, source, call(source, "isTaintedWater")))
    ISTimedActionQueue.add(ISContinue:new(ac, player, 1))
    say(player, getText("IGUI_CSR_FillingWater"))
    return true
end

-- menu: the AutoCook option of a recipe that needs water is enabled when there is water within the radius
function R.waterTooltip(player, recipe, baseItem)
    if not R.needsWater(recipe, baseItem) then return nil end
    local fc = baseFluid(baseItem)
    local source = R.findWater(player, math.max(0.1, freeLitres(fc) * 0.9 - 0.05))
    if not source then return false end
    local name = call(source, "getFluidUiName") or call(source, "getName") or ""
    return getText("IGUI_CSR_FillWaterTooltip", name)
end
