-- Inventory Desync Fix (B42 multiplayer) - shared helpers
InventoryDesyncFix = InventoryDesyncFix or {}
local IDF = InventoryDesyncFix
IDF.MODULE = "InventoryDesyncFix"
IDF.RADIUS = 3          -- squares around the player whose floor items are compared
IDF.MAX_ITEMS = 3000    -- safety cap for one check

-- Items the game keeps out of sight: the bandages and wounds drawn on the body (Bandage_LeftHand,
-- Wound_LHand_Laceration_Male...). The health system adds and removes them on each side by itself, so they are
-- never compared (counting them made the fix send copies of them to the client).
local SKIP_CATEGORIES = { Bandage = true, Wound = true }
function IDF.skip(it)
    local ok, r = pcall(function()
        local script = it:getScriptItem()
        if script and script:isHidden() then return true end
        local cat = script and script:getDisplayCategory() or it:getDisplayCategory()
        return SKIP_CATEGORIES[cat] == true and it:getActualWeight() == 0
    end)
    return ok and r == true
end

-- Flat snapshot of an inventory: ids[k] lives in the bag whose item id is parents[k] (0 = main inventory).
function IDF.snapshot(inv, ids, parents, objs, conts, parentId, depth)
    if inv == nil or depth > 12 or #ids >= IDF.MAX_ITEMS then return end
    local items = inv:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if it and not IDF.skip(it) then
            local id = it:getID()
            ids[#ids + 1] = id
            parents[#parents + 1] = parentId
            if objs then objs[id] = it; conts[id] = inv end
            if instanceof(it, "InventoryContainer") and it:getInventory() then
                IDF.snapshot(it:getInventory(), ids, parents, objs, conts, id, depth + 1)
            end
        end
    end
end

-- Ids of the items lying on each square around the player: { {x, y, z, id1, id2, ...}, ... }
function IDF.floorSnapshot(player)
    local out = {}
    local cell = getCell()
    if not cell then return out end
    local px, py, pz = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    for x = px - IDF.RADIUS, px + IDF.RADIUS do
        for y = py - IDF.RADIUS, py + IDF.RADIUS do
            local sq = cell:getGridSquare(x, y, pz)
            if sq then
                local wobs = sq:getWorldObjects()
                if wobs:size() > 0 then
                    local row = { x, y, pz }
                    for i = 0, wobs:size() - 1 do
                        local it = wobs:get(i):getItem()
                        if it then row[#row + 1] = it:getID() end
                    end
                    out[#out + 1] = row
                end
            end
        end
    end
    return out
end
