-- Insulated Thermos: found empty in camping and outdoor stores, coffee shops, kitchens and break rooms.
require "Items/ProceduralDistributions"

local SPAWNS = {
    CampingStoreGear = 4, CampingLockers = 1, CrateCamping = 2, SurvivalGear = 2, Hiker = 1,
    FishingStoreGear = 1, HuntingLockers = 1,
    GigamartHousewares = 2, StoreKitchenCafe = 1, CafeKitchenCoffee = 1, CrateCoffee = 0.5,
    KitchenDishes = 0.5, BreakRoomShelves = 0.5,
}

for list, weight in pairs(SPAWNS) do
    local def = ProceduralDistributions.list[list]
    if def and def.items then
        table.insert(def.items, "Base.InsulatedThermos")
        table.insert(def.items, weight)
    end
end
