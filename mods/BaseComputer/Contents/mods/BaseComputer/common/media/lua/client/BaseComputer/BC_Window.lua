-- Base Computer - the computer's window: Inventory, Base, Sorting and Access pages, with the NeatUI look.
require "ISUI/ISPanelJoypad"
require "ISUI/ISTextEntryBox"
require "ISUI/ISComboBox"
require "BaseComputer/BC_Shared"
require "BaseComputer/BC_Widgets"
require "BaseComputer/BC_Scan"
require "BaseComputer/BC_Sort"
require "BaseComputer/BC_Cursor"
require "BaseComputer/BC_Compat"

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

local function coords(x, y, z) return tostring(x) .. ", " .. tostring(y) .. ", " .. tostring(z) end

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
    o.message = nil
    o.tick = 0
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
    for _, id in ipairs({ "inventory", "base", "sorting", "access" }) do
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
    for _, id in ipairs({ "inventory", "base", "sorting", "access", "message" }) do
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
    self:showPage("message")
end

function CW:onTab(button)
    if not self.state or self.state.denied then return end
    self:showPage(button.internal)
end

function CW:showPage(id)
    self.page = id
    for k, p in pairs(self.pages) do p:setVisible(k == id) end
    for k, b in pairs(self.tabs) do b.bcActive = (k == id) end
    if id == "sorting" then self:fillSorting() end
    if id == "base" then self:fillBase() end
    if id == "access" then self:fillAccess() end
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

function CW:render()
    ISPanelJoypad.render(self)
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
    local s = T("UI_BC_Status", r.total, r.kinds, self:countContainers())
    if r.missing and r.missing > 0 then s = s .. "  |  " .. T("UI_BC_Missing", r.missing) end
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
    self.tick = self.tick + 1
    if self.tick % 30 ~= 0 then return end
    -- the window works only at the computer, and only while it has power
    local sq = self.computer and self.computer:getSquare()
    local far = not sq or sq:getZ() ~= math.floor(self.player:getZ())
        or math.abs(self.player:getX() - sq:getX() - 0.5) > 3.5 or math.abs(self.player:getY() - sq:getY() - 0.5) > 3.5
    if far and not self.allowAway then
        self:close()
    elseif not BC.isPowered(self.computer) then
        HaloTextHelper.addBadText(self.player, T("UI_BC_NoPower"))
        self:close()
    end
end

function CW:close()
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
    self.res = Scan.run(self.profile, self.computer)
    self:fillInventory()
    if self.page == "sorting" then self:fillSorting() end
end

---------------------------------------------------------------------------------------------------
-- Inventory page
---------------------------------------------------------------------------------------------------
function CW:buildInventory(p)
    local P = W.PAD
    local y = 0
    self.searchBox = ISTextEntryBox:new("", 0, y, W.FH * 14, W.BTN_H)
    self.searchBox:initialise()
    self.searchBox:instantiate()
    self.searchBox:setClearButton(true)
    self.searchBox.onTextChangeFunction = function() self.search = self.searchBox:getText() or ""; self:fillInventory() end
    self.searchBox.target = self
    W.style(self.searchBox)
    p:addChild(self.searchBox)

    self.catCombo = ISComboBox:new(self.searchBox:getRight() + P, y, W.FH * 12, W.BTN_H, self, CW.onCatCombo)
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

    self.refreshBtn = BC_NeatButton:new(self.sortCombo:getRight() + P, y, 10, W.BTN_H, T("UI_BC_Refresh"), self, CW.rescan)
    self.refreshBtn:initialise()
    self.refreshBtn:fitWidth()
    p:addChild(self.refreshBtn)

    y = y + W.BTN_H + P
    local lw = math.floor(p.width * 0.58)
    local lh = p.height - y
    self.itemBox = { x = 0, y = y, w = lw, h = lh }
    self.itemList = W.list(4, y + 4, lw - 8, lh - 8, function(list, yy, item, sel)
        local e = item.item
        local tex = e.item and Scan.try(e.item.getTex, e.item)
        if tex then list:drawTextureScaledAspect(tex, 6, yy + 3, W.ROW - 6, W.ROW - 6, 1, 1, 1, 1) end
        list:drawText(e.name, W.ROW + 6, yy + 4, 1, 1, 1, 1, W.FONT)
        list:drawTextRight(tostring(e.count), list.width - 18, yy + 4, 1, 0.85, 0.5, 1, W.FONT)
    end)
    self.itemList:setOnMouseDownFunction(self, CW.onPickItem)
    p:addChild(self.itemList)

    local rx = lw + P
    local rw = p.width - rx
    self.detailBox = { x = rx, y = y, w = rw, h = lh }
    local by = y + lh - W.BTN_H - 4
    self.placeList = W.list(rx + 4, y + W.FH * 2 + 14, rw - 8, by - (y + W.FH * 2 + 14) - P, function(list, yy, item, sel)
        local pl = item.item
        list:drawText(pl.label, 6, yy + 4, 1, 1, 1, 1, W.FONT)
        local lx = 6 + getTextManager():MeasureStringX(W.FONT, pl.label) + W.PAD
        list:drawText("(" .. coords(pl.x, pl.y, pl.z) .. ")", lx, yy + 4, 0.6, 0.6, 0.6, 1, W.FONT)
        list:drawTextRight("x" .. tostring(pl.count), list.width - 18, yy + 4, 1, 0.85, 0.5, 1, W.FONT)
    end)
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
            panel:drawText(T("UI_BC_ItemInfo", e.count, Scan.categoryName(e.cat), string.format("%.1f", e.weight)),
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

function CW:fillCategories()
    local cats = {}
    for cat, c in pairs(self.res and self.res.cats or {}) do cats[#cats + 1] = c end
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
    local keep = self.selectedEntry and self.selectedEntry.key
    self.itemList:clear()
    self.selectedEntry = nil
    for _, e in ipairs(Scan.list(self.res or {}, self.search, self.catFilter, self.sortBy)) do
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
    local e = self.selectedEntry
    if not e then return end
    local sq = self.computer:getSquare()
    for _, pl in ipairs(Scan.places(e, sq:getX(), sq:getY())) do self.placeList:addItem(pl.label, pl) end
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
        self:close()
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
        local floors = (a.z1 == a.z2) and T("UI_BC_Floor1", a.z1) or T("UI_BC_FloorN", a.z1, a.z2)
        list:drawText(T("UI_BC_AreaRow", item.index, a.x2 - a.x1 + 1, a.y2 - a.y1 + 1, floors), 6, yy + 4, 1, 1, 1, 1, W.FONT)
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
    self.delAreaBtn = BC_NeatButton:new(self.allFloorsBtn:getRight() + P, by, 10, W.BTN_H, T("UI_BC_RemoveArea"), self, CW.onRemoveArea)
    self.delAreaBtn:initialise(); self.delAreaBtn:fitWidth(W.FH * 7)
    p:addChild(self.delAreaBtn)

    local ox = lw + P
    self.optBtns = {}
    local oy = y
    for _, opt in ipairs({ "floor", "vehicles", "skipTrash" }) do
        local b = BC_NeatButton:new(ox, oy, p.width - ox, W.BTN_H, T("UI_BC_Opt_" .. opt), self, CW.onOption)
        b.internal = opt
        b:initialise()
        p:addChild(b)
        self.optBtns[opt] = b
        oy = oy + W.BTN_H + P
    end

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
    end
end

function CW:fillBase()
    if not self.profile then return end
    for mode, b in pairs(self.modeBtns) do b.bcActive = (self.profile.zoneMode == mode) end
    local areas = self.profile.zoneMode == "areas"
    self.addAreaBtn:setVisible(areas); self.delAreaBtn:setVisible(areas); self.allFloorsBtn:setVisible(areas)
    self.areaList:setVisible(areas)
    self.areaList:clear()
    for _, a in ipairs(self.profile.areas or {}) do self.areaList:addItem("", a) end
    local o = self.profile.opts or {}
    self.optBtns.floor.bcActive = o.floor ~= false
    self.optBtns.vehicles.bcActive = o.vehicles == true
    self.optBtns.skipTrash.bcActive = o.skipTrash ~= false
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
        elseif c.mc then tag, r, g, b = T("UI_BC_RoleStorage"), 1, 0.8, 0.4 end
        list:drawText(c.name, 6, yy + 4, 1, 1, 1, 1, W.FONT)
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

    -- storage settings of the selected container
    local rx = lw + P
    local rw = p.width - rx
    self.storeBox = { x = rx, y = 0, w = rw, h = p.height }
    self.nameBox = ISTextEntryBox:new("", rx + 4, W.FH + 10, rw - 8, bh)
    self.nameBox:initialise(); self.nameBox:instantiate()
    W.style(self.nameBox)
    self.nameBox.onCommandEntered = function() self:onStorageName() end
    self.nameBox.onTextChangeFunction = function() self.nameDirty = getTimestampMs() end
    self.nameBox.target = self
    p:addChild(self.nameBox)

    local ly = W.FH + 10 + bh + P + W.FH + 4
    local listH = math.floor((p.height - ly - bh - P * 3 - W.FH - 4) * 0.62)
    self.catList = W.list(rx + 4, ly, rw - 8, listH, function(list, yy, item, sel)
        local on = item.item.on
        local mark = W.tex(on and "media/ui/NeatUI/ICON/Icon_True.png" or "media/ui/NeatUI/ICON/ICON_Check.png")
        if on and mark then list:drawTextureScaledAspect(mark, 6, yy + 3, W.ROW - 6, W.ROW - 6, 1, 1, 1, 1)
        else list:drawRectBorder(8, yy + 5, W.ROW - 10, W.ROW - 10, 0.6, 1, 1, 1) end
        list:drawText(item.item.name, W.ROW + 8, yy + 4, 1, 1, 1, on and 1 or 0.7, W.FONT)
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
    p:addChild(self.typeList)
    local tby = p.height - bh
    self.incBtn = btn(rx + 4, tby, "UI_BC_IncludeItem", CW.onIncludeItem)
    self.excBtn = btn(self.incBtn:getRight() + P, tby, "UI_BC_ExcludeItem", CW.onExcludeItem)
    self.delTypeBtn = btn(self.excBtn:getRight() + P, tby, "UI_BC_RemoveType", CW.onRemoveType)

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
    self:fillStorage()
end

-- Live settings of the selected container (read from the furniture every time).
function CW:liveRule()
    local c = self.selectedCont
    local live = c and Scan.resolve(c.key)
    if not live then return nil end
    local rule = BC.Compat.mcRule(live.object, live.container)
        or { cats = {}, include = {}, exclude = {}, name = nil }
    return rule, live
end

function CW:fillStorage()
    local c = self.selectedCont
    local show = c ~= nil
    for _, w in ipairs({ self.nameBox, self.catList, self.typeList, self.incBtn, self.excBtn, self.delTypeBtn }) do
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
    local list = {}
    for cat, name in pairs(names) do list[#list + 1] = { cat = cat, name = name, on = rule.cats[cat] == true } end
    table.sort(list, function(a, b)
        if a.on ~= b.on then return a.on end
        return a.name < b.name
    end)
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

function CW:writeRule(rule, live)
    if BC.Compat.mcWrite(live.object, live.container, rule) then
        self:rescan()
        self:fillSorting()
    end
end

function CW:onToggleCat(it)
    local rule, live = self:liveRule()
    if not rule then return end
    rule.cats[it.cat] = (not rule.cats[it.cat]) or nil
    self:writeRule(rule, live)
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
end

function CW:onExcludeItem()
    local t = self:typeFromInventory()
    local rule, live = self:liveRule()
    if not t or not rule then return end
    rule.exclude[t] = true
    rule.include[t] = nil
    self:writeRule(rule, live)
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
    self:rescan()
    local plan, reason = Sort.plan(self.player, self.profile, self.res)
    if not plan then self:say(T(reason)) return end
    if plan.moved == 0 then
        self:say(T("UI_BC_SortNothing", plan.unmatched, plan.full))
        return
    end
    Sort.run(self.player, plan)
    HaloTextHelper.addGoodText(self.player, T("UI_BC_SortStarted", plan.moved))
    if plan.left > 0 then HaloTextHelper.addGoodText(self.player, T("UI_BC_SortLeft", plan.left)) end
    self:close()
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
end

function Win.onState(res)
    local w = Win.current
    if w and w.key == res.key then w:applyState(res) end
end

function Win.isShowing(key)
    return Win.current ~= nil and Win.current.key == key
end
