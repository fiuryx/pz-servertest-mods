-- Modern Status - Extra Needs (B42)
-- Adds indicators to Modern Status for needs that other mods keep on the player and Modern Status does not show.
-- For Evolving Traits World they replicate its two moodles (alcohol withdrawal and sleep schedule): same values,
-- levels and texts in the tooltip, so ETW's own moodles (Moodle Framework) can be turned off in ETW's mod options:
--   * Need to defecate   (Defecation)
--   * Alcohol withdrawal (Evolving Traits World)
--   * Sleep schedule     (Evolving Traits World)
-- (Lifestyle: Hobbies bladder and hygiene are already built into Modern Status.)
-- Each indicator is only added when its mod is active. Only reads values; nothing is changed.
-- Same way Modern Status adds its own integrations (MS/Patch/*Support.lua).

require "MS/MS_StatusIndicator"

local function clamp01(x) return math.max(0, math.min(1, x)) end

local function isActive(id)
    local ok, res = pcall(function()
        local mods = getActivatedMods()
        return mods ~= nil and (mods:contains(id) or mods:contains("\\" .. id))
    end)
    return ok and res == true
end

-- Defecation stores the need in player modData "Defecate", from 0 up to 0.6
-- (0.4 = can use the toilet, about 0.57 = may soil yourself).
local function defecate(player)
    local v = player:getModData()["Defecate"]
    if type(v) ~= "number" then return 0 end
    return clamp01(v / 0.6)
end

-- ---------------------------------------------------------------------------------------------------------
-- Evolving Traits World: a Modern Status version of ETW's two moodles (ETW_Moodles.lua), with the same values,
-- levels and texts, read straight from what ETW keeps on the player and sends to it, not from Moodle Framework.
-- ---------------------------------------------------------------------------------------------------------
local ETW = {}

local function etwSandbox() return SandboxVars and SandboxVars.EvolvingTraitsWorld or {} end

local function lines(text)
    return (tostring(text or ""):gsub("<br>", " <LINE> "))
end

local function fmt(v)
    local s = string.format("%.2f", tonumber(v) or 0)
    s = s:gsub("0+$", ""):gsub("%.$", "")
    return s
end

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

-- state: "none", "bad" (level 1 mild, 2 moderate from 67, 3 severe at 100) or "good" (1 withdrawal reset,
-- 2 benefits active), as ETW's moodle
function ETW.alcohol(player)
    local sb = etwSandbox()
    local r = { state = "none", level = 0, severity = 0 }
    if sb.AlcoholicMoodle == false then return r end
    local stage = alcoholicStage(player)
    if stage <= 0 then return r end
    local md = player:getModData()
    local sys = md and md.EvolvingTraitsWorld and md.EvolvingTraitsWorld.AlcoholicSystem
    local sev = math.max(0, math.min(100, sys and tonumber(sys.WithdrawalSeverity) or 0))
    local positive = (tonumber(sb.AlcoholicPositiveEffectBaseIntoxicationPercent) or 20)
        + (tonumber(sb.AlcoholicPositiveEffectIntoxicationPercentPerStage) or 10) * stage
    local reset = positive * (tonumber(sb.AlcoholicWithdrawalResetThresholdPercent) or 50) / 100
    local okI, intox = pcall(function() return player:getStats():get(CharacterStat.INTOXICATION) end)
    intox = okI and tonumber(intox) or 0
    r.positive, r.reset, r.intox, r.severity = positive, reset, intox, sev
    if intox >= positive then r.state, r.level = "good", 2
    elseif intox >= reset then r.state, r.level = "good", 1
    elseif sev > 0 then
        r.state = "bad"
        r.level = sev >= 100 and 3 or (sev >= 67 and 2 or 1)
    end
    return r
end

local function withdrawal(player)
    local a = ETW.alcohol(player)
    if a.state ~= "bad" then return 0 end
    return clamp01(a.severity / 100)
end

local STAGE = { "Mild", "Moderate", "Severe" }
function ETW.alcoholRows(player)
    local a = ETW.alcohol(player)
    local sb = etwSandbox()
    if a.state == "good" then
        local desc = a.level == 2 and getText("Moodles_AlcoholicWithdrawalMoodle_Good_desc_lvl2", fmt(a.positive))
            or getText("Moodles_AlcoholicWithdrawalMoodle_Good_desc_lvl1", fmt(a.reset), fmt(a.positive))
        return getText("Moodles_AlcoholicWithdrawalMoodle_Good_lvl" .. a.level), lines(desc)
    elseif a.state == "bad" then
        local s = STAGE[a.level]
        local desc = getText("Moodles_AlcoholicWithdrawalMoodle_Bad_desc_lvl" .. a.level,
            fmt(sb["Alcoholic" .. s .. "WithdrawalHandItemDropChancePercent"]),
            fmt(sb["Alcoholic" .. s .. "WithdrawalScreamChancePercent"]),
            fmt(sb["Alcoholic" .. s .. "WithdrawalHeadPainChancePercent"]),
            fmt(sb["Alcoholic" .. s .. "WithdrawalSicknessChancePercent"]))
            .. getText("Moodles_AlcoholicWithdrawalMoodle_Bad_desc_effects_continued",
                fmt(sb["Alcoholic" .. s .. "WithdrawalTemperatureSwingChancePercent"]),
                tostring(sb.AlcoholicWithdrawalTemperatureSwingDurationMinutes or ""),
                fmt(sb["Alcoholic" .. s .. "WithdrawalWakeUpChancePercent"]))
        return getText("Moodles_AlcoholicWithdrawalMoodle_Bad_lvl" .. a.level), lines(desc)
    end
    return nil
end

-- Sleep schedule: while asleep ETW sends every 10 minutes how many hours you are from your preferred bedtime,
-- and "hide" when you wake up. Caught here (server command in multiplayer, the function call in single player).
ETW.sleep = {}
local function onSleepUpdate(player, args)
    if type(args) ~= "table" then return end
    local idx = player and player.getPlayerNum and player:getPlayerNum() or 0
    ETW.sleep[idx] = { hours = tonumber(args.hoursAwayFromPreferredHour) or 0, hide = args.hide == true }
end
Events.OnServerCommand.Add(function(module, command, args)
    if module == "ETW" and command == "sleepHealthMoodleUpdate" then onSleepUpdate(getPlayer(), args) end
end)
Events.OnGameBoot.Add(function()
    local ok, mod = pcall(require, "ETW_Moodles")
    if ok and type(mod) == "table" and type(mod.sleepHealthMoodleUpdate) == "function" and not mod._msenHooked then
        mod._msenHooked = true
        local orig = mod.sleepHealthMoodleUpdate
        mod.sleepHealthMoodleUpdate = function(player, args)
            onSleepUpdate(player or getPlayer(), args)
            return orig(player, args)
        end
    end
end)

local function sleepEntry(player)
    if etwSandbox().SleepMoodle == false then return nil end
    local e = ETW.sleep[player:getPlayerNum()]
    if not e or e.hide or not player:isAsleep() then return nil end
    return e
end

local function sleepSchedule(player)
    local e = sleepEntry(player)
    if not e then return 0 end
    return clamp01(e.hours / 12)
end

-- ETW's thresholds on 12 - hours: good 4..1 from 10.5 / 9 / 7.5 / 6.001, bad 1..4 below 5.999 / 4.5 / 3 / 1.5
function ETW.sleepRows(player)
    local e = sleepEntry(player)
    if not e then return nil end
    local v = 12 - e.hours
    local key
    if v >= 10.5 then key = "Good_lvl4" elseif v >= 9 then key = "Good_lvl3" elseif v >= 7.5 then key = "Good_lvl2"
    elseif v >= 6.001 then key = "Good_lvl1" elseif v <= 1.5 then key = "Bad_lvl4" elseif v <= 3 then key = "Bad_lvl3"
    elseif v <= 4.5 then key = "Bad_lvl2" elseif v <= 5.999 then key = "Bad_lvl1" end
    local title = key and getText("Moodles_SleepHealthMoodle_" .. key) or nil
    return title, getText("Moodles_SleepHealthMoodle_Custom", string.format("%.2f", e.hours))
end

-- type, mod, name key, colour, Modern Status icon name, own icon path (used when it exists), value
local DEFS = {
    { type = "ISMSENDefecateStatusIndicator", mod = "Defecation", name = "IGUI_MSEN_Defecate",
      color = { r = 0.55, g = 0.38, b = 0.2 }, icon = "Defecation", value = defecate },
    { type = "ISMSENAlcoholWithdrawalStatusIndicator", mod = "EvolvingTraitsWorld", name = "IGUI_MSEN_AlcoholWithdrawal",
      color = { r = 0.8, g = 0.5, b = 0.2 }, icon = "Mood_Drunk",
      path = "media/ui/Moodles/AlcoholismWithdrawalMoodle.png", value = withdrawal, rows = function(p) return ETW.alcoholRows(p) end },
    { type = "ISMSENSleepScheduleStatusIndicator", mod = "EvolvingTraitsWorld", name = "IGUI_MSEN_SleepSchedule",
      color = { r = 0.5, g = 0.5, b = 0.9 }, icon = "Mood_Sleepy",
      path = "media/ui/Moodles/SleepHealthMoodle.png", value = sleepSchedule, rows = function(p) return ETW.sleepRows(p) end },
}

local active = {}
for _, d in ipairs(DEFS) do
    if isActive(d.mod) then
        local cls = MS_StatusIndicator:derive(d.type)
        function cls:new(x, y, width, height, player)
            local o = MS_StatusIndicator.new(self, x, y, width, height, player)
            o.baseIconName = d.icon
            o.__type = d.type
            o.indicatorColor = { r = d.color.r, g = d.color.g, b = d.color.b }
            return o
        end
        function cls:updateIconPath()
            if d.path and not self.useMonoIcon then
                local tex = getTexture(d.path)
                if tex then
                    self.iconPath = d.path
                    self.iconTexture = tex
                    return
                end
            end
            MS_StatusIndicator.updateIconPath(self)
        end
        if d.rows then
            -- the moodle's title and description in the tooltip, like Modern Status does for the game's moodles
            local TITLE = { r = 1.0, g = 0.86, b = 0.18 }
            local DESC = { r = 0.74, g = 0.60, b = 0.24 }
            function cls:getTooltipMoodleRows(value, settings)
                if not self.player then return nil end
                local ok, title, desc = pcall(d.rows, self.player)
                if not ok or not title then return nil end
                local rows = {}
                local function add(text, color)
                    text = tostring(text or ""):gsub("%s*<LINE>%s*", "\n")
                    for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
                        if line ~= "" then rows[#rows + 1] = { label = line, leftOnly = true, labelColor = color } end
                    end
                end
                if not settings or settings.showMoodleTitle ~= false then add(title, TITLE) end
                if not settings or settings.showMoodleDescription ~= false then add(desc, DESC) end
                return #rows > 0 and rows or nil
            end
        end
        function cls:getValue()
            if not self.player or self.player:isDead() then return 0 end
            local ok, v = pcall(d.value, self.player)
            return ok and v or 0
        end
        _G[d.type] = cls
        d.class = cls
        table.insert(active, d)
    end
end

local initialized = false
local function integrate()
    if initialized or #active == 0 then return end
    if not (StatusWidget and MSConfig and MS_IndicatorSettingsPanel) then return end
    initialized = true

    for _, d in ipairs(active) do
        MS_IndicatorSettingsPanel.IndicatorNames[d.type] = d.name
    end

    local oldCreateUI = StatusWidget.createUI
    StatusWidget.createUI = function(playerIndex, player)
        oldCreateUI(playerIndex, player)
        StatusWidget.indicators[playerIndex] = StatusWidget.indicators[playerIndex] or {}
        for _, d in ipairs(active) do
            if not StatusWidget.indicators[playerIndex][d.type] then
                local config = MSConfig.getIndicatorConfig(playerIndex, d.type)
                local w, h
                if config.style == "bar" then
                    w, h = config.barSize.width, config.barSize.height
                else
                    w, h = config.circularSize, config.circularSize
                end
                local ind = d.class:new(config.position.x, config.position.y, w, h, player)
                ind:initialise()
                ind:addToUIManager()
                StatusWidget.indicators[playerIndex][d.type] = ind
            end
        end
    end

    local oldDefault = MSConfig.createDefaultConfig
    MSConfig.createDefaultConfig = function(playerNum)
        local config = oldDefault(playerNum)
        for _, d in ipairs(active) do
            if config and config.indicators and not config.indicators[d.type] then
                config.indicators[d.type] = MSConfig.getDefaultIndicatorConfig(d.type)
                config.indicators[d.type].color = { r = d.color.r, g = d.color.g, b = d.color.b }
            end
        end
        return config
    end
end

Events.OnGameBoot.Add(function()
    local ok, err = pcall(integrate)
    if not ok then print("[ModernStatusExtraNeeds] " .. tostring(err)) end
end)
