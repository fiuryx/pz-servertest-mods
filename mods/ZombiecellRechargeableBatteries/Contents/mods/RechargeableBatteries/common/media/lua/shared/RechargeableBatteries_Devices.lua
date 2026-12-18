-- Rechargeable Batteries: use them in the same devices as Base.Battery.
--
-- The game does not remember which battery is inside a device, only its charge: taking a battery out
-- always creates a new Base.Battery. So when a rechargeable battery goes in, the device remembers it in
-- its modData (rbBattery = { y = cycles }), and when a battery comes out of that device the Base.Battery
-- the game creates is swapped for a rechargeable one with the same charge and wear.
--
-- Flashlights and other items that take batteries through craft recipes: our own "Insert" recipes put it
-- in (vanilla OnCreate copies the charge); any recipe that gives a Base.Battery back from that item
-- (vanilla RemoveBattery or another mod's) is watched to give the rechargeable battery back.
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


----------------------------------------------------------------------------- craft recipes (flashlights, other mods)
-- Works with any recipe that follows the vanilla pattern, from the game or from other mods:
--  * a recipe that consumes a rechargeable battery and keeps another item (our "Insert" recipes):
--    that item remembers the battery (rbBattery = { y = cycles });
--  * a recipe that creates a Base.Battery from an item that remembers a rechargeable battery
--    (vanilla RemoveBattery, Video Game Consoles RemoveBatteryGB...): the Base.Battery is swapped.
local function log(msg) print("[RechargeableBatteries] " .. msg) end

local function inputItems(action)
    local list = {}
    pcall(function()
        local inputs = action.logic and action.logic:getRecipeData() and action.logic:getRecipeData():getAllInputItems()
        for i = 0, (inputs and inputs:size() or 0) - 1 do table.insert(list, inputs:get(i)) end
    end)
    if #list == 0 and action.items then -- fallback: items the action was built with
        pcall(function()
            for i = 0, action.items:size() - 1 do table.insert(list, action.items:get(i)) end
        end)
    end
    return list
end

local function split(list)
    local battery, holders, normal = nil, {}, nil
    for _, it in ipairs(list) do
        if RB.isBattery(it) then battery = it
        elseif it:getFullType() == "Base.Battery" then normal = it
        else table.insert(holders, it) end
    end
    return battery, holders, normal
end

-- Which items hold a rechargeable battery is also kept by item ID in the server's global mod data: in
-- multiplayer the item a recipe works on may not keep the modData set by an earlier recipe.
local function devices()
    local ok, t = pcall(function() return ModData.getOrCreate("RechargeableBatteries_Devices") end)
    return ok and t or {}
end

local function idOf(item)
    local ok, id = pcall(function() return item:getID() end)
    return ok and id and tostring(id) or nil
end

local function remember(item, state)
    item:getModData().rbBattery = state
    local id = idOf(item)
    if id then devices()[id] = state end
end

local function forget(item)
    item:getModData().rbBattery = nil
    local id = idOf(item)
    if id then devices()[id] = nil end
end

local function findSaved(holders)
    for _, it in ipairs(holders) do
        local st = it:getModData().rbBattery
        if type(st) ~= "table" then
            local id = idOf(it)
            st = id and devices()[id] or nil
        end
        if type(st) == "table" then return { item = it, state = st } end
    end
    return nil
end

local function isEmpty(item)
    local ok, v = pcall(function()
        if item.getCurrentUsesFloat then return item:getCurrentUsesFloat() end
        return item:getUsedDelta()
    end)
    return ok and tonumber(v) ~= nil and tonumber(v) <= 0.0001
end

-- A flashlight that runs flat counts as having no battery (vanilla "Remove battery" needs charge), so the
-- rechargeable battery it remembers would be lost: give it back with no charge.
local function giveDeadBattery(character, holder, state)
    forget(holder)
    syncModData(character, holder)
    local inv = character:getInventory()
    local rb = RB.newBattery()
    rb:getModData().rbCycles = tonumber(state and state.y) or 0
    RB.setCharge(rb, 0)
    inv:AddItem(rb)
    sync(inv, rb, true)
    return rb
end

-- For the context menu action: the remembered state of an empty item, or nil.
function RB.deadBatteryState(item)
    if not item or not isEmpty(item) then return nil end
    local saved = findSaved({ item })
    return saved and saved.state or nil
end

-- Runs where the action completes (server in multiplayer).
function RB.takeDeadBattery(character, item)
    local state = RB.deadBatteryState(item)
    if not state then return false end
    giveDeadBattery(character, item, state)
    log("dead rechargeable battery taken out of " .. tostring(item:getFullType()))
    return true
end

local function createdBattery(action)
    local found
    pcall(function()
        local out = ArrayList.new()
        action.logic:getCreatedOutputItems(out)
        for i = 0, out:size() - 1 do
            local it = out:get(i)
            if it:getFullType() == "Base.Battery" then found = it break end
        end
    end)
    return found
end

local function installHandcraft()
    if not ISHandcraftAction or ISHandcraftAction._RB then return end
    ISHandcraftAction._RB = true
    local orig = ISHandcraftAction.performRecipe
    ISHandcraftAction.performRecipe = function(self, ...)
        -- Inputs before the recipe runs (the battery is consumed by it) and after (the recipe data is
        -- only filled while it runs, so a "remove" recipe may show its kept item only then).
        local battery, holders, normal = split(inputItems(self))
        local saved = findSaved(holders)
        -- a battery going into an item that still remembers a flat rechargeable one: give that one back
        if saved and (battery or normal) and isEmpty(saved.item) then
            pcall(giveDeadBattery, self.character, saved.item, saved.state)
            log("flat rechargeable battery given back before a new one went in")
            saved = nil
        end
        local cycles = battery and RB.getCycles(battery) or 0
        local r = orig(self, ...)
        local ok, err = pcall(function()
            local name = self.craftRecipe and self.craftRecipe:getName() or "?"
            local after = inputItems(self)
            local b2, h2 = split(after)
            if normal then return end -- a normal battery went in: nothing to remember
            if not battery and b2 then battery = b2; cycles = RB.getCycles(b2) end
            if #holders == 0 then holders = h2 end
            if not saved then saved = findSaved(h2) end
            if battery then
                for _, it in ipairs(holders) do
                    remember(it, { y = cycles })
                    syncModData(self.character, it)
                end
                log("battery put in by recipe " .. name .. " (item " .. tostring(holders[1] and idOf(holders[1])) .. ")")
                return
            end
            local created = createdBattery(self)
            if created then
                if saved then
                    forget(saved.item)
                    syncModData(self.character, saved.item)
                    swapForRechargeable(self.character, created, saved.state)
                    log("rechargeable battery taken out by recipe " .. name)
                else
                    log("normal battery taken out by recipe " .. name .. " (item " .. tostring(h2[1] and idOf(h2[1]) or (holders[1] and idOf(holders[1]))) .. ", no rechargeable battery recorded)")
                end
            end
        end)
        if not ok then log("error: " .. tostring(err)) end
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

-- state of a device: an item (walkie-talkie, radio in hand) is also looked up by ID (see remember)
local function holderState(holder)
    local st = holder:getModData().rbBattery
    if type(st) ~= "table" and instanceof(holder, "InventoryItem") then
        local id = idOf(holder)
        st = id and devices()[id] or nil
    end
    return type(st) == "table" and st or nil
end

local function setHolderState(holder, state)
    if instanceof(holder, "InventoryItem") then
        if state then remember(holder, state) else forget(holder) end
    else
        holder:getModData().rbBattery = state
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
                if holder then setHolderState(holder, { y = cycles }); saveHolder(self, holder) end
            else
                inv:Remove(temp) -- not taken: undo
            end
            self.secondaryItem = rb
            return r
        elseif self.isRemove and holder and holderState(holder) then
            local state = holderState(holder)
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
                    setHolderState(holder, nil)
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
