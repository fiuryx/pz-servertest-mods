-- Hair Dryer Clothes Drying: "Dry with hair dryer" / "Dry with hair straightener" in the menu of wet clothes when
-- the tool is in the inventory.
require "TimedActions/ISHairDryClothing"
local H = HairDryerClothes

require "TimedActions/ISWearClothing"

local function onDry(items, playerNum, toolType)
    local player = getSpecificPlayer(playerNum)
    local tool = H.findTool(player, toolType)
    if not tool then return end
    ISInventoryPaneContextMenu.transferIfNeeded(player, tool)
    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if instanceof(item, "Clothing") and item:getWetness() > 0 then
            ISInventoryPaneContextMenu.transferIfNeeded(player, item)
            local worn = false
            pcall(function() worn = player:isEquippedClothing(item) or item:isWorn() end)
            if player:isEquipped(item) then ISTimedActionQueue.add(ISUnequipAction:new(player, item, 50)) end
            ISTimedActionQueue.add(ISHairDryClothing:new(player, item, toolType))
            -- it was being worn: put it back on once it is dry
            if worn then ISTimedActionQueue.add(ISWearClothing:new(player, item, 50)) end
        end
    end
end

local function fill(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local wet = 0
    for _, item in ipairs(ISInventoryPane.getActualItems(items)) do
        if instanceof(item, "Clothing") and item:getWetness() > 0 then wet = wet + 1 end
    end
    if wet == 0 then return end
    local powered = H.hasPower(player:getCurrentSquare())
    for _, t in ipairs(H.TOOLS) do
        local tool = H.findTool(player, t.type)
        if tool then
            local option = context:addOption(getText(t.text), items, onDry, playerNum, t.type)
            option.iconTexture = tool:getTex() or getTexture(t.icon)
            if not powered then
                option.notAvailable = true
                local tip = ISInventoryPaneContextMenu.addToolTip()
                tip.description = getText("IGUI_RadioRequiresPowerNearby")
                option.toolTip = tip
            end
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local ok, err = pcall(fill, playerNum, context, items)
    if not ok then print("[HairDryerClothes] " .. tostring(err)) end
end)
