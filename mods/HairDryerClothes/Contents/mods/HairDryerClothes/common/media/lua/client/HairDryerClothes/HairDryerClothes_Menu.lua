-- Hair Dryer Clothes Drying: "Dry with hair dryer" in the menu of wet clothes when a hair dryer is in the inventory.
require "TimedActions/ISHairDryClothing"
local H = HairDryerClothes

local function onDry(items, playerNum)
    local player = getSpecificPlayer(playerNum)
    local dryer = H.findDryer(player)
    if not dryer then return end
    ISInventoryPaneContextMenu.transferIfNeeded(player, dryer)
    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if instanceof(item, "Clothing") and item:getWetness() > 0 then
            ISInventoryPaneContextMenu.transferIfNeeded(player, item)
            if player:isEquipped(item) then ISTimedActionQueue.add(ISUnequipAction:new(player, item, 50)) end
            ISTimedActionQueue.add(ISHairDryClothing:new(player, item))
        end
    end
end

local function fill(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player or not H.findDryer(player) then return end
    local wet = 0
    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if instanceof(item, "Clothing") and item:getWetness() > 0 then wet = wet + 1 end
    end
    if wet == 0 then return end
    local option = context:addOption(getText("ContextMenu_HDC_Dry"), items, onDry, playerNum)
    option.iconTexture = getTexture("Item_HairDryer")
    if not H.hasPower(player:getCurrentSquare()) then
        option.notAvailable = true
        local tip = ISInventoryPaneContextMenu.addToolTip()
        tip.description = getText("IGUI_RadioRequiresPowerNearby")
        option.toolTip = tip
    end
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local ok, err = pcall(fill, playerNum, context, items)
    if not ok then print("[HairDryerClothes] " .. tostring(err)) end
end)
