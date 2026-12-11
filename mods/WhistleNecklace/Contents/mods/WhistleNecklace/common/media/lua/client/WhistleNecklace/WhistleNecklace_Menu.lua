-- Whistle Necklace: "Wear around the neck" on a whistle, "Turn back into a hand whistle" on the worn version.
require "TimedActions/ISWhistleNecklace"
local W = WhistleNecklace

local function queue(item, playerNum, mode)
    local player = getSpecificPlayer(playerNum)
    ISInventoryPaneContextMenu.transferIfNeeded(player, item)
    if mode == "wear" and (player:getPrimaryHandItem() == item or player:getSecondaryHandItem() == item) then
        ISTimedActionQueue.add(ISUnequipAction:new(player, item, 20))
    end
    ISTimedActionQueue.add(ISWhistleNecklace:new(player, item, mode))
end

local function fill(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local item = ISInventoryPane.getActualItems(items)[1]
    if not item then return end
    local t = item:getFullType()
    if W.TO_NECK[t] then
        local opt = context:addOption(getText("ContextMenu_WN_Wear"), item, queue, playerNum, "wear")
        opt.iconTexture = item:getTex()
    elseif t == "Base.Whistle_Bone" then
        local opt = context:addOption(getText("ContextMenu_WN_Wear"))
        opt.iconTexture = item:getTex()
        opt.notAvailable = true
        local tip = ISInventoryPaneContextMenu.addToolTip()
        tip.description = getText("Tooltip_WN_NeedsCord")
        opt.toolTip = tip
    elseif W.TO_HAND[t] then
        local opt = context:addOption(getText("ContextMenu_WN_Hand"), item, queue, playerNum, "hand")
        opt.iconTexture = item:getTex()
    end
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local ok, err = pcall(fill, playerNum, context, items)
    if not ok then print("[WhistleNecklace] " .. tostring(err)) end
end)
