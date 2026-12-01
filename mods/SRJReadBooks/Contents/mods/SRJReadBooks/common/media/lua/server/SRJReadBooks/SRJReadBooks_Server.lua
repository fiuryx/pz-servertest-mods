-- Skill Recovery Journal - Read Books: server side (also singleplayer).
-- Writing the journal saves what the character has read in the journal; reading it gives a new
-- character the configured percentage back, plus the skill book XP multipliers that go with it.
if isClient() then return end
require "SRJReadBooks/SRJReadBooks_Shared"
local B = SRJReadBooks
local KEY = "SRJReadBooks"

local function log(msg) print("[SRJReadBooks] " .. tostring(msg)) end

-- Skill book multiplier, the same as vanilla while reading: 10% of the book's maximum for every 10%
-- of pages read, only for the book that covers the current level. Never lowers a better multiplier.
function B.applyMultipliers(player, fullTypes)
    if not B.opt("Multipliers", true) then return end
    for ft in pairs(fullTypes) do
        local info = B.skillInfo(ft)
        if info and info.pages and info.pages > 0 then
            local level = player:getPerkLevel(info.perk)
            if info.lmin <= level + 1 and info.lmax >= level + 1 then
                local pages = player:getAlreadyReadPages(ft) or 0
                local readPercent = pages / info.pages * 100
                local mult = math.floor(readPercent / 10) * (info.maxMult / 10)
                if mult > 0 and mult > player:getXp():getMultiplier(info.perk) then
                    addXpMultiplier(player, info.perk, mult, info.lmin, info.lmax)
                end
            end
        end
    end
end

local function onWrite(player, item)
    local md = item:getModData()
    md[KEY] = B.snapshot(player)
    if isServer() then pcall(syncItemModData, player, item) end
end

local function onRead(player, item)
    local d = item:getModData()[KEY]
    if type(d) ~= "table" then return end
    local pct = B.pct()
    local restored = B.applyState(player, d, pct)
    -- remember which books to check for the multiplier when the character levels up
    local pmd = player:getModData()
    pmd[KEY] = pmd[KEY] or {}
    for ft in pairs(restored) do pmd[KEY][ft] = true end
    B.applyMultipliers(player, pmd[KEY])
    if isServer() then
        pcall(sendSyncPlayerFields, player, 0x00000007)
        sendServerCommand(player, "SRJReadBooks", "apply", { d = d, pct = pct })
    end
end

local function onJournalAction(self)
    if self._SRJReadBooksDone then return end
    self._SRJReadBooksDone = true
    local player, item = self.character, self.item
    if not player or not item then return end
    if self.doReading then onRead(player, item) else onWrite(player, item) end
end

local function install()
    local A = SkillRecoveryJournalAction
    if not A or A._SRJReadBooks then return end
    A._SRJReadBooks = true
    -- server: complete/serverStop; singleplayer: perform/stop (no server events there)
    local names = isServer() and { "complete", "serverStop" } or { "complete", "perform", "stop" }
    for _, name in ipairs(names) do
        local orig = A[name]
        if orig then
            A[name] = function(self, ...)
                local r = orig(self, ...)
                local ok, err = pcall(onJournalAction, self)
                if not ok then log(err) end
                return r
            end
        end
    end
    log("journal hooked")
end

Events.OnGameBoot.Add(install)
Events.OnGameStart.Add(install)
if Events.OnServerStarted then Events.OnServerStarted.Add(install) end

-- level ups: a restored book may start to cover the new level
Events.EveryTenMinutes.Add(function()
    local players
    if isServer() then players = getOnlinePlayers() else
        players = ArrayList.new()
        local p = getSpecificPlayer(0)
        if p then players:add(p) end
    end
    for i = 0, players:size() - 1 do
        local p = players:get(i)
        local list = p and p:getModData()[KEY]
        if type(list) == "table" then
            local ok, err = pcall(B.applyMultipliers, p, list)
            if not ok then log(err) end
        end
    end
end)
