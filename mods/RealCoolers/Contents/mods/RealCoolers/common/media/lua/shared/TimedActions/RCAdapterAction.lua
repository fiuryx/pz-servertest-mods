-- Real Coolers: fitting or removing the 12 V car adapter on a cooler. complete() runs on the server in
-- multiplayer: it takes or gives back the adapter and updates the adapter registry for everyone.
require "TimedActions/ISBaseTimedAction"
require "RealCoolers"
local RC = RealCoolers

RCAdapterAction = ISBaseTimedAction:derive("RCAdapterAction")

function RCAdapterAction:isValid()
    local inv = self.character:getInventory()
    if not self.cooler or not inv:contains(self.cooler, true) then return false end
    if self.install then return inv:getFirstTypeRecurse(RC.ADAPTER) ~= nil and not RC.hasAdapter(self.cooler) end
    return RC.hasAdapter(self.cooler)
end

function RCAdapterAction:start()
    self:setActionAnim("Craft")
end

function RCAdapterAction:perform()
    ISBaseTimedAction.perform(self)
end

function RCAdapterAction:complete()
    local inv = self.character:getInventory()
    local reg = RC.adapters()
    local key = tostring(self.cooler:getID())
    if self.install then
        local adapter = inv:getFirstTypeRecurse(RC.ADAPTER)
        if not adapter or reg[key] then return false end
        local c = adapter:getContainer() or inv
        c:Remove(adapter)
        if isServer() then sendRemoveItemFromContainer(c, adapter) end
        reg[key] = true
    else
        if not reg[key] then return false end
        reg[key] = nil
        local adapter = instanceItem(RC.ADAPTER)
        inv:AddItem(adapter)
        if isServer() then sendAddItemToContainer(inv, adapter) end
    end
    if RC.sendAdapters then RC.sendAdapters() end
    return true
end

function RCAdapterAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 120
end

function RCAdapterAction:new(character, cooler, install)
    local o = ISBaseTimedAction.new(self, character)
    o.cooler = cooler
    o.install = install
    o.maxTime = o:getDuration()
    return o
end
