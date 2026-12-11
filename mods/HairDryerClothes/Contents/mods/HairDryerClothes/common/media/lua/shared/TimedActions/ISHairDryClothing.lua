-- Hair Dryer Clothes Drying: dry a wet piece of clothing with a hair dryer or a hair straightener. Needs electricity
-- where the character stands (power still on inside a building, or a generator). Faster than wringing out, and
-- leaves it fully dry.
require "TimedActions/ISBaseTimedAction"

ISHairDryClothing = ISBaseTimedAction:derive("ISHairDryClothing")

HairDryerClothes = HairDryerClothes or {}
local H = HairDryerClothes
-- time per point of wetness (wringing out takes 5); noise = heard by zombies a few tiles away
H.TOOLS = {
    { type = "Base.HairDryer", ticks = 3, sound = "HairDryerRunning", noise = true, text = "ContextMenu_HDC_Dry", icon = "Item_HairDryer" },
    { type = "Base.HairIron", ticks = 4, sound = "HairIronSteam", noise = false, text = "ContextMenu_HDC_Iron", icon = "Item_FlatIron" },
}

H.NOISE_RADIUS = 7

function H.tool(toolType)
    for _, t in ipairs(H.TOOLS) do if t.type == toolType then return t end end
    return H.TOOLS[1]
end

function H.hasPower(sq)
    if not sq then return false end
    if sq:haveElectricity() then return true end
    return sq:hasGridPower() and sq:getRoom() ~= nil
end

function H.findTool(character, toolType)
    return character:getInventory():getFirstTypeRecurse(toolType or "Base.HairDryer")
end

function ISHairDryClothing:isValid()
    return self.item ~= nil and self.item:getWetness() > 0 and H.findTool(self.character, self.toolType) ~= nil
        and H.hasPower(self.character:getCurrentSquare())
end

function ISHairDryClothing:update()
    self.item:setJobDelta(self:getJobDelta())
    self.character:setMetabolicTarget(Metabolics.LightDomestic)
    -- a running hair dryer is heard a few tiles away
    if not H.tool(self.toolType).noise then return end
    self.noiseT = (self.noiseT or 0) + getGameTime():getMultiplier()
    if self.noiseT > 120 then
        self.noiseT = 0
        local sq = self.character:getCurrentSquare()
        if sq then
            if isClient() then
                -- multiplayer: zombies live on the server, so the server makes the noise
                sendClientCommand(self.character, "HairDryerClothes", "noise", {})
            else
                addSound(self.character, sq:getX(), sq:getY(), sq:getZ(), H.NOISE_RADIUS, H.NOISE_RADIUS)
            end
        end
    end
end

function ISHairDryClothing:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "")
    self:setOverrideHandModels(nil, nil)
    self.sound = self.character:playSound(H.tool(self.toolType).sound)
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
    return math.max(30, math.ceil(self.item:getWetness() * H.tool(self.toolType).ticks))
end

function ISHairDryClothing:new(character, item, toolType)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.toolType = toolType or "Base.HairDryer"
    o.maxTime = o:getDuration()
    o.forceProgressBar = true
    return o
end
