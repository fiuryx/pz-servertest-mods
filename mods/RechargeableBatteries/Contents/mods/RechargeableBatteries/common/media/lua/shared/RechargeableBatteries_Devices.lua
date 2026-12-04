-- Rechargeable Batteries: use them in the same devices as Base.Battery.
--
-- The game does not remember which battery is inside a device, only its charge: taking a battery out
-- always creates a new Base.Battery. So when a rechargeable battery goes in, the device remembers it in
-- its modData (rbBattery = { y = cycles }), and when a battery comes out of that device the Base.Battery
-- the game creates is swapped for a rechargeable one with the same charge and wear.
--
-- Flashlights (and anything tagged flashlight/usesbattery): craft recipes. Our own recipe
-- "InsertRechargeableBattery" puts it in (vanilla OnCreate copies the charge); the vanilla "RemoveBattery"
-- is watched to give the rechargeable battery back.
-- Radios, walkie-talkies, TVs and other DeviceData devices: ISDeviceBatteryAction.
--
-- Everything that changes items runs where the action completes (server in multiplayer).
require "RechargeableBatteries"
require "TimedActions/ISDeviceBatteryAction"
pcall(require, "Entity/TimedActions/ISHandcraftAction")
local RB = RechargeableBatteries

local function sync(container, item, added)
    if not container then return end
    pcall(function()
        if added then sendAddItemToContainer(container, item) else sendRemoveItemFromContainer(container, item) end
    end)
end

local function syncModData(character, item)
    pcall(function() syncItemModData(character, item) end)
end

-- Swaps a Base.Battery the game just created for a rechargeable one with the same charge.
local function swapForRechargeable(character, battery, state)
    local container = battery:getContainer() or character:getInventory()
    local charge = RB.getCharge(battery)
    if battery:getContainer() then
        battery:getContainer():Remove(battery)
        sync(container, battery, false)
    end
    local rb = RB.newBattery()
    rb:getModData().rbCycles = tonumber(state and state.y) or 0
    RB.setCharge(rb, charge)
    container:AddItem(rb)
    sync(container, rb, true)
    return rb
end

local function hasTag(item, tag)
    local ok, r = pcall(function()
        if ItemTag and ItemTag[tag] then return item:hasTag(ItemTag[tag]) end
        return item:hasTag("base:" .. string.lower(tag))
    end)
    return ok and r == true
end

----------------------------------------------------------------------------- flashlights (craft recipes)
local function installHandcraft()
    if not ISHandcraftAction or ISHandcraftAction._RB then return end
    ISHandcraftAction._RB = true
    local orig = ISHandcraftAction.performRecipe
    ISHandcraftAction.performRecipe = function(self, ...)
        local name = self.craftRecipe and self.craftRecipe:getName() or nil
        if name ~= "InsertRechargeableBattery" and name ~= "RemoveBattery" then return orig(self, ...) end
        -- inputs before the recipe consumes them
        local light, battery
        pcall(function()
            local inputs = self.logic and self.logic:getRecipeData() and self.logic:getRecipeData():getAllInputItems()
            for i = 0, (inputs and inputs:size() or 0) - 1 do
                local it = inputs:get(i)
                if RB.isBattery(it) then battery = it
                elseif hasTag(it, "FLASHLIGHT") or hasTag(it, "USESBATTERY") then light = it end
            end
        end)
        local cycles = battery and RB.getCycles(battery) or 0
        local state = light and light:getModData().rbBattery or nil
        local r = orig(self, ...)
        pcall(function()
            if name == "InsertRechargeableBattery" and light then
                light:getModData().rbBattery = { y = cycles }
                syncModData(self.character, light)
            elseif name == "RemoveBattery" and light and state then
                light:getModData().rbBattery = nil
                syncModData(self.character, light)
                local out = ArrayList.new()
                self.logic:getCreatedOutputItems(out)
                for i = 0, out:size() - 1 do
                    local it = out:get(i)
                    if it:getFullType() == "Base.Battery" then swapForRechargeable(self.character, it, state) break end
                end
            end
        end)
        return r
    end
end

----------------------------------------------------------------------------- radios and other devices
local function deviceHolder(action)
    local p = action.parameter
    if p == nil then return nil end
    if instanceof(p, "IsoGridSquare") then
        local dd = action.deviceData
        local parent = dd and dd.getParent and dd:getParent()
        return parent
    end
    local inv = action.character and action.character:getInventory()
    return inv and inv:getItemWithID(p) or nil
end

local function saveHolder(action, holder)
    if not holder then return end
    if instanceof(holder, "InventoryItem") then
        syncModData(action.character, holder)
    else
        pcall(function() holder:transmitModData() end)
    end
end

local function installDevices()
    if not ISDeviceBatteryAction or ISDeviceBatteryAction._RB then return end
    ISDeviceBatteryAction._RB = true
    local orig = ISDeviceBatteryAction.invoke
    ISDeviceBatteryAction.invoke = function(self, ...)
        local holder = deviceHolder(self)
        if not self.isRemove and RB.isBattery(self.secondaryItem) then
            -- put a Base.Battery with the same charge in its place, so the device takes it the normal way
            local rb, inv = self.secondaryItem, self.character:getInventory()
            if not self:isValid() or not inv:contains(rb) then return end
            local temp = instanceItem("Base.Battery")
            RB.setCharge(temp, RB.getCharge(rb))
            inv:AddItem(temp)
            self.secondaryItem = temp
            local cycles = RB.getCycles(rb)
            local r = orig(self, ...)
            if not inv:contains(temp) then -- the device took it
                inv:Remove(rb)
                sync(inv, rb, false)
                if holder then holder:getModData().rbBattery = { y = cycles }; saveHolder(self, holder) end
            else
                inv:Remove(temp) -- not taken: undo
            end
            self.secondaryItem = rb
            return r
        elseif self.isRemove and holder and holder:getModData().rbBattery then
            local state = holder:getModData().rbBattery
            local inv = self.character:getInventory()
            local before = {}
            local list = inv:getItems()
            for i = 0, list:size() - 1 do before[list:get(i)] = true end
            local r = orig(self, ...)
            list = inv:getItems()
            for i = 0, list:size() - 1 do
                local it = list:get(i)
                if not before[it] and it:getFullType() == "Base.Battery" then
                    swapForRechargeable(self.character, it, state)
                    holder:getModData().rbBattery = nil
                    saveHolder(self, holder)
                    break
                end
            end
            return r
        end
        return orig(self, ...)
    end
end

local function install()
    installHandcraft()
    installDevices()
end

install()
Events.OnGameBoot.Add(install)
if Events.OnServerStarted then Events.OnServerStarted.Add(install) end
