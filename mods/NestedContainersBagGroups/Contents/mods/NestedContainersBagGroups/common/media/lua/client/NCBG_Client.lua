-----------------------------------------------------------------------------------------------
-- Nested Containers B42 - Bag Groups
-- When a container holds many bags, Nested Containers adds a button for each one and the column
-- of container buttons gets very long. With this, once a container holds at least X bags (Options >
-- Mods, default 4) only its first bag stays in the column, with a "+N" badge: click it to show the
-- others, click the "-" badge corner to fold them again. Each container remembers whether you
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
-- from ~/Zomboid/Lua/ModOptions.ini at start-up.
local function loadSaved()
    local ok, reader = pcall(getFileReader, "ModOptions.ini", false)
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
-- (click it to open the group), "-" when it is open (click the badge corner to fold it again).
-- Using a real bag button keeps the group working with CleanUI's grid and with mods that reorder
-- the column.
local BADGE_W = 0.62   -- part of the button the badge covers (bottom-right corner)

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

local function onGroupClick(target, button, ...)
    local key = button.ncbgKey
    local page = button.ncbgPage
    local orig = button.ncbgOrigClick or ISInventoryPage.onBackpackClick
    if key and page then
        if not NCBG.expanded[key] then
            NCBG.expanded[key] = true
        else
            local mx, my = button:getMouseX(), button:getMouseY()
            if mx >= button.width * (1 - BADGE_W) and my >= button.height * (1 - BADGE_W) then
                NCBG.expanded[key] = nil
            end
        end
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

-- Where CleanUI / the game put each button (in list order) right after building the column. Folded
-- buttons are taken out and the visible ones move up into these same places, so whatever layout the
-- column uses (vanilla, CleanUI grid, other mods) is kept.
local function captureSlots(page)
    local slots = {}
    for i, b in ipairs(page.backpacks or {}) do
        slots[i] = { x = b:getX(), y = b:getY() }
    end
    page.ncbgSlots = slots
end

-- Hides the bags of folded groups and puts the buttons one after the other again.
function NCBG.layout(page)
    if page == nil or page.backpacks == nil or page.containerButtonPanel == nil then return end
    local list = page.backpacks
    local n = #list
    local limit = threshold()

    -- which buttons hold a group, and how far it goes
    local groups = {}
    local anyGroup = false
    if limit > 0 then
        for i = 1, n do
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
                groups[i] = { last = last, direct = count, key = key, open = open }
                anyGroup = true
            end
        end
    end

    for i = 1, n do clearBadge(list[i]) end

    local slots = page.ncbgSlots
    if slots == nil or #slots ~= n then
        captureSlots(page)
        slots = page.ncbgSlots
    end
    if not anyGroup then
        -- nothing to fold: every button visible, in the place the column gave it
        for i = 1, n do
            list[i]:setVisible(true)
            list[i]:setX(slots[i].x)
            list[i]:setY(slots[i].y)
        end
        return
    end

    local hiddenUntil = 0
    local shown = {}          -- first bag of a folded group: already placed, keep it visible
    local visible = 0
    local lastBottom = 0
    for i = 1, n do
        local b = list[i]
        local hidden = i <= hiddenUntil
        if shown[i] then
            b:setVisible(true)
        else
            b:setVisible(not hidden)
        end
        if not hidden then
            visible = visible + 1
            b:setX(slots[visible].x)
            b:setY(slots[visible].y)
            lastBottom = math.max(lastBottom, b:getBottom())
            local g = groups[i]
            if g and g.key then
                local first = list[i + 1]
                if g.open then
                    setBadge(page, first, g.key, "-", getText("UI_NCBG_Hide", g.direct))
                else
                    setBadge(page, first, g.key, "+" .. tostring(g.direct - 1), getText("UI_NCBG_Show", g.direct))
                    -- the first bag stays, the rest of the group is folded
                    -- show the first bag (and nothing below it), hide the rest of the group
                    visible = visible + 1
                    first:setVisible(true)
                    first:setX(slots[visible].x)
                    first:setY(slots[visible].y)
                    lastBottom = math.max(lastBottom, first:getBottom())
                    for j = i + 2, g.last do list[j]:setVisible(false) end
                    shown[i + 1] = true
                    hiddenUntil = g.last
                end
            end
        end
    end
    if n > 0 then
        page.containerButtonPanel:setScrollHeight(lastBottom + (page.padding or 0))
    end
end

local function safeLayout(page)
    local ok, err = pcall(NCBG.layout, page)
    if not ok then print("[NestedContainersBagGroups] " .. tostring(err)) end
end

Events.OnRefreshInventoryWindowContainers.Add(function(page, state)
    if state == "end" then
        -- buttons come from a pool: one hidden here before may now be another container
        for _, b in ipairs(page.backpacks or {}) do b:setVisible(true) end
        pcall(captureSlots, page)
        safeLayout(page)
    end
end)

-- Wrapped when the game starts, after CleanUI and the other inventory mods have set up their versions.
local function wrap(name, after)
    local orig = ISInventoryPage[name]
    if type(orig) ~= "function" then return end
    ISInventoryPage[name] = function(self, ...)
        local r = orig(self, ...)
        after(self, ...)
        return r
    end
end

Events.OnGameStart.Add(function()
    local function relayout(self)
        for _, b in ipairs(self.backpacks or {}) do b:setVisible(true) end
        self.ncbgSlots = nil   -- the column placed every button again: take the new places
        safeLayout(self)
    end
    wrap("onInventoryContainerSizeChanged", relayout)
    wrap("cleanUIApplyScaleSettings", relayout)
    -- selecting a container that is folded away (keys, mouse wheel) opens its group
    wrap("selectContainer", function(self, button)
        if button and button.getIsVisible and not button:getIsVisible() then safeLayout(self) end
    end)
end)
