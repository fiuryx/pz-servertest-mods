-- Rechargeable Batteries: charging. Runs on the server (and in single player).
-- Every 10 in-game minutes it looks for chargers lying on the floor or on furniture near each player.
-- A charger remembers when it was last updated, so the time nobody was near is charged when someone
-- comes back (as long as the square has power now). Moving the charger to another square restarts it.
require "RechargeableBatteries"
local RB = RechargeableBatteries

local RADIUS = 20
local MAX_CATCHUP_HOURS = 24 * 30

local function hasPower(sq)
    local ok, r = pcall(function() return sq:haveElectricity() end)
    if ok and r then return true end
    ok, r = pcall(function()
        return getWorld():isHydroPowerOn() and sq:getBuilding() ~= nil
    end)
    return ok and r == true
end

local function syncWorldItem(obj)
    if not isServer() then return end
    pcall(function() obj:transmitCompleteItemToClients() end)
end

local function updateCharger(obj, sq, now)
    local charger = obj:getItem()
    local md = charger:getModData()
    local key = sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ()
    local last = tonumber(md.rbLast)
    md.rbLast = now
    if md.rbSquare ~= key or not last then md.rbSquare = key return end
    local hours = math.min(now - last, MAX_CATCHUP_HOURS)
    if hours <= 0 or not hasPower(sq) then return end
    local inv = charger:getItemContainer()
    if not inv then return end
    local items, changed = inv:getItems(), false
    for i = 0, items:size() - 1 do
        local b = items:get(i)
        if RB.isBattery(b) and RB.chargeFor(b, hours) then
            changed = true
            if isServer() then pcall(sendItemStats, b) end
        end
    end
    if changed then syncWorldItem(obj) end
end

local function scanAround(player, now, seen)
    local cell = getCell()
    local px, py, pz = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    for z = math.max(0, pz - 1), pz + 1 do
        for x = px - RADIUS, px + RADIUS do
            for y = py - RADIUS, py + RADIUS do
                local sq = cell:getGridSquare(x, y, z)
                if sq then
                    local objs = sq:getWorldObjects()
                    for i = 0, objs:size() - 1 do
                        local obj = objs:get(i)
                        local item = obj and obj:getItem()
                        if item and RB.isCharger(item) and not seen[obj] then
                            seen[obj] = true
                            updateCharger(obj, sq, now)
                        end
                    end
                end
            end
        end
    end
end

local function everyTenMinutes()
    if isClient() then return end
    local now = getGameTime():getWorldAgeHours()
    local seen = {}
    if isServer() then
        local players = getOnlinePlayers()
        for i = 0, players:size() - 1 do pcall(scanAround, players:get(i), now, seen) end
    else
        for n = 0, getNumActivePlayers() - 1 do
            local p = getSpecificPlayer(n)
            if p then pcall(scanAround, p, now, seen) end
        end
    end
end

Events.EveryTenMinutes.Add(everyTenMinutes)
