-- Rake Feathers & Shovel Dung: right click on the ground with a rake (feathers) or a shovel (dung) and a bag or sack:
-- the character goes around the area by itself and gathers everything into the bag.
require "TimedActions/ISAnimalPenCleanup"
local A = AnimalPenCleanup

local function clickedSquare(worldobjects)
    for _, o in ipairs(worldobjects or {}) do
        local sq = o.getSquare and o:getSquare()
        if sq then return sq end
    end
    return nil
end

local function plan(player, centre, kind)
    -- squares holding something to gather, visited nearest first; each stop also covers its 8 neighbours
    local left = {}
    for _, wo in ipairs((A.areaTargets(centre, kind))) do
        local sq = wo:getSquare()
        if sq then left[sq] = (left[sq] or 0) + 1 end
    end
    local stops = {}
    local px, py = player:getX(), player:getY()
    while true do
        local best, bd
        for sq in pairs(left) do
            local d = (sq:getX() - px) ^ 2 + (sq:getY() - py) ^ 2
            if not bd or d < bd then best, bd = sq, d end
        end
        if not best then break end
        local count = 0
        for sq, n in pairs(left) do
            if math.abs(sq:getX() - best:getX()) <= 1 and math.abs(sq:getY() - best:getY()) <= 1 then
                count = count + n
                left[sq] = nil
            end
        end
        table.insert(stops, { sq = best, count = count })
        px, py = best:getX(), best:getY()
    end
    return stops
end

local function onClean(player, centre, kind)
    local tool = A.findTool(player, kind)
    local bag = A.findBag(player)
    if not tool or not bag then return end
    ISInventoryPaneContextMenu.transferIfNeeded(player, tool)
    if bag:getContainer() ~= player:getInventory() then ISInventoryPaneContextMenu.transferIfNeeded(player, bag) end
    if player:getPrimaryHandItem() ~= tool then
        ISInventoryPaneContextMenu.equipWeapon(tool, true, tool:isTwoHandWeapon(), player:getPlayerNum())
    end
    for _, stop in ipairs(plan(player, centre, kind)) do
        if luautils.walkAdj(player, stop.sq, true) then
            ISTimedActionQueue.add(ISAnimalPenCleanup:new(player, stop.sq, kind, tool, bag, stop.count))
        end
    end
end

-- The base game groups tool actions in a submenu per tool ("Shovel", "Rake"), where "Pick up dung" goes square by
-- square. Our "whole area" option goes in that same submenu, next to it; on the main menu only if there is none.
local SUBMENU = { dung = "ContextMenu_Shovel", feathers = "ContextMenu_Rake" }

local function toolSubMenu(context, kind)
    local title = getText(SUBMENU[kind])
    for _, o in ipairs(context.options or {}) do
        if o and o.name == title and o.subOption then
            local sub = context:getSubMenu(o.subOption)
            if sub then return sub end
        end
    end
    return nil
end

local function addOption(context, player, centre, kind, textKey)
    local tool = A.findTool(player, kind)
    if not tool then return end
    local list, inZone = A.areaTargets(centre, kind)
    local n = #list
    if n == 0 then return end
    context = toolSubMenu(context, kind) or context
    local opt = context:addOption(getText(textKey .. (inZone and "_Zone" or ""), n), player, onClean, centre, kind)
    opt.iconTexture = tool:getTex()
    if not A.findBag(player) then
        opt.notAvailable = true
        local tip = ISWorldObjectContextMenu.addToolTip()
        tip.description = getText("Tooltip_APC_NeedBag")
        opt.toolTip = tip
    end
end

local function fill(playerNum, context, worldobjects, test)
    if test then return end
    local player = getSpecificPlayer(playerNum)
    local centre = clickedSquare(worldobjects)
    if not player or not centre or player:getVehicle() then return end
    addOption(context, player, centre, "feathers", "ContextMenu_APC_Feathers")
    addOption(context, player, centre, "dung", "ContextMenu_APC_Dung")
end

Events.OnFillWorldObjectContextMenu.Add(function(...)
    local ok, err = pcall(fill, ...)
    if not ok then print("[AnimalPenCleanup] " .. tostring(err)) end
end)
