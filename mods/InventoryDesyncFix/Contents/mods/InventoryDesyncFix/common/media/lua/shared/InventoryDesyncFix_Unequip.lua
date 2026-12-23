-- Inventory Desync Fix - safe unequip (from "Unified Carts - Fixes", now merged here)
-- On the server, changing what a character holds (setPrimaryHandItem / setSecondaryHandItem) can throw an engine
-- error ("Cannot assign field callFrame") from inside a timed action's complete(). The action is then reported as
-- failed after it already moved the item, so the client and the server disagree about where the item is (for a heavy
-- item such as a cart: on the floor for one, in the inventory for the other, a duplicate). The game's own unequip
-- action is copied here unchanged (vanilla 42.23) with every hand change protected, so the action always finishes.
InventoryDesyncFix = InventoryDesyncFix or {}
local IDF = InventoryDesyncFix

local function log(what, err)
    print("[InventoryDesyncFix] " .. what .. ": " .. tostring(err))
end

-- set a hand and make sure it holds what we asked for
local function setHand(chr, primary, item)
    local ok, err = pcall(function()
        if primary then chr:setPrimaryHandItem(item) else chr:setSecondaryHandItem(item) end
    end)
    if ok then return end
    log(primary and "setPrimaryHandItem" or "setSecondaryHandItem", err)
    local now = primary and chr:getPrimaryHandItem() or chr:getSecondaryHandItem()
    if now ~= item then
        pcall(function()
            if primary then chr:setPrimaryHandItem(item) else chr:setSecondaryHandItem(item) end
        end)
    end
end
IDF.setHand = setHand

local function safe(what, fn)
    local ok, err = pcall(fn)
    if not ok then log(what, err) end
end

local function installUnequip()
    if not ISUnequipAction or ISUnequipAction._IDFSafeUnequip then return end
    ISUnequipAction._IDFSafeUnequip = true
    -- vanilla 42.23 complete(), hand changes protected
    function ISUnequipAction:complete()
        local chr, item = self.character, self.item
        chr:removeWornItem(item)
        if instanceof(item, "HandWeapon") and item:canBeActivated() then
            item:setActivated(false)
        end
        local both = item:isTwoHandWeapon() or item:isRequiresEquippedBothHands()
        if item == chr:getPrimaryHandItem() then
            if both and item == chr:getSecondaryHandItem() then setHand(chr, false, nil) end
            setHand(chr, true, nil)
        end
        if item == chr:getSecondaryHandItem() then
            if both and item == chr:getPrimaryHandItem() then setHand(chr, true, nil) end
            setHand(chr, false, nil)
        end
        safe("sendEquip", function() sendEquip(chr) end)
        safe("OnClothingUpdated", function() triggerEvent("OnClothingUpdated", chr) end)

        if self.reason ~= "drop" and self.reason ~= "place" and isForceDropHeavyItem(item) then
            chr:getInventory():Remove(item)
            sendRemoveItemFromContainer(chr:getInventory(), item)
            local dropX, dropY, dropZ = ISTransferAction.GetDropItemOffset(chr, chr:getCurrentSquare(), item)
            chr:getCurrentSquare():AddWorldInventoryItem(item, dropX, dropY, dropZ)
        end
        if isClient() then ISInventoryPage.renderDirty = true end
        return true
    end
    print("[InventoryDesyncFix] safe unequip installed")
end

local function install()
    pcall(require, "TimedActions/ISUnequipAction")
    installUnequip()
end

install()
Events.OnGameBoot.Add(install)
if Events.OnServerStarted then Events.OnServerStarted.Add(install) end
