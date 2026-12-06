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
        local info = {}
        pcall(function()
            local it, src, dst = self.item, self.srcContainer, self.destContainer
            info[#info + 1] = "item=" .. tostring(it and it:getFullType())
            info[#info + 1] = "srcHas=" .. tostring(src and it and src:contains(it))
            info[#info + 1] = "started=" .. tostring(self.started)
            info[#info + 1] = "dontAdd=" .. tostring(self.dontAdd)
            info[#info + 1] = "consumed=" .. tostring(it and it:getIsCraftingConsumed())
            info[#info + 1] = "seat=" .. tostring(self.isTransferIntoVehicleSeatFromOutside)
            info[#info + 1] = "allowed=" .. tostring(dst and it and dst:isItemAllowed(it))
            info[#info + 1] = "room=" .. tostring(dst and it and dst:hasRoomFor(self.character, it))
            info[#info + 1] = "consistent=" .. tostring(isItemTransactionConsistent(it, src, dst, nil, self.character))
            info[#info + 1] = "exists=" .. tostring(dst:isExistYet()) .. "/" .. tostring(src:isExistYet())
            local tui = ISTradingUI and ISTradingUI.GetUIForPlayer and ISTradingUI.GetUIForPlayer(self.character)
            info[#info + 1] = "trading=" .. tostring(tui ~= nil and tui:isVisible())
            info[#info + 1] = "limit=" .. tostring(getServerOptions():getInteger("ItemNumbersLimitPerContainer"))
            local dr, sr = luautils.findRootInventory(dst), luautils.findRootInventory(src)
            info[#info + 1] = "sameRoot=" .. tostring(dr == sr) .. " destCount=" .. tostring(luautils.countItemsRecursive({dr}, 0))
            self.bbProbe = true
            info[#info + 1] = "again=" .. tostring(origValid(self))
            info[#info + 1] = "orig=" .. tostring(getFilenameOfClosure and getFilenameOfClosure(origValid))
        end)
        print("[BookBinders] isValid=false " .. table.concat(info, " "))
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
