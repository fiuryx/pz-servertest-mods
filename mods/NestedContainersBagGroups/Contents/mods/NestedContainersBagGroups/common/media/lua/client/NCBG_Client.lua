-----------------------------------------------------------------------------------------------
-- Nested Containers B42 - Bag Groups
-- When a container holds many bags, Nested Containers adds a button for each one and the column
-- of container buttons gets very long. With this, the bags inside a container are folded under a
-- small "+N" button once there are at least X of them (Options > Mods, default 4). Click it to
-- show them, click it again to fold them. Each container remembers whether you opened it (until
-- you quit the game).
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

-- Small "+N" / "-" button under a container whose bags are grouped. Not part of page.backpacks.
local function onToggle(page, button)
    local key = button.ncbgKey
    if key == nil then return end
    if NCBG.expanded[key] then NCBG.expanded[key] = nil else NCBG.expanded[key] = true end
    NCBG.layout(page)
end

local function getToggle(page, i)
    page.ncbgToggles = page.ncbgToggles or {}
    local t = page.ncbgToggles[i]
    if t == nil then
        t = ISButton:new(0, 0, page.buttonSize, math.floor(page.buttonSize / 2), "", page, nil)
        t.anchorLeft = false
        t.anchorRight = true
        t:initialise()
        t:setFont(UIFont.Small)
        t.onclick = function(target, b) onToggle(page, b) end
        page.ncbgToggles[i] = t
    end
    if t:getParent() ~= page.containerButtonPanel then
        page.containerButtonPanel:addChild(t)
    end
    t:setWidth(page.buttonSize)
    t:setHeight(math.max(14, math.floor(page.buttonSize / 2)))
    t:setVisible(true)
    return t
end

-- Hides the bags of folded groups and puts the buttons one under the other again.
function NCBG.layout(page)
    if page == nil or page.backpacks == nil or page.containerButtonPanel == nil then return end
    local list = page.backpacks
    local n = #list
    local limit = threshold()

    -- which buttons start a group, and how far it goes
    local groups = {}         -- index of parent -> { last = index, count = bags directly inside, key = key }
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
            if count >= limit then
                local key = keyOf(list[i].inventory)
                local open = key ~= nil and NCBG.expanded[key] == true
                -- the container on screen is inside this group: open it
                if not open then
                    for j = i + 1, last do
                        if list[j].inventory == page.inventory then open = true; break end
                    end
                end
                groups[i] = { last = last, count = last - i, direct = count, key = key, open = open }
            end
        end
    end

    -- hide / show and stack them again
    local hiddenUntil = 0
    local y = -1
    local used = 0
    for i = 1, n do
        local b = list[i]
        local hidden = i <= hiddenUntil
        b:setVisible(not hidden)
        if not hidden then
            b:setY(y)
            y = y + page.buttonSize
            local g = groups[i]
            if g then
                used = used + 1
                local t = getToggle(page, used)
                t.ncbgKey = g.key
                t:setY(y)
                if g.open then
                    t:setTitle("-")
                    t:setTooltip(getText("UI_NCBG_Hide", g.direct))
                else
                    t:setTitle("+" .. tostring(g.direct))
                    t:setTooltip(getText("UI_NCBG_Show", g.direct))
                    hiddenUntil = g.last
                end
                y = y + t:getHeight()
            end
        end
    end
    -- toggles not used this time
    for i = used + 1, #(page.ncbgToggles or {}) do
        local t = page.ncbgToggles[i]
        t:setVisible(false)
        if t:getParent() == page.containerButtonPanel then page.containerButtonPanel:removeChild(t) end
    end
    if n > 0 then
        page.containerButtonPanel:setScrollHeight(math.max(y, 0))
    end
end

local function safeLayout(page)
    local ok, err = pcall(NCBG.layout, page)
    if not ok then print("[NestedContainersBagGroups] " .. tostring(err)) end
end

Events.OnRefreshInventoryWindowContainers.Add(function(page, state)
    if state == "end" then safeLayout(page) end
end)

local origSizeChanged = ISInventoryPage.onInventoryContainerSizeChanged
function ISInventoryPage:onInventoryContainerSizeChanged(...)
    local r = origSizeChanged(self, ...)
    for _, t in ipairs(self.ncbgToggles or {}) do t:setWidth(self.buttonSize) end
    safeLayout(self)
    return r
end

-- Selecting a container (click, keys, mouse wheel) also opens the group it is in.
local origSelect = ISInventoryPage.selectContainer
function ISInventoryPage:selectContainer(button, ...)
    local r = origSelect(self, button, ...)
    if button and not button:isVisible() then safeLayout(self) end
    return r
end
