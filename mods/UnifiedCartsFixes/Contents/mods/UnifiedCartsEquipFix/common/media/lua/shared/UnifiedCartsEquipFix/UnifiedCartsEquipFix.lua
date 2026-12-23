-- On the server, changing what a character holds (setPrimaryHandItem / setSecondaryHandItem) can throw an engine
-- error ("Cannot assign field callFrame") from inside a timed action's complete(). The action is then reported as
-- failed after it already moved the item, so the client keeps the cart on the floor while the server has it in the
-- inventory: the cart is duplicated. Unified Carts protects its own take and drop since 0.85.1; what is left here is the
-- game's own unequip action (letting go of a cart or any other heavy item), with every hand change protected so the
-- action always finishes.
UnifiedCartsEquipFix = UnifiedCartsEquipFix or {}
local F = UnifiedCartsEquipFix

local function log(what, err)
    print("[UnifiedCartsEquipFix] " .. what .. ": " .. tostring(err))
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
F.setHand = setHand

local function safe(what, fn)
    local ok, err = pcall(fn)
    if not ok then log(what, err) end
end

local function installUnequip()
    if not ISUnequipAction or ISUnequipAction._EquipFix then return end
    ISUnequipAction._EquipFix = true
    -- vanilla 42.22 complete(), hand changes protected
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
    print("[UnifiedCartsEquipFix] unequip protected")
end

local function install()
    pcall(require, "TimedActions/ISUnequipAction")
    installUnequip()
end

install()
Events.OnGameBoot.Add(install)
if Events.OnServerStarted then Events.OnServerStarted.Add(install) end
