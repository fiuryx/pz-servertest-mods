-- Re-equip After Exercise and Wringing
-- (also yoga and meditation from Lifestyle, which take your bags off on their own)
-- Each part can be turned off in Options > Mods.
--
-- Exercise: the fitness window takes your bags off (and the items in your hands) and should put them back when
-- the exercise ends. But its check runs every frame from the moment you press OK, before the exercise has even
-- started, so it queues the re-equip too early and forgets the list; when the exercise ends (by time or when you
-- move) the game stops the action and clears the queue, so nothing is put back. Closing the window also lost it.
-- Here the items are put back when the exercise action really ends, whether the window is open or not.
--
-- Wringing clothes: the game takes off the garment you are wearing, wrings it and leaves it in the inventory.
-- Here it is worn again after wringing (whatever menu started it).

local PRIMARY_ITEM, SECONDARY_ITEM, TWO_HANDS_ITEM = "primary", "secondary", "twohands"

-- Options (Options > Mods), each player chooses: exercise, wringing, welding mask. All on by default.
local MOD = "ReequipAfterActionsFix"
local opts
local function initOptions()
    if opts or not (PZAPI and PZAPI.ModOptions) then return end
    opts = PZAPI.ModOptions:create(MOD, getText("UI_RAAF_Title"))
    opts:addTickBox("exercise", getText("UI_RAAF_Exercise"), true, getText("UI_RAAF_Exercise_tooltip"))
    opts:addTickBox("wring", getText("UI_RAAF_Wring"), true, getText("UI_RAAF_Wring_tooltip"))
    opts:addTickBox("mask", getText("UI_RAAF_Mask"), true, getText("UI_RAAF_Mask_tooltip"))
end
initOptions()

local function enabled(id)
    local ok, v = pcall(function() return opts:getOption(id):getValue() end)
    if not ok or v == nil then return true end
    return v == true
end

-- Kahlua (the game's Lua) has no next(), so tables are checked with pairs.
local function hasEntries(t)
    for _ in pairs(t) do return true end
    return false
end

local fitPending = {}       -- per player: { list = items taken off, started = bool, idle = ticks }

local function log(msg) print("[ReequipAfterActionsFix] " .. msg) end

-- Puts back what is not back yet (items already worn or in the hands are skipped), so it can run more
-- than once for the same list.
local function reequipList(player, list, why)
    if not player or type(list) ~= "table" or not hasEntries(list) then return 0 end
    local n = 0
    local inv = player:getInventory()
    for kind, item in pairs(list) do
        if item and inv:contains(item, true) then
            if kind == PRIMARY_ITEM then
                if player:getPrimaryHandItem() ~= item then
                    ISWorldObjectContextMenu.equip(player, player:getPrimaryHandItem(), item, true, false)
                    n = n + 1
                end
            elseif kind == SECONDARY_ITEM then
                if player:getSecondaryHandItem() ~= item then
                    ISWorldObjectContextMenu.equip(player, player:getSecondaryHandItem(), item, false, false)
                    n = n + 1
                end
            elseif kind == TWO_HANDS_ITEM then
                if player:getPrimaryHandItem() ~= item then
                    ISWorldObjectContextMenu.equip(player, player:getPrimaryHandItem(), item, true, true)
                    n = n + 1
                end
            elseif not player:isEquippedClothing(item) then
                ISInventoryPaneContextMenu.wearItem(item, player:getPlayerNum())
                n = n + 1
            end
        end
    end
    if n > 0 then log("exercise: putting back " .. n .. " item(s) (" .. why .. ")") end
    return n
end

local function reequip(ui, why)
    if not enabled("exercise") then
        if ui then ui.itemsToReequip = {} ui.currentExercice = nil end
        return
    end
    if not ui or type(ui.itemsToReequip) ~= "table" or not hasEntries(ui.itemsToReequip) then return end
    local list = ui.itemsToReequip
    ui.itemsToReequip = {}
    ui.currentExercice = nil
    reequipList(ui.player, list, why or "exercise ended")
end

-- Fallback that does not depend on the fitness window or on other mods' action code: once the exercise has
-- started, wait until the player is no longer exercising and the action queue has been empty for a moment.
local function isExercising(player)
    local ok, r = pcall(function() return player:getFitness():getCurrentExe() end)
    if ok and r then return true end
    local q = ISTimedActionQueue.getTimedActionQueue(player)
    if q and q.queue then
        for _, a in ipairs(q.queue) do
            if a and a.Type == "ISFitnessAction" then return true end
        end
    end
    return false
end

local function pollExercise(player)
    local st = fitPending[player:getPlayerNum()]
    if not st then return end
    if not enabled("exercise") then fitPending[player:getPlayerNum()] = nil return end
    if isExercising(player) then st.started = true st.idle = 0 return end
    local q = ISTimedActionQueue.getTimedActionQueue(player)
    if q and q.queue and #q.queue > 0 then st.idle = 0 return end
    st.idle = (st.idle or 0) + 1
    -- not started after a long while: the exercise was cancelled before it began
    if (st.started and st.idle >= 30) or (not st.started and st.idle >= 300) then
        fitPending[player:getPlayerNum()] = nil
        reequipList(player, st.list, st.started and "exercise over" or "exercise cancelled")
    end
end

-- Welding mask: actions that need it (removing burnt cars, metal welding from mods...) put the mask on, which
-- takes off whatever you had on your head, and never put your gear back. When a welding mask is worn as the
-- first step of a longer job, the items worn at that moment are remembered; once the job is over (the action
-- queue stays empty for a moment), the mask is taken off and the missing items are worn again.
local maskState = {}
local maskPending = false

local function isWeldingMask(item)
    if not item then return false end
    if ItemTag and ItemTag.WELDING_MASK and item.hasTag and item:hasTag(ItemTag.WELDING_MASK) then return true end
    return item.getType and item:getType() == "WeldingMask"
end

local function queueLength(player)
    local q = ISTimedActionQueue.getTimedActionQueue(player)
    return (q and q.queue) and #q.queue or 0
end

local function rememberHeadGear(action)
    if not enabled("mask") then return end
    local player = action.character
    if not player or not isWeldingMask(action.item) or player:isEquippedClothing(action.item) then return end
    local n = player:getPlayerNum()
    if maskState[n] or queueLength(player) < 2 then return end -- a plain "wear" from the menu is left alone
    local worn, list = player:getWornItems(), {}
    for i = 0, worn:size() - 1 do
        local item = worn:get(i):getItem()
        if item and item ~= action.item then table.insert(list, item) end
    end
    maskState[n] = { player = player, mask = action.item, worn = list, idle = 0 }
    maskPending = true
end

-- Wringing: the menu takes the garment off, wrings it and leaves it in the inventory. When the wring
-- action is created the garment is still worn, so its ID is remembered; once the action queue has stayed
-- empty for a moment, every remembered garment that is in the inventory and not worn is put on again.
-- (Looked up by ID: in multiplayer the item object can be replaced when the server syncs the inventory.)
local wrungState = {}
local wrungPending = false

local function rememberWrung(character, item)
    if not enabled("wring") then return end
    if not character or not item or not character:isEquippedClothing(item) then return end
    local n = character:getPlayerNum()
    local st = wrungState[n]
    if not st then st = { player = character, ids = {}, idle = 0 }; wrungState[n] = st end
    st.ids[item:getID()] = true
    st.idle = 0
    wrungPending = true
    print("[ReequipAfterActionsFix] wring: will wear again " .. tostring(item:getFullType()))
end

local function restoreWrung(player)
    local n = player:getPlayerNum()
    local st = wrungState[n]
    if not st or st.player ~= player then return end
    if queueLength(player) > 0 then st.idle = 0 return end
    st.idle = st.idle + 1
    if st.idle < 30 then return end
    wrungState[n] = nil
    wrungPending = hasEntries(wrungState)
    local inv = player:getInventory()
    for id in pairs(st.ids) do
        local item = inv:getItemById(id)
        if item and not player:isEquippedClothing(item) then
            print("[ReequipAfterActionsFix] wring: wearing again " .. tostring(item:getFullType()))
            ISInventoryPaneContextMenu.wearItem(item, n)
        end
    end
end

local function restoreHeadGear(player)
    local st = player and maskState[player:getPlayerNum()]
    if not st or st.player ~= player then return end
    if queueLength(player) > 0 then st.idle = 0 return end
    st.idle = st.idle + 1
    if st.idle < 30 then return end
    maskState[player:getPlayerNum()] = nil
    maskPending = hasEntries(maskState)
    local inv = player:getInventory()
    local missing = {}
    for _, item in ipairs(st.worn) do
        if not player:isEquippedClothing(item) and inv:contains(item, true) then table.insert(missing, item) end
    end
    if #missing == 0 then return end
    if player:isEquippedClothing(st.mask) then
        ISTimedActionQueue.add(ISUnequipAction:new(player, st.mask, 50))
    end
    for _, item in ipairs(missing) do
        ISInventoryPaneContextMenu.wearItem(item, player:getPlayerNum())
    end
end

-- Lifestyle (yoga and meditation): its menu takes your worn bags off before the action (unless its sandbox
-- option keeps them on) and never puts them back. The bags worn when the option is chosen are remembered by ID
-- (in multiplayer the item object can be replaced when the server syncs the inventory) and worn again once the
-- action queue has stayed empty for a moment (the action ended, was finished or was cancelled).
local lsState = {}
local lsPending = false

local function rememberBags(player, what)
    if not enabled("exercise") or not player then return end
    local ids, n = {}, 0
    local worn = player:getWornItems()
    for i = 0, worn:size() - 1 do
        local item = worn:get(i):getItem()
        if item and instanceof(item, "InventoryContainer") then ids[item:getID()] = true; n = n + 1 end
    end
    if n == 0 then return end
    lsState[player:getPlayerNum()] = { player = player, ids = ids, idle = 0, what = what }
    lsPending = true
    log(what .. ": will put back " .. n .. " bag(s)")
end

local function restoreBags(player)
    local n = player:getPlayerNum()
    local st = lsState[n]
    if not st or st.player ~= player then return end
    if queueLength(player) > 0 then st.idle = 0 return end
    st.idle = st.idle + 1
    if st.idle < 30 then return end
    lsState[n] = nil
    lsPending = hasEntries(lsState)
    local inv, count = player:getInventory(), 0
    for id in pairs(st.ids) do
        local item = inv:getItemById(id)
        if item and not player:isEquippedClothing(item) then
            ISInventoryPaneContextMenu.wearItem(item, n)
            count = count + 1
        end
    end
    if count > 0 then log(st.what .. ": putting back " .. count .. " bag(s)") end
end

local function wrapLifestyle(option, what)
    if not option or type(option.onAction) ~= "function" or option._RAAF then return end
    option._RAAF = true
    local orig = option.onAction
    option.onAction = function(worldobjects, self, thisPlayer, ...)
        pcall(rememberBags, thisPlayer, what)
        return orig(worldobjects, self, thisPlayer, ...)
    end
end

local function queueEmpty(player)
    local q = ISTimedActionQueue.getTimedActionQueue(player)
    return not q or not q.queue or #q.queue == 0
end

local function install()
    if ISFitnessUI and not ISFitnessUI._RAAF then
        ISFitnessUI._RAAF = true
        -- the window no longer re-equips on its own while the exercise is still to come
        ISFitnessUI.update = function(self)
            if self.currentExercice and not self.player:getFitness():getCurrentExe() and queueEmpty(self.player) then
                -- exercise cancelled before it started (or already over): put things back
                pcall(reequip, self, "window")
            end
        end
    end
    -- Some fitness mods (FWO Fitness Workout Overhaul) replace equipItems with a copy that takes the items
    -- off but no longer remembers them; remember them here before it runs.
    if ISFitnessUI and ISFitnessUI.equipItems and not ISFitnessUI._RAAFequip then
        ISFitnessUI._RAAFequip = true
        local origEquip = ISFitnessUI.equipItems
        ISFitnessUI.equipItems = function(self, ...)
            pcall(function()
                local p = self.player
                if self.exeData and self.exeData.item and not p:getInventory():contains(self.exeData.item, true) then return end
                local list = {}
                local prim, sec = p:getPrimaryHandItem(), p:getSecondaryHandItem()
                if prim and p:isItemInBothHands(prim) then
                    list[TWO_HANDS_ITEM] = prim
                else
                    list[PRIMARY_ITEM] = prim
                    list[SECONDARY_ITEM] = sec
                end
                local fwo = SandboxVars and SandboxVars.FWOFitness
                if not (fwo and fwo.KeepBagsOn) then
                    local worn = p:getWornItems()
                    for i = 0, worn:size() - 1 do
                        local item = worn:get(i):getItem()
                        if item and instanceof(item, "InventoryContainer") then list["clothing" .. i] = item end
                    end
                end
                self.itemsToReequip = list
            end)
            local r = origEquip(self, ...)
            pcall(function()
                if r ~= false and type(self.itemsToReequip) == "table" and hasEntries(self.itemsToReequip) then
                    fitPending[self.player:getPlayerNum()] = { list = self.itemsToReequip, started = false, idle = 0 }
                    local n = 0
                    for _ in pairs(self.itemsToReequip) do n = n + 1 end
                    log("exercise: took off " .. n .. " item(s), will put them back")
                end
            end)
            return r
        end
    end
    if ISFitnessAction and not ISFitnessAction._RAAF then
        ISFitnessAction._RAAF = true
        local origStop, origPerform = ISFitnessAction.stop, ISFitnessAction.perform
        ISFitnessAction.stop = function(self, ...)
            local r = origStop(self, ...)
            pcall(reequip, self.fitnessUI, "exercise stopped")
            return r
        end
        ISFitnessAction.perform = function(self, ...)
            local r = origPerform(self, ...)
            pcall(reequip, self.fitnessUI, "exercise finished")
            return r
        end
    end
    -- Wringing: the garment is remembered as worn when the wring action is created (the menu queues the
    -- unequip just before, so it is still worn at that moment) and worn again when the wring ends. This
    -- works whatever menu queued it (vanilla, CleanUI or other mods).
    if ISWringClothing and not ISWringClothing._RAAF then
        ISWringClothing._RAAF = true
        local origNew = ISWringClothing.new
        ISWringClothing.new = function(self, character, item)
            local o = origNew(self, character, item)
            pcall(rememberWrung, character, item)
            return o
        end
    end
    -- Lifestyle: yoga and meditation (the menu reads option.onAction each time it is built)
    if ZenWellnessContextMenu and ZenWellnessContextMenu.Options then
        wrapLifestyle(ZenWellnessContextMenu.Options.Yoga, "yoga")
        wrapLifestyle(ZenWellnessContextMenu.Options.Meditation, "meditation")
    end
    if ISWearClothing and not ISWearClothing._RAAF then
        ISWearClothing._RAAF = true
        local origStart = ISWearClothing.start
        ISWearClothing.start = function(self, ...)
            pcall(rememberHeadGear, self)
            return origStart(self, ...)
        end
    end
end

Events.OnGameStart.Add(install)
Events.OnPlayerUpdate.Add(function(player)
    if not player or not player:isLocalPlayer() then return end
    if fitPending[player:getPlayerNum()] then pcall(pollExercise, player) end
    if maskPending then pcall(restoreHeadGear, player) end
    if wrungPending then pcall(restoreWrung, player) end
    if lsPending then pcall(restoreBags, player) end
end)
