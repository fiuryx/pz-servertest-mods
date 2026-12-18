-- Skill Recovery Journal - Read Once Fix
-- SRJ moves XP in small steps and stops the action as soon as one step changes nothing. Steps are
-- rounded to 2 decimals (both the per-step rate and the resulting XP), so a skill with a small rate
-- (0.01-0.04) can get stuck: 10.07 + 0.01 is stored as 10.0799999 and floored back to 10.07. When
-- every skill left is stuck like that, the journal says it is done although XP is left, and you have
-- to read it again (and again). Here every rate is at least MIN_RATE, so each step always moves the
-- value by at least 0.01 and the action only ends when there is really nothing left.
local MIN_RATE = 0.05

local function raise(rates)
    if type(rates) ~= "table" then return end
    for k, v in pairs(rates) do
        if k ~= "zKills" and k ~= "sKills" and type(v) == "number" and v > 0 and v < MIN_RATE then
            rates[k] = MIN_RATE
        end
    end
end

local function install()
    local A = SkillRecoveryJournalAction
    if not A or A._SRJReadOnceFix then return end
    A._SRJReadOnceFix = true
    local origNew = A.new
    -- Keep the real parameter names: in multiplayer the server rebuilds the action by calling new()
    -- with the fields named like its parameters (character, item...). A "..." constructor gets nil.
    A.new = function(self, character, item, doReading, writingTool)
        local o = origNew(self, character, item, doReading, writingTool)
        if type(o) == "table" and type(o.durationData) == "table" then
            pcall(raise, o.durationData.rates)
            pcall(raise, o.durationData.flatRates)
        end
        return o
    end
    print("[SRJReadOnceFix] installed")
end

install()
Events.OnGameBoot.Add(install)
Events.OnGameStart.Add(install)
if Events.OnServerStarted then Events.OnServerStarted.Add(install) end
