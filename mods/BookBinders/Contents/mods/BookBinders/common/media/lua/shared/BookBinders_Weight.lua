-- Book Binders: paper inside a binder weighs a fifth of its normal weight.
-- The game only applies a bag's WeightReduction while the bag is equipped, never inside a shelf, so the
-- binder changes the weight of the paper itself: every second the server and each client look through the
-- players' inventories and the containers around them, set the paper inside binders to a fifth of its
-- weight and give back the normal weight to paper that has left a binder. The rule gives the same result
-- on the server and on every client, and the weight is saved with the item (custom weight).
require "BookBinders_Accept"

local RADIUS = 3
local INTERVAL = 30 -- ticks

local function apply(item, inBinder)
    local base = BookBinders.baseWeight(item)
    local md = item:getModData()
    if inBinder then
        local target = base * BookBinders.FACTOR
        if math.abs(item:getActualWeight() - target) > 0.0001 then
            item:setActualWeight(target)
            item:setCustomWeight(true)
        end
        md.bbReduced = true
    elseif md.bbReduced then
        item:setActualWeight(base)
        item:setCustomWeight(false)
        md.bbReduced = nil
    end
end

local function processContainer(container, inBinder, depth)
    if not container or depth > 4 then return end
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if item:IsLiterature() then
            apply(item, inBinder and BookBinders.isPaper(item))
        elseif instanceof(item, "InventoryContainer") then
            local isBinder = item:getFullType() == BookBinders.TYPE
            if isBinder and isServer() and BookBinders.checkColor(item) then item:syncItemFields() end
            processContainer(item:getInventory(), isBinder, depth + 1)
        end
    end
end

local function processSquare(sq)
    local wobs = sq:getWorldObjects()
    for i = 0, wobs:size() - 1 do
        local item = wobs:get(i):getItem()
        if item then
            if item:IsLiterature() then
                apply(item, false)
            elseif instanceof(item, "InventoryContainer") then
                local isBinder = item:getFullType() == BookBinders.TYPE
                if isBinder and isServer() and BookBinders.checkColor(item) then item:syncItemFields() end
                processContainer(item:getInventory(), isBinder, 1)
            end
        end
    end
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        local obj = objs:get(i)
        for c = 0, obj:getContainerCount() - 1 do
            processContainer(obj:getContainerByIndex(c), false, 1)
        end
    end
end

local function processPlayer(player)
    if not player then return end
    processContainer(player:getInventory(), false, 0)
    local cell = getCell()
    local px, py, pz = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    for x = px - RADIUS, px + RADIUS do
        for y = py - RADIUS, py + RADIUS do
            local sq = cell:getGridSquare(x, y, pz)
            if sq then processSquare(sq) end
        end
    end
    local vehicle = player:getVehicle()
    if vehicle then
        for p = 0, vehicle:getPartCount() - 1 do
            local part = vehicle:getPartByIndex(p)
            if part and part:getItemContainer() then processContainer(part:getItemContainer(), false, 1) end
        end
    end
end

local ticks = 0
local function onTick()
    ticks = ticks + 1
    if ticks < INTERVAL then return end
    ticks = 0
    local ok, err = pcall(function()
        if isServer() then
            local players = getOnlinePlayers()
            for i = 0, players:size() - 1 do processPlayer(players:get(i)) end
        else
            for n = 0, getNumActivePlayers() - 1 do processPlayer(getSpecificPlayer(n)) end
        end
    end)
    if not ok then print("[BookBinders] weight update error: " .. tostring(err)) end
end

Events.OnTick.Add(onTick)
