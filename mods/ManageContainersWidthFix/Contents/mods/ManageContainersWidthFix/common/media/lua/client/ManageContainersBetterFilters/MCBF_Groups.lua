-- Manage Containers - Plus: the category list grouped by main category ("Material", "Arma"...), each group folded
-- under a header that shows how many of its categories are selected. The main category itself is listed again
-- inside its group. While searching, the list is flat as before.
require "ManageContainersBetterFilters/MCBF_Core"
local M = ManageContainersBetterFilters

local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)

-- "Material - Madera - Caja" -> "Material", "Madera - Caja"; "Material / Arma - Hacha" -> "Material", "Arma - Hacha"
local function split(text)
    local s, e = string.find(text, "%s[%-/]%s")
    if not s then return text, nil end
    return string.sub(text, 1, s - 1), string.sub(text, e + 1)
end
M.splitCategoryLabel = split

local function rebuild(lb)
    local all = lb.allItems or lb.items
    lb.allItems = all
    local order, groups = {}, {}
    for _, row in ipairs(all) do
        local g, rest = split(row.text or "")
        local grp = groups[g]
        if not grp then
            grp = { name = g, rows = {} }
            groups[g] = grp
            table.insert(order, grp)
        end
        row.mcbfRest = rest
        table.insert(grp.rows, row)
    end
    lb.mcbfHeaders = lb.mcbfHeaders or {}
    lb.mcbfOpen = lb.mcbfOpen or {}
    local items, h = {}, 0
    local function push(row)
        row.height = row.height or lb.itemheight
        table.insert(items, row)
        row.index = #items
        h = h + row.height
    end
    for _, grp in ipairs(order) do
        if #grp.rows == 1 then
            grp.rows[1].mcbfChild = false
            push(grp.rows[1])
        else
            local head = lb.mcbfHeaders[grp.name]
            if not head then
                head = { text = grp.name, item = "\1group:" .. grp.name, isHeader = true }
                lb.mcbfHeaders[grp.name] = head
            end
            head.selected = false
            head.group = grp
            push(head)
            if lb.mcbfOpen[grp.name] then
                -- the main category first, then its subcategories
                table.sort(grp.rows, function(a, b)
                    if (a.mcbfRest == nil) ~= (b.mcbfRest == nil) then return a.mcbfRest == nil end
                    return string.lower(a.mcbfRest or "") < string.lower(b.mcbfRest or "")
                end)
                for _, row in ipairs(grp.rows) do
                    row.mcbfChild = true
                    push(row)
                end
            end
        end
    end
    lb.items = items
    lb.count = #items
    lb:setScrollHeight(h)
    lb.joyPadSelected = -1
end
M.rebuildGroups = rebuild

local function headerCounts(head)
    local sel = 0
    for _, row in ipairs(head.group and head.group.rows or {}) do
        if row.selected then sel = sel + 1 end
    end
    return sel, head.group and #head.group.rows or 0
end

local function drawRow(lb, y, item, alt)
    local h = item.height or lb.itemheight
    if y + lb:getYScroll() + h < 0 or y + lb:getYScroll() >= lb.height then return y + h end
    lb:setStencilRect(0, 0, lb.width - lb.vscroll.width, lb.height)
    local padY = lb.itemPadY or (h - lb.fontHgt) / 2
    if item.isHeader then
        local sel, total = headerCounts(item)
        if sel > 0 then
            lb:drawRect(0, y, lb:getWidth(), h - 1, 0.22, 0.7, 0.35, 0.15)
            lb:drawRect(0, y, 5, h - 1, 0.9, 0.85, 0.45, 0.15)
        else
            lb:drawRect(0, y, lb:getWidth(), h - 1, 0.25, 0.15, 0.15, 0.17)
        end
        lb:drawRectBorder(0, y, lb:getWidth(), h, 0.5, lb.borderColor.r, lb.borderColor.g, lb.borderColor.b)
        local open = lb.mcbfOpen and lb.mcbfOpen[item.text]
        lb:drawText(open and "-" or "+", 12, y + padY, 0.8, 0.8, 0.8, 0.9, lb.font)
        lb:drawText(item.text, 30, y + padY, 1, 1, 1, 0.95, lb.font)
        local t = "(" .. tostring(sel) .. "/" .. tostring(total) .. ")"
        local tx = 30 + getTextManager():MeasureStringX(lb.font, item.text) + 8
        local c = sel > 0 and 1 or 0.55
        lb:drawText(t, tx, y + padY + (lb.fontHgt - FONT_HGT_SMALL) / 2, c, sel > 0 and 0.7 or c, sel > 0 and 0.3 or c, 0.9, UIFont.Small)
    else
        if item.selected then lb:drawRect(0, y, lb:getWidth(), h - 1, 0.3, 0.7, 0.35, 0.15) end
        local r, g, b, th = lb.borderColor.r, lb.borderColor.g, lb.borderColor.b, 0.5
        if item.index == lb.joyPadSelected then r, g, b, th = 0.2, 1, 1, 2 end
        lb:drawRectBorder(0, y, lb:getWidth(), h, th, r, g, b)
        if item.mcbfChild then
            lb:drawRect(0, y, 4, h - 1, 0.5, 0.4, 0.4, 0.45)
            lb:drawText(item.mcbfRest or item.text, 34, y + padY, 0.9, 0.9, 0.9, 0.9, lb.font)
        else
            lb:drawText(item.text, 15, y + padY, 0.9, 0.9, 0.9, 0.9, lb.font)
        end
    end
    lb:clearStencilRect()
    return y + h
end

local function grouped(lb)
    return lb.allItems ~= nil and lb.mcbfGrouped and (lb.mcbfSearch == nil or lb.mcbfSearch == "")
end

function M.setupGroups(win)
    local lb = win.categoryListBox
    if not lb or lb.mcbfGroups then return end
    lb.mcbfGroups = true
    lb.allItems = lb.allItems or lb.items
    lb.mcbfGrouped = true

    local origFilter = lb.filterByText
    lb.filterByText = function(self, text)
        self.mcbfSearch = text
        if text == nil or text == "" then
            rebuild(self)
        else
            for _, row in ipairs(self.allItems or {}) do row.mcbfChild = false end
            origFilter(self, text)
            for i, row in ipairs(self.items) do row.index = i end
        end
    end

    lb.doDrawItem = drawRow

    local origDown = lb.onMouseDown
    lb.onMouseDown = function(self, x, y)
        if #self.items == 0 then return end
        local row = self:rowAt(x, y)
        local it = self.items[row]
        if it and it.isHeader then
            self.mcbfOpen[it.text] = not self.mcbfOpen[it.text]
            local scroll = self:getYScroll()
            rebuild(self)
            self:setYScroll(scroll)
            return
        end
        return origDown(self, x, y)
    end

    -- right click on a group: select all its categories, or clear them when they are all selected
    lb.onRightMouseDown = function(self, x, y) return true end
    lb.onRightMouseUp = function(self, x, y)
        local it = self.items[self:rowAt(x, y)]
        if not it or not it.isHeader or not it.group then return true end
        local sel, total = headerCounts(it)
        local value = sel < total
        for _, row in ipairs(it.group.rows) do row.selected = value end
        win.mcbfCov = nil
        return true
    end

    rebuild(lb)
end
