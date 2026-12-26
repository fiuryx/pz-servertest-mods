-- CleanUI + OCD Inventory - Container Order Sync (B42)  (formerly "CleanUI - Container Order Fix")
-- With OCD Inventory, CleanUI forgot the order of your containers after leaving a multiplayer server.
-- OCD Inventory adds its "Equipped" button to the container column and, when CleanUI is active, handles the drop of
-- container buttons itself (EquipmentSelector.commitReorder). It saves the new order with CleanUI's own
-- setContainerSortPriority, but never calls CleanUI's ContainerOrder.sync, which is what sends the order to the
-- server (CleanUI does it at the end of its own reorderContainerButtons). So the order only lived on the client.
-- This mod calls CleanUI's sync once for every owner whose order changed during that reorder, exactly as CleanUI
-- does. Nothing is stored by this mod; without OCD Inventory it does nothing.

local ok, Service = pcall(require, "CleanUI/ContainerOrder/CleanUI_ContainerOrderService")
if not ok or type(Service) ~= "table" or not Service.setPriority or not Service.sync or not Service.getOwnerToken then
    print("[CleanUIContainerOrderFix] CleanUI container order service not found")
    return
end

local collecting = nil -- token -> { page, descriptor } while OCD Inventory commits a reorder

if not Service.cuiOrderFixPatched then
    Service.cuiOrderFixPatched = true
    local origSet = Service.setPriority
    Service.setPriority = function(page, container, priority, manual)
        local changed, descriptor = origSet(page, container, priority, manual)
        if collecting and changed and descriptor then
            local token = Service.getOwnerToken(descriptor)
            if token then collecting[token] = { page = page, descriptor = descriptor } end
        end
        return changed, descriptor
    end
end

local function install()
    local selector = OCDInventory and OCDInventory.ContextView and OCDInventory.ContextView.EquipmentSelector
    if type(selector) ~= "table" or type(selector.commitReorder) ~= "function" or selector.cuiOrderFixPatched then
        return
    end
    selector.cuiOrderFixPatched = true
    local origCommit = selector.commitReorder
    selector.commitReorder = function(inventoryPage, ...)
        local outer = collecting
        collecting = {}
        local touched = collecting
        local results = { pcall(origCommit, inventoryPage, ...) }
        collecting = outer
        local n = 0
        for _, entry in pairs(touched) do
            pcall(Service.sync, entry.page, entry.descriptor)
            n = n + 1
        end
        if n > 0 and getDebug() then print("[CleanUIContainerOrderFix] synced " .. n .. " container owner(s) after OCD Inventory reorder") end
        if not results[1] then error(results[2], 0) end
        return unpack(results, 2)
    end
    print("[CleanUIContainerOrderFix] OCD Inventory reorder will be sent to the server")
end

Events.OnGameStart.Add(install)
