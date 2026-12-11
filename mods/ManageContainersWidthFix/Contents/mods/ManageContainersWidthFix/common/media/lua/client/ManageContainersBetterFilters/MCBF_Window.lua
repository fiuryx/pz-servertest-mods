-- Manage Containers - Better Filters: patches for the "Configure container" window, its advanced view and
-- "Put in assigned containers". Installed at game start, once Manage Containers' files are loaded.
require "ManageContainersBetterFilters/MCBF_Core"
require "ManageContainersBetterFilters/MCBF_Presets"
require "ManageContainersBetterFilters/MCBF_Containers"
require "ManageContainersBetterFilters/MCBF_Extras"
require "ManageContainersBetterFilters/MCBF_Groups"
local M = ManageContainersBetterFilters
M.transferDepth = 0

local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)

local function log(msg) print("[ManageContainersBetterFilters] " .. tostring(msg)) end

-- ---------------------------------------------------------------------------------------------------------------
-- Category list of the window

-- add rows for keys the list does not have (categories only set on item instances, old keys of a removed mod...)
local function ensureRows(win, keys)
    local lb = win.categoryListBox
    if not lb then return end
    local all = lb.allItems or lb.items
    local have = {}
    for _, it in ipairs(all) do have[it.item] = true end
    local added = false
    local filtered = lb.allItems ~= nil and lb.allItems ~= lb.items
    for _, k in ipairs(keys) do
        if type(k) == "string" and k ~= "" and not have[k] then
            have[k] = true
            if filtered then
                local shown = lb.items
                lb.items = lb.allItems
                lb:addItem(M.label(k), k)
                lb.items = shown
            else
                lb:addItem(M.label(k), k)
            end
            added = true
        end
    end
    if added then
        if filtered then
            local shown = lb.items
            lb.items = lb.allItems
            lb:sort()
            lb.items = shown
            lb:filterByText(win.filterCategoryTextBox and win.filterCategoryTextBox:getInternalText() or "")
        else
            lb:sort()
        end
    end
end

local function selectedRows(win)
    local rows = {}
    for _, it in ipairs(win.categoryListBox:getSelectedItems()) do table.insert(rows, it.item) end
    return rows
end

-- full-detail set the window has now for the active tab
local function workingSet(win)
    return M.fromSelection(selectedRows(win), win.mcbfBase)
end

-- move the rows under the old preset combo up, once that combo is hidden
local function compactSimplePanel(win)
    local combo = win.containerPresetDropdown
    local search = win.filterCategoryTextBox
    if not combo or not search or not win.simplePanel then return end
    local comboY = combo:getY()
    local dy = search:getY() - comboY
    if dy <= 0 then return end
    local hide = { combo, win.applyPresetButton, win.savePresetButton, win.deletePresetButton }
    local hidden = {}
    for _, c in ipairs(hide) do
        if c then c:setVisible(false); hidden[c] = true end
    end
    for _, c in pairs(win.simplePanel:getChildren()) do
        if not hidden[c] then
            local cy = c:getY()
            if math.abs(cy - comboY) < 2 and c:getX() < combo:getX() then
                c:setVisible(false) -- "Presets:" label
            elseif cy >= search:getY() - 1 then
                c:setY(cy - dy)
            end
        end
    end
    win.simplePanel:setHeight(win.simplePanel:getHeight() - dy)
    win.panel:setY(win.panel:getY() - dy)
    win.panel:setHeight(win.panel:getHeight() + dy)
    local lb = win.categoryListBox
    lb:setHeight(lb:getHeight() + dy)
    if lb.vscroll then lb.vscroll:setHeight(lb:getHeight()) end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Advanced view: the fixed tabs (all, included, excluded, container) stay as tabs with translated names; the one
-- tab per script module is replaced by a combo with search that lists the mods by their readable name.

local FIXED_TABS = { All = "IGUI_MCBF_TabAll", Include = "IGUI_MCBF_TabInclude", Exclude = "IGUI_MCBF_TabExclude",
    Container = "IGUI_MCBF_TabContainer" }

local function modNameOf(moduleName, items)
    if moduleName == "Base" then return getText("IGUI_MCBF_TabBase") end
    if type(items) ~= "table" then return nil end
    for i = 1, math.min(#items, 20) do
        local it = items[i]
        local id = it and it.getModID and it:getModID()
        if id and id ~= "" and id ~= "pz-vanilla" then
            local info = getModInfoByID(id)
            local name = info and info:getName()
            if name and name ~= "" then return name end
        end
    end
    return nil
end

-- tabs drawn and clickable: the fixed ones, plus the mod chosen in the combo while it is shown
local function visibleTabs(adv)
    local out = {}
    for _, v in ipairs(adv.viewList) do
        if FIXED_TABS[v.name] or v == adv.activeView then table.insert(out, v) end
    end
    return out
end

-- labels: only while drawing (Manage Containers looks tabs up by their real names when one is activated)
local function withVisibleTabs(adv, labels, fn, ...)
    local all = adv.viewList
    local shown = visibleTabs(adv)
    adv.viewList = shown
    local saved = {}
    if labels then
        for i, v in ipairs(shown) do saved[i] = v.name; v.name = v.mcbfLabel or v.name end
    end
    local ok, r = pcall(fn, adv, ...)
    if labels then
        for i, v in ipairs(shown) do v.name = saved[i] end
    end
    if adv.viewList == shown then adv.viewList = all end
    if not ok then log(r) end
    return r
end

local function setupModTabs(win)
    local adv = win.advPanel
    if not adv or not adv.viewList then return end
    local mods, used = {}, {}
    for _, v in ipairs(adv.viewList) do
        local label
        if FIXED_TABS[v.name] then
            label = getText(FIXED_TABS[v.name])
        else
            local ok, n = pcall(modNameOf, v.name, win.module and win.module[v.name])
            label = (ok and n) or v.name
            if used[label] then label = label .. " (" .. v.name .. ")" end
            used[label] = true
            table.insert(mods, { label = label, name = v.name, count = win.module and win.module[v.name] and #win.module[v.name] or 0 })
        end
        v.mcbfLabel = label
        v.tabWidth = getTextManager():MeasureStringX(UIFont.Small, label) + adv.tabPadX
    end
    table.sort(mods, function(x, y) return string.lower(x.label) < string.lower(y.label) end)

    adv.render = function(self) withVisibleTabs(self, true, ISTabPanel.render) end
    adv.onMouseDown = function(self, x, y) return withVisibleTabs(self, false, ISTabPanel.onMouseDown, x, y) end
    adv.onMouseWheel = function(self, del) return withVisibleTabs(self, false, ISTabPanel.onMouseWheel, del) end

    local btn = win.applyContainerItemCatButton
    local w = math.floor(280 * ISConfigureContainerWindow.UIScaleFactor())
    local combo = ISComboBox:new(adv:getRight() - w, btn and btn:getY() or adv:getY() - FONT_HGT_SMALL - 4, w,
        FONT_HGT_SMALL + 2, win, function(target, box)
            local name = box:getOptionData(box.selected)
            if name then target.advPanel:activateView(name) end
        end)
    combo:initialise()
    combo:instantiate()
    combo:setEditable(true)
    combo:addOptionWithData(getText("IGUI_MCBF_PickMod", #mods), nil)
    for _, m in ipairs(mods) do
        combo:addOptionWithData(m.label .. " (" .. tostring(m.count) .. ")", m.name, getText("IGUI_MCBF_ModTip", m.name))
    end
    combo.selected = 1
    win:addChild(combo)
    win.mcbfModCombo = combo
    local origPre = combo.prerender
    combo.prerender = function(self)
        -- back to the first option when a fixed tab is chosen
        local av = win.advPanel.activeView
        if av and FIXED_TABS[av.name] and not self.expanded and self.selected ~= 1 then self.selected = 1 end
        return origPre(self)
    end
end

local function setupWindow(win)
    local lb = win.categoryListBox
    local baseSelect = MultiSelectListbox.setSelectedByValues
    -- every list of categories that reaches the window (saved, preset, from items) is shown at this player's level
    lb.setSelectedByValues = function(self, values)
        local rows = M.project(M.toCanon(values))
        ensureRows(win, rows)
        baseSelect(self, rows)
    end
    if M.caec() then ensureRows(win, M.allCurrentKeys()) end

    local ok, err = pcall(compactSimplePanel, win)
    if not ok then log(err) end
    ok, err = pcall(setupModTabs, win)
    if not ok then log(err) end
    ok, err = pcall(M.setupGroups, win)
    if not ok then log(err) end

    -- side column: containers within reach on top, saved presets below
    local titleH = win:titleBarHeight()
    local w = math.floor(240 * ISConfigureContainerWindow.UIScaleFactor())
    local total = win:getHeight() - titleH - 4
    local h1 = math.floor(total * 0.55)
    -- each part on its own, so a failure in one does not take the others with it
    ok, err = pcall(function()
        local c = MCBFContainersPanel:new(win:getWidth(), titleH + 2, w, h1 - 2, win)
        c:initialise()
        win:addChild(c)
        win.mcbfContainers = c
    end)
    if not ok then log(err) end
    ok, err = pcall(function()
        local p = MCBFPresetsPanel:new(win:getWidth(), titleH + 2 + h1, w, total - h1, win)
        p:initialise()
        win:addChild(p)
        win.mcbfPresets = p
    end)
    if not ok then log(err) end
    -- containers can be switched within the Range radius: do not close the window as soon as one is 10 tiles away
    local R = ManageContainersRange
    if R and R.radius and R.enabled("Enabled") then win.closeWinDistance = math.max(win.closeWinDistance or 10, R.radius() + 3) end
    ok, err = pcall(M.setupWindowExtras, win)
    if not ok then log(err) end
    win:onToggleAdvance(1, win.toggleAdvance:isSelected(1))
    win:refreshSelection()
end

-- ---------------------------------------------------------------------------------------------------------------
-- Advanced view

local function coveredSet(viewer)
    local now = getTimestampMs()
    local c = viewer.mcbfCov
    if not c or now - c.t > 200 then
        local rows = selectedRows(viewer)
        local rowSet = {}
        for _, r in ipairs(rows) do rowSet[r] = true end
        c = { t = now, set = M.fromSelection(rows, viewer.mcbfBase), rows = rowSet }
        viewer.mcbfCov = c
    end
    return c
end

-- is this script item already stored by the categories selected in the window?
function M.covered(viewer, scriptItem)
    if not viewer or not viewer.categoryListBox or not scriptItem then return false end
    local c = coveredSet(viewer)
    local h = M.hoarderOf(scriptItem)
    if h then return c.set[h] == true end
    local cat = scriptItem:getDisplayCategory()
    return cat ~= nil and (c.set[cat] == true or c.rows[cat] == true)
end

local ANY, NONECAT, SEL = "\1any", "\1none", "\1sel"

local function patchAdvanced()
    local IE = ISItemsIncludeExclude
    if not IE or IE.mcbfPatched then return end
    IE.mcbfPatched = true

    local origDraw = IE.drawDatas
    IE.drawDatas = function(self, y, item, alt)
        local viewer = self.parent and self.parent.viewer
        local sy = y + self:getYScroll()
        if viewer and item and item.item and sy + self.itemheight >= 0 and sy < self.height then
            local id = viewer.getItemID and viewer:getItemID(item.item)
            local inc = id and viewer.exclusiveSelection and viewer.exclusiveSelection.Include and viewer.exclusiveSelection.Include[id]
            local exc = id and viewer.exclusiveSelection and viewer.exclusiveSelection.Exclude and viewer.exclusiveSelection.Exclude[id]
            if not inc and not exc and M.covered(viewer, item.item) then
                self:drawRect(0, y, self:getWidth(), self.itemheight, 0.2, 0.25, 0.5, 1.0)
            end
        end
        return origDraw(self, y, item, alt)
    end

    local origRender = IE.render
    IE.render = function(self)
        origRender(self)
        if not self.datas then return end
        local y = self.datas.y + self.datas.height + 5 + FONT_HGT_SMALL
        local s = FONT_HGT_SMALL - 4
        local x = 0
        self:drawRect(x, y + 2, s, s, 0.6, 0.25, 0.5, 1.0)
        self:drawText(getText("IGUI_MCBF_LegendCat"), x + s + 4, y, 0.8, 0.8, 0.8, 1, UIFont.Small)
        x = x + s + 16 + getTextManager():MeasureStringX(UIFont.Small, getText("IGUI_MCBF_LegendCat"))
        self:drawRect(x, y + 2, s, s, 0.6, 0.2, 0.8, 0.6)
        self:drawText(getText("IGUI_Include"), x + s + 4, y, 0.8, 0.8, 0.8, 1, UIFont.Small)
        x = x + s + 16 + getTextManager():MeasureStringX(UIFont.Small, getText("IGUI_Include"))
        self:drawRect(x, y + 2, s, s, 0.6, 0.8, 0.2, 0.6)
        self:drawText(getText("IGUI_Exclude"), x + s + 4, y, 0.8, 0.8, 0.8, 1, UIFont.Small)
    end

    -- category filter with translated names and "selected categories"
    local origInit = IE.initList
    IE.initList = function(self, module)
        origInit(self, module)
        local combo = self.filterWidgetMap and self.filterWidgetMap.DisplayCategory
        if not combo then return end
        local cats = {}
        for i = 3, #combo.options do table.insert(cats, combo:getOptionText(i)) end
        table.sort(cats, function(a, b) return M.label(a) < M.label(b) end)
        combo:clear()
        combo:addOptionWithData(getText("IGUI_MCBF_AnyCat"), ANY)
        combo:addOptionWithData(getText("IGUI_MCBF_NoCat"), NONECAT)
        combo:addOptionWithData(getText("IGUI_MCBF_SelCats"), SEL)
        for _, c in ipairs(cats) do combo:addOptionWithData(M.label(c), c) end
        combo.selected = 1
    end

    local origFilter = IE.filterDisplayCategory
    IE.filterDisplayCategory = function(self, widget, scriptItem)
        local d = widget:getOptionData(widget.selected)
        if d == nil then return origFilter(self, widget, scriptItem) end
        if d == ANY then return true end
        if d == NONECAT then return scriptItem:getDisplayCategory() == nil end
        if d == SEL then return M.covered(widget.parent and widget.parent.viewer, scriptItem) end
        return scriptItem:getDisplayCategory() == d
    end

    -- "Category" button: adds the categories of the selected items to the window's selection
    IE.onSetCategoryMouseDown = function(self, button, x, y)
        local viewer = self.viewer
        local sel = self.datas:getSelectedItems()
        self.datas:clearSelection()
        local set = workingSet(viewer)
        for _, it in ipairs(sel) do
            local si = it.item
            local k = M.hoarderOf(si) or si:getDisplayCategory()
            if not k then
                local ok, inst = pcall(instanceItem, si)
                if ok and inst then k = inst:getDisplayCategory() or inst:getCategory() end
            end
            if k then set[k] = true end
        end
        viewer.mcbfBase = set
        viewer.categoryListBox:setSelectedByValues(M.setToList(set))
    end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Window

local function patchWindow()
    local W = ISConfigureContainerWindow
    if W.mcbfPatched then return end
    W.mcbfPatched = true

    local origCC = W.createChildren
    function W:createChildren()
        origCC(self)
        local ok, err = pcall(setupWindow, self)
        if not ok then log(err) end
    end

    local origSetObject = W.setObject
    function W:setObject(newContainers)
        origSetObject(self, newContainers)
        if self.mcbfContainers then self.mcbfContainers:scan(true) end
    end

    local origToggle = W.onToggleAdvance
    function W:onToggleAdvance(index, selected)
        origToggle(self, index, selected)
        local p = self.mcbfPresets
        if p then
            -- the advanced controls sit where the presets column goes when the advanced view is off
            if self.advancePanel then self.advancePanel:setVisible(selected) end
            if self.applyContainerItemCatButton then self.applyContainerItemCatButton:setVisible(selected) end
            if self.mcbfModCombo then self.mcbfModCombo:setVisible(selected) end
            self:setWidth(self:getWidth() + p:getWidth())
            p:setX(self:getWidth() - p:getWidth())
            if self.mcbfContainers then self.mcbfContainers:setX(self:getWidth() - p:getWidth()) end
            local sw = getCore():getScreenWidth()
            if self:getX() + self:getWidth() > sw then self:setX(math.max(0, sw - self:getWidth() - 10)) end
        end
    end

    -- remember what the active tab has saved, to keep finer categories a coarser level cannot show
    local origRefresh = W.refreshSelection
    function W:refreshSelection()
        -- Manage Containers puts the advanced view back to its last saved state every time the selection is
        -- refreshed (another container from the side column, another tab): keep it as the player left it.
        local tick = self.toggleAdvance
        local keepAdv = nil
        if self.mcbfShown and tick then keepAdv = tick:isSelected(1) == true end
        origRefresh(self)
        self.mcbfShown = true
        if keepAdv ~= nil and tick:isSelected(1) ~= keepAdv then
            tick:setSelected(1, keepAdv)
            self:onToggleAdvance(1, keepAdv)
        end
        local idx = self.panel:getActiveViewIndex()
        local pending = self.pendingContainerData and self.pendingContainerData[idx]
        local list
        if pending then
            list = pending.containersFilters
        else
            local parent = self.containers:get(0):getParent()
            local d = parent and W.getContainerData(parent, idx, self.legacyPlayerUUID)
            list = d and d.containersFilters and d.containersFilters[idx]
        end
        self.mcbfBase = M.toCanon(list)
        self.mcbfCov = nil
    end

    -- what gets stashed, saved and compared: full-detail keys
    local origWorking = W.getCurrentTabWorkingData
    function W:getCurrentTabWorkingData()
        local d = origWorking(self)
        d.containersFilters = M.setToList(M.fromSelection(d.containersFilters, self.mcbfBase))
        return d
    end

    local function keysOf(t)
        local s = {}
        for k in pairs(t or {}) do s[k] = true end
        return s
    end

    function W:hasUnsavedChanges()
        if self.prevContainersCount == 0 then return false end
        local parent = self.containers:get(0):getParent()
        if parent == nil then return false end
        local saved = parent:getModData()[MCContainerDataKey] or {}
        if self.textBoxName:getText() ~= (saved.containerName or "") then return true end
        local active = self.panel:getActiveViewIndex()
        local touched = { [active] = true }
        for i in pairs(self.pendingContainerData or {}) do touched[i] = true end
        for i in pairs(touched) do
            local work = (i == active) and self:getCurrentTabWorkingData() or self.pendingContainerData[i]
            local sf = (saved.containersFilters and saved.containersFilters[i]) or {}
            local se = (saved.exclusiveSelection and saved.exclusiveSelection[i]) or {}
            if not M.sameSet(M.toCanon(work.containersFilters), M.toCanon(sf)) then return true end
            if not M.sameSet(keysOf(work.exclusiveSelection.Include), keysOf(se.Include)) then return true end
            if not M.sameSet(keysOf(work.exclusiveSelection.Exclude), keysOf(se.Exclude)) then return true end
        end
        return false
    end

    -- presets keep full-detail keys too
    function W:writeCurrentPreset(presetName)
        local includeData, excludeData = {}, {}
        for itemName in pairs(self.exclusiveSelection.Include) do table.insert(includeData, itemName) end
        for itemName in pairs(self.exclusiveSelection.Exclude) do table.insert(excludeData, itemName) end
        local data = {
            containersFilters = self:getCurrentTabWorkingData().containersFilters,
            Include = includeData,
            Exclude = excludeData,
            containerName = self.textBoxName:getText(),
            advanceView = self.toggleAdvance:isSelected(1),
        }
        ContainerPreset:writePreset(presetName, presetName .. "=" .. ContainerPreset:serializedContainerPreset(data))
        self:refreshPresets(presetName)
    end

    local origLoad = W.loadPreset
    function W:loadPreset()
        local name = self.containerPresetDropdown:getSelectedText()
        origLoad(self)
        local ok, data = pcall(ContainerPreset.loadPreset, ContainerPreset, name)
        if ok and type(data) == "table" then
            self.mcbfBase = M.toCanon(data.containersFilters)
            self.categoryListBox:setSelectedByValues(data.containersFilters)
            self.mcbfCov = nil
        end
    end

    local origPresets = W.refreshPresets
    function W:refreshPresets(selectPresetName)
        origPresets(self, selectPresetName)
        if self.mcbfPresets then self.mcbfPresets:reload(selectPresetName) end
    end

    -- "Set categories from container": uses the full-detail category of each item
    function W:onApplyContainerItemCat()
        local idx = self.panel:getActiveViewIndex()
        local container = self.containers:get(idx - 1)
        if not container then return end
        local shift = Keyboard.isKeyDown(Keyboard.KEY_LSHIFT) or Keyboard.isKeyDown(Keyboard.KEY_RSHIFT)
        local set = shift and workingSet(self) or {}
        local items = container:getItems()
        for i = 0, items:size() - 1 do
            local it = items:get(i)
            local k = M.hoarderOf(it) or it:getDisplayCategory() or it:getCategory()
            if k then set[k] = true end
        end
        self.mcbfBase = set
        self.categoryListBox:setSelectedByValues(M.setToList(set))
        self.mcbfCov = nil
    end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Putting items away

-- while putting items away, containers answer with their keys at every level, so they match this player's items
local function patchData()
    local W = ISConfigureContainerWindow
    if W.mcbfDataPatched then return end
    W.mcbfDataPatched = true
    local orig = W.getContainerData
    W.getContainerData = function(container, idx, uuid)
        local d = orig(container, idx, uuid)
        if M.transferDepth <= 0 or type(d) ~= "table" or type(d.containersFilters) ~= "table" then return d end
        local copy = {}
        for k, v in pairs(d) do copy[k] = v end
        local filters, sets = {}, {}
        for i, list in pairs(d.containersFilters) do
            local H = M.toCanon(list)
            local ex = {}
            for k in pairs(H) do ex[k] = true end
            for _, c in ipairs(M.project(H)) do ex[c] = true end
            filters[i] = M.setToList(ex)
            sets[i] = H
        end
        copy.containersFilters = filters
        copy.mcbfSets = sets
        return copy
    end
    -- Manage Containers - Range checks each item against the full-detail keys
    if ManageContainersRange then ManageContainersRange.itemInSet = M.itemInSet end
end

-- wrapped last (first tick of the game), so it is the outer call of every other mod's version
local function patchTransfer()
    local C = ISInventoryPaneContextMenu
    if not C or not C.TransferItems or C.mcbfPatched then return end
    C.mcbfPatched = true
    local orig = C.TransferItems
    C.TransferItems = function(...)
        M.transferDepth = M.transferDepth + 1
        local ok, err = pcall(orig, ...)
        M.transferDepth = M.transferDepth - 1
        if not ok then log(err) end
    end
end

local function install()
    pcall(require, "ManageContainers/ConfigureContainer/ISConfigureContainerWindow")
    pcall(require, "ManageContainers/ConfigureContainer/ISConfigureContainerWindow_Items")
    pcall(require, "ManageContainers/ConfigureContainer/ISConfigureContainerWindow_Preset")
    pcall(require, "ManageContainers/ISItemsIncludeExclude")
    pcall(require, "ManageContainers/ContainerPreset")
    pcall(require, "ManageContainers/ISInventoryPaneContextMenu")
    if not ISConfigureContainerWindow or not ISConfigureContainerWindow.getContainerData or not ContainerPreset
        or not MultiSelectListbox then
        log("Manage Containers not found, nothing installed")
        return
    end
    local steps = { patchWindow, patchAdvanced, patchData }
    for _, f in ipairs(steps) do
        local ok, err = pcall(f)
        if not ok then log(err) end
    end
    local function later()
        Events.OnTick.Remove(later)
        local ok, err = pcall(patchTransfer)
        if not ok then log(err) end
    end
    Events.OnTick.Add(later)
    log("installed" .. (M.caec() and " (Extended Categories found)" or ""))
end

Events.OnGameStart.Add(install)
