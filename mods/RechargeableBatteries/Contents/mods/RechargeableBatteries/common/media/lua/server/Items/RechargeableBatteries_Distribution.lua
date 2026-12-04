-- Rechargeable Batteries: loot. Uncommon on purpose; LootRarity (sandbox) scales every chance.
-- List names checked against ProceduralDistributions of 42.22; a missing list is skipped.
require "Items/ProceduralDistributions"
require "RechargeableBatteries"
local RB = RechargeableBatteries

local LOOT = {
    -- list name (42.22, where Base.Battery / BatteryBox spawn)   battery  pack  charger  carton
    { "ElectronicStoreMisc",       1.0,   0.6,  0.4,  0.05 },
    { "StoreShelfElectronics",     1.0,   0.6,  0.3,  0.03 },
    { "GigamartHouseElectronics",  0.8,   0.5,  0.3,  0.03 },
    { "CrateBatteries",            1.0,   0.8,  0.2,  0.15 },
    { "ArmyStorageElectronics",    0.6,   0.3,  0.2,  0.10 },
    { "RadioFactoryComponents",    0.4,   0.3,  0.2 },
    { "ScienceMisc",               0.4,   0.2,  0.1 },
    { "ToolStoreMisc",             0.3,   0.2,  0.1 },
    { "GarageMechanics",           0.2,   0.1,  0.05 },
    { "MechanicShelfElectric",     0.3,   0.1,  0.1 },
    { "KitchenRandom",             0.1,   0.05, 0.0 },
}

local function add(list, fullType, chance)
    if chance <= 0 then return end
    local name = fullType:gsub("^Base%.", "") -- gsub returns two values: keep only the string
    table.insert(list.items, name)
    table.insert(list.items, chance)
end

local function apply()
    local r = RB.lootRarity()
    if r <= 0 or not ProceduralDistributions or not ProceduralDistributions.list then return end
    for _, row in ipairs(LOOT) do
        local list = ProceduralDistributions.list[row[1]]
        if list and list.items then
            add(list, RB.BATTERY, row[2] * r)
            add(list, RB.PACK, row[3] * r)
            add(list, RB.CHARGER, row[4] * r)
            add(list, RB.CARTON, (row[5] or 0) * r)
        end
    end
end

Events.OnPreDistributionMerge.Add(apply)
