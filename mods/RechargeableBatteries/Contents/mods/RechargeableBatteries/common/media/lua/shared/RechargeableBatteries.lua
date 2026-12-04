-- Rechargeable Batteries (B42): shared core.
-- Zombiecell Ni-MH AA batteries, separate from Base.Battery, charged in a 4-slot charger that has to sit on a
-- square with electricity (grid or generator). Charging time follows a real charger: missing
-- charge (mAh) / charge current (mA), plus ~20% of losses. Each full charge counts as one cycle and the
-- battery loses capacity until it reaches the final capacity at MaxCycles.
--
-- Battery state lives in the item's modData:
--   rbCycles : equivalent full cycles (float)
-- Charge is the drainable's own value (getCurrentUsesFloat / setUsedDelta), 0..1 of the nominal capacity;
-- a worn battery cannot be charged above its health (e.g. 0.6 = 60% of the nominal capacity).

RechargeableBatteries = RechargeableBatteries or {}
local RB = RechargeableBatteries

RB.BATTERY = "Base.RechargeableBattery"
RB.TYPES = { [RB.BATTERY] = true }
RB.CHARGER = "Base.RechargeableBatteryCharger"
RB.PACK = "Base.RechargeableBatteryPack"
RB.CARTON = "Base.RechargeableBatteryCarton"
RB.CARTON_PACKS = 15 -- packs of 4 in a carton
RB.SLOTS = 4
RB.LOSSES = 1.2 -- Ni-MH: ~20% more charge than the capacity has to go in

local function opt(name, default)
    local t = SandboxVars and SandboxVars.RechargeableBatteries
    local v = t and t[name]
    if v == nil then return default end
    return v
end

function RB.capacityMah() return opt("CapacityMah", 2000) end
function RB.chargeCurrentMa() return opt("ChargeCurrentMa", 500) end
function RB.maxCycles() return math.max(1, opt("MaxCycles", 50)) end
function RB.finalCapacity() return math.max(0, math.min(100, opt("FinalCapacity", 10))) / 100 end
function RB.lootRarity() return opt("LootRarity", 1.0) end

function RB.isBattery(item)
    return item ~= nil and item.getFullType ~= nil and RB.TYPES[item:getFullType()] == true
end

function RB.isCharger(item)
    return item ~= nil and item.getFullType ~= nil and item:getFullType() == RB.CHARGER
end

function RB.getCycles(item)
    local md = item:getModData()
    return tonumber(md.rbCycles) or 0
end

-- Health 1.0 (new) -> FinalCapacity at MaxCycles, linear, and it stays there.
function RB.getHealth(item)
    local f = math.min(1, RB.getCycles(item) / RB.maxCycles())
    return 1 - (1 - RB.finalCapacity()) * f
end

-- The game keeps a drainable's charge in whole "uses" (UseDelta 0.007 = 142 uses): setUsedDelta rounds
-- it down, so a full battery reads 0.994 and small charge steps would be lost. We keep the exact value
-- in modData (rbExact) and use it while it matches the game's value to within one use; if the battery
-- was used in a device since, the game's value wins. Within a couple of uses of the target counts as full.
function RB.useDelta(item)
    local ok, d = pcall(function() return item:getUseDelta() end)
    d = ok and tonumber(d) or nil
    if not d or d <= 0 then d = 0.007 end
    return d
end

local function rawCharge(item)
    if item.getCurrentUsesFloat then return item:getCurrentUsesFloat() end
    return item:getUsedDelta()
end

function RB.getCharge(item)
    local raw = rawCharge(item)
    local ud = RB.useDelta(item)
    local exact = tonumber(item:getModData().rbExact)
    local v = raw
    if exact and math.abs(exact - raw) <= 2 * ud + 0.0001 then v = exact end
    -- close to the battery's capacity (a couple of uses, the game's rounding): full. Also on clients,
    -- which may only see the rounded value.
    local health = RB.getHealth(item)
    if v < health and v >= health - math.max(2.5 * ud, 0.015) then v = health end
    return math.max(0, math.min(1, v))
end

function RB.setCharge(item, v)
    v = math.max(0, math.min(1, v))
    item:getModData().rbExact = v
    item:setUsedDelta(v) -- as vanilla (ClientCommands.lua): setUsedDelta + sendItemStats on the server
end

-- Charges `item` for `hours` of game time. Returns true if something changed.
function RB.chargeFor(item, hours)
    if hours <= 0 then return false end
    local health = RB.getHealth(item)
    local charge = RB.getCharge(item)
    if charge >= health - 0.0001 then return false end
    -- fraction of the nominal capacity that goes in per game hour
    local perHour = RB.chargeCurrentMa() / (RB.capacityMah() * RB.LOSSES)
    local added = math.min(health - charge, perHour * hours)
    RB.setCharge(item, charge + added)
    item:getModData().rbCycles = RB.getCycles(item) + added
    return true
end

-- Hours a battery still needs in the charger (for the tooltip / menu).
function RB.hoursToFull(item)
    local missing = math.max(0, RB.getHealth(item) - RB.getCharge(item))
    return missing * RB.capacityMah() * RB.LOSSES / RB.chargeCurrentMa()
end

-- Container rule for the charger: only our batteries, at most 4.
function RB.AcceptItem(container, item)
    if not RB.isBattery(item) then return false end
    local items = container:getItems()
    local n = 0
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if it ~= item then n = n + 1 end
    end
    return n < RB.SLOTS
end

-- Icon texture of one of our items, for menus. Mod item icons are not always found by their short
-- name, so try the file path, the short name and the item script.
local texCache = {}
function RB.itemTexture(fullType)
    if texCache[fullType] ~= nil then return texCache[fullType] or nil end
    local tex
    pcall(function()
        local script = getScriptManager():FindItem(fullType)
        local icon = script and script:getIcon() or fullType:gsub("^.*%.", "")
        tex = getTexture("media/textures/Item_" .. icon .. ".png") or getTexture("Item_" .. icon)
        if not tex and script and script.getNormalTexture then tex = script:getNormalTexture() end
    end)
    texCache[fullType] = tex or false
    return tex
end

-- A new battery (loot or pack): no wear.
function RB.newBattery()
    return instanceItem(RB.BATTERY)
end
