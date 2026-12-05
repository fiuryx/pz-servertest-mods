-- Real Coolers: cold pack charge and cooler mode. Only the server (or singleplayer) changes anything here;
-- the clients only read what the server sends.
require "RealCoolers"
require "SunCS_Shared"
local RC = RealCoolers

RC.pending = RC.pending or {}         -- id -> charge, sent to the clients every minute
RC.pendingCoolers = RC.pendingCoolers or {}
RC.pendingCount = RC.pendingCount or 0

local function mark(item, charge)
    local id = item:getID()
    if RC.pending[id] == nil then RC.pendingCount = RC.pendingCount + 1 end
    RC.pending[id] = math.floor(charge * 10 + 0.5) / 10
end

----------------------------------------------------------------------------- where a pack is
local function hasPower(container)
    local ok, r = pcall(function() return container:isPowered() end)
    if ok and r ~= nil then return r == true end
    local p = container:getParent()
    local sq = p and p:getSquare()
    return sq ~= nil and sq:haveElectricity()
end

-- "freezer", "fridge", "cooler" (directly in a cooler) or "ambient"
function RC.locationOf(pack)
    local c = pack:getContainer()
    if not c then return "ambient" end
    local holder = c:getContainingItem()
    if holder and RC.isCooler(holder) then return "cooler", holder end
    local t = string.lower(tostring(c:getType() or ""))
    if t:find("freezer", 1, true) and hasPower(c) then return "freezer" end
    if t:find("fridge", 1, true) and hasPower(c) then return "fridge" end
    return "ambient"
end

----------------------------------------------------------------------------- charge over time
local function stepCharge(charge, loc, dt)
    if dt <= 0 then return charge end
    if loc == "freezer" then
        return math.min(100, charge + 100 / RC.opt("FreezeHours", 6.0) * dt)
    elseif loc == "fridge" then
        local rate = 100 / RC.opt("FreezeHours", 6.0) * dt
        if charge < 50 then return math.min(50, charge + rate) end
        return math.max(50, charge - rate * 0.5)
    elseif loc == "cooler" then
        return math.max(0, charge - 100 / RC.opt("CoolerHours", 12.0) * RC.tempFactor() * dt)
    end
    return math.max(0, charge - 100 / RC.opt("AmbientHours", 2.0) * RC.tempFactor() * dt)
end

-- Brings one pack up to now, as if it had stayed where it was last seen, then records where it is now.
function RC.updatePack(pack, loc, now)
    local md = pack:getModData()
    local charge = tonumber(md.rcCold) or 0
    local t = tonumber(md.rcT)
    if t then charge = stepCharge(charge, md.rcLoc or loc, now - t) end
    if md.rcCold ~= charge or md.rcLoc ~= loc or t == nil then mark(pack, charge) end
    md.rcCold, md.rcT, md.rcLoc = charge, now, loc
    return charge
end

----------------------------------------------------------------------------- car adapter
local function vehicleOf(cooler)
    local c = cooler:getContainer()
    local ok, part = pcall(function() return c and c:getVehiclePart() end)
    if ok and part then return part:getVehicle() end
    return nil
end

local function batteryPart(vehicle)
    local ok, part = pcall(function() return vehicle:getPartById("Battery") end)
    if ok and part and part:getInventoryItem() then return part end
    return nil
end

-- true when the adapter can run the cooler now; with the engine off it takes power from the battery
local function adapterPowered(cooler, dt)
    if not RC.hasAdapter(cooler) then return false end
    local vehicle = vehicleOf(cooler)
    if not vehicle then return false end
    if vehicle:isEngineRunning() then return true end
    if RC.opt("AdapterNeedsEngine", false) == true then return false end
    local part = batteryPart(vehicle)
    if not part then return false end
    local bat = part:getInventoryItem()
    local ok, charge = pcall(function() return bat:getCurrentUsesFloat() end)
    if not ok or not charge or charge <= 0.05 then return false end
    local drain = RC.opt("AdapterDrain", 2.0) / 100 * dt
    if drain > 0 then
        pcall(function()
            bat:setUsedDelta(math.max(0, charge - drain))
            vehicle:transmitPartUsedDelta(part)
        end)
    end
    return true
end

----------------------------------------------------------------------------- a cooler
-- Updates the packs of a cooler and returns Sunshi's mode for it: "none", "cooling" or "freezing".
function RC.processCooler(container, foodCount)
    local cooler = container:getContainingItem()
    if not cooler then return nil end
    local now = RC.now()
    local cmd = cooler:getModData()
    local last = tonumber(cmd.rcT) or now
    local dt = math.max(0, now - last)
    cmd.rcT = now

    local packs = {}
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if RC.isPack(it) then table.insert(packs, it) end
    end

    local powered = adapterPowered(cooler, dt)

    -- packs that just came in catch up with where they were; the rest share the cooler's work
    local active, eq = {}, 0
    for _, p in ipairs(packs) do
        local md = p:getModData()
        if md.rcLoc ~= "cooler" or md.rcT == nil then
            RC.updatePack(p, "cooler", now)
        end
        if (tonumber(md.rcCold) or 0) > 0 then table.insert(active, p) end
    end
    if dt > 0 and #packs > 0 then
        if powered then
            -- the adapter does the work: packs slowly go towards half, as in a fridge
            for _, p in ipairs(packs) do
                local md = p:getModData()
                local c = tonumber(md.rcCold) or 0
                local n = stepCharge(c, "fridge", dt)
                if n ~= c then md.rcCold = n mark(p, n) end
                md.rcT, md.rcLoc = now, "cooler"
            end
        elseif #active > 0 then
            local load = 1 + (RC.opt("FoodLoad", 5) / 100) * (foodCount or 0)
            local drainUnits = dt / RC.opt("CoolerHours", 12.0) * RC.tempFactor() * load
            local share = drainUnits / #active
            for _, p in ipairs(active) do
                local md = p:getModData()
                local c = tonumber(md.rcCold) or 0
                local n = math.max(0, c - share / RC.units(p) * 100)
                md.rcCold = n
                mark(p, n)
            end
        end
        for _, p in ipairs(packs) do p:getModData().rcT, p:getModData().rcLoc = now, "cooler" end
    end
    for _, p in ipairs(packs) do eq = eq + (tonumber(p:getModData().rcCold) or 0) / 100 * RC.units(p) end

    local mode = "none"
    local toFreeze = RC.opt("PacksToFreeze", 6.0)
    if toFreeze > 0 and eq >= toFreeze then
        mode = "freezing"
    elseif eq >= RC.opt("PacksToCool", 2.0) or powered then
        mode = "cooling"
    end

    -- hours of cold left (packs only), for the info line on the clients
    local hours = 0
    if eq > 0 then
        local load = 1 + (RC.opt("FoodLoad", 5) / 100) * (foodCount or 0)
        hours = eq * RC.opt("CoolerHours", 12.0) / (RC.tempFactor() * load)
    end
    RC.pendingCoolers[cooler:getID()] = { m = mode, e = math.floor(eq * 10 + 0.5) / 10,
        h = math.floor(hours + 0.5), p = powered and 1 or 0 }
    RC.pendingCount = RC.pendingCount + 1
    return mode
end

----------------------------------------------------------------------------- Sunshi hook
-- Sunshi's server asks SunCS.inspect(container) for the mode of a cooler every time it settles it
-- (every minute for coolers near players or with food). The mode now comes from the packs' charge.
--
-- Freezing in multiplayer: Sunshi's server freezes and thaws the food itself, but nothing tells the
-- players' games, which only follow along while the cooler is open on screen. A frozen dish could then
-- show as not frozen (or the other way round) until the cooler was dropped and picked up again. Now,
-- every time the server freezes or thaws a food, or its temperature changes noticeably, it sends the
-- food's state (frozen flag and temperature, the game's sendItemStats) to the players.
local function installSync()
    if not SunCS or not SunCS.applyState or SunCS._RealCoolersSync then return end
    SunCS._RealCoolersSync = true
    local orig = SunCS.applyState
    SunCS.applyState = function(food, ...)
        if not isServer() then return orig(food, ...) end
        local wasFrozen = food:isFrozen()
        local heatBefore = food:getHeat()
        local r = orig(food, ...)
        local ok = pcall(function()
            if food:isFrozen() ~= wasFrozen or math.abs(food:getHeat() - heatBefore) >= 0.1 then
                sendItemStats(food)
            end
        end)
        return r
    end
end

local function install()
    installSync()
    if not SunCS or not SunCS.inspect or SunCS._RealCoolers then return end
    SunCS._RealCoolers = true
    local orig = SunCS.inspect
    SunCS.inspect = function(container, ...)
        local mode, foods, count = orig(container, ...)
        if isClient() or not container then return mode, foods, count end
        local ok, m = pcall(RC.processCooler, container, count)
        if ok and m then return m, foods, count end
        if not ok then print("[RealCoolers] error: " .. tostring(m)) end
        return mode, foods, count
    end
end
install()
Events.OnGameBoot.Add(install)
