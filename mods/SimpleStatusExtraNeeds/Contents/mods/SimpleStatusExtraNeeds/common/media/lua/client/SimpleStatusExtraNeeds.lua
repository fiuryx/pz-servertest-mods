-- Simple Status - Extra Needs (B42)
-- Adds bars to Simple Status through its public API (SimpleStatus:addStat):
--   * Need to defecate   (Defecation)
--   * Alcohol withdrawal (Evolving Traits World)
--   * Sleep schedule     (Evolving Traits World, hidden by default)
--   * Hygiene need       (Lifestyle: Hobbies)
--   * Bladder need       (Lifestyle: Hobbies)
-- Each bar is only added when its mod is active.
-- Also sets which bars a new character starts with (see DEFAULT_SHOWN).
-- Also fixes Simple Status' stress and sickness bars to show what the game's moodles use.
-- Both only read values those mods already keep on the player; nothing is changed.

require "SimpleStatus"

local okUtils, utils = pcall(require, "ss.utils")
local color = okUtils and utils and utils.color or nil
local getPColor = okUtils and utils and utils.fn and utils.fn.getPColor or nil

local function clamp01(x) return math.max(0, math.min(1, x)) end

local function isActive(id)
    local ok, res = pcall(function()
        local mods = getActivatedMods()
        return mods ~= nil and (mods:contains(id) or mods:contains("\\" .. id))
    end)
    return ok and res == true
end

-- green -> yellow -> orange -> red as the bar fills (same scale Simple Status uses)
local function needColor(p)
    if not color or not getPColor then return nil end
    if p < 0.25 then return color.green
    elseif p < 0.5 then return getPColor(color.green, color.yellow, (p - 0.25) * 4)
    elseif p < 0.75 then return getPColor(color.yellow, color.orange, (p - 0.5) * 4)
    else return getPColor(color.orange, color.red, (p - 0.75) * 4) end
end

local function makeStat(percentFn)
    local stat = { type = "custom", shown = false }  -- see DEFAULT_SHOWN below for the ones shown by default
    -- ruler: marks at 25/50/75 (where the colour changes) and, above all, makes Simple
    -- Status draw the separator line above the bar like it does for its own needs
    stat.ruler = { 25, 50, 75 }
    stat.valueFn = function(player) return percentFn(player) end
    stat.percentFn = function(player) return percentFn(player) end
    stat.textFn = function(player) return tostring(math.floor(percentFn(player) * 100 + 0.5)) .. " / 100" end
    stat.colorFn = function(player) return needColor(percentFn(player)) end
    return stat
end

local function register()
    if not SimpleStatus or type(SimpleStatus.addStat) ~= "function" then return end

    -- Defecation stores the need in player modData "Defecate", from 0 up to 0.6
    -- (0.4 = can use the toilet, about 0.57 = may soil yourself).
    if isActive("Defecation") then
        local stat = makeStat(function(player)
            local v = player:getModData()["Defecate"]
            if type(v) ~= "number" then return 0 end
            return clamp01(v / 0.6)
        end)
        stat.icon = "media/ui/ss-Excrementum_Feces.png"
        SimpleStatus:addStat("defecation_need", stat)
    end

    -- Evolving Traits World keeps the Alcoholic withdrawal severity (0-100) in
    -- player modData EvolvingTraitsWorld.AlcoholicSystem, synced by the server.
    -- The bar follows ETW's own moodle: 0 while you are not an alcoholic or have
    -- drunk enough to reset the withdrawal, and its colour changes at the moodle
    -- levels (mild above 0, moderate from 67, severe at 100), not at 25/50/75.
    if isActive("EvolvingTraitsWorld") then
        local function alcoholicStage(player)
            local ok, st = pcall(function()
                local t = ETW_Registry and ETW_Registry.traits
                if not t then return 0 end
                if player:hasTrait(t.ALCOHOLIC_SEVERE) then return 3 end
                if player:hasTrait(t.ALCOHOLIC_MODERATE) then return 2 end
                if player:hasTrait(t.ALCOHOLIC_MILD) then return 1 end
                return 0
            end)
            return ok and st or 0
        end
        local function withdrawal(player)
            local stage = alcoholicStage(player)
            if stage <= 0 then return 0 end
            local md = player:getModData()
            local etw = md and md.EvolvingTraitsWorld
            local sys = etw and etw.AlcoholicSystem
            local sev = sys and tonumber(sys.WithdrawalSeverity) or 0
            if sev <= 0 then return 0 end
            -- drunk enough: ETW shows its positive moodle instead of the withdrawal one
            local sb = SandboxVars and SandboxVars.EvolvingTraitsWorld or {}
            local positive = (tonumber(sb.AlcoholicPositiveEffectBaseIntoxicationPercent) or 20)
                + (tonumber(sb.AlcoholicPositiveEffectIntoxicationPercentPerStage) or 10) * stage
            local reset = positive * (tonumber(sb.AlcoholicWithdrawalResetThresholdPercent) or 50) / 100
            local okI, intox = pcall(function() return player:getStats():get(CharacterStat.INTOXICATION) end)
            if okI and intox and intox >= reset then return 0 end
            return clamp01(sev / 100)
        end
        local stat = makeStat(withdrawal)
        stat.ruler = { 33, 67 }
        stat.colorFn = function(player)
            if not color then return nil end
            local p = withdrawal(player)
            if p <= 0 then return color.green
            elseif p < 0.67 then return color.yellow
            elseif p < 1 then return color.orange
            else return color.red end
        end
        stat.icon = "media/ui/Moodles/AlcoholismWithdrawalMoodle.png"
        SimpleStatus:addStat("alcohol_withdrawal", stat)
    end

    if isActive("EvolvingTraitsWorld") then
        -- ETW sleep health moodle: value 12 - hours away from the preferred
        -- bedtime (0..12). The bar shows how far off schedule you are.
        local stat = makeStat(function(player)
            local md = player:getModData()
            local moodles = md and md.Moodles
            local m = moodles and moodles.SleepHealthMoodle
            local v = m and tonumber(m.Value)
            if not v then return 0 end
            return clamp01((12 - v) / 12)
        end)
        stat.icon = "media/ui/Moodles/SleepHealthMoodle.png"
        SimpleStatus:addStat("sleep_schedule", stat)
    end

    -- Lifestyle: Hobbies keeps its needs (0-100) directly in player modData.
    if isActive("LifestyleHobbies") then
        local hyg = makeStat(function(player)
            local v = player:getModData().hygieneNeed
            if type(v) ~= "number" then return 0 end
            return clamp01(v / 100)
        end)
        hyg.icon = "media/ui/moodles/HygieneBad.png"
        SimpleStatus:addStat("hygiene_need", hyg)

        local bl = makeStat(function(player)
            local v = player:getModData().bathroomNeed
            if type(v) ~= "number" then return 0 end
            return clamp01(v / 100)
        end)
        bl.icon = "media/ui/moodles/BladderNeed.png"
        SimpleStatus:addStat("bladder_need", bl)
    end
end

local ok, err = pcall(register)
if not ok then print("[SimpleStatusExtraNeeds] " .. tostring(err)) end

-- Default bars for players who have not chosen their own yet (Simple Status keeps each player's choice;
-- these only decide what a new character starts with): the needs, illness, addictions, temperature and
-- weight. Bars of mods that are not active simply do not exist, so they are not shown.
local DEFAULT_SHOWN = {
    health = true, hunger = true, thirst = true,
    defecation_need = true, bladder_need = true,
    sickness = true, food_sickness = true, intoxication = true, zombie_infection = true, zombie_fever = true,
    nicotine_withdrawal = true, alcohol_withdrawal = true,
    bodytemp = true, bodyheatgen = true, wetness = true, dirtiness = true,
    weight = true, weight_capacity = true, calories = true,
}
-- Simple Status' own bars and ours: the rest of them start hidden (bars from other mods keep their own default)
local KNOWN = {
    "health", "endurance", "hunger", "thirst", "fatigue", "rest", "happy", "unhappy", "boredom", "pain", "panic",
    "stress", "sickness", "anger", "sanity", "proteins", "calories", "carbohydrates", "lipids", "dirtiness",
    "cleanliness", "weight", "weight_capacity", "bodytemp", "bodyheatgen", "wetness", "intoxication", "poison",
    "food_sickness", "zombie_infection", "zombie_fever", "nicotine_withdrawal", "fitness", "morale", "discomfort",
    "idleness", "defecation_need", "alcohol_withdrawal", "sleep_schedule", "hygiene_need", "bladder_need",
}
local function setDefaults()
    local okStats, stats = pcall(require, "ss.stats")
    if not okStats or type(stats) ~= "table" then return end
    for _, name in ipairs(KNOWN) do
        if type(stats[name]) == "table" then stats[name].shown = DEFAULT_SHOWN[name] == true end
    end
end
pcall(setDefaults)

-- Simple Status only draws the separator line above a bar when that stat has a
-- "ruler". Some bars (weight, carry capacity, dirtiness and bars added by other
-- mods) have none, so the list looked uneven. Give those an empty ruler: the line
-- is drawn and no marks are added. Temperature bars are drawn differently and are
-- left alone.
local function addSeparators()
    local okStats, stats = pcall(require, "ss.stats")
    if not okStats or type(stats) ~= "table" or type(stats._values) ~= "table" then return end
    for _, name in ipairs(stats._values) do
        local st = stats[name]
        -- not for "simple" bars: Simple Status uses their ruler to pick the colour
        local t = type(st) == "table" and tostring(st.type or "") or ""
        if t ~= "" and st.ruler == nil and t ~= "temp" and t:sub(1, 6) ~= "simple" then
            st.ruler = {}
        end
    end
end

-- Simple Status shows the bars in the order they were added (its own, then each
-- mod's). Put them in groups so related bars sit together. Bars not listed here
-- (from other mods) keep their order at the end. The list is changed in place,
-- because Simple Status keeps a reference to it.
local ORDER = {
    -- body
    "health", "endurance", "fatigue", "rest", "pain", "fitness",
    -- needs
    "hunger", "thirst", "defecation_need", "bladder_need", "hygiene_need", "sleep_schedule",
    -- mood
    "happy", "unhappy", "morale", "stress", "panic", "anger", "boredom", "idleness", "discomfort", "sanity",
    -- illness and addictions
    "sickness", "food_sickness", "poison", "intoxication", "zombie_infection", "zombie_fever",
    "nicotine_withdrawal", "alcohol_withdrawal",
    -- temperature and state of the body
    "bodytemp", "bodyheatgen", "wetness", "dirtiness", "cleanliness",
    -- weight and nutrition
    "weight", "weight_capacity", "calories", "proteins", "carbohydrates", "lipids",
}

local function sortBars()
    local okStats, stats = pcall(require, "ss.stats")
    if not okStats or type(stats) ~= "table" or type(stats._values) ~= "table" then return end
    local values = stats._values
    local present, rest, sorted = {}, {}, {}
    for _, name in ipairs(values) do present[name] = true end
    local used = {}
    for _, name in ipairs(ORDER) do
        if present[name] and not used[name] then
            table.insert(sorted, name); used[name] = true
        end
    end
    for _, name in ipairs(values) do
        if not used[name] then table.insert(rest, name); used[name] = true end
    end
    for _, name in ipairs(rest) do table.insert(sorted, name) end
    for i = #values, 1, -1 do values[i] = nil end
    for i, name in ipairs(sorted) do values[i] = name end
end

-- Fixes for Simple Status' stress and sickness bars, so they show the same value the game's moodles use
-- (B42.22, read from the game's Moodle code):
--   * Stress moodle: Stats:getNicotineStress() = stress + nicotine withdrawal, up to 100. Simple Status read
--     only the stress, so a smoker without tobacco had a stressed moodle and a low or empty bar.
--   * Sick moodle: BodyDamage:getApparentInfectionLevel() / 100 (the highest of food sickness, zombie
--     infection and zombie fever) + sickness. Simple Status read only the sickness, so food poisoning
--     (also from corpses) or an infection showed the Sick moodle with an empty bar.
-- If those game functions are missing, the bars go back to Simple Status' own value.
local function clampPercent(v) return math.floor(math.max(0, math.min(1, v)) * 100 + 0.5) end

local function fixMoodleBars()
    local okStats, stats = pcall(require, "ss.stats")
    if not okStats or type(stats) ~= "table" then return end
    if type(stats.stress) == "table" and not stats.stress.ssenFixed then
        local oldFn = stats.stress.valueFn
        stats.stress.valueFn = function(player)
            local ok, v = pcall(function() return player:getStats():getNicotineStress() end)
            if ok and type(v) == "number" then return clampPercent(v) end
            return oldFn and oldFn(player) or 0
        end
        stats.stress.ssenFixed = true
    end
    if type(stats.sickness) == "table" and not stats.sickness.ssenFixed then
        local oldFn = stats.sickness.valueFn
        stats.sickness.valueFn = function(player)
            local ok, v = pcall(function()
                return player:getBodyDamage():getApparentInfectionLevel() / 100 + player:getStats():get(CharacterStat.SICKNESS)
            end)
            if ok and type(v) == "number" then return clampPercent(v) end
            return oldFn and oldFn(player) or 0
        end
        stats.sickness.ssenFixed = true
    end
end
pcall(fixMoodleBars)

local function tidy()
    pcall(addSeparators)
    pcall(sortBars)
end

tidy()
Events.OnGameStart.Add(tidy)
-- once more a little later, for bars that other mods add when the game starts
local waitTicks = 0
local function lateSeparators()
    waitTicks = waitTicks + 1
    if waitTicks < 120 then return end
    Events.OnTick.Remove(lateSeparators)
    tidy()
end
Events.OnTick.Add(lateSeparators)
