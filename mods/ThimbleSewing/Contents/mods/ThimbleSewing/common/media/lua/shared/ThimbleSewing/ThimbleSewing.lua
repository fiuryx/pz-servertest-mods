-- Thimble Sewing (B42)
-- Sewing (patches and padding on clothing, and tailoring recipes that use a sewing needle):
--  * Hand scratch chance per job, rolled when the job finishes (on the server in multiplayer):
--      Tailoring 0-2:  without thimble 50%,  with thimble 5%
--      Tailoring 3-5:  without thimble 10%,  with thimble 0%
--      Tailoring 6-10: without thimble 5%,   with thimble 0%
--  * With a thimble, from Tailoring 2 the job is faster, growing exponentially with the level:
--      speed = (1 + MaxSpeedBonus/100) ^ ((level - 1) / 9)   -> level 2: x1.06 ... level 10: x1.75
-- The thimble counts when it is anywhere in the character's inventory (also inside carried bags).
-- All values are sandbox options.
require "TimedActions/ISBaseTimedAction"
pcall(require, "TimedActions/ISRepairClothing")
pcall(require, "Entity/TimedActions/ISHandcraftAction")

ThimbleSewing = ThimbleSewing or {}
local T = ThimbleSewing

local function opt(name, default)
    local sv = SandboxVars and SandboxVars.ThimbleSewing
    local v = sv and tonumber(sv[name])
    if v == nil then return default end
    return v
end

function T.hasThimble(chr)
    local inv = chr and chr:getInventory()
    if not inv then return false end
    local ok, res = pcall(function() return inv:containsTagRecurse(ItemTag.THIMBLE) end)
    if ok and res then return true end
    return inv:containsTypeRecurse("Base.Thimble")
end

function T.level(chr)
    return chr:getPerkLevel(Perks.Tailoring)
end

function T.scratchChance(chr)
    local lvl, thimble = T.level(chr), T.hasThimble(chr)
    if lvl <= 2 then
        return thimble and opt("ChanceThimbleLow", 5) or opt("ChanceNoThimbleLow", 50)
    end
    if thimble then return 0 end
    if lvl <= 5 then return opt("ChanceNoThimbleMid", 10) end
    return opt("ChanceNoThimbleHigh", 5)
end

function T.speed(chr)
    local lvl = T.level(chr)
    if lvl < 2 or not T.hasThimble(chr) then return 1 end
    local bonus = math.max(0, opt("MaxSpeedBonus", 75)) / 100
    return math.pow(1 + bonus, (math.min(lvl, 10) - 1) / 9)
end

local SYNC = 2 + 8 + 64 + 128 + 4096 + 0x400000 -- bandaged, bleeding, scratched, stitched, scratchTime, additionalPain

-- A light scratch on one hand (never infected).
function T.scratch(chr)
    if not chr or not instanceof(chr, "IsoPlayer") then return end
    if chr.isGodMod and chr:isGodMod() then return end
    local bd = chr:getBodyDamage()
    if not bd then return end
    local partType = ZombRand(2) == 0 and BodyPartType.Hand_L or BodyPartType.Hand_R
    local part = bd:getBodyPart(partType)
    if not part or part:scratched() or part:isDeepWounded() then return end
    part:setScratched(true, true)
    part:setScratchTime(math.min(part:getScratchTime(), 3 + ZombRand(3)))
    part:setAdditionalPain(part:getAdditionalPain() + 10)
    if isServer() then syncBodyPart(part, SYNC) end
end

function T.roll(chr)
    if not chr or (isClient() and not isServer()) then return end
    local chance = T.scratchChance(chr)
    if chance > 0 and ZombRand(100) < chance then T.scratch(chr) end
end

-- Recipes count as sewing when one of their inputs is a sewing needle.
local sewingRecipe = {}
function T.isSewingRecipe(recipe)
    if not recipe then return false end
    local name = recipe:getName()
    if sewingRecipe[name] ~= nil then return sewingRecipe[name] end
    local found = false
    pcall(function()
        local inputs = recipe:getInputs()
        for i = 0, inputs:size() - 1 do
            local items = inputs:get(i):getPossibleInputItems()
            if items then
                for j = 0, items:size() - 1 do
                    local it = items:get(j)
                    if it and it:hasTag(ItemTag.SEWING_NEEDLE) then found = true break end
                end
            end
            if found then break end
        end
    end)
    sewingRecipe[name] = found
    return found
end

local function install()
    if ISRepairClothing and not ISRepairClothing._ThimbleSewing then
        ISRepairClothing._ThimbleSewing = true
        local getDuration = ISRepairClothing.getDuration
        ISRepairClothing.getDuration = function(self)
            local t = getDuration(self)
            if t and t > 1 then t = math.max(1, math.floor(t / T.speed(self.character) + 0.5)) end
            return t
        end
        local complete = ISRepairClothing.complete
        ISRepairClothing.complete = function(self)
            local ok = complete(self)
            if ok then pcall(T.roll, self.character) end
            return ok
        end
    end
    if ISHandcraftAction and not ISHandcraftAction._ThimbleSewing then
        ISHandcraftAction._ThimbleSewing = true
        local getDuration = ISHandcraftAction.getDuration
        ISHandcraftAction.getDuration = function(self)
            local t = getDuration(self)
            if t and t > 1 and T.isSewingRecipe(self.craftRecipe) then
                t = math.max(1, math.floor(t / T.speed(self.character) + 0.5))
            end
            return t
        end
        local complete = ISHandcraftAction.complete
        ISHandcraftAction.complete = function(self)
            local ok = complete(self)
            if ok and T.isSewingRecipe(self.craftRecipe) then pcall(T.roll, self.character) end
            return ok
        end
    end
end

install()
Events.OnGameBoot.Add(install)
