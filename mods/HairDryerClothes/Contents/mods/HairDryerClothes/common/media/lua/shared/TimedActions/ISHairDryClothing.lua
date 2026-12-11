-- Hair Dryer Clothes Drying: dry a wet piece of clothing with a hair dryer. Needs electricity where the character
-- stands (power still on inside a building, or a generator). Faster than wringing out, and leaves it fully dry.
require "TimedActions/ISBaseTimedAction"

ISHairDryClothing = ISBaseTimedAction:derive("ISHairDryClothing")

HairDryerClothes = HairDryerClothes or {}
local H = HairDryerClothes
H.TICKS_PER_WETNESS = 3 -- wringing out takes 5 per point of wetness

function H.hasPower(sq)
    if not sq then return false end
    if sq:haveElectricity() then return true end
    return sq:hasGridPower() and sq:getRoom() ~= nil
end

function H.findDryer(character)
    return character:getInventory():getFirstTypeRecurse("Base.HairDryer")
end

function ISHairDryClothing:isValid()
    return self.item ~= nil and self.item:getWetness() > 0 and H.findDryer(self.character) ~= nil
        and H.hasPower(self.character:getCurrentSquare())
end

function ISHairDryClothing:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
    -- a running hair dryer is heard a few tiles away
    self.noiseT = (self.noiseT or 0) + getGameTime():getMultiplier()
    if self.noiseT > 120 then
        self.noiseT = 0
        local sq = self.character:getCurrentSquare()
        if sq and not isClient() then addSound(self.character, sq:getX(), sq:getY(), sq:getZ(), 7, 7) end
    end
end

function ISHairDryClothing:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "")
    self:setOverrideHandModels(nil, nil)
    self.sound = self.character:playSound("HairDryerRunning")
end

function ISHairDryClothing:stopSound()
    if self.sound and self.character:getEmitter():isPlaying(self.sound) then
        self.character:stopOrTriggerSound(self.sound)
    end
end

function ISHairDryClothing:stop()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function ISHairDryClothing:perform()
    self:stopSound()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

function ISHairDryClothing:complete()
    if self.item == nil then return false end
    self.item:setWetness(0)
    syncItemFields(self.character, self.item)
    return true
end

function ISHairDryClothing:getDuration()
    if self.item == nil then return 0 end
    if self.character:isTimedActionInstant() then return 1 end
    return math.max(30, math.ceil(self.item:getWetness() * H.TICKS_PER_WETNESS))
end

function ISHairDryClothing:new(character, item)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.maxTime = o:getDuration()
    o.forceProgressBar = true
    return o
end
