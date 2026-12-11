-- Whistle Necklace: puts a whistle on around the neck (it becomes the worn version) or turns the worn version
-- back into a hand whistle. The swap is done in complete(), on the server in multiplayer.
require "TimedActions/ISBaseTimedAction"

WhistleNecklace = WhistleNecklace or {}
local W = WhistleNecklace
W.TO_NECK = { ["Base.Whistle"] = "Base.WhistleNecklace", ["Base.Whistle_Bone_Cord"] = "Base.WhistleNecklace_Bone" }
W.TO_HAND = { ["Base.WhistleNecklace"] = "Base.Whistle", ["Base.WhistleNecklace_Bone"] = "Base.Whistle_Bone_Cord" }

ISWhistleNecklace = ISBaseTimedAction:derive("ISWhistleNecklace")

function ISWhistleNecklace:isValid()
    if not self.item or self.item:getContainer() ~= self.character:getInventory() then return false end
    local map = self.mode == "wear" and W.TO_NECK or W.TO_HAND
    return map[self.item:getFullType()] ~= nil
end

function ISWhistleNecklace:start()
    self:setActionAnim("WearClothing")
    self:setAnimVariable("WearClothingLocation", "Jacket")
    self.character:playSound("RummageInInventory")
end

function ISWhistleNecklace:perform()
    ISInventoryPage.renderDirty = true
    ISBaseTimedAction.perform(self)
end

function ISWhistleNecklace:complete()
    local inv = self.character:getInventory()
    local map = self.mode == "wear" and W.TO_NECK or W.TO_HAND
    local to = map[self.item:getFullType()]
    if not to then return false end
    if self.mode == "hand" and self.character:isEquipped(self.item) then
        self.character:removeWornItem(self.item)
    end
    local new = instanceItem(to)
    if not new then return false end
    inv:Remove(self.item)
    sendRemoveItemFromContainer(inv, self.item)
    inv:AddItem(new)
    sendAddItemToContainer(inv, new)
    if self.mode == "wear" then
        local old = self.character:getWornItem(new:getBodyLocation())
        if old then self.character:removeWornItem(old) end
        self.character:setWornItem(new:getBodyLocation(), new)
    end
    triggerEvent("OnClothingUpdated", self.character)
    return true
end

function ISWhistleNecklace:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 50
end

function ISWhistleNecklace:new(character, item, mode)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.mode = mode or "wear"
    o.maxTime = o:getDuration()
    o.stopOnWalk = false
    return o
end
