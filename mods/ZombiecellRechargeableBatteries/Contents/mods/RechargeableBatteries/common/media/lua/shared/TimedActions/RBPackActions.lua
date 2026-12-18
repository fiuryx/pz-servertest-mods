-- Rechargeable Batteries: open a pack of 4 / put 4 batteries back in a pack.
-- complete() runs on the server in multiplayer (and locally in single player).
require "TimedActions/ISBaseTimedAction"
require "RechargeableBatteries"
local RB = RechargeableBatteries

local NEW_CHARGE = 0.7 -- low self-discharge Ni-MH come about 70% charged from the shop

----------------------------------------------------------------------------- open a pack
RBUnpackAction = ISBaseTimedAction:derive("RBUnpackAction")

function RBUnpackAction:isValid()
    return self.item ~= nil and self.character:getInventory():contains(self.item)
end

function RBUnpackAction:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "")
end

function RBUnpackAction:perform()
    ISBaseTimedAction.perform(self)
end

function RBUnpackAction:complete()
    local inv = self.character:getInventory()
    if not inv:contains(self.item) then return false end
    local saved = self.item:getModData().rbBatteries
    inv:Remove(self.item)
    sendRemoveItemFromContainer(inv, self.item)
    for i = 1, RB.SLOTS do
        local b = RB.newBattery()
        local st = type(saved) == "table" and saved[i] or nil
        if st then
            b:getModData().rbCycles = tonumber(st.y) or 0
            RB.setCharge(b, tonumber(st.c) or 0)
        else
            RB.setCharge(b, NEW_CHARGE)
        end
        inv:AddItem(b)
        sendAddItemToContainer(inv, b)
    end
    return true
end

function RBUnpackAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 60
end

function RBUnpackAction:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.maxTime = o:getDuration()
    return o
end

----------------------------------------------------------------------------- pack 4 batteries
RBPackAction = ISBaseTimedAction:derive("RBPackAction")

local function findBatteries(inv, first)
    local list = { first }
    local items = inv:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if #list >= RB.SLOTS then break end
        if it ~= first and RB.isBattery(it) then table.insert(list, it) end
    end
    return list
end

function RBPackAction:isValid()
    local inv = self.character:getInventory()
    return self.item ~= nil and inv:contains(self.item) and #findBatteries(inv, self.item) >= RB.SLOTS
end

function RBPackAction:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "")
end

function RBPackAction:perform()
    ISBaseTimedAction.perform(self)
end

function RBPackAction:complete()
    local inv = self.character:getInventory()
    local list = findBatteries(inv, self.item)
    if #list < RB.SLOTS then return false end
    local pack = instanceItem(RB.PACK)
    local saved = {}
    for i, b in ipairs(list) do
        saved[i] = { c = RB.getCharge(b), y = RB.getCycles(b) }
        inv:Remove(b)
        sendRemoveItemFromContainer(inv, b)
    end
    pack:getModData().rbBatteries = saved
    inv:AddItem(pack)
    sendAddItemToContainer(inv, pack)
    return true
end

function RBPackAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 80
end

function RBPackAction:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.maxTime = o:getDuration()
    return o
end

----------------------------------------------------------------------------- open a carton (15 packs)
-- The carton keeps each pack's saved batteries in modData.rbPacks: a table (the pack's rbBatteries)
-- or 0 for a new pack that was never opened.
RBUnpackCartonAction = ISBaseTimedAction:derive("RBUnpackCartonAction")

function RBUnpackCartonAction:isValid()
    return self.item ~= nil and self.character:getInventory():contains(self.item)
end

function RBUnpackCartonAction:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "")
end

function RBUnpackCartonAction:perform()
    ISBaseTimedAction.perform(self)
end

function RBUnpackCartonAction:complete()
    local inv = self.character:getInventory()
    if not inv:contains(self.item) then return false end
    local saved = self.item:getModData().rbPacks
    inv:Remove(self.item)
    sendRemoveItemFromContainer(inv, self.item)
    for i = 1, RB.CARTON_PACKS do
        local pack = instanceItem(RB.PACK)
        local st = type(saved) == "table" and saved[i] or nil
        if type(st) == "table" then pack:getModData().rbBatteries = st end
        inv:AddItem(pack)
        sendAddItemToContainer(inv, pack)
    end
    return true
end

function RBUnpackCartonAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 120
end

function RBUnpackCartonAction:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.maxTime = o:getDuration()
    return o
end

----------------------------------------------------------------------------- put 15 packs in a carton
RBPackCartonAction = ISBaseTimedAction:derive("RBPackCartonAction")

local function findPacks(inv, first)
    local list = { first }
    local items = inv:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if #list >= RB.CARTON_PACKS then break end
        if it ~= first and it:getFullType() == RB.PACK then table.insert(list, it) end
    end
    return list
end
RB.findPacks = findPacks

function RBPackCartonAction:isValid()
    local inv = self.character:getInventory()
    return self.item ~= nil and inv:contains(self.item) and #findPacks(inv, self.item) >= RB.CARTON_PACKS
end

function RBPackCartonAction:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "")
end

function RBPackCartonAction:perform()
    ISBaseTimedAction.perform(self)
end

function RBPackCartonAction:complete()
    local inv = self.character:getInventory()
    local list = findPacks(inv, self.item)
    if #list < RB.CARTON_PACKS then return false end
    local carton = instanceItem(RB.CARTON)
    local saved = {}
    for i, p in ipairs(list) do
        local st = p:getModData().rbBatteries
        saved[i] = type(st) == "table" and st or 0
        inv:Remove(p)
        sendRemoveItemFromContainer(inv, p)
    end
    carton:getModData().rbPacks = saved
    inv:AddItem(carton)
    sendAddItemToContainer(inv, carton)
    return true
end

function RBPackCartonAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 150
end

function RBPackCartonAction:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.maxTime = o:getDuration()
    return o
end

----------------------------------------------------------------------------- take a flat battery out
-- A flashlight that ran flat counts as empty, and the game's "Remove battery" needs charge.
RBTakeDeadBatteryAction = ISBaseTimedAction:derive("RBTakeDeadBatteryAction")

function RBTakeDeadBatteryAction:isValid()
    return self.item ~= nil and self.character:getInventory():contains(self.item)
end

function RBTakeDeadBatteryAction:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "")
end

function RBTakeDeadBatteryAction:perform()
    ISBaseTimedAction.perform(self)
end

function RBTakeDeadBatteryAction:complete()
    if not self.character:getInventory():contains(self.item) then return false end
    if RB.takeDeadBattery then RB.takeDeadBattery(self.character, self.item) end
    return true
end

function RBTakeDeadBatteryAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 30
end

function RBTakeDeadBatteryAction:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.maxTime = o:getDuration()
    return o
end
