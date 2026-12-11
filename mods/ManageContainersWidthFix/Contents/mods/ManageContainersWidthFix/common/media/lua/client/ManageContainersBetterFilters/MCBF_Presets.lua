-- Manage Containers - Better Filters: column with every saved preset, a search box and a summary of each one.
require "ISUI/ISPanel"
require "ISUI/ISScrollingListBox"
require "ISUI/ISTextEntryBox"
require "ISUI/ISButton"
require "ManageContainersBetterFilters/MCBF_Core"
local M = ManageContainersBetterFilters

local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)

MCBFPresetsPanel = ISPanel:derive("MCBFPresetsPanel")
local P = MCBFPresetsPanel

local function count(list)
    local n = 0
    for _, v in ipairs(list or {}) do if v ~= nil and v ~= "" then n = n + 1 end end
    return n
end

function P:new(x, y, w, h, viewer)
    local o = ISPanel:new(x, y, w, h)
    setmetatable(o, self)
    self.__index = self
    o.viewer = viewer
    o.presets = {}
    o.background = true
    o.backgroundColor = { r = 0.08, g = 0.08, b = 0.09, a = 0.95 }
    o.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 0.6 }
    return o
end

function P:createChildren()
    ISPanel.createChildren(self)
    local pad = 4
    local rowH = FONT_HGT_SMALL + 4
    local y = pad + FONT_HGT_SMALL + pad

    self.search = ISTextEntryBox:new("", pad, y, self.width - pad * 2, rowH)
    self.search:initialise()
    self.search:instantiate()
    self.search:setClearButton(true)
    self.search.target = self
    self.search.onTextChangeFunction = function(target) target:applyFilter() end
    self.search:setPlaceholderText(getText("IGUI_MCBF_SearchTip"))
    self:addChild(self.search)
    y = y + rowH + pad

    local btnH = math.max(FONT_HGT_SMALL + 6, 20)
    local listH = self.height - y - btnH - pad * 3
    self.list = ISScrollingListBox:new(pad, y, self.width - pad * 2, listH)
    self.list:initialise()
    self.list:instantiate()
    self.list.itemheight = FONT_HGT_SMALL * 2 + 8
    self.list.font = UIFont.Small
    self.list.drawBorder = true
    self.list.doDrawItem = P.drawRow
    self.list:setOnMouseDoubleClick(self, P.onApply)
    self:addChild(self.list)

    local by = self.height - btnH - pad
    local function button(title, fn, x)
        local b = ISButton:new(x, by, 0, btnH, title, self, fn)
        b:initialise()
        b:instantiate()
        b.borderColor = { r = 0.7, g = 0.7, b = 0.7, a = 0.5 }
        b:setWidth(getTextManager():MeasureStringX(UIFont.Small, title) + 12)
        self:addChild(b)
        return b
    end
    self.btnApply = button(getText("IGUI_MCBF_Load"), P.onApplyButton, pad)
    self.btnSave = button(getText("UI_btn_save"), P.onSave, self.btnApply:getRight() + 6)
    self.btnDelete = button(getText("UI_btn_delete"), P.onDelete, self.btnSave:getRight() + 6)
    self.btnApply:setTooltip(getText("IGUI_MCBF_ApplyTip"))
    self.btnSave:setTooltip(getText("IGUI_MCBF_SaveTip"))
    self:reload()
end

function P:render()
    ISPanel.render(self)
    self:drawText(getText("IGUI_MCBF_Presets") .. " (" .. tostring(#self.presets) .. ")", 4, 4, 1, 1, 1, 1, UIFont.Small)
    if #self.list.items == 0 then
        local t = #self.presets == 0 and getText("IGUI_MCBF_NoPresets") or getText("IGUI_MCBF_NoMatch")
        self:drawText(t, self.list:getX() + 6, self.list:getY() + 6, 0.7, 0.7, 0.7, 1, UIFont.Small)
    end
    local sel = self:selected()
    local enabled = sel ~= nil
    self.btnApply:setEnable(enabled)
    self.btnDelete:setEnable(enabled)
end

function P:selected()
    local it = self.list.items[self.list.selected]
    return it and it.item or nil
end

function P:reload(selectName)
    local keep = selectName or (self:selected() and self:selected().name)
    self.presets = {}
    local okn, names = pcall(ContainerPreset.getPresets, ContainerPreset)
    if not okn or type(names) ~= "table" then names = {} end
    for _, name in ipairs(names) do
        local ok, data = pcall(ContainerPreset.loadPreset, ContainerPreset, name)
        if ok and type(data) == "table" then
            local labels = {}
            for _, k in ipairs(M.project(M.toCanon(data.containersFilters))) do table.insert(labels, M.label(k)) end
            table.sort(labels)
            local p = { name = name, data = data, labels = labels,
                nInc = count(data.Include), nExc = count(data.Exclude),
                cname = type(data.containerName) == "string" and data.containerName or "" }
            p.summary = getText("IGUI_MCBF_Summary", #labels, p.nInc, p.nExc)
            p.search = string.lower(name .. "\n" .. p.cname .. "\n" .. table.concat(labels, "\n"))
            table.insert(self.presets, p)
        end
    end
    table.sort(self.presets, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
    self:applyFilter(keep)
end

local function tooltipOf(p)
    local lines = {}
    if p.cname ~= "" then table.insert(lines, getText("IGUI_MCBF_ContainerName", p.cname)) end
    table.insert(lines, p.summary)
    local max = 25
    for i, l in ipairs(p.labels) do
        if i > max then
            table.insert(lines, getText("IGUI_MCBF_More", #p.labels - max))
            break
        end
        table.insert(lines, "- " .. l)
    end
    return table.concat(lines, " <LINE> ")
end

function P:applyFilter(keep)
    keep = keep or (self:selected() and self:selected().name)
    local text = string.lower(self.search and self.search:getInternalText() or "")
    self.list:clear()
    self.list:setScrollHeight(0)
    self.list:setYScroll(0)
    for _, p in ipairs(self.presets) do
        if text == "" or string.find(p.search, text, 1, true) then
            local it = self.list:addItem(p.name, p, tooltipOf(p))
            if keep and p.name == keep then self.list.selected = #self.list.items end
        end
    end
    if self.list.selected > #self.list.items then self.list.selected = #self.list.items > 0 and 1 or 0 end
end

function P.drawRow(list, y, item, alt)
    local h = item.height or list.itemheight
    if y + list:getYScroll() + h < 0 or y + list:getYScroll() >= list.height then return y + h end
    if list.selected == item.index then
        list:drawRect(0, y, list:getWidth(), h - 1, 0.35, 0.7, 0.35, 0.15)
    elseif list.mouseoverselected == item.index and list:isMouseOver() and not list:isMouseOverScrollBar() then
        list:drawRect(0, y, list:getWidth(), h - 1, 0.1, 1, 1, 1)
    end
    list:drawRectBorder(0, y, list:getWidth(), h, 0.5, list.borderColor.r, list.borderColor.g, list.borderColor.b)
    local p = item.item
    list:drawText(p.name, 6, y + 3, 1, 1, 1, 0.95, UIFont.Small)
    list:drawText(p.summary, 6, y + 4 + FONT_HGT_SMALL, 0.65, 0.65, 0.65, 0.9, UIFont.Small)
    return y + h
end

function P:onApply(p)
    p = p or self:selected()
    if not p then return end
    local w = self.viewer
    w.containerPresetDropdown:select(p.name)
    w:loadPreset()
end

function P:onApplyButton() self:onApply(self:selected()) end

function P:onSave()
    local w = self.viewer
    local p = self:selected()
    if p and w.textBoxName:getText() == "" then w.containerPresetDropdown:select(p.name) end
    w:showSavePopup()
end

function P:onDelete()
    local p = self:selected()
    if not p then return end
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local modal = ISModalDialog:new((sw - 230) / 2, (sh - 120) / 2, 230, 120,
        getText("UI_characreation_BuildDeletePrompt", p.name), true, self, P.onDeleteAnswer)
    modal.backgroundColor.a = 0.9
    modal:initialise()
    modal:setCapture(true)
    modal:addToUIManager()
    modal:setAlwaysOnTop(true)
    self.pendingDelete = p.name
end

function P:onDeleteAnswer(button)
    local name = self.pendingDelete
    self.pendingDelete = nil
    if button.internal ~= "YES" or not name then return end
    ContainerPreset:writePreset(name, "")
    self.viewer:refreshPresets()
end
