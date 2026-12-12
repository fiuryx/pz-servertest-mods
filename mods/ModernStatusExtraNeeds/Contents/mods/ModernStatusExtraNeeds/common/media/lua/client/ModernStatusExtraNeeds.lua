-- Modern Status - Extra Needs (B42)
-- Adds indicators to Modern Status for needs that other mods keep on the player and Modern Status does not show:
--   * Need to defecate (Defecation)
--   * Nicotine withdrawal (the game's own stat for smokers, which Modern Status does not show)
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

-- type, mod (nil = always), name key, colour, Modern Status icon name, own icon path (used when it exists), value
local DEFS = {
    { type = "ISMSENDefecateStatusIndicator", mod = "Defecation", name = "IGUI_MSEN_Defecate",
      color = { r = 0.55, g = 0.38, b = 0.2 }, icon = "Defecation", value = defecate,
      -- Defecation Fixes with Moodle Framework already shows it as a moodle (a Modern Status indicator)
      skip = function() return isActive("DefecationTextFix") and isActive("MoodleFramework") end },
    { type = "ISMSENNicotineStatusIndicator", name = "IGUI_MSEN_Nicotine",
      color = { r = 0.75, g = 0.6, b = 0.45 }, icon = "Mood_Stressed", path = "media/ui/MSEN_Nicotine.png", value = nicotine,
      autoHide = true },   -- only smokers have it: shown while there is withdrawal
}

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
        MS_IndicatorSettingsPanel.IndicatorNames[d.type] = d.name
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
                config.position = { x = getCore():getScreenWidth() - 70 - 5 * 60, y = 120 + (d.slot or 0) * 60 }
                if d.autoHide then
                    config.autoHide = true
                    config.autoHideThreshold = 0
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
                    MSConfig.updateIndicatorConfig(playerIndex, d.type, "autoHideThreshold", 0)
                    ind.autoHide = true
                    ind.autoHideThreshold = 0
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
