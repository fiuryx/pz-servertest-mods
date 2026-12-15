-----------------------------------------------------------------------------------------------
-- Nested Containers B42 - Bag Groups
-- When a container holds many bags, Nested Containers adds a button for each one and the column
-- of container buttons gets very long. With this, once a container holds at least X bags (Options >
-- Mods, default 4) only its first bag stays in the column, with a "+N" badge: click the badge to
-- show the others, click the "-" badge to fold them again (the rest of the button selects the bag). Each container remembers whether you
-- opened it (until you quit the game).
--
-- The bag buttons are only hidden, never removed: crafting, "loot all", Proximity Inventory and
-- the other mods that read the list of containers still see every bag. If the container you have
-- open is inside a folded group, that group opens by itself.
-----------------------------------------------------------------------------------------------

require "ISUI/ISInventoryPage"
require "ISUI/ISButton"

NCBG = NCBG or {}
NCBG.expanded = NCBG.expanded or {}   -- key -> true when the player opened that group

local OPTIONS_ID = "NestedContainersBagGroups"
local THRESHOLDS = { 0, 3, 4, 5, 6, 8, 10 }  -- 0 = never group
local DEFAULT_INDEX = 3                       -- 4 bags
local thresholdOption = nil
local savedIndex = nil

-- PZAPI.ModOptions only loads saved values when the options screen is opened, so read our line
-- from ~/Zomboid/Lua/ModOptions.ini at start-up. (Build 42.23+: getModStorage():reader() falls back to
-- that folder for files the mod has not stored itself.)
local function openOptions()
    if getModStorage then
        local ok, st = pcall(getModStorage)
        if ok and st then return pcall(st.reader, st, "ModOptions.ini") end
    end
    return pcall(getFileReader, "ModOptions.ini", false)
end

local function loadSaved()
    local ok, reader = openOptions()
    if not ok or reader == nil then return end
    local prefix = "combobox|" .. OPTIONS_ID .. "|threshold|"
    while true do
        local okL, line = pcall(reader.readLine, reader)
        if not okL or line == nil then break end
        if string.sub(line, 1, #prefix) == prefix then
            local v = tonumber(string.sub(line, #prefix + 1))
            if v and THRESHOLDS[v] ~= nil then savedIndex = v end
        end
    end
    pcall(reader.close, reader)
end

local function threshold()
    return THRESHOLDS[savedIndex or DEFAULT_INDEX] or 4
end

local function makeOptions()
    local MO = PZAPI and PZAPI.ModOptions
    if MO == nil or type(MO.create) ~= "function" or MO:getOptions(OPTIONS_ID) ~= nil then return end
    local opts = MO:create(OPTIONS_ID, getText("UI_NCBG_Title"))
    thresholdOption = opts:addComboBox("threshold", getText("UI_NCBG_Threshold"), getText("UI_NCBG_Threshold_tip"))
    for i, n in ipairs(THRESHOLDS) do
        thresholdOption:addItem(n == 0 and getText("UI_NCBG_Never") or tostring(n), i == (savedIndex or DEFAULT_INDEX))
    end
    opts.apply = function(self)
        if thresholdOption then
            local ok, v = pcall(function() return thresholdOption:getValue() end)
            if ok and type(v) == "number" then savedIndex = v end
        end
        for n = 0, getNumActivePlayers() - 1 do
            local data = getPlayerData(n)
            if data then
                if data.playerInventory then NCBG.layout(data.playerInventory) end
                if data.lootInventory then NCBG.layout(data.lootInventory) end
            end
        end
    end
end
loadSaved()
makeOptions()

-- A key that stays the same for a container while the game runs (bag item ID or world position).
local function keyOf(container)
    if container == nil then return nil end
    local bag = container:getContainingItem()
    if bag then return "i" .. tostring(bag:getID()) end
    local parent = container:getParent()
    if parent and parent.getSquare and parent:getSquare() then
        local sq = parent:getSquare()
        return "o" .. sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() .. "," .. tostring(container:getType())
    end
    if parent and instanceof(parent, "BaseVehicle") then
        return "v" .. tostring(parent:getId()) .. "," .. tostring(container:getType())
    end
    return "c" .. tostring(container:getType())
end

local function depthOf(button)
    return button.ncb42Depth or 0
end

-- The first bag of a group stays in the column and carries a badge: "+N" when the group is folded
-- (click the badge to open the group), "-" when it is open (click the badge to fold it again).
-- Clicking the rest of the button selects that bag as usual.
-- Using a real bag button keeps the group working with CleanUI's grid and with mods that reorder
-- the column.

local function renderBadge(self)
    local prev = self.ncbgPrevRender
    if prev == nil then
        local cls = getmetatable(self)
        prev = cls and cls.render or ISButton.render
    end
    prev(self)
    local text = self.ncbgBadge
    if not text then return end
    local font = UIFont.Small
    local tw = getTextManager():MeasureStringX(font, text) + 6
    local th = getTextManager():getFontHeight(font)
    local x, y = self.width - tw - 1, self.height - th - 1
    self.ncbgBadgeRect = { x = x, y = y, w = tw, h = th }
    self:drawRect(x, y, tw, th, 0.85, 0.12, 0.22, 0.42)
    self:drawRectBorder(x, y, tw, th, 1, 0.55, 0.7, 1)
    self:drawText(text, x + 3, y, 1, 1, 1, 1, font)
end

local function clearBadge(button)
    if button.ncbgWrapped then
        button.render = button.ncbgPrevRender
        button.ncbgPrevRender = nil
        button.ncbgWrapped = nil
    end
    button.ncbgBadge = nil
    button.ncbgBadgeRect = nil
    button.ncbgKey = nil
    if button.ncbgBaseTip ~= nil then
        button:setTooltip(button.ncbgBaseTip ~= false and button.ncbgBaseTip or nil)
        button.ncbgBaseTip = nil
    end
    if button.ncbgOrigClick then
        button.onclick = button.ncbgOrigClick
        button.ncbgOrigClick = nil
    end
end

-- Only the badge itself opens or folds the group; the rest of the button selects that bag as usual.
local function onBadge(button)
    local r = button.ncbgBadgeRect
    if r == nil then return false end
    local mx, my = button:getMouseX(), button:getMouseY()
    local m = 2
    return mx >= r.x - m and mx <= r.x + r.w + m and my >= r.y - m and my <= r.y + r.h + m
end

local function onGroupClick(target, button, ...)
    local key = button.ncbgKey
    local page = button.ncbgPage
    local orig = button.ncbgOrigClick or ISInventoryPage.onBackpackClick
    if key and page and onBadge(button) then
        if NCBG.expanded[key] then NCBG.expanded[key] = nil else NCBG.expanded[key] = true end
        NCBG.layout(page)
        return
    end
    local r = orig(target, button, ...)
    if page then NCBG.layout(page) end
    return r
end

local function setBadge(page, button, key, text, tip)
    if not button.ncbgWrapped then
        button.ncbgPrevRender = rawget(button, "render")
        button.render = renderBadge
        button.ncbgWrapped = true
    end
    button.ncbgBadge = text
    button.ncbgKey = key
    button.ncbgPage = page
    if button.onclick ~= onGroupClick then
        button.ncbgOrigClick = button.onclick
        button.onclick = onGroupClick
    end
    if button.ncbgBaseTip == nil then button.ncbgBaseTip = button.tooltip or false end
    local base = button.ncbgBaseTip ~= false and button.ncbgBaseTip or ""
    button:setTooltip(base .. " <LINE> <RGB:0.6,0.75,1> " .. tip)
end

-- The column as the game and the other mods left it after a refresh (CleanUI may sort it, put the
-- floor last, use two columns...): every button visible, in the order it is seen, and the place of
-- each. Folding only takes buttons out; the visible ones move up into these same places, in this
-- same order, so the column keeps whatever look and order it had.
local function rowTolerance(page)
    return math.max(2, (page.buttonSize or 32) * 0.35)
end

local function captureColumn(page)
    local seen = {}
    for i, b in ipairs(page.backpacks or {}) do
        b:setVisible(true)
        seen[#seen + 1] = { button = b, index = i, x = b:getX(), y = b:getY() }
    end
    local tol = rowTolerance(page)
    table.sort(seen, function(a, b)
        if math.abs(a.y - b.y) > tol then return a.y < b.y end
        if a.x ~= b.x then return a.x < b.x end
        return a.index < b.index
    end)
    local order, slots = {}, {}
    for k, e in ipairs(seen) do
        order[k] = e.button
        slots[k] = { x = e.x, y = e.y }
    end
    -- the places themselves come from the column layout when it can tell them (CleanUI), so a
    -- button left out of place by another mod does not shift the others. The grid may start a few
    -- places down (CleanUI's own buttons above, e.g. "Equipped"): start where the first button is.
    if page.cleanUIGetContainerButtonPosition and #seen > 0 then
        local ok = pcall(function()
            if page.cleanUIUpdateContainerPanelMetrics then page:cleanUIUpdateContainerPanelMetrics() end
            local base = nil
            for b = 1, #seen + 8 do
                local x, y = page:cleanUIGetContainerButtonPosition(b)
                if math.abs(x - seen[1].x) < 2 and math.abs(y - seen[1].y) < 2 then base = b; break end
            end
            if base == nil then return end
            for k = 1, #order do
                local x, y = page:cleanUIGetContainerButtonPosition(base + k - 1)
                slots[k] = { x = x, y = y }
            end
        end)
        if not ok then
            for k, e in ipairs(seen) do slots[k] = { x = e.x, y = e.y } end
        end
    end
    local orig = {}
    for _, e in ipairs(seen) do orig[e.button] = { x = e.x, y = e.y } end
    page.ncbgOrigPos = orig
    page.ncbgOrder = order
    page.ncbgSlots = slots
end

-- Hides the bags of folded groups and moves the other buttons up.
function NCBG.layout(page)
    if page == nil or page.backpacks == nil or page.containerButtonPanel == nil then return end
    local list = page.backpacks
    local n = #list
    if page.ncbgOrder == nil or #page.ncbgOrder ~= n then captureColumn(page) end
    local order, slots = page.ncbgOrder, page.ncbgSlots
    local limit = threshold()

    for i = 1, n do clearBadge(list[i]) end

    -- groups follow the list order (a container, then the bags inside it)
    local hide = {}
    local anyGroup = false
    if limit > 0 then
        local i = 1
        while i <= n do
            local d = depthOf(list[i])
            local count, last = 0, i
            for j = i + 1, n do
                local dj = depthOf(list[j])
                if dj <= d then break end
                if dj == d + 1 then count = count + 1 end
                last = j
            end
            if count >= limit and last > i + 1 then
                local key = keyOf(list[i].inventory)
                local open = key ~= nil and NCBG.expanded[key] == true
                if not open then
                    -- the container on screen is inside this group (not the first bag): open it
                    for j = i + 2, last do
                        if list[j].inventory == page.inventory then open = true; break end
                    end
                end
                if key then
                    anyGroup = true
                    local first = list[i + 1]
                    if open then
                        setBadge(page, first, key, "-", getText("UI_NCBG_Hide", count))
                    else
                        setBadge(page, first, key, "+" .. tostring(count - 1), getText("UI_NCBG_Show", count))
                        for j = i + 2, last do hide[list[j]] = true end
                        i = last -- nothing inside a folded group is looked at again
                    end
                end
            end
            i = i + 1
        end
    end

    if not anyGroup then
        -- nothing folded: leave the column exactly as the game and the other mods built it
        local orig = page.ncbgOrigPos or {}
        for _, b in ipairs(order) do
            b:setVisible(true)
            local p = orig[b]
            if p then b:setX(p.x); b:setY(p.y) end
        end
        return
    end

    -- visible buttons take the places in the order the column showed them
    local k = 0
    local lastBottom = 0
    for _, b in ipairs(order) do
        if hide[b] then
            b:setVisible(false)
        else
            k = k + 1
            b:setVisible(true)
            b:setX(slots[k].x)
            b:setY(slots[k].y)
            lastBottom = math.max(lastBottom, slots[k].y + b:getHeight())
        end
    end
    if anyGroup then
        page.containerButtonPanel:setScrollHeight(lastBottom + (page.padding or 0))
    end
end

local function safeLayout(page)
    local ok, err = pcall(NCBG.layout, page)
    if not ok then print("[NestedContainersBagGroups] " .. tostring(err)) end
end

local function freshLayout(page)
    local ok, err = pcall(function()
        captureColumn(page)
        NCBG.layout(page)
    end)
    if not ok then print("[NestedContainersBagGroups] " .. tostring(err)) end
end

-- Wrapped when the game starts, so it runs after CleanUI and the other inventory mods have
-- finished building and sorting the column.
local function wrap(name, after)
    local orig = ISInventoryPage[name]
    if type(orig) ~= "function" then return end
    ISInventoryPage[name] = function(self, ...)
        local r = orig(self, ...)
        after(self, ...)
        return r
    end
end

-- Buttons come from a pool: one folded away before may now be another container. Show them all
-- again before the other mods sort the column (CleanUI only sorts the visible ones).
Events.OnRefreshInventoryWindowContainers.Add(function(page, state)
    if state == "end" then
        for _, b in ipairs(page.backpacks or {}) do b:setVisible(true) end
    end
end)

Events.OnGameStart.Add(function()
    wrap("refreshBackpacks", freshLayout)
    wrap("onInventoryContainerSizeChanged", freshLayout)
    wrap("cleanUIApplyScaleSettings", freshLayout)
    -- selecting a container that is folded away (keys, mouse wheel) opens its group
    wrap("selectContainer", function(self, button)
        if button and button.getIsVisible and not button:getIsVisible() then safeLayout(self) end
    end)
end)
