-- Rechargeable Batteries: loot. Uncommon on purpose; LootRarity (sandbox) scales every chance.
-- PENDIENTE: confirm the list names in ProceduralDistributions of 42.22; missing lists are skipped.
require "Items/ProceduralDistributions"
require "RechargeableBatteries"
local RB = RechargeableBatteries

local LOOT = {
    -- list name                 battery  pack  charger
    { "ElectronicStoreMisc",       1.0,   0.6,  0.4 },
    { "StoreShelfElectronics",     1.0,   0.6,  0.3 },
    { "CrateElectronics",          0.6,   0.4,  0.2 },
    { "GarageTools",               0.2,   0.1,  0.1 },
    { "DrawerElectronics",         0.3,   0.1,  0.05 },
    { "BedroomDresser",            0.1,   0.0,  0.0 },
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
        end
    end
end

Events.OnPreDistributionMerge.Add(apply)
