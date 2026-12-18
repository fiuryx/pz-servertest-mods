-- Moodle Framework - Modern Status (B42): with Modern Status active, every moodle made with this framework is a
-- Modern Status indicator ("MF_<moodle name>"): it fills by level (1 to 4), green when good and red when bad,
-- uses the moodle's picture and shows its title and description in the tooltip. The moodle column is not drawn.
-- Same way Modern Status adds its own integrations (StatusWidget.createUI / MSConfig.createDefaultConfig).
require "MF_ISMoodle"

local GOOD = { { r = 0.55, g = 0.8, b = 0.45 }, { r = 0.45, g = 0.8, b = 0.35 }, { r = 0.35, g = 0.85, b = 0.3 }, { r = 0.25, g = 0.9, b = 0.25 } }
local BAD = { { r = 0.9, g = 0.75, b = 0.3 }, { r = 0.9, g = 0.55, b = 0.25 }, { r = 0.9, g = 0.35, b = 0.2 }, { r = 0.9, g = 0.15, b = 0.15 } }
local TITLE = { r = 1.0, g = 0.86, b = 0.18 }
local DESC = { r = 0.74, g = 0.60, b = 0.24 }

local classes = {}

-- moodles whose mod keeps a finer value than the 4 levels: the indicator fills with it (0..1)
MF.msValue = MF.msValue or {}
-- Evolving Traits World: alcohol withdrawal severity, 0 to 100 (only while it is a bad moodle)
MF.msValue.AlcoholicWithdrawalMoodle = MF.msValue.AlcoholicWithdrawalMoodle or function(player, m)
    if m:getGoodBadNeutral() ~= 2 then return nil end
    local etw = player:getModData().EvolvingTraitsWorld
    local sev = etw and etw.AlcoholicSystem and tonumber(etw.AlcoholicSystem.WithdrawalSeverity)
    return sev and sev / 100 or nil
end

local function typeOf(name) return "MF_" .. name end

local function makeClass(name)
    if classes[name] then return classes[name] end
    local cls = MS_StatusIndicator:derive(typeOf(name))

    function cls:new(x, y, w, h, player)
        local o = MS_StatusIndicator.new(self, x, y, w, h, player)
        o.__type = typeOf(name)
        o.mfName = name
        o.baseIconName = name
        o.indicatorColor = { r = 0.9, g = 0.55, b = 0.25 }
        return o
    end

    function cls:moodle()
        if not self.player then return nil end
        return MF.getMoodle(name, self.player:getPlayerNum())
    end

    function cls:updateIconPath()
        local m = self:moodle()
        local pic = m and m:getPicture() or nil
        if pic then
            self.iconTexture = pic
            self.iconPath = name
        else
            MS_StatusIndicator.updateIconPath(self)
        end
    end

    function cls:getValue()
        local m = self:moodle()
        if not m or m.disable or not self.player or self.player:isDead() then return 0 end
        local lvl = m:getLevel()
        if lvl > 0 then
            local pic = m:getPicture()
            if pic and pic ~= self.iconTexture and not self.useMonoIcon then self.iconTexture = pic end
        end
        local f = lvl > 0 and MF.msValue[name]
        if f then
            local ok, v = pcall(f, self.player, m)
            if ok and type(v) == "number" then return math.max(0, math.min(1, v)) end
        end
        return lvl / 4
    end

    function cls:getResolvedIndicatorColor(baseValue, visualValue)
        local m = self:moodle()
        local lvl = m and m:getLevel() or 0
        if not m or lvl == 0 then return MS_StatusIndicator.getResolvedIndicatorColor(self, baseValue, visualValue) end
        local set = m:getGoodBadNeutral() == 1 and GOOD or BAD
        local c = set[math.min(4, lvl)]
        return { r = c.r, g = c.g, b = c.b }
    end

    function cls:getTooltipMoodleRows(value, settings)
        local m = self:moodle()
        if not m or m:getLevel() == 0 then return nil end
        local rows = {}
        local function add(text, color)
            text = tostring(text or ""):gsub("<br>", "\n"):gsub("%s*<LINE>%s*", "\n")
            for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
                if line ~= "" then rows[#rows + 1] = { label = line, leftOnly = true, labelColor = color } end
            end
        end
        if not settings or settings.showMoodleTitle ~= false then add(m:getTitle(), TITLE) end
        if not settings or settings.showMoodleDescription ~= false then add(m:getDescription(), DESC) end
        return #rows > 0 and rows or nil
    end

    _G[typeOf(name)] = cls
    classes[name] = cls
    return cls
end

-- an indicator saved off-screen is moved back to its default place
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

-- moodles that Modern Status already shows with its own indicator: not added twice
-- (moodle name -> Modern Status indicator class)
MF.shownByModernStatus = MF.shownByModernStatus or {
    BodyGrime = "ISTABASBodyGrimeStatusIndicator",   -- Take A Bath And Shower
}
local function coveredByMS(name)
    local cls = MF.shownByModernStatus[name]
    return cls ~= nil and _G[cls] ~= nil
end

-- default places for our indicators (when they are not in a matrix): columns of 8 on the right side of the
-- screen, where the game's moodles are, the first column against the edge
local slots, slotCount = {}, 0
local function slotPosition(t)
    local k = slots[t]
    if not k then return nil end
    local w = getCore():getScreenWidth()
    return w - 70 - math.floor(k / 8) * 60, 120 + (k % 8) * 60
end

-- the first time each of our indicators appears, it joins the player's matrix if the player uses one (the
-- selected matrix has indicators), so the moodles line up with the rest; afterwards the player decides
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
        local t = ind:getType()
        if use and not ind.matrixLinked and MM.setIndicatorMatrix(playerIndex, ind, sel, true) then joined = true end
        MSConfig.updateIndicatorConfig(playerIndex, t, "mfMatrixChecked", true)
    end
    if joined then
        if MM.requestDeferredStartupRefresh then MM.requestDeferredStartupRefresh(playerIndex)
        elseif MM.applyMatrixLayout then MM.applyMatrixLayout(playerIndex, sel) end
    end
end

local installed = false
local function install()
    if installed then return end
    if not (StatusWidget and StatusWidget.createUI and MSConfig and MS_IndicatorSettingsPanel and MS_StatusIndicator) then return end
    installed = true
    MF.useModernStatus = true

    local function register(name)
        if coveredByMS(name) then return end
        makeClass(name)
        MS_IndicatorSettingsPanel.IndicatorNames[typeOf(name)] = MF.getDisplayKey(name)
        if not slots[typeOf(name)] then slotCount = slotCount + 1; slots[typeOf(name)] = slotCount - 1 end
    end
    for _, name in ipairs(MF.createdOrder) do register(name) end
    local prev = MF.onMoodleCreated
    MF.onMoodleCreated = function(name)
        if prev then prev(name) end
        register(name)
    end

    local oldCreateUI = StatusWidget.createUI
    StatusWidget.createUI = function(playerIndex, player)
        oldCreateUI(playerIndex, player)
        StatusWidget.indicators[playerIndex] = StatusWidget.indicators[playerIndex] or {}
        local newOnes = {}
        for _, name in ipairs(MF.createdOrder) do
            local t = typeOf(name)
            if not coveredByMS(name) and not StatusWidget.indicators[playerIndex][t] then
                local cls = makeClass(name)
                local config, w, h = indicatorConfig(playerIndex, t)
                local ind = cls:new(config.position.x, config.position.y, w, h, player)
                ind:initialise()
                ind:addToUIManager()
                StatusWidget.indicators[playerIndex][t] = ind
                if not config.mfMatrixChecked then
                    newOnes[#newOnes + 1] = ind
                end
                -- hidden while inactive also for players whose config was made before that default
                if not config.mfAutoHideSet then
                    MSConfig.updateIndicatorConfig(playerIndex, t, "mfAutoHideSet", true)
                    MSConfig.updateIndicatorConfig(playerIndex, t, "autoHide", true)
                    MSConfig.updateIndicatorConfig(playerIndex, t, "autoHideThreshold", 0)
                    ind.autoHide = true
                    ind.autoHideThreshold = 0
                end
            end
        end
        if #newOnes > 0 then pcall(joinMatrix, playerIndex, newOnes) end
    end

    -- a moodle only shows while it is active (like the game's moodles): hidden at 0 by default
    local oldIndicatorDefault = MSConfig.getDefaultIndicatorConfig
    MSConfig.getDefaultIndicatorConfig = function(indicatorType)
        local config = oldIndicatorDefault(indicatorType)
        if config and type(indicatorType) == "string" and indicatorType:sub(1, 3) == "MF_" then
            config.autoHide = true
            config.autoHideThreshold = 0
            local x, y = slotPosition(indicatorType)
            if x then config.position = { x = x, y = y } end
        end
        return config
    end

    local oldDefault = MSConfig.createDefaultConfig
    MSConfig.createDefaultConfig = function(playerNum)
        local config = oldDefault(playerNum)
        for _, name in ipairs(MF.createdOrder) do
            local t = typeOf(name)
            if not coveredByMS(name) and config and config.indicators and not config.indicators[t] then
                config.indicators[t] = MSConfig.getDefaultIndicatorConfig(t)
            end
        end
        return config
    end
end

Events.OnGameBoot.Add(function()
    local ok, err = pcall(install)
    if not ok then print("[MoodleFramework-MS] " .. tostring(err)) end
end)
