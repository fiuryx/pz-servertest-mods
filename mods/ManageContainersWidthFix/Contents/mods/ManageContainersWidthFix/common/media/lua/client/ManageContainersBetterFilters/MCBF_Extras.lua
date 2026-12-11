-- Manage Containers - Better Filters: loot window marks, copy/paste in the container menu, right click in the
-- advanced view, highlighted Save button and category conflicts.
require "ManageContainersBetterFilters/MCBF_Data"
require "ManageContainersBetterFilters/MCBF_Containers"
local M = ManageContainersBetterFilters

local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)
local MARK = getTexture("media/ui/inventoryPanes/TransferToAssignedContainers.png")

local function log(msg) print("[ManageContainersBetterFilters] " .. tostring(msg)) end

-- ---------------------------------------------------------------------------------------------------------------
-- Loot window: configured containers get a small mark and their setup in the tooltip

local function markButton(b)
    if b.mcbfWrapped then return end
    b.mcbfWrapped = true
    local origRender = b.render
    b.render = function(self, ...)
        local r = origRender(self, ...)
        if self.mcbfConfigured and MARK then
            self:drawTextureScaledAspect(MARK, self.width - 13, self.height - 13, 12, 12, 0.95, 1, 1, 1)
        end
        return r
    end
end

local function patchLoot()
    if not ISInventoryPage or ISInventoryPage.mcbfPatched then return end
    ISInventoryPage.mcbfPatched = true
    local orig = ISInventoryPage.refreshBackpacks
    ISInventoryPage.refreshBackpacks = function(self, ...)
        local r = orig(self, ...)
        if not self.onCharacter then
            for _, b in ipairs(self.backpacks or {}) do
                local inv = b.inventory
                local obj = inv and inv:getParent()
                b.mcbfConfigured = false
                if obj and instanceof(obj, "IsoObject") and inv:getType() ~= "floor" then
                    local ok, configured = pcall(M.isConfigured, obj)
                    if ok and configured then
                        b.mcbfConfigured = true
                        markButton(b)
                        local ok2, lines = pcall(M.summaryLines, obj, 10)
                        if ok2 and #lines > 0 then
                            local base = b.tooltip or b.name or ""
                            local name = M.objName(obj)
                            b.tooltip = base .. " <LINE> <RGB:0.6,0.8,1> " .. name .. " <LINE> <RGB:0.85,0.85,0.85> "
                                .. table.concat(lines, " <LINE> ")
                        end
                    end
                end
            end
        end
        return r
    end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Container context menu: copy / paste the setup straight away

local function containerObj(worldobjects)
    for _, o in ipairs(worldobjects or {}) do
        local c = o.getItemContainer and o:getItemContainer()
        if c and c:getParent() then return c:getParent() end
    end
    return nil
end

local function onCopyObj(obj, idx)
    local list = M.objContainers(obj)
    M.clipboard = M.readConfig(obj, idx)
    M.clipboard.from = M.objName(obj) .. (list:size() > 1 and (" - " .. M.containerTitle(list:get(idx - 1))) or "")
    local p = getPlayer()
    if p then p:setHaloNote(getText("IGUI_MCBF_Copied", M.clipboard.from), 200, 220, 255, 300) end
end

local function onPasteObj(obj, idx)
    if not M.clipboard then return end
    M.writeConfig(obj, idx, M.clipboard)
    M.transmit(obj)
    local p = getPlayer()
    if p then p:setHaloNote(getText("IGUI_MCBF_Pasted", M.objName(obj)), 200, 220, 255, 300) end
    local win = ISConfigureContainerWindow.windows and p and ISConfigureContainerWindow.windows[p]
    if win and win:isVisible() and M.currentObj(win) == obj then win:refreshSelection() end
end

local function fillMenu(playerNum, context, worldobjects, test)
    if test then return end
    local obj = containerObj(worldobjects)
    if not obj then return end
    local list = M.objContainers(obj)
    if list:size() == 0 then return end
    local configured = {}
    for i = 1, list:size() do
        if not M.isEmptyConfig(M.readConfig(obj, i)) then table.insert(configured, i) end
    end
    local function title(i) return M.containerTitle(list:get(i - 1)) end
    if #configured > 0 then
        if list:size() == 1 then
            context:addOption(getText("ContextMenu_MCBF_CopySetup"), obj, onCopyObj, 1)
        else
            local opt = context:addOption(getText("ContextMenu_MCBF_CopySetup"))
            local sub = ISContextMenu:getNew(context)
            context:addSubMenu(opt, sub)
            for _, i in ipairs(configured) do sub:addOption(title(i), obj, onCopyObj, i) end
        end
    end
    if M.clipboard then
        local label = getText("ContextMenu_MCBF_PasteSetup", M.clipboard.from or "")
        if list:size() == 1 then
            local opt = context:addOption(label, obj, onPasteObj, 1)
            opt.toolTip = nil
        else
            local opt = context:addOption(label)
            local sub = ISContextMenu:getNew(context)
            context:addSubMenu(opt, sub)
            for i = 1, list:size() do sub:addOption(title(i), obj, onPasteObj, i) end
        end
    end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Advanced view: right click on the item list

local function patchAdvancedMenu()
    local IE = ISItemsIncludeExclude
    if not IE or IE.mcbfMenuPatched then return end
    IE.mcbfMenuPatched = true
    local origCC = IE.createChildren
    IE.createChildren = function(self, ...)
        origCC(self, ...)
        local panel = self
        local datas = self.datas
        if not datas then return end
        datas.onRightMouseDown = function(lb, x, y) return true end
        datas.onRightMouseUp = function(lb, x, y)
            local row = lb:rowAt(x, y)
            if row and row >= 1 and lb.items[row] then
                if not lb.items[row].selected then
                    lb:clearSelection()
                    lb.items[row].selected = true
                end
            end
            local n = #lb:getSelectedItems()
            if n == 0 then return true end
            local ctx = ISContextMenu.get(panel.viewer.playerNum, getMouseX(), getMouseY())
            local function act(internal) panel:onOptionMouseDown({ internal = internal }) end
            ctx:addOption(getText("IGUI_Include") .. " (" .. n .. ")", "Include", act)
            ctx:addOption(getText("IGUI_Exclude") .. " (" .. n .. ")", "Exclude", act)
            ctx:addOption(getText("IGUI_Unassign") .. " (" .. n .. ")", "Unassign", act)
            ctx:addOption(getText("IGUI_MCBF_AddCategory"), panel, function(p) p:onSetCategoryMouseDown(p.buttonCategory) end)
            return true
        end
    end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Window: Save button lights up with unsaved changes; categories taken by other containers are marked

function M.setupWindowExtras(win)
    local save = win.saveConfigButton
    if save then
        local title = save.title
        local origPre = save.prerender
        save.prerender = function(self, ...)
            local now = getTimestampMs()
            if not self.mcbfT or now - self.mcbfT > 400 then
                self.mcbfT = now
                local ok, dirty = pcall(win.hasUnsavedChanges, win)
                dirty = ok and dirty
                if dirty ~= self.mcbfDirty then
                    self.mcbfDirty = dirty
                    if dirty then
                        self:setTitle(title .. " *")
                        self:setTooltip(getText("IGUI_MCBF_UnsavedTip"))
                    else
                        self:setTitle(title)
                        self:setTooltip(nil)
                    end
                    local w = getTextManager():MeasureStringX(UIFont.Small, self.title) + 12
                    if self:getWidth() < w then self:setWidth(w) end
                    if win.resetConfigButton then win.resetConfigButton:setX(self:getRight() + 10) end
                end
            end
            if self.mcbfDirty then
                local a = 0.35 + 0.25 * math.sin(now / 250)
                self.backgroundColor = { r = 0.75, g = 0.45, b = 0.05, a = a }
            end
            return origPre(self, ...)
        end
    end

    local lb = win.categoryListBox
    if lb then
        local origDraw = lb.doDrawItem
        lb.doDrawItem = function(self, y, item, alt)
            local ny = origDraw(self, y, item, alt)
            local c = win.mcbfConflicts and win.mcbfConflicts[item.item]
            if c and #c > 0 and y + self:getYScroll() + self.itemheight >= 0 and y + self:getYScroll() < self.height then
                local t = c[1]
                if #c > 1 then t = t .. " +" .. tostring(#c - 1) end
                local tw = getTextManager():MeasureStringX(UIFont.Small, t)
                local sb = (self.vscroll and self.vscroll:isVisible()) and self.vscroll:getWidth() or 0
                local x = self:getWidth() - sb - tw - 6
                self:drawRect(x - 3, y + 1, tw + 6, self.itemheight - 2, 0.85, 0.1, 0.08, 0.05)
                self:drawText(t, x, y + (self.itemheight - FONT_HGT_SMALL) / 2, 1, 0.65, 0.2, 1, UIFont.Small)
            end
            return ny
        end
    end
end

local function install()
    local steps = { patchLoot, patchAdvancedMenu }
    for _, f in ipairs(steps) do
        local ok, err = pcall(f)
        if not ok then log(err) end
    end
    Events.OnFillWorldObjectContextMenu.Add(function(...)
        local ok, err = pcall(fillMenu, ...)
        if not ok then log(err) end
    end)
end

Events.OnGameStart.Add(install)
