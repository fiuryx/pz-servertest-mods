-- Defecation Fixes (B42) - part 5: no fatigue when the server does not let players sleep
-- Defecation adds 2.5% fatigue every time you defecate outside a toilet. Normally sleeping takes it
-- away, but on servers with sleeping disabled (SleepAllowed / SleepNeeded = false) nothing does, so
-- it piles up for the whole life of the character. There the fatigue added by the action is undone.

local function sleepDisabled()
    if not isClient() then return false end -- singleplayer: you can always sleep
    local ok, r = pcall(function()
        local so = getServerOptions()
        return not so:getBoolean("SleepAllowed") or not so:getBoolean("SleepNeeded")
    end)
    return ok and r == true
end

local function getFatigue(stats)
    local ok, v = pcall(function() return stats:get(CharacterStat.FATIGUE) end)
    if ok and v then return v end
    ok, v = pcall(function() return stats:getFatigue() end)
    return ok and v or nil
end

local function setFatigue(stats, v)
    if not pcall(function() stats:set(CharacterStat.FATIGUE, v) end) then
        pcall(function() stats:setFatigue(v) end)
    end
end

local function install()
    -- the action is the global DefecationAction (shared/DefecationAction.lua); there is no "Defecation" module
    local A = rawget(_G, "DefecationAction")
    if not A or A._DFFatigueFix then return end
    A._DFFatigueFix = true
    local origPerform = A.perform
    A.perform = function(self, ...)
        local stats = self.character and self.character:getStats()
        local before = stats and getFatigue(stats)
        local r = origPerform(self, ...)
        if before and sleepDisabled() then
            local after = getFatigue(stats)
            if after and after > before then setFatigue(stats, before) end
        end
        return r
    end
end

Events.OnGameStart.Add(install)
