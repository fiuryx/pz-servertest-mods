-- Book Binders: open a binder in the item list (click its icon / arrow) to see the
-- books inside it as rows right below it, without opening the binder in the column.
-- The rows are normal single-item rows: drag, right-click and double-click act on the book.

BookBinders = BookBinders or {}
local BBL = {}
BookBinders.List = BBL

local function isBinder(item)
    return item ~= nil and instanceof(item, "InventoryContainer") and item:getFullType() == BookBinders.TYPE
end

-- A list group holding exactly one binder (not a stack of several).
local function binderOfGroup(v)
    if type(v) ~= "table" or not v.items or v.bbChildOf then return nil end
    if #v.items ~= 2 then return nil end
    local it = v.items[2]
    if isBinder(it) and it:getInventory() then return it end
    return nil
end

local function contentsOf(binder)
    local res = {}
    local items = binder:getInventory():getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if it and not it:isHidden() then table.insert(res, it) end
    end
    table.sort(res, function(a, b)
        local na, nb = a:getName() or "", b:getName() or ""
        if na == nb then return a:getID() < b:getID() end
        return na < nb
    end)
    return res
end

local function expandList(pane)
    if not pane.itemslist then return end
    pane.bbOpen = pane.bbOpen or {}
    pane.bbWatch = {}
    local out = {}
    for _, v in ipairs(pane.itemslist) do
        if not v.bbChildOf then
            table.insert(out, v)
            local binder = binderOfGroup(v)
            if binder then
                v.bbBinder = binder
                pane.collapsed[v.name] = true -- never the vanilla "binder inside binder" row
                if pane.bbOpen[binder:getID()] then
                    table.insert(pane.bbWatch, binder:getInventory())
                    for _, book in ipairs(contentsOf(binder)) do
                        local name = "bbin:" .. binder:getID() .. ":" .. book:getID()
                        local g = {
                            items = { book, book },
                            count = 2,
                            name = name,
                            invPanel = pane,
                            cat = book:getDisplayCategory() or book:getCategory(),
                            weight = book:getUnequippedWeight(),
                            equipped = false,
                            inHotbar = false,
                            bbChildOf = binder,
                        }
                        pane.collapsed[name] = true
                        table.insert(out, g)
                    end
                end
            end
        end
    end
    pane.itemslist = out
end

local function rowOf(pane, y)
    if y < pane.headerHgt then return nil end
    return math.floor((y - pane.headerHgt) / pane.itemHgt) + 1
end

local function install()
    if BBL.installed then return end
    BBL.installed = true

    local origRefresh = ISInventoryPane.refreshContainer
    function ISInventoryPane:refreshContainer(...)
        local sel = self.selected and self:saveSelection({}) or {}
        local r = origRefresh(self, ...)
        local ok, err = pcall(expandList, self)
        if ok then
            table.wipe(self.selected)
            self:restoreSelection(sel)
            self:updateScrollbars()
        else
            print("[BookBinders] list: " .. tostring(err))
        end
        return r
    end

    -- Click on the icon area of a binder row: open / close it.
    local origDown = ISInventoryPane.onMouseDown
    function ISInventoryPane:onMouseDown(x, y)
        if self.player == 0 and x < self.column2 and self.items then
            local row = rowOf(self, y)
            local v = row and self.items[row]
            local id = type(v) == "table" and v.bbBinder and binderOfGroup(v) and v.bbBinder:getID()
            self.bbOpen = self.bbOpen or {}
            if id and (self.bbOpen[id] or v.bbBinder:getInventory():getItems():size() > 0) then
                self.bbOpen[id] = not self.bbOpen[id] or nil
                self:refreshContainer()
                self.selected = {}
                return true
            end
        end
        return origDown(self, x, y)
    end

    -- Keep the open binders up to date when books go in or out.
    local origPre = ISInventoryPane.prerender
    function ISInventoryPane:prerender()
        if self.bbWatch and self.inventory then
            for _, inv in ipairs(self.bbWatch) do
                if inv:isDrawDirty() then
                    inv:setDrawDirty(false)
                    self.inventory:setDrawDirty(true)
                end
            end
        end
        return origPre(self)
    end

    -- Arrow on binder rows and a guide line in front of their books.
    local origRender = ISInventoryPane.render
    function ISInventoryPane:render()
        origRender(self)
        if self.player ~= 0 or not self.items then return end
        local ok, err = pcall(function()
            local texWH = math.min(self.itemHgt - 2, 32)
            local texOffsetX = self.column2 - texWH - (self.itemHgt - texWH) / 2
            local size = math.min(15, 8 + getCore():getOptionFontSizeReal() * 2)
            local xPos = math.max(2, (2 + texOffsetX - size) / 2)
            local yScroll = self:getYScroll()
            local h = self:getHeight()
            for row, v in ipairs(self.items) do
                if type(v) == "table" then
                    local top = (row - 1) * self.itemHgt + self.headerHgt
                    if top + yScroll + self.itemHgt >= 0 and top + yScroll <= h then
                        if v.bbBinder and v.bbBinder:getInventory():getItems():size() > 0 then
                            local open = self.bbOpen and self.bbOpen[v.bbBinder:getID()]
                            local tex = open and self.treeexpicon or self.treecolicon
                            self:drawTextureScaled(tex, xPos, top + (self.itemHgt - 15) / 2, size, size, 1, 1, 1, 0.9)
                        elseif v.bbChildOf then
                            local cx = xPos + size / 2
                            self:drawRect(cx, top, 1, self.itemHgt, 0.6, 0.8, 0.8, 0.8)
                            self:drawRect(cx, top + self.itemHgt / 2, size / 2 + 2, 1, 0.6, 0.8, 0.8, 0.8)
                        end
                    end
                end
            end
        end)
        if not ok and not BBL.renderErr then
            BBL.renderErr = true
            print("[BookBinders] list render: " .. tostring(err))
        end
    end
end

Events.OnGameStart.Add(install)
