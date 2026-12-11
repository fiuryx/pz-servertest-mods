-- Unified Carts - Spawn Fix: Unified Carts places carts by room name, but a "zone:" entry matches every room of every
-- building in that map zone. The hand wagon used "zone:TrailerPark", so it appeared in the bedrooms, kitchens and
-- living rooms of trailer park homes. It now uses outbuildings, and those homes get rolling suitcases instead.
-- Only the spawn tables are changed, before any building is looked at; Unified Carts' own files are untouched.
pcall(require, "UnifiedCarts/CartData")

local function fix()
    local types = UnifiedCarts and UnifiedCarts.CartTypes
    if not types then
        print("[UnifiedCartsEquipFix] spawn fix: Unified Carts not found")
        return
    end
    local wagon = types["UnifiedCarts.HandWagon"]
    local rooms = wagon and wagon.spawnRooms
    if rooms and rooms["zone:TrailerPark"] then
        rooms["zone:TrailerPark"] = nil
        rooms["shed"] = rooms["shed"] or 4
        rooms["storageunit"] = rooms["storageunit"] or 4
        rooms["garagestorage"] = rooms["garagestorage"] or 2
    end
    local suitcase = types["UnifiedCarts.RollingSuitcase"]
    if suitcase and suitcase.spawnRooms and not suitcase.spawnRooms["zone:TrailerPark"] then
        suitcase.spawnRooms["zone:TrailerPark"] = 8
    end
    print("[UnifiedCartsEquipFix] spawn fix: spawn tables fixed")
end

fix()
