-- Base Computer - the computer's window: Inventory, Base, Sorting and Access pages, with the NeatUI look.
require "ISUI/ISPanelJoypad"
require "ISUI/ISTextEntryBox"
require "ISUI/ISComboBox"
require "ISUI/ISTextBox"
require "BaseComputer/BC_Shared"
require "BaseComputer/BC_Widgets"
require "BaseComputer/BC_Scan"
require "BaseComputer/BC_Sort"
require "BaseComputer/BC_Cursor"
require "BaseComputer/BC_Compat"
require "BaseComputer/BC_Job"
require "BaseComputer/BC_Craft"

local BC = BaseComputer
local W = BC.Widgets
local Scan = BC.Scan
local Sort = BC.Sort

BC.Window = BC.Window or {}
local Win = BC.Window

BC_ComputerWindow = ISPanelJoypad:derive("BC_ComputerWindow")
local CW = BC_ComputerWindow

local function T(key, ...) return getText(key, ...) end

local function deepcopy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = deepcopy(v) end
    return o
end

-- A row with a tick box, used by the category lists.
local function tickRow(list, yy, on, text, r, g, b)
    local mark = on and W.tex("media/ui/NeatUI/ICON/Icon_True.png")
    if mark then
        list:drawTextureScaledAspect(mark, 6, yy + 3, W.ROW - 6, W.ROW - 6, 1, 1, 1, 1)
    else
        list:drawRectBorder(8, yy + 5, W.ROW - 10, W.ROW - 10, 0.6, 1, 1, 1)
        if on then list:drawRect(11, yy + 8, W.ROW - 16, W.ROW - 16, 0.9, W.ACCENT.r, W.ACCENT.g, W.ACCENT.b) end
    end
    list:drawText(text, W.ROW + 8, yy + 4, r or 1, g or 1, b or 1, on and 1 or 0.7, W.FONT)
end

---------------------------------------------------------------------------------------------------
-- Creation
---------------------------------------------------------------------------------------------------
function CW:new(player, computer)
    local w = math.max(760, W.FH * 52)
    local h = math.max(540, W.FH * 36)
    local pn = player:getPlayerNum()
    local x = getPlayerScreenLeft(pn) + (getPlayerScreenWidth(pn) - w) / 2
    local y = getPlayerScreenTop(pn) + (getPlayerScreenHeight(pn) - h) / 2
    local o = ISPanelJoypad.new(self, x, y, w, h)
    o.player = player
    o.playerNum = pn
    o.computer = computer
    o.key = BC.keyOf(computer)
    o.background = false
    o.moveWithMouse = true
    o.headerH = W.FH_M + 14
    o.statusH = W.FH + 8
    o.page = "inventory"
    o.search = ""
    o.catFilter = ""
    o.sortBy = "name"
    o.areaFilter = nil
    o.sortSource = "inbox"
    o.message = nil
    o.tick = 0
    o.openedAt = getTimestampMs()
    o.cacheReady = false
    return o
end

function CW:createChildren()
    ISPanelJoypad.createChildren(self)
    local P, hh = W.PAD, self.headerH

    local closeIcon = W.tex("media/ui/NeatUI/ICON/Icon_False.png")
    if NI_SquareButton and closeIcon then
        self.closeBtn = NI_SquareButton:new(self.width - hh + 4, 4, hh - 8, closeIcon, self, CW.close)
    else
        self.closeBtn = BC_NeatButton:new(self.width - hh + 4, 4, hh - 8, hh - 8, "X", self, CW.close)
    end
    self.closeBtn:initialise()
    self:addChild(self.closeBtn)

    -- page tabs
    self.tabs = {}
    local x, ty = P, hh + P
    for _, id in ipairs({ "inventory", "base", "sorting", "craft", "access" }) do
        local b = BC_NeatButton:new(x, ty, 10, W.BTN_H, T("UI_BC_Tab_" .. id), self, CW.onTab)
        b.internal = id
        b:initialise()
        b:fitWidth(W.FH * 7)
        self:addChild(b)
        self.tabs[id] = b
        x = x + b.width + P
    end

    self.cy = ty + W.BTN_H + P
    self.ch = self.height - self.cy - self.statusH - P
    self.cw = self.width - P * 2
    self.pages = {}
    for _, id in ipairs({ "inventory", "base", "sorting", "craft", "access", "message" }) do
        local p = ISPanel:new(P, self.cy, self.cw, self.ch)
        p:initialise()
        p.background = false
        p:setVisible(false)
        self:addChild(p)
        self.pages[id] = p
    end
    self:buildInventory(self.pages.inventory)
    self:buildBase(self.pages.base)
    self:buildSorting(self.pages.sorting)
    self:buildAccess(self.pages.access)
    self:buildCraft(self.pages.craft)
    self:showPage("message")
end

function CW:onTab(button)
    if not self.state or self.state.denied then return end
    self:showPage(button.internal)
end

function CW:showPage(id)
    if id ~= self.page then self:focusObject(nil) end
    self.page = id
    for k, p in pairs(self.pages) do p:setVisible(k == id) end
    for k, b in pairs(self.tabs) do b.bcActive = (k == id) end
    if id == "sorting" then self:fillSorting() end
    if id == "base" then self:fillBase() end
    if id == "access" then self:fillAccess() end
    if id == "craft" then self:fillCraft() end
end

---------------------------------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------------------------------
function CW:prerender()
    W.drawWindow(self, self.headerH)
    local icon = W.tex("media/textures/BaseComputer/menu_icon.png")
    local tx = W.PAD
    if icon then
        self:drawTextureScaledAspect(icon, W.PAD, 4, self.headerH - 8, self.headerH - 8, 1, 1, 1, 1)
        tx = tx + self.headerH
    end
    self:drawText(T("UI_BC_Title"), tx, (self.headerH - W.FH_M) / 2, 1, 1, 1, 1, UIFont.Medium)
    local sub = self.key
    if self.state and self.state.owner then sub = sub .. "  |  " .. T("UI_BC_Owner", self.state.owner) end
    self:drawTextRight(sub, self.width - self.headerH - W.PAD, (self.headerH - W.FH) / 2, 0.75, 0.75, 0.75, 1, W.FONT)
end

-- On the Base page the zone is drawn on the ground: the chosen area (areas mode) or the whole
-- building / safehouse, on every floor it really has.
function CW:drawZone()
    local res, prof = self.res, self.profile
    if not (res and res.boxes and prof) then return end
    local boxes = res.boxes
    if prof.zoneMode == "areas" then
        local i = self.areaList and self.areaList.selected
        boxes = (i and boxes[i]) and { boxes[i] } or {}
    end
    local c = W.ACCENT
    local pz = math.floor(self.player:getZ())
    for _, b in ipairs(boxes) do
        local floors = b.floors
        if not floors or not BC.hasAny(floors) then floors = { [math.max(b.z1, math.min(b.z2, pz))] = true } end
        for z in pairs(floors) do
            addAreaHighlightForPlayer(self.playerNum, b.x1, b.y1, b.x2 + 1, b.y2 + 1, z, c.r, c.g, c.b, 0.35)
        end
    end
end

function CW:render()
    ISPanelJoypad.render(self)
    if self.page == "base" then pcall(self.drawZone, self) end
    if self.focused then Sort.outline(self.focused, self.playerNum, self.focusColor) end
    local y = self.height - self.statusH
    local text = self.message or self:statusText()
    if text then self:drawText(text, W.PAD, y + 2, 0.85, 0.85, 0.85, 1, W.FONT) end
    if self.page == "message" then
        local p = self.pages.message
        local msg = self.bigMessage or T("UI_BC_Loading")
        self:drawTextCentre(msg, self.width / 2, p.y + p.height / 2 - W.FH, 1, 1, 1, 1, UIFont.Medium)
    end
end

function CW:statusText()
    local r = self.res
    if not r then return nil end
    if r.reason then return T(r.reason) end
    local items, kinds = Scan.totals(self.views or {})
    local s = T("UI_BC_Status", items, kinds, self:countContainers() + (r.cached or 0))
    if r.cached and r.cached > 0 then s = s .. "  |  " .. T("UI_BC_FromMemory", r.cached) end
    if r.missing and r.missing > 0 and (r.cached or 0) == 0 then s = s .. "  |  " .. T("UI_BC_Missing", r.missing) end
    if r.truncated then s = s .. "  |  " .. T("UI_BC_Truncated") end
    return s
end

function CW:countContainers()
    local n = 0
    for _ in pairs(self.res and self.res.containers or {}) do n = n + 1 end
    return n
end

function CW:say(text)
    self.message = text
    self.messageUntil = getTimestampMs() + 6000
end

function CW:update()
    ISPanelJoypad.update(self)
    if self.messageUntil and getTimestampMs() > self.messageUntil then
        self.message, self.messageUntil = nil, nil
    end
    if self.nameDirty and getTimestampMs() - self.nameDirty > 900 then self:onStorageName() end
    if self.searchDue and getTimestampMs() >= self.searchDue then
        self.searchDue = nil
        self.search = self.searchBox:getText() or ""
        self:fillInventory()
    end
    if self.ruleSearchDue and getTimestampMs() >= self.ruleSearchDue then
        self.ruleSearchDue = nil
        self:fillStorage()
    end
    self.tick = self.tick + 1
    if self.tick % 30 ~= 0 then return end
    -- the memory did not arrive in time: count without it
    if not self.res and self.state and not self.state.denied and getTimestampMs() >= self.openedAt + 3000 then
        self:applyState(self.state)
    end
    -- the window is opened at the computer; then the player may walk around the base with it open (to
    -- see furniture that is far away or under a roof). Leaving the base closes it. It needs power.
    local sq = self.computer and BC.squareOf(self.computer)
    local px, py, pz = self.player:getX(), self.player:getY(), math.floor(self.player:getZ())
    local atComputer = sq and sq:getZ() == pz
        and math.abs(px - sq:getX() - 0.5) <= 3.5 and math.abs(py - sq:getY() - 0.5) <= 3.5
    local fx, fy = math.floor(px), math.floor(py)
    local boxes = self.res and self.res.boxes
    local inBase = atComputer or (boxes and (Scan.near(boxes, fx, fy, pz, CW.BASE_MARGIN)
        or Scan.withinAll(boxes, fx, fy, CW.BASE_MARGIN)))
    -- a moment outside (a door, the edge of the yard) does not close it: only staying out does
    if inBase then
        self.outSince = nil
    elseif not self.outSince then
        self.outSince = getTimestampMs()
    end
    local away = not inBase and getTimestampMs() - self.outSince >= CW.OUT_GRACE_MS
    if away and not self.allowAway then
        HaloTextHelper.addText(self.player, T("UI_BC_LeftBase"))
        self:close()
    elseif sq and not BC.isPowered(self.computer) then -- far away the computer may not be loaded: keep going
        HaloTextHelper.addBadText(self.player, T("UI_BC_NoPower"))
        self:close()
    elseif not atComputer then
        self:readAround(px, py)
    end
end

CW.BASE_MARGIN = 3        -- tiles around the base where the window stays open
CW.OUT_GRACE_MS = 4000    -- how long the player may be out of the base before the window closes
CW.REREAD_TILES = 8       -- walking this far reads again the parts of the base that were not loaded
CW.REREAD_MS = 3000

-- Walking around the base loads parts of it that were too far before: read the base again then
-- (only if something was missing, at most every few seconds, and keeping the chosen rows).
function CW:readAround(px, py)
    local r = self.res
    if not (r and (r.missing or 0) > 0) then return end
    local t = getTimestampMs()
    if self.readAt and t - self.readAt < CW.REREAD_MS then return end
    local at = self.readPos
    if at and math.abs(px - at.x) < CW.REREAD_TILES and math.abs(py - at.y) < CW.REREAD_TILES then return end
    self.readAt, self.readPos = t, { x = px, y = py }
    self:rescan()
end

-- The furniture chosen in a list is outlined in the world while it stays chosen (like clicking it).
function CW:focusObject(ckey)
    local pn = self.playerNum
    if self.focused then
        pcall(function()
            self.focused:setHighlighted(pn, false, false)
            self.focused:setOutlineHighlight(pn, false)
        end)
        self.focused = nil
    end
    local live = ckey and Scan.resolve(ckey)
    local obj = live and live.object
    if not obj then return end
    self.focusColor = getCore():getGoodHighlitedColor()
    self.focused = obj
    Sort.outline(obj, pn, self.focusColor)
end

function CW:close()
    self:focusObject(nil)
    self:setVisible(false)
    self:removeFromUIManager()
    if Win.current == self then Win.current = nil end
end

function CW:onKeyRelease(key)
    if key == Keyboard.KEY_ESCAPE then self:close(); return true end
    return false
end

---------------------------------------------------------------------------------------------------
-- State from the server
---------------------------------------------------------------------------------------------------
function CW:applyState(res)
    self.state = res
    if res.denied then
        self.bigMessage = T("UI_BC_Denied")
        self:showPage("message")
        return
    end
    self.profile = deepcopy(res.profile) or BC.newProfile()
    -- the first count waits for the computer's memory (or a few seconds), so the base is read only once
    if not self.res and not self.cacheReady and getTimestampMs() < self.openedAt + 3000 then return end
    self:rescan()
    if self.page == "message" then
        self:showPage(self.startPage or (res.fresh and "base" or "inventory"))
        self.startPage = nil
    else self:showPage(self.page) end
end

function CW:saveProfile()
    BC.send(self.player, "setProfile", { key = self.key, profile = self.profile })
end

function CW:rescan()
    if not self.profile then return end
    self.res = Scan.run(self.profile, self.computer, self.player, BC.caches[self.key])
    self.readPos = { x = self.player:getX(), y = self.player:getY() }
    -- teach the computer's memory what changed
    if BC.hasAny(self.res.put) or BC.hasAny(self.res.drop) then
        BC.sendCache(self.player, self.key, self.res.put or {}, self.res.drop or {})
    end
    -- where this base is, for crafting from it
    BC.setZone(self.player, self.key, deepcopy(self.profile), self.res.boxes or {})
    self:fillInventory()
    if self.page == "sorting" then self:fillSorting() end
    if self.page == "base" then self:fillBase() end
end

---------------------------------------------------------------------------------------------------
-- Inventory page
---------------------------------------------------------------------------------------------------
function CW:buildInventory(p)
    local P = W.PAD
    local y = 0
    self.searchBox = ISTextEntryBox:new("", 0, y, W.FH * 11, W.BTN_H)
    self.searchBox:initialise()
    self.searchBox:instantiate()
    self.searchBox:setClearButton(true)
    -- the list is rebuilt when typing stops for a moment, not on every letter
    self.searchBox.onTextChangeFunction = function() self.searchDue = getTimestampMs() + 200 end
    self.searchBox.target = self
    W.style(self.searchBox)
    p:addChild(self.searchBox)

    self.catCombo = ISComboBox:new(self.searchBox:getRight() + P, y, W.FH * 11, W.BTN_H, self, CW.onCatCombo)
    self.catCombo:initialise()
    W.style(self.catCombo)
    p:addChild(self.catCombo)

    self.sortCombo = ISComboBox:new(self.catCombo:getRight() + P, y, W.FH * 8, W.BTN_H, self, CW.onSortCombo)
    self.sortCombo:initialise()
    self.sortCombo:addOptionWithData(T("UI_BC_SortName"), "name")
    self.sortCombo:addOptionWithData(T("UI_BC_SortCount"), "count")
    self.sortCombo:addOptionWithData(T("UI_BC_SortWeight"), "weight")
    W.style(self.sortCombo)
    p:addChild(self.sortCombo)

    self.areaCombo = ISComboBox:new(self.sortCombo:getRight() + P, y, W.FH * 10, W.BTN_H, self, CW.onAreaCombo)
    self.areaCombo:initialise()
    W.style(self.areaCombo)
    p:addChild(self.areaCombo)

    self.refreshBtn = BC_NeatButton:new(self.areaCombo:getRight() + P, y, 10, W.BTN_H, T("UI_BC_Refresh"), self, CW.rescan)
    self.refreshBtn:initialise()
    self.refreshBtn:fitWidth()
    p:addChild(self.refreshBtn)

    y = y + W.BTN_H + P
    local lw = math.floor(p.width * 0.58)
    local lh = p.height - y
    self.itemBox = { x = 0, y = y, w = lw, h = lh }
    self.itemList = W.list(4, y + 4, lw - 8, lh - 8, function(list, yy, item, sel)
        local v = item.item
        local tex = Scan.icon(v.e)
        if tex then list:drawTextureScaledAspect(tex, 6, yy + 3, W.ROW - 6, W.ROW - 6, 1, 1, 1, 1) end
        list:drawText(v.name, W.ROW + 6, yy + 4, 1, 1, 1, 1, W.FONT)
        local zone = self:zoneText(v)
        if zone then
            list:drawTextRight(zone, list.width - 18 - W.FH * 4, yy + 4, 0.6, 0.6, 0.6, 1, W.FONT)
        end
        list:drawTextRight(tostring(v.count), list.width - 18, yy + 4, 1, 0.85, 0.5, 1, W.FONT)
    end)
    self.itemList:setOnMouseDownFunction(self, CW.onPickItem)
    p:addChild(self.itemList)

    local rx = lw + P
    local rw = p.width - rx
    self.detailBox = { x = rx, y = y, w = rw, h = lh }
    local by = y + lh - W.BTN_H - 4
    self.placeList = W.list(rx + 4, y + W.FH * 2 + 14, rw - 8, by - (y + W.FH * 2 + 14) - P, function(list, yy, item, sel)
        local pl = item.item
        local a = pl.cached and 0.75 or 1
        list:drawText(pl.label, 6, yy + 3, a, a, a, 1, W.FONT)
        list:drawTextRight("x" .. tostring(pl.count), list.width - 18, yy + 3, 1, 0.85, 0.5, 1, W.FONT)
        list:drawText(self:placeInfo(pl), 6, yy + W.FH + 4, 0.6, 0.6, 0.6, 1, W.FONT)
    end)
    self.placeList.itemheight = W.FH * 2 + 8
    self.placeList:setOnMouseDownFunction(self, function(win, pl) win:focusObject(pl and pl.ckey) end)
    p:addChild(self.placeList)

    self.lightBtn = BC_NeatButton:new(rx + 4, by, 10, W.BTN_H, T("UI_BC_Highlight"), self, CW.onHighlight)
    self.lightBtn:initialise()
    self.lightBtn:fitWidth(W.FH * 7)
    p:addChild(self.lightBtn)
    self.goBtn = BC_NeatButton:new(self.lightBtn:getRight() + P, by, 10, W.BTN_H, T("UI_BC_GoTo"), self, CW.onGoTo)
    self.goBtn:initialise()
    self.goBtn:fitWidth(W.FH * 7)
    p:addChild(self.goBtn)

    local this = self
    p.prerender = function(panel)
        W.inner(panel, this.itemBox.x, this.itemBox.y, this.itemBox.w, this.itemBox.h)
        W.inner(panel, this.detailBox.x, this.detailBox.y, this.detailBox.w, this.detailBox.h)
        local e = this.selectedEntry
        local dx, dy = this.detailBox.x + W.PAD, this.detailBox.y + 6
        if e then
            panel:drawText(e.name, dx, dy, 1, 1, 1, 1, W.FONT)
            panel:drawText(T("UI_BC_ItemInfo", e.count, Scan.categoryName(e.cat), string.format("%.1f", e.weight or 0)),
                dx, dy + W.FH + 2, 0.75, 0.75, 0.75, 1, W.FONT)
        else
            panel:drawText(T("UI_BC_PickItem"), dx, dy, 0.75, 0.75, 0.75, 1, W.FONT)
        end
    end
end

function CW:onCatCombo(combo)
    self.catFilter = combo:getOptionData(combo.selected) or ""
    self:fillInventory()
end

function CW:onSortCombo(combo)
    self.sortBy = combo:getOptionData(combo.selected) or "name"
    self:fillInventory()
end

function CW:onAreaCombo(combo)
    self.areaFilter = combo:getOptionData(combo.selected)
    self:fillInventory()
end

function CW:fillAreas()
    local prof = self.profile
    local areas = prof and prof.zoneMode == "areas" and prof.areas or {}
    self.areaCombo:setVisible(#areas > 1)
    self.areaCombo.options = {}
    self.areaCombo:addOptionWithData(T("UI_BC_AllAreas"), nil)
    local sel = 1
    for i = 1, #areas do
        self.areaCombo:addOptionWithData(Scan.areaName(prof, i), i)
        if self.areaFilter == i then sel = i + 1 end
    end
    if sel == 1 then self.areaFilter = nil end
    self.areaCombo.selected = sel
end

-- Zone column of the item list: the area that holds it, or "several".
function CW:zoneText(v)
    if not self.profile or self.profile.zoneMode ~= "areas" or self.areaFilter then return nil end
    if v.nAreas > 1 then return T("UI_BC_SeveralAreas") end
    if v.area then return Scan.areaName(self.profile, v.area) end
    return nil
end

-- Second line of a place: area, distance or floor, and how old the information is.
function CW:placeInfo(pl)
    local parts = {}
    local ai = Scan.areaAt(self.profile, pl.x, pl.y, pl.z)
    if ai then parts[#parts + 1] = Scan.areaName(self.profile, ai) end
    if pl.mine then
        parts[#parts + 1] = T("UI_BC_Carried")
    else
        local px, py, pz = self.player:getX(), self.player:getY(), math.floor(self.player:getZ())
        local d = math.floor(math.sqrt((pl.x + 0.5 - px) ^ 2 + (pl.y + 0.5 - py) ^ 2) + 0.5)
        if pl.z ~= pz then
            parts[#parts + 1] = T("UI_BC_OtherFloor", pl.z, d)
        else
            parts[#parts + 1] = T("UI_BC_Distance", d)
        end
    end
    if pl.cached then
        local h = math.max(0, math.floor(Scan.worldHours() - (pl.t or 0)))
        parts[#parts + 1] = h < 1 and T("UI_BC_SeenNow") or T("UI_BC_SeenAgo", h)
    end
    return table.concat(parts, "  |  ")
end

function CW:fillCategories()
    local cats = {}
    local hidden = self.profile and self.profile.opts and self.profile.opts.hidden or {}
    for cat, c in pairs(self.res and self.res.cats or {}) do
        if not hidden[cat] then cats[#cats + 1] = c end
    end
    table.sort(cats, function(a, b) return a.name < b.name end)
    local keep = self.catFilter
    self.catCombo.options = {}
    self.catCombo:addOptionWithData(T("UI_BC_AllCategories"), "")
    local sel = 1
    for i, c in ipairs(cats) do
        self.catCombo:addOptionWithData(c.name .. " (" .. c.count .. ")", c.cat)
        if c.cat == keep then sel = i + 1 end
    end
    self.catCombo.selected = sel
    if sel == 1 then self.catFilter = "" end
end

function CW:fillInventory()
    if not self.itemList then return end
    self:fillCategories()
    self:fillAreas()
    local keep = self.selectedEntry and self.selectedEntry.key
    self.itemList:clear()
    self.selectedEntry = nil
    self.views = Scan.list(self.res or {}, { search = self.search, cat = self.catFilter, sortBy = self.sortBy,
        hidden = self.profile and self.profile.opts and self.profile.opts.hidden, area = self.areaFilter,
        profile = self.profile })
    for _, e in ipairs(self.views) do
        local row = self.itemList:addItem(e.name, e)
        if e.key == keep then
            self.itemList.selected = #self.itemList.items
            self.selectedEntry = e
        end
    end
    if not self.selectedEntry then self.itemList.selected = 0 end
    self:fillPlaces()
end

function CW:onPickItem(entry)
    self.selectedEntry = entry
    self:fillPlaces()
end

function CW:fillPlaces()
    self.placeList:clear()
    self:focusObject(nil)
    local e = self.selectedEntry
    if not e then return end
    for _, pl in ipairs(Scan.places(e, self.player:getX(), self.player:getY(), math.floor(self.player:getZ()))) do
        self.placeList:addItem(pl.label, pl)
    end
    self.placeList.selected = 1
end

function CW:selectedPlaces()
    local out = {}
    for _, it in ipairs(self.placeList.items or {}) do out[#out + 1] = it.item end
    return out
end

function CW:onHighlight()
    if not self.selectedEntry then return end
    local n = Sort.highlight(self.player, self:selectedPlaces(), 15)
    self:say(T("UI_BC_Highlighted", n))
end

function CW:onGoTo()
    local it = self.placeList.items[self.placeList.selected]
    if not it then return end
    if Sort.goTo(self.player, it.item) then
        Sort.highlight(self.player, { it.item }, 20)
        -- the window stays open while walking inside the base
        local pl = it.item
        local b = self.res and self.res.boxes
        local inBase = b and pl.x and (Scan.near(b, pl.x, pl.y, pl.z, CW.BASE_MARGIN) or Scan.withinAll(b, pl.x, pl.y, CW.BASE_MARGIN))
        if not inBase then self:close() end
    else
        self:say(T("UI_BC_TooFar"))
    end
end

---------------------------------------------------------------------------------------------------
-- Base page: what counts as the base
---------------------------------------------------------------------------------------------------
function CW:buildBase(p)
    local P = W.PAD
    local y = 0
    self.modeBtns = {}
    local x = 0
    for _, mode in ipairs(BC.ZONE_MODES) do
        local b = BC_NeatButton:new(x, y, 10, W.BTN_H, T("UI_BC_Zone_" .. mode), self, CW.onZoneMode)
        b.internal = mode
        b:initialise()
        b:fitWidth(W.FH * 9)
        p:addChild(b)
        self.modeBtns[mode] = b
        x = x + b.width + P
    end
    y = y + W.BTN_H + P
    self.baseInfoY = y
    y = y + W.FH * 2 + P

    local lw = math.floor(p.width * 0.6)
    self.areaBox = { x = 0, y = y, w = lw, h = p.height - y - W.BTN_H - P }
    self.areaList = W.list(4, y + 4, lw - 8, self.areaBox.h - 8, function(list, yy, item, sel)
        local a = item.item
        -- the floors that really exist in the area (it may be marked "all floors", 0 to 7)
        local lo, hi = a.z1, a.z2
        local box = self.res and self.res.boxes and self.profile.zoneMode == "areas" and self.res.boxes[item.index]
        if box and box.floors then
            local flo, fhi
            for z in pairs(box.floors) do
                if not flo or z < flo then flo = z end
                if not fhi or z > fhi then fhi = z end
            end
            if flo then lo, hi = flo, fhi end
        end
        local floors = (lo == hi) and T("UI_BC_Floor1", lo) or T("UI_BC_FloorN", lo, hi)
        list:drawText(T("UI_BC_AreaRow", Scan.areaName(self.profile, item.index), a.x2 - a.x1 + 1, a.y2 - a.y1 + 1, floors),
            6, yy + 4, 1, 1, 1, 1, W.FONT)
    end)
    p:addChild(self.areaList)

    local by = self.areaBox.y + self.areaBox.h + P
    self.addAreaBtn = BC_NeatButton:new(0, by, 10, W.BTN_H, T("UI_BC_AddArea"), self, CW.onAddArea)
    self.addAreaBtn:initialise(); self.addAreaBtn:fitWidth(W.FH * 7)
    p:addChild(self.addAreaBtn)
    self.allFloorsBtn = BC_NeatButton:new(self.addAreaBtn:getRight() + P, by, 10, W.BTN_H, T("UI_BC_AllFloors"), self, CW.onAllFloors)
    self.allFloorsBtn:initialise(); self.allFloorsBtn:fitWidth(W.FH * 7)
    self.allFloorsBtn.bcActive = true
    p:addChild(self.allFloorsBtn)
    self.renameAreaBtn = BC_NeatButton:new(self.allFloorsBtn:getRight() + P, by, 10, W.BTN_H, T("UI_BC_RenameArea"), self, CW.onRenameArea)
    self.renameAreaBtn:initialise(); self.renameAreaBtn:fitWidth(W.FH * 6)
    p:addChild(self.renameAreaBtn)
    self.delAreaBtn = BC_NeatButton:new(self.renameAreaBtn:getRight() + P, by, 10, W.BTN_H, T("UI_BC_RemoveArea"), self, CW.onRemoveArea)
    self.delAreaBtn:initialise(); self.delAreaBtn:fitWidth(W.FH * 7)
    p:addChild(self.delAreaBtn)

    local ox = lw + P
    self.optBtns = {}
    local oy = y
    for _, opt in ipairs({ "floor", "vehicles", "skipTrash", "playerInv" }) do
        local b = BC_NeatButton:new(ox, oy, p.width - ox, W.BTN_H, T("UI_BC_Opt_" .. opt), self, CW.onOption)
        b.internal = opt
        b:initialise()
        p:addChild(b)
        self.optBtns[opt] = b
        oy = oy + W.BTN_H + P
    end
    -- which categories count in the totals
    self.countCatsY = oy + W.FH + 4
    self.countBox = { x = ox, y = self.countCatsY, w = p.width - ox, h = p.height - self.countCatsY }
    self.countList = W.list(ox + 4, self.countCatsY + 4, p.width - ox - 8, p.height - self.countCatsY - 8,
        function(list, yy, item, sel)
            tickRow(list, yy, item.item.on, item.item.name .. " (" .. item.item.count .. ")")
        end)
    self.countList:setOnMouseDownFunction(self, CW.onToggleCounted)
    p:addChild(self.countList)

    local this = self
    p.prerender = function(panel)
        W.inner(panel, this.areaBox.x, this.areaBox.y, this.areaBox.w, this.areaBox.h)
        if this.profile then
            panel:drawText(T("UI_BC_ZoneHelp_" .. this.profile.zoneMode), 0, this.baseInfoY, 0.8, 0.8, 0.8, 1, W.FONT)
            if this.res and this.res.reason then
                panel:drawText(T(this.res.reason), 0, this.baseInfoY + W.FH + 2, 1, 0.5, 0.4, 1, W.FONT)
            end
        end
        panel:drawText(T("UI_BC_Options"), this.optBtns.floor.x, this.areaBox.y - W.FH - 4, 0.8, 0.8, 0.8, 1, W.FONT)
        panel:drawText(T("UI_BC_CountedCats"), this.countBox.x, this.countCatsY - W.FH - 2, 0.8, 0.8, 0.8, 1, W.FONT)
        W.inner(panel, this.countBox.x, this.countBox.y, this.countBox.w, this.countBox.h)
    end
end

function CW:fillBase()
    if not self.profile then return end
    for mode, b in pairs(self.modeBtns) do b.bcActive = (self.profile.zoneMode == mode) end
    local areas = self.profile.zoneMode == "areas"
    self.addAreaBtn:setVisible(areas); self.delAreaBtn:setVisible(areas); self.allFloorsBtn:setVisible(areas)
    self.renameAreaBtn:setVisible(areas)
    self.areaList:setVisible(areas)
    local keepArea = self.areaList.selected
    self.areaList:clear()
    for _, a in ipairs(self.profile.areas or {}) do self.areaList:addItem("", a) end
    self.areaList.selected = math.min(keepArea or 1, #self.areaList.items)
    local o = self.profile.opts or {}
    self.optBtns.floor.bcActive = o.floor ~= false
    self.optBtns.vehicles.bcActive = o.vehicles == true
    self.optBtns.skipTrash.bcActive = o.skipTrash ~= false
    self.optBtns.playerInv.bcActive = o.playerInv == true
    -- categories: what the base holds plus the ones already hidden
    local hidden = o.hidden or {}
    local list = {}
    for cat, c in pairs(self.res and self.res.cats or {}) do
        list[#list + 1] = { cat = cat, name = c.name, count = c.count, on = not hidden[cat] }
    end
    for cat in pairs(hidden) do
        if not (self.res and self.res.cats and self.res.cats[cat]) then
            list[#list + 1] = { cat = cat, name = Scan.categoryName(cat), count = 0, on = false }
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    local scroll = self.countList:getYScroll()
    self.countList:clear()
    for _, it in ipairs(list) do self.countList:addItem(it.name, it) end
    self.countList:setYScroll(scroll)
end

function CW:onToggleCounted(it)
    local o = self.profile.opts
    o.hidden = o.hidden or {}
    if o.hidden[it.cat] then o.hidden[it.cat] = nil else o.hidden[it.cat] = true end
    self:saveProfile()
    self:fillBase()
    self:fillInventory()
end

function CW:onRenameArea()
    local i = self.areaList.selected
    local a = i and self.profile.areas[i]
    if not a then return end
    local box = ISTextBox:new(0, 0, 320, 130, T("UI_BC_RenameAreaTitle"), Scan.areaName(self.profile, i), self,
        CW.onRenameDone, self.playerNum, i)
    box:initialise()
    box:addToUIManager()
    if box.entry and box.entry.setMaxTextLength then box.entry:setMaxTextLength(BC.MAX_NAME) end
end

function CW:onRenameDone(button, i)
    if button.internal ~= "OK" then return end
    local a = self.profile.areas[i]
    if not a then return end
    a.name = string.sub(button.parent.entry:getText() or "", 1, BC.MAX_NAME)
    self:saveProfile()
    self:fillBase()
    self:fillInventory()
end

function CW:changed()
    self:saveProfile()
    self:rescan()
    self:fillBase()
end

function CW:onZoneMode(button)
    self.profile.zoneMode = button.internal
    self:changed()
end

function CW:onOption(button)
    local o = self.profile.opts
    if button.internal == "vehicles" then o.vehicles = not o.vehicles
    elseif button.internal == "playerInv" then o.playerInv = not o.playerInv
    elseif button.internal == "floor" then o.floor = (o.floor == false)
    else o.skipTrash = (o.skipTrash == false) end
    self:changed()
end

function CW:onAllFloors(button)
    button.bcActive = not button.bcActive
end

function CW:onAddArea()
    if #(self.profile.areas or {}) >= BC.MAX_AREAS then
        self:say(T("UI_BC_TooManyAreas", BC.MAX_AREAS))
        return
    end
    local key, allFloors, player, computer = self.key, self.allFloorsBtn.bcActive, self.player, self.computer
    local existing = deepcopy(self.profile.areas)
    -- the window closes while marking (the player may walk around), and comes back afterwards
    self:close()
    BC.Cursor.start(player, existing, function(x1, y1, z1, x2, y2, z2)
        local zl, zh = math.min(z1, z2), math.max(z1, z2)
        if allFloors then zl, zh = math.min(zl, 0), math.max(zh, 7) end
        local state = BC.states[key]
        local profile = deepcopy(state and state.profile) or BC.newProfile()
        profile.zoneMode = "areas"
        profile.areas = profile.areas or {}
        table.insert(profile.areas, { x1 = x1, y1 = y1, x2 = x2, y2 = y2, z1 = zl, z2 = zh })
        BC.send(player, "setProfile", { key = key, profile = profile })
        HaloTextHelper.addGoodText(player, T("UI_BC_AreaAdded"))
        Win.open(player, computer, "base")
    end)
end

function CW:onRemoveArea()
    local i = self.areaList.selected
    if not i or i < 1 or not self.profile.areas[i] then return end
    table.remove(self.profile.areas, i)
    self:changed()
end

---------------------------------------------------------------------------------------------------
-- Sorting page: inboxes and storage (storage settings live on the furniture, Manage Containers' format)
---------------------------------------------------------------------------------------------------
function CW:buildSorting(p)
    local P = W.PAD
    local lw = math.floor(p.width * 0.5)
    local bh = W.BTN_H
    self.contBox = { x = 0, y = 0, w = lw, h = p.height - (bh + P) * 2 }
    self.contList = W.list(4, 4, lw - 8, self.contBox.h - 8, function(list, yy, item, sel)
        local c = item.item
        local tag, r, g, b = "", 0.7, 0.7, 0.7
        if c.inbox then tag, r, g, b = T("UI_BC_RoleInbox"), 0.5, 0.8, 1
        elseif c.mc and (c.mc.specific or 0) > 0 then tag, r, g, b = T("UI_BC_RoleStorage"), 1, 0.8, 0.4 end
        list:drawText(c.name, 6, yy + 4, 1, 1, 1, 1, W.FONT)
        -- the area(s) it is in
        local zones = Scan.areaNames(self.profile, c.x, c.y, c.z)
        if zones then
            local zx = 6 + getTextManager():MeasureStringX(W.FONT, c.name) + W.PAD
            list:drawText("(" .. zones .. ")", zx, yy + 4, 0.6, 0.6, 0.6, 1, W.FONT)
        end
        list:drawTextRight(tag, list.width - 18, yy + 4, r, g, b, 1, W.FONT)
    end)
    self.contList:setOnMouseDownFunction(self, CW.onPickContainer)
    p:addChild(self.contList)

    local by = self.contBox.h + P
    local function btn(x, y, key, fn)
        local b = BC_NeatButton:new(x, y, 10, bh, T(key), self, fn)
        b:initialise(); b:fitWidth(W.FH * 6)
        p:addChild(b)
        return b
    end
    self.inboxBtn = btn(0, by, "UI_BC_MakeInbox", CW.onToggleInbox)
    self.findBtn = btn(self.inboxBtn:getRight() + P, by, "UI_BC_Highlight", CW.onFindContainer)
    self.mcBtn = btn(self.findBtn:getRight() + P, by, "UI_BC_OpenMC", CW.onOpenMC)
    self.sortBtn = btn(0, by + bh + P, "UI_BC_SortNow", CW.onSortNow)
    self.sortBtn.bcActive = true
    self.sourceCombo = ISComboBox:new(self.sortBtn:getRight() + P, by + bh + P, W.FH * 11, bh, self, CW.onSourceCombo)
    self.sourceCombo:initialise()
    for _, src in ipairs({ "inbox", "inventory", "all" }) do
        self.sourceCombo:addOptionWithData(T("UI_BC_Source_" .. src), src)
    end
    W.style(self.sourceCombo)
    p:addChild(self.sourceCombo)

    -- storage settings of the selected container
    local rx = lw + P
    local rw = p.width - rx
    self.storeBox = { x = rx, y = 0, w = rw, h = p.height }
    -- copy / paste next to the name
    self.pasteBtn = BC_NeatButton:new(0, W.FH + 10, 10, bh, T("UI_BC_Paste"), self, CW.onPasteRule)
    self.pasteBtn:initialise(); self.pasteBtn:fitWidth()
    self.pasteBtn:setX(rx + rw - 4 - self.pasteBtn.width)
    p:addChild(self.pasteBtn)
    self.copyBtn = BC_NeatButton:new(0, W.FH + 10, 10, bh, T("UI_BC_Copy"), self, CW.onCopyRule)
    self.copyBtn:initialise(); self.copyBtn:fitWidth()
    self.copyBtn:setX(self.pasteBtn.x - P - self.copyBtn.width)
    p:addChild(self.copyBtn)
    self.nameBox = ISTextEntryBox:new("", rx + 4, W.FH + 10, self.copyBtn.x - P - rx - 4, bh)
    self.nameBox:initialise(); self.nameBox:instantiate()
    W.style(self.nameBox)
    self.nameBox.onCommandEntered = function() self:onStorageName() end
    self.nameBox.onTextChangeFunction = function() self.nameDirty = getTimestampMs() end
    self.nameBox.target = self
    p:addChild(self.nameBox)

    self.ruleSearch = ISTextEntryBox:new("", rx + 4, W.FH + 10 + bh + P, rw - 8, bh)
    self.ruleSearch:initialise(); self.ruleSearch:instantiate()
    self.ruleSearch:setClearButton(true)
    W.style(self.ruleSearch)
    self.ruleSearch.onTextChangeFunction = function() self.ruleSearchDue = getTimestampMs() + 200 end
    self.ruleSearch.target = self
    p:addChild(self.ruleSearch)
    self.ruleSearchY = self.ruleSearch.y

    local ly = self.ruleSearch.y + bh + P + W.FH + 4
    local listH = math.floor((p.height - ly - bh - P * 3 - W.FH - 4) * 0.62)
    self.catList = W.list(rx + 4, ly, rw - 8, listH, function(list, yy, item, sel)
        local it = item.item
        if it.type then
            -- an item type: none / always (+) / never (-)
            local tex = it.tex
            if tex then list:drawTextureScaledAspect(tex, 6, yy + 3, W.ROW - 6, W.ROW - 6, 1, 1, 1, 1) end
            local col = it.mode == "include" and { 0.5, 1, 0.5 } or it.mode == "exclude" and { 1, 0.5, 0.4 } or { 0.8, 0.8, 0.8 }
            local mark = it.mode == "include" and "+ " or it.mode == "exclude" and "- " or ""
            list:drawText(mark .. it.name, W.ROW + 8, yy + 4, col[1], col[2], col[3], 1, W.FONT)
            list:drawTextRight(it.catName, list.width - 18, yy + 4, 0.55, 0.55, 0.55, 1, W.FONT)
        else
            tickRow(list, yy, it.on, it.name)
        end
    end)
    self.catList:setOnMouseDownFunction(self, CW.onToggleCat)
    p:addChild(self.catList)
    self.catListY = ly

    local ty = ly + listH + P + W.FH + 4
    self.typeListY = ty
    self.typeList = W.list(rx + 4, ty, rw - 8, p.height - ty - bh - P, function(list, yy, item, sel)
        local t = item.item
        local col = t.mode == "include" and { 0.5, 1, 0.5 } or { 1, 0.5, 0.4 }
        list:drawText((t.mode == "include" and "+ " or "- ") .. t.name, 6, yy + 4, col[1], col[2], col[3], 1, W.FONT)
    end)
    -- with no exceptions, say what they are and how to add one
    local typePrerender = self.typeList.prerender
    self.typeList.prerender = function(list)
        typePrerender(list)
        if #list.items == 0 then
            list:drawText(T("UI_BC_TypesHint1"), 6, 6, 0.6, 0.6, 0.6, 1, W.FONT)
            list:drawText(T("UI_BC_TypesHint2"), 6, 8 + W.FH, 0.6, 0.6, 0.6, 1, W.FONT)
        end
    end
    p:addChild(self.typeList)
    local tby = p.height - bh
    self.incBtn = btn(rx + 4, tby, "UI_BC_IncludeItem", CW.onIncludeItem)
    self.excBtn = btn(self.incBtn:getRight() + P, tby, "UI_BC_ExcludeItem", CW.onExcludeItem)
    self.delTypeBtn = btn(self.excBtn:getRight() + P, tby, "UI_BC_RemoveType", CW.onRemoveType)
    self.incBtn.tooltip = T("UI_BC_IncludeItemTip")
    self.excBtn.tooltip = T("UI_BC_ExcludeItemTip")

    local this = self
    p.prerender = function(panel)
        W.inner(panel, this.contBox.x, this.contBox.y, this.contBox.w, this.contBox.h)
        W.inner(panel, this.storeBox.x, this.storeBox.y, this.storeBox.w, this.storeBox.h)
        local c = this.selectedCont
        local sx = this.storeBox.x + W.PAD
        if not c then
            panel:drawText(T("UI_BC_PickContainer"), sx, 6, 0.75, 0.75, 0.75, 1, W.FONT)
            return
        end
        panel:drawText(T("UI_BC_StorageName"), sx, 6, 0.8, 0.8, 0.8, 1, W.FONT)
        panel:drawText(T("UI_BC_StorageCats"), sx, this.catListY - W.FH - 4, 0.8, 0.8, 0.8, 1, W.FONT)
        if (this.ruleSearch:getText() or "") == "" then
            panel:drawText(T("UI_BC_RuleSearchHint"), this.ruleSearch.x + 6, this.ruleSearch.y + 3, 0.5, 0.5, 0.5, 1, W.FONT)
        end
        panel:drawText(T("UI_BC_StorageTypes"), sx, this.typeListY - W.FH - 4, 0.8, 0.8, 0.8, 1, W.FONT)
    end
end

function CW:containerRows()
    local rows = {}
    local rules = self.profile and self.profile.rules or {}
    for ckey, c in pairs(self.res and self.res.containers or {}) do
        rows[#rows + 1] = { key = ckey, name = c.name, x = c.x, y = c.y, z = c.z, mc = c.mc,
            inbox = rules[ckey] ~= nil and rules[ckey].role == "inbox" }
    end
    table.sort(rows, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        if a.z ~= b.z then return a.z < b.z end
        if a.y ~= b.y then return a.y < b.y end
        return a.x < b.x
    end)
    return rows
end

function CW:fillSorting()
    if not self.contList then return end
    local keep = self.selectedCont and self.selectedCont.key
    self.contList:clear()
    self.selectedCont = nil
    for _, row in ipairs(self:containerRows()) do
        self.contList:addItem(row.name, row)
        if row.key == keep then
            self.contList.selected = #self.contList.items
            self.selectedCont = row
        end
    end
    if not self.selectedCont then self.contList.selected = 0 end
    self.mcBtn:setVisible(BC.Compat.hasManageContainers())
    self:fillStorage()
end

function CW:onPickContainer(row)
    if self.nameDirty then self:onStorageName() end
    self.selectedCont = row
    self:focusObject(row and row.key)
    self:fillStorage()
end

-- Live settings of the selected container (read from the furniture every time).
function CW:liveRule()
    local c = self.selectedCont
    local live = c and Scan.resolve(c.key)
    if not live then return nil end
    local rule = BC.Compat.mcRule(live.object, live.container)
        or { cats = {}, include = {}, exclude = {} }
    rule.name = BC.Compat.mcName(live.object)
    return rule, live
end

function CW:fillStorage()
    local c = self.selectedCont
    local show = c ~= nil
    for _, w in ipairs({ self.nameBox, self.ruleSearch, self.catList, self.typeList, self.incBtn, self.excBtn,
        self.delTypeBtn, self.copyBtn, self.pasteBtn }) do
        w:setVisible(show)
    end
    self.inboxBtn.bcActive = c ~= nil and c.inbox
    if not c then return end
    local rule = self:liveRule() or { cats = {}, include = {}, exclude = {} }
    self.nameBox:setText(rule.name or "")
    self.nameDirty = nil
    -- every category seen in the base, plus the ones already accepted
    local names = {}
    for cat, info in pairs(self.res and self.res.cats or {}) do names[cat] = info.name end
    for cat in pairs(rule.cats or {}) do names[cat] = names[cat] or Scan.categoryName(cat) end
    local search = string.lower(self.ruleSearch:getText() or "")
    local list = {}
    for cat, name in pairs(names) do
        if search == "" or string.find(string.lower(name), search, 1, true) then
            list[#list + 1] = { cat = cat, name = name, on = rule.cats[cat] == true }
        end
    end
    table.sort(list, function(a, b)
        if a.on ~= b.on then return a.on end
        return a.name < b.name
    end)
    -- with a search, item types too (any item of the game)
    if #search >= 2 then
        local types = {}
        for _, it in ipairs(CW.itemCatalog()) do
            if #types >= 80 then break end
            if string.find(it.lower, search, 1, true) then
                local mode = rule.include[it.type] and "include" or rule.exclude[it.type] and "exclude" or nil
                types[#types + 1] = { type = it.type, name = it.name, catName = Scan.categoryName(it.cat),
                    mode = mode, tex = it.script and Scan.try(it.script.getNormalTexture, it.script) }
            end
        end
        for _, t in ipairs(types) do list[#list + 1] = t end
    end
    local scroll = self.catList:getYScroll()
    self.catList:clear()
    for _, it in ipairs(list) do self.catList:addItem(it.name, it) end
    self.catList:setYScroll(scroll)
    self.typeList:clear()
    local types = {}
    for t in pairs(rule.include or {}) do types[#types + 1] = { type = t, mode = "include" } end
    for t in pairs(rule.exclude or {}) do types[#types + 1] = { type = t, mode = "exclude" } end
    for _, t in ipairs(types) do
        local script = getScriptManager():FindItem(t.type)
        t.name = script and script:getDisplayName() or t.type
    end
    table.sort(types, function(a, b) return a.name < b.name end)
    for _, t in ipairs(types) do self.typeList:addItem(t.name, t) end
end

-- Saves a storage's settings and updates only that container (no new count of the whole base).
function CW:writeRule(rule, live)
    if BC.Compat.mcWrite(live.object, live.container, rule) then
        local c = self.selectedCont
        local info = c and self.res and self.res.containers[c.key]
        if info then
            info.mc = BC.Compat.mcRule(live.object, live.container)
            info.name = BC.Compat.mcName(live.object) or Scan.containerName(live.container)
        end
        self:fillSorting()
    end
end

function CW:onToggleCat(it)
    local rule, live = self:liveRule()
    if not rule then return end
    if it.type then
        -- none -> always -> never -> none
        if rule.include[it.type] then
            rule.include[it.type] = nil
            rule.exclude[it.type] = true
        elseif rule.exclude[it.type] then
            rule.exclude[it.type] = nil
        else
            rule.include[it.type] = true
        end
    else
        rule.cats[it.cat] = (not rule.cats[it.cat]) or nil
    end
    self:writeRule(rule, live)
end

-- Every item of the game, for the rule search (built once).
local catalog = nil
function CW.itemCatalog()
    if catalog then return catalog end
    catalog = {}
    local all = getScriptManager():getAllItems()
    for i = 0, all:size() - 1 do
        local script = all:get(i)
        local hidden = Scan.try(script.isHidden, script) or Scan.try(script.getObsolete, script)
        if not hidden then
            local name = Scan.try(script.getDisplayName, script) or "?"
            local cat = Scan.try(script.getDisplayCategory, script)
            if not cat or cat == "" then cat = "Other" end
            catalog[#catalog + 1] = { type = script:getFullName(), name = name, lower = string.lower(name), cat = cat,
                script = script }
        end
    end
    table.sort(catalog, function(a, b) return a.name < b.name end)
    return catalog
end

-- Copy / paste a storage's settings (categories, always, never; not the name).
local clipboard = nil
function CW:onCopyRule()
    local rule = self:liveRule()
    if not rule then return end
    clipboard = { cats = deepcopy(rule.cats), include = deepcopy(rule.include), exclude = deepcopy(rule.exclude) }
    self:say(T("UI_BC_Copied"))
end

function CW:onPasteRule()
    if not clipboard then self:say(T("UI_BC_NothingCopied")) return end
    local rule, live = self:liveRule()
    if not rule then return end
    rule.cats, rule.include, rule.exclude = deepcopy(clipboard.cats), deepcopy(clipboard.include), deepcopy(clipboard.exclude)
    self:writeRule(rule, live)
    self:say(T("UI_BC_Pasted"))
end

function CW:onSourceCombo(combo)
    self.sortSource = combo:getOptionData(combo.selected) or "inbox"
end

function CW:onStorageName()
    self.nameDirty = nil
    local rule, live = self:liveRule()
    if not rule then return end
    rule.name = self.nameBox:getText() or ""
    self:writeRule(rule, live)
end

-- The item chosen on the Inventory page is the one added to "always" / "never".
function CW:typeFromInventory()
    local e = self.selectedEntry
    if not e then self:say(T("UI_BC_PickItemFirst")) return nil end
    return e.fullType
end

function CW:onIncludeItem()
    local t = self:typeFromInventory()
    local rule, live = self:liveRule()
    if not t or not rule then return end
    rule.include[t] = true
    rule.exclude[t] = nil
    self:writeRule(rule, live)
    self:say(T("UI_BC_AddedAlways", self.selectedEntry.name))
end

function CW:onExcludeItem()
    local t = self:typeFromInventory()
    local rule, live = self:liveRule()
    if not t or not rule then return end
    rule.exclude[t] = true
    rule.include[t] = nil
    self:writeRule(rule, live)
    self:say(T("UI_BC_AddedNever", self.selectedEntry.name))
end

function CW:onRemoveType()
    local sel = self.typeList.items[self.typeList.selected]
    local rule, live = self:liveRule()
    if not sel or not rule then return end
    rule.include[sel.item.type] = nil
    rule.exclude[sel.item.type] = nil
    self:writeRule(rule, live)
end

function CW:onToggleInbox()
    local c = self.selectedCont
    if not c then return end
    self.profile.rules = self.profile.rules or {}
    if c.inbox then self.profile.rules[c.key] = nil else self.profile.rules[c.key] = { role = "inbox" } end
    self:saveProfile()
    self:fillSorting()
end

function CW:onFindContainer()
    local c = self.selectedCont
    if not c then return end
    Sort.highlight(self.player, { { ckey = c.key } }, 15)
end

function CW:onOpenMC()
    local c = self.selectedCont
    local live = c and Scan.resolve(c.key)
    if live then BC.Compat.openMcWindow(self.player, live.object) end
end

function CW:onSortNow()
    if not self.res then return end
    local plan, reason = Sort.plan(self.player, self.profile, self.res, { source = self.sortSource })
    if not plan then self:say(T(reason)) return end
    if plan.moved == 0 then
        self:say(T("UI_BC_SortNothing", plan.unmatched, plan.full))
        return
    end
    local profile, computer, player, source, res = deepcopy(self.profile), self.computer, self.player, self.sortSource, self.res
    self:close()
    BC.Job.start(player, profile, computer, source, nil, res)
end

---------------------------------------------------------------------------------------------------
-- Crafting page
---------------------------------------------------------------------------------------------------
function CW:buildCraft(p)
    local P = W.PAD
    self.craftHelpLines = { "UI_BC_CraftHelp1", "UI_BC_CraftHelp2", "UI_BC_CraftHelp3", "UI_BC_CraftHelp4" }
    local y = #self.craftHelpLines * (W.FH + 6) + P * 2
    self.craftOpenBtn = BC_NeatButton:new(0, y, 10, W.BTN_H, T("UI_BC_CraftOpen"), self, CW.onCraftOpen)
    self.craftOpenBtn:initialise(); self.craftOpenBtn:fitWidth(W.FH * 12)
    self.craftOpenBtn.bcActive = true
    p:addChild(self.craftOpenBtn)
    y = y + W.BTN_H + P * 2
    self.craftStoreBtn = BC_NeatButton:new(0, y, math.floor(p.width * 0.6), W.BTN_H, T("UI_BC_CraftStore"), self, CW.onCraftStore)
    self.craftStoreBtn:initialise()
    p:addChild(self.craftStoreBtn)
    self.craftStatusY = y + W.BTN_H + P * 2
    local this = self
    p.prerender = function(panel)
        for i, key in ipairs(this.craftHelpLines) do
            panel:drawText(T(key), 0, (i - 1) * (W.FH + 6), 0.85, 0.85, 0.85, 1, W.FONT)
        end
        local zone = BC.Craft.zoneFor(this.player)
        local ok = zone ~= nil
        panel:drawText(T(ok and "UI_BC_CraftReady" or "UI_BC_CraftNotReady"), 0, this.craftStatusY,
            ok and 0.5 or 1, ok and 1 or 0.6, ok and 0.5 or 0.4, 1, W.FONT)
    end
end

function CW:fillCraft()
    local o = self.profile and self.profile.opts or {}
    self.craftStoreBtn.bcActive = o.craftStore ~= false
end

function CW:onCraftStore()
    local o = self.profile.opts
    o.craftStore = (o.craftStore == false)
    self:saveProfile()
    BC.setZone(self.player, self.key, deepcopy(self.profile), self.res and self.res.boxes or {})
    self:fillCraft()
end

function CW:onCraftOpen()
    local player = self.player
    self:close()
    BC.Craft.openWindow(player)
end

---------------------------------------------------------------------------------------------------
-- Access page
---------------------------------------------------------------------------------------------------
function CW:buildAccess(p)
    local P = W.PAD
    self.accessBtns = {}
    local y = W.FH * 2 + P
    for _, mode in ipairs(BC.ACCESS_MODES) do
        local b = BC_NeatButton:new(0, y, math.floor(p.width * 0.45), W.BTN_H, T("UI_BC_Access_" .. mode), self, CW.onAccess)
        b.internal = mode
        b:initialise()
        p:addChild(b)
        self.accessBtns[mode] = b
        y = y + W.BTN_H + P
    end
    self.accessHelpY = y + P
    self.forgetBtn = BC_NeatButton:new(0, p.height - W.BTN_H, 10, W.BTN_H, T("UI_BC_Forget"), self, CW.onForget)
    self.forgetBtn:initialise(); self.forgetBtn:fitWidth(W.FH * 8)
    p:addChild(self.forgetBtn)
    local this = self
    p.prerender = function(panel)
        local st = this.state
        if not st then return end
        panel:drawText(st.owner and T("UI_BC_Owner", st.owner) or T("UI_BC_NoOwner"), 0, 0, 1, 1, 1, 1, W.FONT)
        panel:drawText(st.canAdmin and T("UI_BC_AccessCanChange") or T("UI_BC_AccessOnlyOwner"), 0, W.FH + 4,
            0.75, 0.75, 0.75, 1, W.FONT)
        panel:drawText(T("UI_BC_AccessHelp_" .. (st.access or "anyone")), 0, this.accessHelpY, 0.85, 0.85, 0.85, 1, W.FONT)
    end
end

function CW:fillAccess()
    local st = self.state
    if not st then return end
    for mode, b in pairs(self.accessBtns) do
        b.bcActive = (st.access == mode)
        b:setEnable(st.canAdmin == true)
    end
    self.forgetBtn:setEnable(st.canAdmin == true)
end

function CW:onAccess(button)
    if not (self.state and self.state.canAdmin) then return end
    BC.send(self.player, "setAccess", { key = self.key, access = button.internal })
end

function CW:onForget()
    if not (self.state and self.state.canAdmin) then return end
    local modal = ISModalDialog:new(0, 0, 360, 150, T("UI_BC_ForgetConfirm"), true, self, CW.onForgetConfirm)
    modal:initialise()
    modal:addToUIManager()
end

function CW:onForgetConfirm(button)
    if button.internal == "YES" then BC.send(self.player, "forget", { key = self.key }) end
end

---------------------------------------------------------------------------------------------------
-- Opening
---------------------------------------------------------------------------------------------------
function Win.open(player, computer, page)
    if Win.current then Win.current:close() end
    local w = CW:new(player, computer)
    w.startPage = page
    w:initialise()
    w:instantiate()
    w:addToUIManager()
    w:setVisible(true)
    Win.current = w
    if JoypadState.players[player:getPlayerNum() + 1] then setJoypadFocus(player:getPlayerNum(), w) end
    BC.send(player, "get", { key = w.key })
    BC.requestCache(player, w.key)
end

-- The computer's memory arrived (or changed): count again with it.
function Win.onCache(key)
    local w = Win.current
    if not w or w.key ~= key or w.cacheReady then return end
    w.cacheReady = true
    if w.state and not w.res then w:applyState(w.state) end
end

function Win.onState(res)
    local w = Win.current
    if w and w.key == res.key then w:applyState(res) end
end

function Win.isShowing(key)
    return Win.current ~= nil and Win.current.key == key
end
