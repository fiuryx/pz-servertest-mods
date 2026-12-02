-- Re-equip After Exercise and Wringing
--
-- Exercise: the fitness window takes your bags off (and the items in your hands) and should put them back when
-- the exercise ends. But its check runs every frame from the moment you press OK, before the exercise has even
-- started, so it queues the re-equip too early and forgets the list; when the exercise ends (by time or when you
-- move) the game stops the action and clears the queue, so nothing is put back. Closing the window also lost it.
-- Here the items are put back when the exercise action really ends, whether the window is open or not.
--
-- Wringing clothes: the game takes off the garment you are wearing, wrings it and leaves it in the inventory.
-- Here it is worn again after wringing.

local PRIMARY_ITEM, SECONDARY_ITEM, TWO_HANDS_ITEM = "primary", "secondary", "twohands"

local function reequip(ui)
    if not ui or type(ui.itemsToReequip) ~= "table" or not next(ui.itemsToReequip) then return end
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
    if ISInventoryPaneContextMenu and ISInventoryPaneContextMenu.onWringClothing and not ISInventoryPaneContextMenu._RAAF then
        ISInventoryPaneContextMenu._RAAF = true
        ISInventoryPaneContextMenu.onWringClothing = function(items, player)
            local playerObj = getSpecificPlayer(player)
            items = ISInventoryPane.getActualItems(items)
            for _, item in ipairs(items) do repeat
                if not instanceof(item, "Clothing") then break end
                ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
                local worn = playerObj:isEquippedClothing(item)
                if playerObj:isEquipped(item) then
                    ISTimedActionQueue.add(ISUnequipAction:new(playerObj, item, 50))
                end
                ISTimedActionQueue.add(ISWringClothing:new(playerObj, item))
                if worn then
                    ISTimedActionQueue.add(ISWearClothing:new(playerObj, item))
                end
            until true end
        end
    end
end

Events.OnGameStart.Add(install)
