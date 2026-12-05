-- Real Coolers - Cold Packs and Car Adapter (B42). Add-on for Sunshi's Cooler System (SunshiCS).
--
-- Sunshi's Cooler System keeps the food in a cooler like a fridge (or freezes it) depending on how many
-- cold packs are inside, and that is done by the server. Its packs never warm up. Here every cold pack
-- has a charge (0 = warm, 100 = frozen solid) kept in its modData (rcCold) and worked out by the server:
--  * it freezes in a powered freezer and goes towards half in a powered fridge;
--  * anywhere else it thaws in a couple of hours;
--  * inside a cooler it lasts many hours, less with more food in it and in hot weather; the packs of a
--    cooler share the work, so more packs last longer.
-- The cooler then cools when its packs add up to "PacksToCool" frozen packs and freezes from
-- "PacksToFreeze". A cooler with the 12 V car adapter cools while it is in a vehicle with power.
-- The charge is updated lazily (rcT = last update, rcLoc = where it was), so packs far from players
-- catch up when someone comes back.
require "SunCS_Shared"

RealCoolers = RealCoolers or {}
local RC = RealCoolers

RC.ADAPTER = "Base.CoolerCarAdapter"
RC.PACK_UNITS = {
    ["Base.Coldpack"] = 1,
    ["SCoolerSystem.IndustrialColdPack"] = 3,
}

function RC.opt(name, default)
    local page = SandboxVars and SandboxVars.RealCoolers
    local v = page and page[name]
    if v == nil then return default end
    return v
end

function RC.isPack(item)
    return item ~= nil and RC.PACK_UNITS[item:getFullType()] ~= nil
end

function RC.units(item)
    return RC.PACK_UNITS[item:getFullType()] or 1
end

function RC.isCooler(item)
    return item ~= nil and SunCS and SunCS.isCooler and SunCS.isCooler(item) or false
end

function RC.now()
    return getGameTime():getWorldAgeHours()
end

----------------------------------------------------------------------------- state seen by clients
-- In multiplayer the server sends the charges and the coolers' state (RealCoolers_Server.lua); the
-- clients keep them here, by item ID.
RC.cache = RC.cache or {}
RC.coolerCache = RC.coolerCache or {}

function RC.getCharge(item)
    local id = item:getID()
    if isClient() and RC.cache[id] ~= nil then return RC.cache[id] end
    return tonumber(item:getModData().rcCold) or 0
end

----------------------------------------------------------------------------- car adapter registry
-- Which coolers have the adapter, by item ID, in the server's global mod data (an item's own modData
-- does not reliably reach the server or the other players). Clients get a copy.
function RC.adapters()
    local ok, t = pcall(function() return ModData.getOrCreate("RealCoolers_Adapters") end)
    return ok and t or {}
end

function RC.hasAdapter(cooler)
    if not cooler then return false end
    return RC.adapters()[tostring(cooler:getID())] == true
end

----------------------------------------------------------------------------- weather
-- Outside temperature makes packs thaw faster or slower: 20 C = normal, 40 C = twice as fast,
-- cold weather down to a third.
function RC.tempFactor()
    if RC.opt("UseWeather", true) ~= true then return 1.0 end
    local ok, t = pcall(function() return getClimateManager():getTemperature() end)
    if not ok or not t then return 1.0 end
    return math.max(0.33, math.min(2.0, t / 20.0))
end
