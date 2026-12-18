-- Base Computer - crafting with what the base holds.
--
-- Inside the base of a computer you may use (with power), the game's crafting window and the
-- right-click crafting options also see the base's containers. When a craft needs something that is
-- not at hand, the character walks to the containers that hold it, takes it with the game's transfer
-- actions, and then crafts with the game's own crafting action (which also walks to the workstation when
-- the recipe needs one). The game itself chooses which items a recipe uses; this only goes and gets
-- them. Several crafts are done one after another, with a progress panel and a Stop button.
-- Afterwards, what was made and what was brought but not used can be put away in the storages.
require "ISUI/ISInventoryPaneContextMenu"
require "Entity/ISEntityUI"
require "Entity/ISUI/CraftRecipe/ISHandCraftPanel"
require "Entity/ISUI/CraftRecipe/ISCraftInputItems"
require "Entity/ISUI/CraftRecipe/ISWidgetHandCraftControl"
require "TimedActions/ISTimedActionQueue"
require "BaseComputer/BC_Shared"
require "BaseComputer/BC_Scan"
require "BaseComputer/BC_Sort"
require "BaseComputer/BC_Job"

local BC = BaseComputer
local Scan, Sort = BC.Scan, BC.Sort
local Craft = BC.Craft or {}
BC.Craft = Craft

Craft.depth = Craft.depth or 0       -- > 0 while a crafting panel or menu asks which containers it can use
Craft.bypass = false                 -- true to get the game's own (nearby) containers
Craft.MAX_TIMES = 50
Craft.CONTAINERS_MS = 30000          -- how long the list of the base's containers is kept
Craft.RECIPES_MS = 8000              -- the crafting window rebuilds its list at most this often in a base

local function T(key, ...) return getText(key, ...) end
local function now() return getTimestampMs() end

---------------------------------------------------------------------------------------------------
-- Which base the player is in
---------------------------------------------------------------------------------------------------
-- The zone (from BC.zones) around the player whose computer is loaded and powered, or nil.
-- The game asks for containers many times in a row: the answer is kept for the rest of the tick.
local tickCount, zoneMemo = 0, {}
Events.OnTick.Add(function() tickCount = tickCount + 1 end)

local findZone
function Craft.zoneFor(player)
    if not player then return nil end
    local m = zoneMemo[player]
    if m and m.tick == tickCount then return m.zone, m.computer end
    local zone, computer = findZone(player)
    if not m then
        m = {}
        zoneMemo[player] = m
    end
    m.tick, m.zone, m.computer = tickCount, zone, computer
    return zone, computer
end

findZone = function(player)
    local zones = BC.getZones(player)
    local x, y, z = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    for _, zone in ipairs(zones) do
        if Scan.inside(zone.boxes, x, y, z) then
            local computer = BC.computerAt(zone.key)
            if computer then
                if BC.isPowered(computer) then
                    Craft.poweredAt[zone.key] = now()
                    return zone, computer
                end
                Craft.poweredAt[zone.key] = nil
            elseif Craft.poweredAt[zone.key] and now() - Craft.poweredAt[zone.key] < Craft.FAR_POWER_MS then
                -- far side of a big base: the computer is not loaded, but it had power a moment ago
                return zone, nil
            end
        end
    end
    return nil
end

local containerCache = {}
Craft.poweredAt = {}
Craft.FAR_POWER_MS = 10 * 60 * 1000 -- how long a computer seen with power counts as powered while not loaded
Craft.REREAD_TILES = 8               -- walking this far reads the base's containers again

function Craft.onZones()
    containerCache = {}
    zoneMemo = {}
end

-- The world containers of a zone (loaded squares only), kept for a while. Read room by room when the
-- base is a building or a safehouse (the computer is loaded, so its boxes can be worked out here).
function Craft.baseContainers(zone, computer, player)
    local c = containerCache[zone.key]
    local px, py = player and player:getX(), player and player:getY()
    local moved = c and px and c.x and (math.abs(px - c.x) >= Craft.REREAD_TILES or math.abs(py - c.y) >= Craft.REREAD_TILES)
    if c and now() < c.untilMs and not moved then return c.list end
    local list = {}
    local opts = zone.profile and zone.profile.opts or {}
    local skipTrash = opts.skipTrash ~= false
    local boxes = computer and zone.profile and Scan.boxes(zone.profile, computer) or zone.boxes
    Scan.eachSquare(boxes, function(sq)
        Scan.eachContainer(sq, function(obj, cont, ckey)
            if not (skipTrash and Scan.isTrash(cont)) then list[#list + 1] = cont end
        end)
    end)
    containerCache[zone.key] = { untilMs = now() + Craft.CONTAINERS_MS, list = list, x = px, y = py }
    return list
end

---------------------------------------------------------------------------------------------------
-- The game's list of usable containers, plus the base's while a crafting panel asks
---------------------------------------------------------------------------------------------------
local originalGetContainers = nil

local function withBase(character, containers)
    if Craft.bypass or Craft.depth <= 0 or not character or not containers then return containers end
    local zone, computer = Craft.zoneFor(character)
    if not zone then return containers end
    local out = ArrayList.new()
    local seen = {}
    for i = 0, containers:size() - 1 do
        local c = containers:get(i)
        out:add(c)
        seen[c] = true
    end
    for _, c in ipairs(Craft.baseContainers(zone, computer, character)) do
        if not seen[c] then
            out:add(c)
            seen[c] = true
        end
    end
    return out
end

-- The containers the game would use without the base.
function Craft.localContainers(player)
    local previous = Craft.bypass
    Craft.bypass = true
    local ok, res = pcall(ISInventoryPaneContextMenu.getContainers, player)
    Craft.bypass = previous
    if not ok then error(res) end
    return res
end

-- The containers with the base.
function Craft.allContainers(player)
    Craft.depth = Craft.depth + 1
    local ok, res = pcall(ISInventoryPaneContextMenu.getContainers, player)
    Craft.depth = Craft.depth - 1
    if not ok then error(res) end
    return res
end

local function scoped(fn)
    return function(...)
        Craft.depth = Craft.depth + 1
        local results = { pcall(fn, ...) }
        Craft.depth = Craft.depth - 1
        if not results[1] then error(results[2]) end
        return unpack(results, 2)
    end
end

---------------------------------------------------------------------------------------------------
-- What a recipe would use, and which of it is not at hand
---------------------------------------------------------------------------------------------------
function Craft.newLogic(player, bench, iso, withTheBase)
    local logic = HandcraftLogic.new(player, bench, iso)
    logic:setContainers(withTheBase and Craft.allContainers(player) or Craft.localContainers(player))
    return logic
end

local function applyRecipe(logic, req)
    local anchor = req.anchor
    if anchor and anchor:getContainer() then
        logic:setRecipeFromContextClick(req.recipe, anchor)
    else
        logic:setRecipe(req.recipe)
    end
end

-- Can the recipe be done with what is at hand (inventory and the containers next to the player)? Then the
-- base is left alone and the game crafts as usual, even if the base has the same things.
local function doableAtHand(player, req)
    local ok, res = pcall(function()
        local logic = Craft.newLogic(player, req.bench, req.iso, false)
        applyRecipe(logic, req)
        return logic:canPerformCurrentRecipe()
    end)
    return ok and res == true
end

-- Every item the current recipe of a logic would use (including the "recipe at hand" item).
local function inputsOf(logic)
    local list = {}
    local items = logic:getRecipeData():getAllInputItems()
    for i = 0, items:size() - 1 do list[#list + 1] = items:get(i) end
    if logic:isUsingRecipeAtHandBenefit() then
        local at = logic:getUsingRecipeAtHandItem()
        if at then list[#list + 1] = at end
    end
    return list
end

local function outermost(item)
    local c = item:getContainer()
    local outer = item.getOutermostContainer and item:getOutermostContainer() or nil
    return c, outer or c
end

-- Items not in a container the game can reach from here.
function Craft.remoteItems(player, items)
    local near = {}
    local locals = Craft.localContainers(player)
    for i = 0, locals:size() - 1 do near[locals:get(i)] = true end
    local out = {}
    for _, item in ipairs(items) do
        local c, outer = outermost(item)
        if c and not near[c] and not near[outer] then out[#out + 1] = item end
    end
    return out
end

local function squareOf(container)
    local parent = container and container:getParent()
    if parent and parent.getSquare then return parent:getSquare() end
    return container and container.getSourceGrid and container:getSourceGrid() or nil
end

local function recipeName(recipe)
    local ok, name = pcall(recipe.getTranslationName, recipe)
    if ok and name and name ~= "" then return name end
    return recipe:getName()
end

---------------------------------------------------------------------------------------------------
-- The crafting job
---------------------------------------------------------------------------------------------------
local current = nil
local closing = nil

function Craft.isRunning() return current ~= nil end

local function queueEmpty(player)
    local q = ISTimedActionQueue.getTimedActionQueue(player)
    return not (q and q.queue and #q.queue > 0)
end

local function mark(j, step)
    j.expect = step
    ISTimedActionQueue.add(BC_MarkAction:new(j.player, function() j.reached = step end))
end

-- Puts away what the craft left in the inventory (made, or brought and not used).
local function storeLeftovers(j)
    local zone = j.zone
    if not (zone.profile and zone.profile.opts and zone.profile.opts.craftStore ~= false) then return false end
    local computer = BC.computerAt(zone.key)
    if not computer then return false end
    local carried, any = {}, false
    local items = j.player:getInventory():getItems()
    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if item and not j.before[item:getID()] and not item:isEquipped() and not item:isFavorite() then
            carried[item:getID()] = true
            any = true
        end
    end
    if not any then return false end
    BC.Job.start(j.player, zone.profile, computer, "carried", carried)
    return true
end

local function finish(j, key)
    if current ~= j then return end
    current = nil
    j.finished = key
    if key == "UI_BC_SortCancelled" then ISTimedActionQueue.clear(j.player) end
    HaloTextHelper.addText(j.player, T(key))
    if j.panel and j.panel.stopBtn then j.panel.stopBtn:setVisible(false) end
    if key ~= "UI_BC_SortCancelled" and storeLeftovers(j) then
        -- the storing job shows its own panel
        if j.panel then j.panel:close() end
        return
    end
    j.closeAt = now() + 7000
    closing = j
end

function Craft.stop(key)
    if current then finish(current, key or "UI_BC_SortCancelled") end
end

-- Step 1: go and get what is not at hand for one craft.
local function fetchStep(j)
    if j.done >= j.total then return finish(j, "UI_BC_CraftDone") end
    local req, player = j.req, j.player
    local logic = Craft.newLogic(player, req.bench, req.iso, true)
    applyRecipe(logic, req)
    if not logic:canPerformCurrentRecipe() then
        return finish(j, j.done == 0 and "UI_BC_CraftMissing" or "UI_BC_CraftDone")
    end
    local remote = Craft.remoteItems(player, inputsOf(logic))
    if #remote > 0 then
        local inv = player:getInventory()
        local room = inv:getEffectiveCapacity(player) - inv:getContentsWeight()
        local weight = 0
        for _, item in ipairs(remote) do weight = weight + item:getActualWeight() end
        if weight > room then return finish(j, "UI_BC_CraftTooHeavy") end
        -- one stop per piece of furniture, nearest first
        local groups, order = {}, {}
        for _, item in ipairs(remote) do
            local _, outer = outermost(item)
            local sq = squareOf(outer)
            if not sq then return finish(j, "UI_BC_CraftCantReach") end
            local g = groups[sq]
            if not g then
                g = { square = sq, items = {} }
                groups[sq] = g
                order[#order + 1] = g
            end
            g.items[#g.items + 1] = item
        end
        local px, py = player:getX(), player:getY()
        table.sort(order, function(a, b)
            local da = (a.square:getX() - px) ^ 2 + (a.square:getY() - py) ^ 2
            local db = (b.square:getX() - px) ^ 2 + (b.square:getY() - py) ^ 2
            return da < db
        end)
        for _, g in ipairs(order) do
            if not Sort.walkTo(player, g.square) then return finish(j, "UI_BC_CraftCantReach") end
            for _, item in ipairs(g.items) do
                local a = ISInventoryTransferUtil.newInventoryTransferAction(player, item, item:getContainer(), inv)
                if a then ISTimedActionQueue.add(a) end
            end
            px, py = g.square:getX(), g.square:getY()
        end
    end
    mark(j, "fetched")
end

-- Step 2: craft once with what is now at hand (the game's own crafting action).
local function craftStep(j)
    local req, player = j.req, j.player
    local logic = Craft.newLogic(player, req.bench, req.iso, false)
    applyRecipe(logic, req)
    if not logic:canPerformCurrentRecipe() then return finish(j, "UI_BC_CraftFailed") end
    if not req.recipe:isCanBeDoneFromFloor() then
        local inv = player:getInventory()
        for _, item in ipairs(inputsOf(logic)) do
            if item:getContainer() ~= inv then ISInventoryPaneContextMenu.transferIfNeeded(player, item) end
        end
    end
    pcall(logic.updateManualInputAllowedItemTypes, logic)
    local actions = ISEntityUI.HandcraftStartMultiple(player, logic, false, 1, false)
    if not actions or #actions == 0 then return finish(j, "UI_BC_CraftFailed") end
    for _, action in ipairs(actions) do ISTimedActionQueue.add(action) end
    mark(j, "crafted")
end

-- req = { recipe, bench, iso, anchor, times }
function Craft.start(player, zone, req)
    if current then finish(current, "UI_BC_SortCancelled") end
    if BC.Job.isRunning() then BC.Job.stop("UI_BC_SortCancelled") end
    if closing then
        if closing.panel then closing.panel:close() end
        closing = nil
    end
    ISTimedActionQueue.clear(player)
    local j = { player = player, zone = zone, req = req, done = 0,
        total = math.max(1, math.min(Craft.MAX_TIMES, req.times or 1)), before = {} }
    local items = player:getInventory():getItems()
    for i = 0, items:size() - 1 do j.before[items:get(i):getID()] = true end
    local name = recipeName(req.recipe)
    j.title = T("UI_BC_CraftTitle", name)
    j.line = function() return T("UI_BC_CraftProgress", j.done, j.total) end
    j.result = function() return T("UI_BC_CraftResult", j.done, j.total) end
    j.stop = function(key) if current == j then finish(j, key) end end
    j.panel = BC_SortPanel:new(player)
    j.panel.job = j
    j.panel:initialise()
    j.panel:instantiate()
    j.panel:addToUIManager()
    current = j
    fetchStep(j)
end

Events.OnTick.Add(function()
    if closing and now() > closing.closeAt then
        if closing.panel then closing.panel:close() end
        closing = nil
    end
    local j = current
    if not j then return end
    if j.player:isDead() then return finish(j, "UI_BC_SortCancelled") end
    if not queueEmpty(j.player) then return end
    if j.reached ~= j.expect then
        -- the queue emptied before the step ended: the player took over, or an action failed
        return finish(j, "UI_BC_SortCancelled")
    end
    j.reached = nil
    if j.expect == "fetched" then
        craftStep(j)
    else
        j.done = j.done + 1
        fetchStep(j)
    end
end)

---------------------------------------------------------------------------------------------------
-- Hooks into the game's crafting
---------------------------------------------------------------------------------------------------
-- Crafting window "Craft" button (the game's window, or Neat Crafting's with craftTimes).
local function startFromControl(original, control, force, craftTimes)
    local logic, player = control.logic, control.player
    if Craft.bypass or not logic or not player or logic:isCraftActionInProgress() or not logic:getRecipe() then
        return original(control, force, craftTimes)
    end
    local zone = Craft.zoneFor(player)
    if not zone then return original(control, force, craftTimes) end
    if doableAtHand(player, { recipe = logic:getRecipe(), bench = logic:getCraftBench(), iso = logic:getIsoObject() }) then
        -- the window's logic sees the base too: let the game craft with what is at hand
        pcall(function() logic:setContainers(Craft.localContainers(player)) end)
        return original(control, force, craftTimes)
    end
    local ok, remote = pcall(function() return Craft.remoteItems(player, inputsOf(logic)) end)
    if not ok or #remote == 0 then return original(control, force, craftTimes) end
    local times = tonumber(craftTimes) or 1
    if not craftTimes and control.allowBatchCraft and control.entryBox then
        times = math.max(1, tonumber(control.entryBox:getInternalText()) or 1)
    end
    Craft.start(player, zone, { recipe = logic:getRecipe(), bench = logic:getCraftBench(),
        iso = logic:getIsoObject(), times = times })
end

-- Right-click crafting options.
local function startFromContext(original, selectedItem, recipe, player, all, eatPercentage)
    local playerObj = getSpecificPlayer(player)
    local zone = playerObj and not Craft.bypass and Craft.zoneFor(playerObj)
    if not zone then return original(selectedItem, recipe, player, all, eatPercentage) end
    local logic = Craft.newLogic(playerObj, nil, nil, true)
    logic:setIsoObject(logic:findCraftSurface(playerObj, 2))
    logic:setRecipeFromContextClick(recipe, selectedItem)
    if not logic:canPerformCurrentRecipe() then return original(selectedItem, recipe, player, all, eatPercentage) end
    if doableAtHand(playerObj, { recipe = recipe, anchor = selectedItem, iso = logic:getIsoObject() }) then
        return original(selectedItem, recipe, player, all, eatPercentage)
    end
    local remote = Craft.remoteItems(playerObj, inputsOf(logic))
    if #remote == 0 then return original(selectedItem, recipe, player, all, eatPercentage) end
    local times = 1
    if all then times = math.max(1, logic:getPossibleCraftCount(false) or 1) end
    Craft.start(playerObj, zone, { recipe = recipe, anchor = selectedItem, iso = logic:getIsoObject(), times = times })
end

function Craft.install()
    local CM = ISInventoryPaneContextMenu
    if CM.getContainers ~= Craft.wGetContainers then
        local original = CM.getContainers
        originalGetContainers = original
        Craft.wGetContainers = function(character, ...)
            return withBase(character, original(character, ...))
        end
        CM.getContainers = Craft.wGetContainers
    end
    -- the crafting window and the right-click menu see the base
    if ISHandCraftPanel and ISHandCraftPanel.updateContainers ~= Craft.wPanelContainers then
        Craft.wPanelContainers = scoped(ISHandCraftPanel.updateContainers)
        ISHandCraftPanel.updateContainers = Craft.wPanelContainers
    end
    if ISCraftInputItems and ISCraftInputItems.updateContainers ~= Craft.wInputContainers then
        Craft.wInputContainers = scoped(ISCraftInputItems.updateContainers)
        ISCraftInputItems.updateContainers = Craft.wInputContainers
    end
    if CM.createMenu ~= Craft.wCreateMenu then
        Craft.wCreateMenu = scoped(CM.createMenu)
        CM.createMenu = Craft.wCreateMenu
    end
    -- starting a craft
    if ISWidgetHandCraftControl and ISWidgetHandCraftControl.startHandcraft ~= Craft.wStart then
        local original = ISWidgetHandCraftControl.startHandcraft
        Craft.wStart = function(control, force) return startFromControl(original, control, force) end
        ISWidgetHandCraftControl.startHandcraft = Craft.wStart
    end
    if CM.OnNewCraft ~= Craft.wOnNewCraft then
        local original = CM.OnNewCraft
        Craft.wOnNewCraft = function(...) return startFromContext(original, ...) end
        CM.OnNewCraft = Craft.wOnNewCraft
    end
    -- Neat Crafting's window
    if NC_HandCraftPanel then
        for _, name in ipairs({ "updateContainers", "update" }) do
            local key = "wNC_" .. name
            if NC_HandCraftPanel[name] and NC_HandCraftPanel[name] ~= Craft[key] then
                Craft[key] = scoped(NC_HandCraftPanel[name])
                NC_HandCraftPanel[name] = Craft[key]
            end
        end
    end
    if NC_CraftActionPanel and NC_CraftActionPanel.startHandcraft and NC_CraftActionPanel.startHandcraft ~= Craft.wNCStart then
        local original = NC_CraftActionPanel.startHandcraft
        Craft.wNCStart = function(control, force, craftTimes) return startFromControl(original, control, force, craftTimes) end
        NC_CraftActionPanel.startHandcraft = Craft.wNCStart
    end
    if not Craft.ncCallback and type(NC_RegisterUiToggleCallback) == "function" then
        Craft.ncCallback = true
        NC_RegisterUiToggleCallback(function() Craft.install() end)
    end
    -- with the whole base the window's recipe list is slow to rebuild: not more often than every few seconds
    if ISHandCraftPanel and ISHandCraftPanel.refreshRecipeList ~= Craft.wRefresh then
        local original = ISHandCraftPanel.refreshRecipeList
        Craft.wRefresh = function(self, force, ...)
            if not force and self.player and Craft.zoneFor(self.player) then
                if self.bcRefreshAt and now() < self.bcRefreshAt then
                    self.bcRefreshPending = true
                    return
                end
            end
            self.bcRefreshAt = now() + Craft.RECIPES_MS
            self.bcRefreshPending = false
            return original(self, force, ...)
        end
        ISHandCraftPanel.refreshRecipeList = Craft.wRefresh
    end
    if ISHandCraftPanel and ISHandCraftPanel.update ~= Craft.wPanelUpdate then
        local original = ISHandCraftPanel.update
        Craft.wPanelUpdate = function(self, ...)
            if self.bcRefreshPending and now() >= (self.bcRefreshAt or 0) then ISHandCraftPanel.drawDirty = true end
            return original(self, ...)
        end
        ISHandCraftPanel.update = Craft.wPanelUpdate
    end
end

Craft.install()
-- again once every mod has loaded (Neat Crafting's window is defined later), and if another mod
-- replaced the same functions afterwards
Events.OnGameBoot.Add(Craft.install)
Events.OnGameStart.Add(Craft.install)

-- Opens the game's crafting window (from the computer).
function Craft.openWindow(player)
    ISEntityUI.OpenHandcraftWindow(player, nil)
end
