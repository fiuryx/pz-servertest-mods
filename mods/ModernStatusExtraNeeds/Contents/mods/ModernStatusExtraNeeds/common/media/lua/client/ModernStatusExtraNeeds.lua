-- Modern Status - Extra Needs (B42)
-- Adds indicators to Modern Status for needs that other mods keep on the player and Modern Status does not show:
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

-- Evolving Traits World: Alcoholic withdrawal severity (0-100) in modData EvolvingTraitsWorld.AlcoholicSystem.
-- Follows ETW's moodle: 0 while not an alcoholic or drunk enough to reset the withdrawal.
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
    local sb = SandboxVars and SandboxVars.EvolvingTraitsWorld or {}
    local positive = (tonumber(sb.AlcoholicPositiveEffectBaseIntoxicationPercent) or 20)
        + (tonumber(sb.AlcoholicPositiveEffectIntoxicationPercentPerStage) or 10) * stage
    local reset = positive * (tonumber(sb.AlcoholicWithdrawalResetThresholdPercent) or 50) / 100
    local okI, intox = pcall(function() return player:getStats():get(CharacterStat.INTOXICATION) end)
    if okI and intox and intox >= reset then return 0 end
    return clamp01(sev / 100)
end

-- ETW sleep health moodle: value 12 - hours away from the preferred bedtime (0..12).
local function sleepSchedule(player)
    local md = player:getModData()
    local moodles = md and md.Moodles
    local m = moodles and moodles.SleepHealthMoodle
    local v = m and tonumber(m.Value)
    if not v then return 0 end
    return clamp01((12 - v) / 12)
end

-- type, mod, name key, colour, Modern Status icon name, own icon path (used when it exists), value
local DEFS = {
    { type = "ISMSENDefecateStatusIndicator", mod = "Defecation", name = "IGUI_MSEN_Defecate",
      color = { r = 0.55, g = 0.38, b = 0.2 }, icon = "Defecation", value = defecate },
    { type = "ISMSENAlcoholWithdrawalStatusIndicator", mod = "EvolvingTraitsWorld", name = "IGUI_MSEN_AlcoholWithdrawal",
      color = { r = 0.8, g = 0.5, b = 0.2 }, icon = "Mood_Drunk",
      path = "media/ui/Moodles/AlcoholismWithdrawalMoodle.png", value = withdrawal },
    { type = "ISMSENSleepScheduleStatusIndicator", mod = "EvolvingTraitsWorld", name = "IGUI_MSEN_SleepSchedule",
      color = { r = 0.5, g = 0.5, b = 0.9 }, icon = "Mood_Sleepy",
      path = "media/ui/Moodles/SleepHealthMoodle.png", value = sleepSchedule },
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
