-- Modern Status - Extra Needs (B42)
-- Adds indicators to Modern Status for needs that other mods keep on the player and Modern Status does not show:
--   * Need to defecate (Defecation)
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

-- type, mod, name key, colour, Modern Status icon name, own icon path (used when it exists), value
local DEFS = {
    { type = "ISMSENDefecateStatusIndicator", mod = "Defecation", name = "IGUI_MSEN_Defecate",
      color = { r = 0.55, g = 0.38, b = 0.2 }, icon = "Defecation", value = defecate },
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
