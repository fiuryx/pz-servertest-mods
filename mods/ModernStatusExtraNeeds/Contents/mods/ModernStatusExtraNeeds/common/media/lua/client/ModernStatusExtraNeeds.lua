-- Modern Status - Extra Needs (B42)
-- Adds indicators to Modern Status for needs that other mods keep on the player and Modern Status does not show:
--   * Need to defecate (Defecation)
--   * Nicotine withdrawal, food sickness, zombie infection, zombie fever and body heat (the game's own values,
--     which Modern Status does not show), alcohol withdrawal (Evolving Traits World)
--   * The game's moodles as indicators of their own (see MOODLES below)
-- (Lifestyle: Hobbies bladder and hygiene are built into Modern Status; moodles made with a moodle framework,
-- like Evolving Traits World's, are shown in Modern Status by "Moodle Framework - Modern Status".)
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

-- The game adds nicotine withdrawal (0 to 0.51) to smokers while they go without smoking; it counts as stress.
local function nicotine(player)
    local v = player:getStats():get(CharacterStat.NICOTINE_WITHDRAWAL)
    return clamp01((tonumber(v) or 0) / 0.51)
end

local function stat(player, s, max)
    local v = player:getStats():get(s)
    return clamp01((tonumber(v) or 0) / max)
end

-- Evolving Traits World: alcohol withdrawal severity, 0 to 100
local function alcohol(player)
    local etw = player:getModData().EvolvingTraitsWorld
    local sev = etw and etw.AlcoholicSystem and tonumber(etw.AlcoholicSystem.WithdrawalSeverity)
    return clamp01((sev or 0) / 100)
end

-- body heat the character generates (metabolism): 0.5 is resting, more when working hard
local function bodyHeat(player)
    local t = player:getBodyDamage():getThermoregulator()
    return t and clamp01(t:getHeatGenerationUI()) or 0
end

-- type, mod (nil = always), name key, colour, Modern Status icon name, own icon path (used when it exists), value
local DEFS = {
    { type = "ISMSENDefecateStatusIndicator", mod = "Defecation", name = "IGUI_MSEN_Defecate",
      color = { r = 0.55, g = 0.38, b = 0.2 }, icon = "Defecation", value = defecate },
    { type = "ISMSENNicotineStatusIndicator", name = "IGUI_MSEN_Nicotine",
      color = { r = 0.75, g = 0.6, b = 0.45 }, icon = "Mood_Stressed", path = "media/ui/MSEN_Nicotine.png", value = nicotine,
      autoHide = true },   -- only smokers have it: shown while there is withdrawal
    { type = "ISMSENAlcoholStatusIndicator", mod = "EvolvingTraitsWorld", name = "IGUI_MSEN_Alcohol",
      color = { r = 0.75, g = 0.5, b = 0.25 }, icon = "Mood_Drunk", path = "media/ui/Moodles/AlcoholismWithdrawalMoodle.png",
      value = alcohol, autoHide = true },
    { type = "ISMSENFoodSicknessStatusIndicator", name = "IGUI_MSEN_FoodSickness",
      color = { r = 0.55, g = 0.75, b = 0.3 }, icon = "Mood_Nauseous",
      value = function(p) return stat(p, CharacterStat.FOOD_SICKNESS, 100) end },
    { type = "ISMSENZombieInfectionStatusIndicator", name = "IGUI_MSEN_ZombieInfection",
      color = { r = 0.6, g = 0.15, b = 0.15 }, icon = "Status_Poison",
      value = function(p) return stat(p, CharacterStat.ZOMBIE_INFECTION, 100) end },
    { type = "ISMSENZombieFeverStatusIndicator", name = "IGUI_MSEN_ZombieFever",
      color = { r = 0.85, g = 0.35, b = 0.2 }, icon = "Mood_Ill",
      value = function(p) return stat(p, CharacterStat.ZOMBIE_FEVER, 100) end },
    { type = "ISMSENBodyHeatStatusIndicator", name = "IGUI_MSEN_BodyHeat",
      color = { r = 0.9, g = 0.6, b = 0.2 }, icon = "temperature_icon", value = bodyHeat },
}

-- The game's own moodles as Modern Status indicators ("MSENMoodle_<moodle>"), so they can sit in a matrix of
-- their own (circles where the moodles used to be) while the bars show the values. Each fills by the moodle's
-- level (1 to 4), green when good and red when bad, uses the game's moodle picture and shows the moodle's own
-- title and description. By default it only shows from level 2 (auto-hide threshold 30 percent), when something has to be done.
local MOODLES = {
    { "Endurance", "Status_DifficultyBreathing" }, { "Tired", "Mood_Sleepy" }, { "Hungry", "Status_Hunger" },
    { "Thirst", "Status_Thirst" }, { "Panic", "Mood_Panicked" }, { "Stress", "Mood_Stressed" },
    { "Sick", "Mood_Nauseous" }, { "Bored", "Mood_Bored" }, { "Unhappy", "Mood_Sad" },
    { "Bleeding", "Status_Bleeding" }, { "Wet", "Status_Wet" }, { "HasACold", "Mood_Ill" },
    { "Angry", "Mood_Angry" }, { "Injured", "Status_InjuredMinor" }, { "Pain", "Mood_Pained" },
    { "HeavyLoad", "Status_HeavyLoad" }, { "Drunk", "Mood_Drunk" }, { "Hyperthermia", "Status_TemperatureHot" },
    { "Hypothermia", "Status_TemperatureLow" }, { "Windchill", "Status_Windchill" },
    { "CantSprint", "Status_MovementRestricted" }, { "Uncomfortable", "Mood_Discomfort" },
    { "NoxiousSmell", "Mood_NoxiousSmell" }, { "FoodEaten", "Status_Hunger" },
}
local GOOD = { { r = 0.55, g = 0.8, b = 0.45 }, { r = 0.45, g = 0.8, b = 0.35 }, { r = 0.35, g = 0.85, b = 0.3 }, { r = 0.25, g = 0.9, b = 0.25 } }
local BAD = { { r = 0.9, g = 0.75, b = 0.3 }, { r = 0.9, g = 0.55, b = 0.25 }, { r = 0.9, g = 0.35, b = 0.2 }, { r = 0.9, g = 0.15, b = 0.15 } }

local moodleTypes = {}
local function moodleType(name)
    if moodleTypes[name] == nil then
        moodleTypes[name] = false
        pcall(function()
            local values = Registries.MOODLE_TYPE:values()
            for i = 0, values:size() - 1 do
                local t = values:get(i)
                if t:getTranslationName() == name then moodleTypes[name] = t; break end
            end
        end)
    end
    return moodleTypes[name] or nil
end

local function moodleInfo(player, name)
    local t = moodleType(name)
    local m = t and player:getMoodles()
    if not m then return 0, 0 end
    return tonumber(m:getMoodleLevel(t)) or 0, tonumber(m:getGoodBadNeutral(t)) or 0
end

MSEN = MSEN or {}
MSEN.moodleTypes = {}
for _, e in ipairs(MOODLES) do
    local name, icon = e[1], e[2]
    local t = "MSENMoodle_" .. name
    table.insert(MSEN.moodleTypes, t)
    table.insert(DEFS, {
        type = t, literalName = "Moodle: " .. getText("Moodles_" .. name .. "_lvl1"),
        color = { r = 0.9, g = 0.55, b = 0.25 }, icon = icon, path = "media/ui/Moodles/128/" .. icon .. ".png",
        autoHide = true, autoHideThreshold = 30,
        value = function(p) local lvl = moodleInfo(p, name); return lvl / 4 end,
        colorFn = function(p)
            local lvl, gbn = moodleInfo(p, name)
            if lvl == 0 then return nil end
            local c = (gbn == 1 and GOOD or BAD)[math.min(4, lvl)]
            return { r = c.r, g = c.g, b = c.b }
        end,
        rows = function(p)
            local mt = moodleType(name)
            local lvl = moodleInfo(p, name)
            if not mt or lvl == 0 then return nil end
            local m = p:getMoodles()
            return m:getMoodleDisplayString(mt), m:getMoodleDescriptionString(mt)
        end,
    })
end

local active = {}
for _, d in ipairs(DEFS) do
    if (d.mod == nil or isActive(d.mod)) and not (d.skip and d.skip()) then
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
        if d.colorFn then
            function cls:getResolvedIndicatorColor(baseValue, visualValue)
                local c = self.player and d.colorFn(self.player)
                return c or MS_StatusIndicator.getResolvedIndicatorColor(self, baseValue, visualValue)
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

-- Modern Status puts every indicator it doesn't know in the same default slot (past the bottom of a 1080p
-- screen), so each of ours gets its own slot after Modern Status' list, and one saved off-screen is moved back.
local function giveOwnSlot(t)
    local order = MS_IndicatorOrder and MS_IndicatorOrder.ORIGINAL_SORT_ORDER
    if not order or order[t] then return end
    local maxv = 0
    for _, v in pairs(order) do
        if type(v) == "number" and v < 10000 and v > maxv then maxv = v end
    end
    order[t] = maxv + 1
end

-- the first time each indicator appears, it joins the player's matrix if the player uses one, so it lines up
-- with the rest; afterwards the player decides
local function joinMatrix(playerIndex, list)
    local MM = MS_MatrixManager
    local sel = MM and MM.getSelectedMatrixId and MM.getSelectedMatrixId(playerIndex)
    local use = false
    if sel then
        for t, _ in pairs(StatusWidget.indicators[playerIndex] or {}) do
            local c = MSConfig.getIndicatorConfig(playerIndex, t)
            if c and c.matrixLinked == true and c.matrixId == sel then use = true; break end
        end
    end
    local joined = false
    for _, ind in ipairs(list) do
        if use and not ind.matrixLinked and MM.setIndicatorMatrix(playerIndex, ind, sel, true) then joined = true end
        MSConfig.updateIndicatorConfig(playerIndex, ind:getType(), "msenMatrixChecked", true)
    end
    if joined then
        if MM.requestDeferredStartupRefresh then MM.requestDeferredStartupRefresh(playerIndex)
        elseif MM.applyMatrixLayout then MM.applyMatrixLayout(playerIndex, sel) end
    end
end

local function indicatorConfig(playerIndex, t)
    local config = MSConfig.getIndicatorConfig(playerIndex, t)
    local w, h
    if config.style == "bar" then
        w, h = config.barSize.width, config.barSize.height
    else
        w, h = config.circularSize, config.circularSize
    end
    local p = config.position
    if not config.matrixLinked and p and (p.x < 0 or p.y < 0 or p.x + w > getCore():getScreenWidth() or p.y + h > getCore():getScreenHeight()) then
        local def = MSConfig.getDefaultIndicatorConfig(t).position
        MSConfig.updateIndicatorConfig(playerIndex, t, "position", { x = def.x, y = def.y })
        config = MSConfig.getIndicatorConfig(playerIndex, t)
    end
    return config, w, h
end

local initialized = false
local function integrate()
    if initialized or #active == 0 then return end
    if not (StatusWidget and MSConfig and MS_IndicatorSettingsPanel) then return end
    initialized = true

    for i, d in ipairs(active) do
        MS_IndicatorSettingsPanel.IndicatorNames[d.type] = d.literalName or d.name
        giveOwnSlot(d.type)
        d.slot = i - 1
    end

    -- own colour also when the player already has a Modern Status config
    local oldIndicatorDefault = MSConfig.getDefaultIndicatorConfig
    MSConfig.getDefaultIndicatorConfig = function(indicatorType)
        local config = oldIndicatorDefault(indicatorType)
        for _, d in ipairs(active) do
            if indicatorType == d.type and config then
                config.color = { r = d.color.r, g = d.color.g, b = d.color.b }
                -- on the right side, next to the moodles (left of Moodle Framework - Modern Status' columns)
                local k = d.slot or 0
                config.position = { x = getCore():getScreenWidth() - 70 - (5 + math.floor(k / 14)) * 60, y = 120 + (k % 14) * 60 }
                if d.autoHide then
                    config.autoHide = true
                    config.autoHideThreshold = d.autoHideThreshold or 0
                end
            end
        end
        return config
    end

    local oldCreateUI = StatusWidget.createUI
    StatusWidget.createUI = function(playerIndex, player)
        oldCreateUI(playerIndex, player)
        StatusWidget.indicators[playerIndex] = StatusWidget.indicators[playerIndex] or {}
        local newOnes = {}
        for _, d in ipairs(active) do
            if not StatusWidget.indicators[playerIndex][d.type] then
                local config, w, h = indicatorConfig(playerIndex, d.type)
                local ind = d.class:new(config.position.x, config.position.y, w, h, player)
                ind:initialise()
                ind:addToUIManager()
                StatusWidget.indicators[playerIndex][d.type] = ind
                if not config.msenMatrixChecked then newOnes[#newOnes + 1] = ind end
                -- hidden while at 0 also for players whose config was made before that default
                if d.autoHide and not config.msenAutoHideSet then
                    MSConfig.updateIndicatorConfig(playerIndex, d.type, "msenAutoHideSet", true)
                    MSConfig.updateIndicatorConfig(playerIndex, d.type, "autoHide", true)
                    MSConfig.updateIndicatorConfig(playerIndex, d.type, "autoHideThreshold", d.autoHideThreshold or 0)
                    ind.autoHide = true
                    ind.autoHideThreshold = d.autoHideThreshold or 0
                end
            end
        end
        if #newOnes > 0 then pcall(joinMatrix, playerIndex, newOnes) end
    end

    local oldDefault = MSConfig.createDefaultConfig
    MSConfig.createDefaultConfig = function(playerNum)
        local config = oldDefault(playerNum)
        for _, d in ipairs(active) do
            if config and config.indicators and not config.indicators[d.type] then
                config.indicators[d.type] = MSConfig.getDefaultIndicatorConfig(d.type)
            end
        end
        return config
    end
end

Events.OnGameBoot.Add(function()
    local ok, err = pcall(integrate)
    if not ok then print("[ModernStatusExtraNeeds] " .. tostring(err)) end
end)
