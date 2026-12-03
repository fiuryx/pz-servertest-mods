-- Re-equip After Exercise and Wringing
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

-- Kahlua (the game's Lua) has no next(), so tables are checked with pairs.
local function hasEntries(t)
    for _ in pairs(t) do return true end
    return false
end

local function reequip(ui)
    if not ui or type(ui.itemsToReequip) ~= "table" or not hasEntries(ui.itemsToReequip) then return end
    local player = ui.player
    local list = ui.itemsToReequip
    ui.itemsToReequip = {}
    ui.currentExercice = nil
    local inv = player:getInventory()
    for kind, item in pairs(list) do
        if item and inv:contains(item, true) then
            if kind == PRIMARY_ITEM then
                ISWorldObjectContextMenu.equip(player, player:getPrimaryHandItem(), item, true, false)
            elseif kind == SECONDARY_ITEM then
                ISWorldObjectContextMenu.equip(player, player:getSecondaryHandItem(), item, false, false)
            elseif kind == TWO_HANDS_ITEM then
                ISWorldObjectContextMenu.equip(player, player:getPrimaryHandItem(), item, true, true)
            elseif not player:isEquippedClothing(item) then
                ISInventoryPaneContextMenu.wearItem(item, player:getPlayerNum())
            end
        end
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
                pcall(reequip, self)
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
            return origEquip(self, ...)
        end
    end
    if ISFitnessAction and not ISFitnessAction._RAAF then
        ISFitnessAction._RAAF = true
        local origStop, origPerform = ISFitnessAction.stop, ISFitnessAction.perform
        ISFitnessAction.stop = function(self, ...)
            local r = origStop(self, ...)
            pcall(reequip, self.fitnessUI)
            return r
        end
        ISFitnessAction.perform = function(self, ...)
            local r = origPerform(self, ...)
            pcall(reequip, self.fitnessUI)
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
    if maskPending then pcall(restoreHeadGear, player) end
    if wrungPending then pcall(restoreWrung, player) end
end)
