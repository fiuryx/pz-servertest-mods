-- Temporary diagnostics: logs what happens when several items are moved into a binder.
require "TimedActions/ISInventoryTransferAction"
require "BookBinders_Accept"

local function isBinder(cont)
    local it = cont and cont.getContainingItem and cont:getContainingItem()
    return it ~= nil and it:getFullType() == BookBinders.TYPE
end

local function queueInfo(self)
    local n = 0
    for _, q in ipairs(self.queueList or {}) do n = n + #(q.items or {}) end
    return n
end

local origPerform = ISInventoryTransferAction.perform
function ISInventoryTransferAction:perform(...)
    if isBinder(self.destContainer) then
        print("[BookBinders] perform item=" .. tostring(self.item and self.item:getFullType()) .. " queued=" .. queueInfo(self)
            .. " tx=" .. tostring(self.transactionId))
    end
    return origPerform(self, ...)
end

local origStop = ISInventoryTransferAction.forceStop
if origStop then
    function ISInventoryTransferAction:forceStop(...)
        if isBinder(self.destContainer) then
            print("[BookBinders] forceStop item=" .. tostring(self.item and self.item:getFullType()) .. " queued=" .. queueInfo(self)
                .. " rejected=" .. tostring(self.transactionId and isItemTransactionRejected(self.transactionId)))
        end
        return origStop(self, ...)
    end
end

local origValid = ISInventoryTransferAction.isValid
function ISInventoryTransferAction:isValid(...)
    local r = origValid(self, ...)
    if not r and isBinder(self.destContainer) then
        print("[BookBinders] isValid=false item=" .. tostring(self.item and self.item:getFullType()))
    end
    return r
end

local origAdd = ISTimedActionQueue.add
ISTimedActionQueue.add = function(action, ...)
    if action and action.Type == "ISInventoryTransferAction" and isBinder(action.destContainer) then
        print("[BookBinders] queue add item=" .. tostring(action.item and action.item:getFullType()))
    end
    return origAdd(action, ...)
end
