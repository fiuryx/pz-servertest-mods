-- Drop Into Containers (B42)
-- Drag items onto a bag / binder / any container shown as a row in the item list
-- and they go inside it, without having to select that container in the side column.

DropIntoContainers = DropIntoContainers or {}
local DIC = DropIntoContainers

local function rowItem(pane, row)
    local entry = pane.items and pane.items[row]
    if not entry then return nil end
    if instanceof(entry, "InventoryItem") then return entry end
    if type(entry) == "table" and entry.items then return entry.items[1] end
    return nil
end

local function isDragged(item)
    local dragging = ISMouseDrag.dragging
    if not dragging then return false end
    local list = ISInventoryPane.getActualItems(dragging)
    for _, v in ipairs(list) do
        if v == item then return true end
    end
    return false
end

-- Container item under the mouse in this pane while something is being dragged.
function DIC.targetAt(pane)
    if not pane or not ISMouseDrag.dragging then return nil end
    if not pane:isMouseOver() or pane:isMouseOverScrollBar() then return nil end
    local y = pane:getMouseY()
    if y < pane.headerHgt then return nil end
    local row = math.floor((y - pane.headerHgt) / pane.itemHgt) + 1
    local item = rowItem(pane, row)
    if not item or not instanceof(item, "InventoryContainer") then return nil end
    local inv = item:getInventory()
    if not inv then return nil end
    if isDragged(item) then return nil end
    return item, inv, row
end

local function acceptedItems(pane, inv)
    local playerObj = getSpecificPlayer(pane.player)
    local inPlayer = inv:isInCharacterInventory(playerObj)
    local items = {}
    for _, v in ipairs(ISInventoryPane.getActualItems(ISMouseDrag.dragging)) do
        local ok = v:getContainer() ~= nil
        if inv:isInside(v) then ok = false end
        if v:getContainer() == inv then ok = false end
        if v:isFavorite() and not inPlayer then ok = false end
        if ok and not inv:isItemAllowed(v) then ok = false end
        if ok then table.insert(items, v) end
    end
    return items
end

local function clearDrag(pane)
    local focus = ISMouseDrag.draggingFocus
    if focus and focus ~= pane and focus.onMouseUp then
        focus:onMouseUp(0, 0)
    end
    pane.dragging = nil
    if pane.draggedItems then pane.draggedItems:reset() end
    ISMouseDrag.dragging = nil
    ISMouseDrag.draggingFocus = nil
    pane.selected = {}
    local loot = getPlayerLoot(pane.player)
    local invp = getPlayerInventory(pane.player)
    if loot then loot.inventoryPane.selected = {} end
    if invp then invp.inventoryPane.selected = {} end
end

local function install()
    if DIC.installed then return end
    DIC.installed = true

    -- Drop
    local origMouseUp = ISInventoryPane.onMouseUp
    function ISInventoryPane:onMouseUp(x, y)
        if self.player == 0 and ISMouseDrag.dragging and ISMouseDrag.draggingFocus
                and not getCore():isTutorial() then
            local target, inv = DIC.targetAt(self)
            if target then
                local items = acceptedItems(self, inv)
                if #items > 0 and luautils.walkToContainer(self.inventory, self.player) then
                    self:transferItemsByWeight(items, inv)
                end
                clearDrag(self)
                return true
            end
        end
        return origMouseUp(self, x, y)
    end

    -- Red/white marks on the dragged rows follow the container under the mouse
    local DI = ISInventoryPaneDraggedItems
    if DI and DI.getDropContainer then
        local origDrop = DI.getDropContainer
        function DI:getDropContainer()
            for _, page in ipairs({ getPlayerInventory(self.playerNum), getPlayerLoot(self.playerNum) }) do
                if page and page.inventoryPane and not page.mouseOverButton then
                    local target, inv = DIC.targetAt(page.inventoryPane)
                    if target then return inv, "button" end
                end
            end
            return origDrop(self)
        end
    end

    -- Highlight the container row under the mouse
    local origRender = ISInventoryPane.render
    function ISInventoryPane:render()
        origRender(self)
        if self.player ~= 0 or not ISMouseDrag.dragging then return end
        local ok, target, inv, row = pcall(DIC.targetAt, self)
        if not ok or not target then return end
        local good = #acceptedItems(self, inv) > 0
        local top = (row - 1) * self.itemHgt + self.headerHgt
        local r, g, b = 0.2, 1.0, 0.2
        if not good then r, g, b = 1.0, 0.2, 0.2 end
        self:drawRect(1, top, self:getWidth() - 2, self.itemHgt, 0.18, r, g, b)
        self:drawRectBorder(1, top, self:getWidth() - 2, self.itemHgt, 0.8, r, g, b)
    end
end

Events.OnGameStart.Add(install)
