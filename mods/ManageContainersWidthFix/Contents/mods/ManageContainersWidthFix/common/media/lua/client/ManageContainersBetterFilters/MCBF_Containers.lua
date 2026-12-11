-- Manage Containers - Better Filters: column with the containers within reach, to switch between them without
-- closing the window, plus copy / paste / apply to identical containers and the category conflicts.
require "ISUI/ISPanel"
require "ISUI/ISScrollingListBox"
require "ISUI/ISButton"
require "ManageContainersBetterFilters/MCBF_Data"
local M = ManageContainersBetterFilters

local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)
local MARK = getTexture("media/ui/inventoryPanes/TransferToAssignedContainers.png")

MCBFContainersPanel = ISPanel:derive("MCBFContainersPanel")
local P = MCBFContainersPanel

function P:new(x, y, w, h, viewer)
    local o = ISPanel:new(x, y, w, h)
    setmetatable(o, self)
    self.__index = self
    o.viewer = viewer
    o.entries = {}
    o.lastScan = 0
    o.background = true
    o.backgroundColor = { r = 0.08, g = 0.08, b = 0.09, a = 0.95 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 0.6 }
    return o
end

local function currentObj(win)
    local c = win.containers and win.containers:size() > 0 and win.containers:get(0)
    return c and c:getParent() or nil
end
M.currentObj = currentObj

function P:createChildren()
    ISPanel.createChildren(self)
    local pad = 4
    local top = pad + FONT_HGT_SMALL + pad
    local btnH = math.max(FONT_HGT_SMALL + 6, 20)
    self.list = ISScrollingListBox:new(pad, top, self.width - pad * 2, self.height - top - btnH - pad * 3)
    self.list:initialise()
    self.list:instantiate()
    self.list.itemheight = math.max(FONT_HGT_SMALL * 2 + 8, 36)
    self.list.font = UIFont.Small
    self.list.drawBorder = true
    self.list.doDrawItem = P.drawRow
    self.list:setOnMouseDownFunction(self, P.onPick)
    self:addChild(self.list)

    local by = self.height - btnH - pad
    local x = pad
    local function button(title, tip, fn)
        local b = ISButton:new(x, by, 0, btnH, title, self, fn)
        b:initialise()
        b:instantiate()
        b.borderColor = { r = 0.7, g = 0.7, b = 0.7, a = 0.5 }
        b:setWidth(getTextManager():MeasureStringX(UIFont.Small, title) + 12)
        b:setTooltip(tip)
        self:addChild(b)
        x = b:getRight() + 6
        return b
    end
    self.btnCopy = button(getText("IGUI_MCBF_Copy"), getText("IGUI_MCBF_CopyTip"), P.onCopy)
    self.btnPaste = button(getText("IGUI_MCBF_Paste"), getText("IGUI_MCBF_PasteTip"), P.onPaste)
    self.btnSame = button(getText("IGUI_MCBF_ToSame"), getText("IGUI_MCBF_ToSameTip"), P.onApplySame)
    self:scan(true)
end

-- ---------------------------------------------------------------------------------------------------------------

local function entryName(obj, list, idx)
    local n = M.objName(obj)
    if list:size() > 1 then n = n .. " - " .. M.containerTitle(list:get(idx - 1)) end
    return n
end

-- categories (at this player's level) that other containers within reach already take
local function computeConflicts(win, entries)
    local out = {}
    local cur = currentObj(win)
    for _, e in ipairs(entries) do
        if e.obj ~= cur then
            local list = M.objContainers(e.obj)
            for i = 1, list:size() do
                local cfg = M.readConfig(e.obj, i)
                if #cfg.filters > 0 then
                    local name = entryName(e.obj, list, i)
                    for _, row in ipairs(M.project(M.toCanon(cfg.filters))) do
                        local l = out[row]
                        if not l then l = {}; out[row] = l end
                        table.insert(l, name)
                    end
                end
            end
        end
    end
    win.mcbfConflicts = out
end

function P:doScan(force)
    local now = getTimestampMs()
    if not force and now - self.lastScan < 1500 then return end
    self.lastScan = now
    local win = self.viewer
    local player = win.character
    local ok, entries = pcall(M.nearbyObjects, player)
    if not ok then entries = {} end
    local cur = currentObj(win)
    local found = false
    for _, e in ipairs(entries) do if e.obj == cur then found = true end end
    if cur and not found then table.insert(entries, 1, { obj = cur, dist = player:DistTo(cur:getX(), cur:getY()) }) end
    local sig = {}
    for _, e in ipairs(entries) do
        e.configured = M.isConfigured(e.obj)
        e.name = M.objName(e.obj)
        local inv = e.obj:getContainer()
        e.icon = inv and ContainerButtonIcons and ContainerButtonIcons[inv:getType()] or nil
        local lines = M.summaryLines(e.obj, 0)
        e.summary = e.configured and (lines[1] or "") or getText("IGUI_MCBF_NotConfigured")
        if #lines > 1 then e.summary = e.summary .. " (+" .. tostring(#lines - 1) .. ")" end
        e.tip = table.concat(M.summaryLines(e.obj, 12), " <LINE> ")
        table.insert(sig, tostring(e.obj) .. e.name .. e.summary)
    end
    sig = table.concat(sig, "|")
    pcall(computeConflicts, win, entries)
    if sig == self.sig and not force then return end
    self.sig = sig
    self.entries = entries
    local y = self.list:getYScroll()
    self.list:clear()
    self.list:setScrollHeight(0)
    for _, e in ipairs(entries) do
        self.list:addItem(e.name, e, e.tip ~= "" and e.tip or nil)
        if e.obj == cur then self.list.selected = #self.list.items end
    end
    self.list:setYScroll(y)
end

-- never lets an error break the window (and logs it once)
function P:scan(force)
    local ok, err = pcall(self.doScan, self, force)
    if not ok and not self.loggedError then
        self.loggedError = true
        print("[ManageContainersBetterFilters] " .. tostring(err))
    end
end

function P:prerender()
    ISPanel.prerender(self)
    if self:isReallyVisible() then self:scan(false) end
    local cur = currentObj(self.viewer)
    for i, it in ipairs(self.list.items) do
        if it.item.obj == cur then self.list.selected = i end
    end
    self.btnPaste:setEnable(M.clipboard ~= nil)
end

function P:render()
    ISPanel.render(self)
    self:drawText(getText("IGUI_MCBF_Nearby") .. " (" .. tostring(#self.entries) .. ")", 4, 4, 1, 1, 1, 1, UIFont.Small)
end

function P.drawRow(list, y, item, alt)
    local h = item.height or list.itemheight
    if y + list:getYScroll() + h < 0 or y + list:getYScroll() >= list.height then return y + h end
    local e = item.item
    if list.selected == item.index then
        list:drawRect(0, y, list:getWidth(), h - 1, 0.35, 0.7, 0.35, 0.15)
    elseif list.mouseoverselected == item.index and list:isMouseOver() and not list:isMouseOverScrollBar() then
        list:drawRect(0, y, list:getWidth(), h - 1, 0.1, 1, 1, 1)
    end
    list:drawRectBorder(0, y, list:getWidth(), h, 0.5, list.borderColor.r, list.borderColor.g, list.borderColor.b)
    local s = h - 8
    if e.icon then list:drawTextureScaledAspect(e.icon, 4, y + 4, s, s, 1, 1, 1, 1) end
    if e.configured and MARK then list:drawTextureScaledAspect(MARK, 4 + s - 12, y + h - 16, 12, 12, 1, 1, 1, 1) end
    local tx = 4 + s + 6
    list:drawText(e.name, tx, y + 3, 1, 1, 1, 0.95, UIFont.Small)
    local c = e.configured and 0.65 or 0.45
    list:drawText(e.summary, tx, y + 4 + FONT_HGT_SMALL, c, c, c, 0.9, UIFont.Small)
    return y + h
end

-- ---------------------------------------------------------------------------------------------------------------
-- switching container

local function switchTo(win, obj)
    win:setObject(M.objContainers(obj))
    if win.mcbfContainers then win.mcbfContainers:scan(true) end
end

function P:onPick(e)
    local win = self.viewer
    if not e or e.obj == currentObj(win) then return end
    if not win:hasUnsavedChanges() then switchTo(win, e.obj) return end
    self.pendingSwitch = e.obj
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local modal = ISModalDialog:new((sw - 280) / 2, (sh - 130) / 2, 280, 130, getText("IGUI_MCBF_SwitchUnsaved"), true, self,
        P.onSwitchAnswer)
    modal.backgroundColor.a = 0.9
    modal:initialise()
    modal:setCapture(true)
    modal:addToUIManager()
    modal:setAlwaysOnTop(true)
    modal.yes:setTitle(getText("UI_btn_save"))
    modal.no:setTitle(getText("UI_btn_Discard"))
end

function P:onSwitchAnswer(button)
    local obj = self.pendingSwitch
    self.pendingSwitch = nil
    if not obj then return end
    if button.internal == "YES" then self.viewer:saveChanges() end
    switchTo(self.viewer, obj)
end

-- ---------------------------------------------------------------------------------------------------------------
-- copy / paste / apply to identical containers

-- setup the window has now for container idx (the active tab, an edited tab or what is saved)
function M.windowConfig(win, idx)
    local active = win.panel:getActiveViewIndex()
    local work
    if idx == active then work = win:getCurrentTabWorkingData()
    else work = win.pendingContainerData and win.pendingContainerData[idx] end
    if work then
        local cfg = { filters = {}, include = {}, exclude = {} }
        for _, k in ipairs(work.containersFilters or {}) do table.insert(cfg.filters, k) end
        for k in pairs(work.exclusiveSelection.Include or {}) do cfg.include[k] = true end
        for k in pairs(work.exclusiveSelection.Exclude or {}) do cfg.exclude[k] = true end
        return cfg
    end
    return M.readConfig(currentObj(win), idx)
end

function M.showExclusive(win)
    for setName, itemList in pairs(win.exclusiveSelection) do
        local view = win.advPanel:getView(setName)
        if view then
            view.datas:clear()
            for itemName in pairs(itemList) do
                local item = getScriptManager():getItem(itemName)
                if item then view.datas:addItem(item:getDisplayName(), item) else itemList[itemName] = nil end
            end
        end
    end
end

-- puts a setup in the window (it is saved with the Save button, like any other change)
function M.loadIntoWindow(win, cfg)
    win.mcbfBase = M.toCanon(cfg.filters)
    win.categoryListBox:clearSelection()
    win.categoryListBox:setSelectedByValues(cfg.filters)
    local inc, exc = {}, {}
    for k in pairs(cfg.include or {}) do inc[k] = true end
    for k in pairs(cfg.exclude or {}) do exc[k] = true end
    win.exclusiveSelection = { Include = inc, Exclude = exc }
    M.showExclusive(win)
    win.mcbfCov = nil
end

local function say(win, text)
    local p = win.character
    if p and p.setHaloNote then p:setHaloNote(text, 200, 220, 255, 300) end
end

function P:onCopy()
    local win = self.viewer
    local idx = win.panel:getActiveViewIndex()
    M.clipboard = M.windowConfig(win, idx)
    M.clipboard.from = entryName(currentObj(win), win.containers, idx)
    say(win, getText("IGUI_MCBF_Copied", M.clipboard.from))
end

function P:onPaste()
    if not M.clipboard then return end
    M.loadIntoWindow(self.viewer, M.clipboard)
end

local function identical(win)
    local cur = currentObj(win)
    local sprite = M.spriteName(cur)
    local n = win.containers:size()
    local out = {}
    if not sprite then return out end
    for _, e in ipairs(M.nearbyObjects(win.character)) do
        if e.obj ~= cur and M.spriteName(e.obj) == sprite and M.objContainers(e.obj):size() == n then
            table.insert(out, e.obj)
        end
    end
    return out
end

function P:onApplySame()
    local win = self.viewer
    local targets = identical(win)
    if #targets == 0 then
        say(win, getText("IGUI_MCBF_NoSame"))
        return
    end
    self.sameTargets = targets
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local modal = ISModalDialog:new((sw - 300) / 2, (sh - 140) / 2, 300, 140, getText("IGUI_MCBF_ToSameAsk", #targets), true, self,
        P.onApplySameAnswer)
    modal.backgroundColor.a = 0.9
    modal:initialise()
    modal:setCapture(true)
    modal:addToUIManager()
    modal:setAlwaysOnTop(true)
end

function P:onApplySameAnswer(button)
    local targets = self.sameTargets
    self.sameTargets = nil
    if button.internal ~= "YES" or not targets then return end
    local win = self.viewer
    local cfgs = {}
    for i = 1, win.containers:size() do cfgs[i] = M.windowConfig(win, i) end
    for _, obj in ipairs(targets) do
        for i, cfg in ipairs(cfgs) do M.writeConfig(obj, i, cfg) end
        M.transmit(obj)
    end
    say(win, getText("IGUI_MCBF_ToSameDone", #targets))
    self:scan(true)
end
