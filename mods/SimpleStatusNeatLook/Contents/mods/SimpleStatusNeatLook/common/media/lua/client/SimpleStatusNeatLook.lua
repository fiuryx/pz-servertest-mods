-- Simple Status - Neat Look (B42)
-- Gives Simple Status' horizontal bars the look of NeatUI Framework mods (Neat Crafting, Neat Building...):
-- a rounded dark panel, rounded bars drawn with NeatUI's 3-patch and 9-patch tools, and each bar's icon on
-- its left (Simple Status only shows icons in vertical mode). Same values, colours, names, rulers, options
-- and key bindings as Simple Status; only the drawing of the horizontal bars and the panel changes. The
-- vertical mode is left as Simple Status draws it. Nothing is saved: removing the mod restores the old look.
-- Mod options: show the icons or not, coloured or Simple Status' white icons, panel opacity (0 = no panel),
-- the right-click menu with the same look and an icon on every option,
-- and the bar colour: Simple Status' own, each bar's moodle colour, or the moodle level colour (like the
-- background of the game's moodles: grey without moodle, yellow to red when bad, greens when good).

local ok, SSBar = pcall(require, "ISSSBar")
if not ok or type(SSBar) ~= "table" or not SSBar.renderHBars then
    print("[SimpleStatusNeatLook] Simple Status not found")
    return
end
local stats = require("ss.stats")

local DIR = "media/ui/SSNeatLook/"
local tex = {}
local function T(name)
    if tex[name] == nil then tex[name] = getTexture(DIR .. name .. ".png") or false end
    return tex[name] or nil
end

local GAP = 3           -- between icon and bar

-- ---------------------------------------------------------------------------------------------------------------
-- options
local opt = {}
do
    local MO = PZAPI and PZAPI.ModOptions
    if MO and MO.create then
        local o = MO:create("SimpleStatusNeatLook", getText("UI_SSNL_Title"))
        opt.icons = o:addTickBox("ShowIcons", getText("UI_SSNL_ShowIcons"), true, getText("UI_SSNL_ShowIcons_tip"))
        opt.color = o:addTickBox("ColourIcons", getText("UI_SSNL_ColourIcons"), true, getText("UI_SSNL_ColourIcons_tip"))
        opt.mode = o:addComboBox("BarColour", getText("UI_SSNL_BarColour"), getText("UI_SSNL_BarColour_tip"))
        opt.mode:addItem(getText("UI_SSNL_BarColour_SS"), false)
        opt.mode:addItem(getText("UI_SSNL_BarColour_Moodle"), true)
        opt.mode:addItem(getText("UI_SSNL_BarColour_Level"), false)
        opt.panel = o:addSlider("PanelOpacity", getText("UI_SSNL_PanelOpacity"), 0, 100, 5, 45, getText("UI_SSNL_PanelOpacity_tip"))
        opt.menu = o:addTickBox("NeatMenu", getText("UI_SSNL_NeatMenu"), true, getText("UI_SSNL_NeatMenu_tip"))
    end
end
local function get(o, default)
    if not o then return default end
    local ok, v = pcall(function() return o:getValue() end)
    if ok and v ~= nil then return v end
    return default
end
local function showIcons() return get(opt.icons, true) ~= false end
local function colourIcons() return get(opt.color, true) ~= false end
local function barMode() return tonumber(get(opt.mode, 2)) or 2 end          -- 1 Simple Status, 2 moodle, 3 level
local function neatMenu() return get(opt.menu, true) ~= false end
local function panelAlpha() return (tonumber(get(opt.panel, 45)) or 45) / 100 end

-- ---------------------------------------------------------------------------------------------------------------
-- each bar: coloured icon, its colour, and the moodle that goes with it
local MOODLE = "media/ui/Moodles/128/"
local OWN = DIR .. "icons/ssnl_"
local BARS = {
    health = { icon = OWN .. "health.png", c = { 0.85, 0.25, 0.25 }, moodle = "Injured", byValue = true },  -- colour by value: green when healthy
    endurance = { icon = MOODLE .. "Status_DifficultyBreathing.png", c = { 0.35, 0.75, 0.85 }, moodle = "Endurance" },
    hunger = { icon = MOODLE .. "Status_Hunger.png", c = { 0.95, 0.6, 0.2 }, moodle = "Hungry" },
    thirst = { icon = MOODLE .. "Status_Thirst.png", c = { 0.3, 0.6, 0.95 }, moodle = "Thirst" },
    fatigue = { icon = MOODLE .. "Mood_Sleepy.png", c = { 0.55, 0.5, 0.9 }, moodle = "Tired" },
    rest = { icon = MOODLE .. "Mood_Sleepy.png", c = { 0.55, 0.5, 0.9 }, moodle = "Tired" },
    happy = { icon = MOODLE .. "Mood_Sad.png", c = { 0.95, 0.8, 0.3 }, moodle = "Unhappy" },
    unhappy = { icon = MOODLE .. "Mood_Sad.png", c = { 0.4, 0.55, 0.9 }, moodle = "Unhappy" },
    boredom = { icon = MOODLE .. "Mood_Bored.png", c = { 0.65, 0.65, 0.72 }, moodle = "Bored" },
    pain = { icon = MOODLE .. "Mood_Pained.png", c = { 0.9, 0.45, 0.3 }, moodle = "Pain" },
    panic = { icon = MOODLE .. "Mood_Panicked.png", c = { 0.9, 0.75, 0.3 }, moodle = "Panic" },
    stress = { icon = MOODLE .. "Mood_Stressed.png", c = { 0.75, 0.4, 0.85 }, moodle = "Stress" },
    sickness = { icon = MOODLE .. "Mood_Nauseous.png", c = { 0.5, 0.8, 0.3 }, moodle = "Sick" },
    anger = { icon = MOODLE .. "Mood_Angry.png", c = { 0.9, 0.25, 0.2 }, moodle = "Angry" },
    sanity = { icon = OWN .. "sanity.png", c = { 0.9, 0.55, 0.7 } },
    proteins = { icon = OWN .. "proteins.png", c = { 0.8, 0.5, 0.3 } },
    calories = { icon = OWN .. "calories.png", c = { 0.95, 0.55, 0.15 } },
    carbohydrates = { icon = OWN .. "carbohydrates.png", c = { 0.85, 0.65, 0.3 } },
    lipids = { icon = OWN .. "lipids.png", c = { 0.95, 0.8, 0.2 } },
    dirtiness = { icon = OWN .. "dirtiness.png", c = { 0.6, 0.42, 0.25 } },
    cleanliness = { icon = OWN .. "cleanliness.png", c = { 0.55, 0.8, 0.95 } },
    weight = { icon = OWN .. "weight.png", c = { 0.55, 0.6, 0.7 } },
    weight_capacity = { icon = MOODLE .. "Status_HeavyLoad.png", c = { 0.6, 0.55, 0.45 }, moodle = "HeavyLoad" },
    bodytemp = { icon = MOODLE .. "Status_TemperatureHot.png", c = { 0.9, 0.4, 0.3 }, moodle = "Hyperthermia", moodle2 = "Hypothermia" },
    bodyheatgen = { icon = OWN .. "bodyheatgen.png", c = { 0.95, 0.4, 0.2 } },
    wetness = { icon = MOODLE .. "Status_Wet.png", c = { 0.35, 0.65, 0.9 }, moodle = "Wet" },
    intoxication = { icon = MOODLE .. "Mood_Drunk.png", c = { 0.85, 0.6, 0.3 }, moodle = "Drunk" },
    poison = { icon = OWN .. "poison.png", c = { 0.55, 0.85, 0.3 } },
    food_sickness = { icon = MOODLE .. "Mood_Nauseous.png", c = { 0.6, 0.8, 0.3 }, moodle = "Sick" },
    zombie_infection = { icon = OWN .. "zombie_infection.png", c = { 0.7, 0.15, 0.15 } },
    zombie_fever = { icon = OWN .. "zombie_fever.png", c = { 0.9, 0.35, 0.2 } },
    nicotine_withdrawal = { icon = OWN .. "nicotine_withdrawal.png", c = { 0.8, 0.65, 0.45 } },
    fitness = { icon = OWN .. "fitness.png", c = { 0.35, 0.75, 0.95 } },
    morale = { icon = OWN .. "morale.png", c = { 1.0, 0.8, 0.25 } },
    discomfort = { icon = MOODLE .. "Mood_Discomfort.png", c = { 0.75, 0.55, 0.5 }, moodle = "Uncomfortable" },
    idleness = { icon = OWN .. "idleness.png", c = { 0.75, 0.85, 0.95 } },
    -- Simple Status - Extra Needs
    defecation_need = { icon = "media/ui/DefecationNeed.png", c = { 0.6, 0.42, 0.22 }, mf = "DefecationNeed" },
    alcohol_withdrawal = { icon = "media/ui/Moodles/AlcoholismWithdrawalMoodle.png", c = { 0.8, 0.55, 0.3 }, mf = "AlcoholicWithdrawalMoodle" },
    sleep_schedule = { icon = "media/ui/Moodles/SleepHealthMoodle.png", c = { 0.45, 0.5, 0.85 }, mf = "SleepHealthMoodle" },
    bladder_need = { icon = "media/ui/moodles/128/BladderNeed.png", c = { 0.9, 0.85, 0.35 }, ls = "BladderNeed" },
    hygiene_need = { icon = "media/ui/moodles/128/HygieneBad.png", c = { 0.55, 0.8, 0.95 }, ls = "HygieneBad" },
}

local GREY = { r = 0.5, g = 0.5, b = 0.52 }
local GOOD = { { r = 0.55, g = 0.8, b = 0.45 }, { r = 0.45, g = 0.8, b = 0.35 }, { r = 0.35, g = 0.85, b = 0.3 }, { r = 0.25, g = 0.9, b = 0.25 } }
local BAD = { { r = 0.95, g = 0.8, b = 0.3 }, { r = 0.95, g = 0.6, b = 0.25 }, { r = 0.95, g = 0.4, b = 0.2 }, { r = 0.9, g = 0.15, b = 0.15 } }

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

-- level (0..4) and good (1) / bad (2) of the moodle that goes with a bar, or nil when it has none
local function moodleState(player, def)
    if def.moodle then
        local m = player:getMoodles()
        local best, gbn = 0, 0
        for _, n in ipairs({ def.moodle, def.moodle2 }) do
            local t = moodleType(n)
            if t then
                local l = tonumber(m:getMoodleLevel(t)) or 0
                if l > best then best, gbn = l, tonumber(m:getGoodBadNeutral(t)) or 0 end
            end
        end
        return best, gbn
    elseif def.mf then
        if not (MF and MF.getMoodle) then return nil end
        local mm = MF.getMoodle(def.mf, player:getPlayerNum())
        if not mm then return nil end
        return mm:getLevel(), mm:getGoodBadNeutral()
    elseif def.ls then
        local t = player:getModData().LSMoodles
        local e = t and t[def.ls]
        if type(e) ~= "table" then return 0, 0 end
        local v = tonumber(e.Value) or 0
        local l = v >= 0.7 and 4 or v >= 0.5 and 3 or v >= 0.3 and 2 or v >= 0.15 and 1 or 0
        return l, 2
    end
    return nil
end

local function barColour(player, name, ssColour, mode)
    if mode == 1 then return ssColour end
    local def = BARS[name]
    if not def then return ssColour end
    if mode == 2 then
        if def.byValue then return ssColour end
        return { r = def.c[1], g = def.c[2], b = def.c[3] }
    end
    local ok, lvl, gbn = pcall(moodleState, player, def)
    if not ok or lvl == nil then return ssColour end
    if lvl <= 0 then return GREY end
    return (gbn == 1 and GOOD or BAD)[math.min(4, lvl)]
end

-- after Simple Status refreshes its values (every 10 frames), the colours are worked out once for those frames
local oldPrepare = SSBar.prepareBarInfo
function SSBar:prepareBarInfo()
    oldPrepare(self)
    local mode = barMode()
    self.ssnlColours = {}
    if mode ~= 1 and self.player then
        for i, v in ipairs(self.barInfo or {}) do
            if v[5] ~= "temp" then self.ssnlColours[i] = barColour(self.player, v[6], v[3], mode) end
        end
    end
end

local function threePatch(panel, prefix, x, y, w, h, a, r, g, b)
    if NeatTool and NeatTool.ThreePatch then
        if NeatTool.ThreePatch.drawHorizontal(panel, x, y, w, h, T(prefix .. "L"), T(prefix .. "M"), T(prefix .. "R"), a, r, g, b) then
            return
        end
    end
    panel:drawRectStatic(x, y, w, h, a, r, g, b)
end

local function threePatchV(panel, prefix, x, y, w, h, a, r, g, b)
    if NeatTool and NeatTool.ThreePatch and NeatTool.ThreePatch.drawVertical then
        if NeatTool.ThreePatch.drawVertical(panel, x, y, w, h, T(prefix .. "T"), T(prefix .. "VM"), T(prefix .. "B"), a, r, g, b) then
            return
        end
    end
    panel:drawRectStatic(x, y, w, h, a, r, g, b)
end

local function ninePatch(panel, x, y, w, h, a, r, g, b)
    local t = {
        topLeft = T("Panel_TL"), top = T("Panel_T"), topRight = T("Panel_TR"),
        left = T("Panel_L"), middle = T("Panel_M"), right = T("Panel_R"),
        bottomLeft = T("Panel_BL"), bottom = T("Panel_B"), bottomRight = T("Panel_BR"),
    }
    if NeatTool and NeatTool.NinePatch and t.middle and t.topLeft then
        NeatTool.NinePatch.draw(panel, x, y, w, h, t, a, r, g, b)
    else
        panel:drawRectStatic(x, y, w, h, a, r, g, b)
    end
end

local function iconOf(name)
    if colourIcons() then
        local def = BARS[name]
        if def then
            if def._tex == nil then def._tex = getTexture(def.icon) or false end
            if def._tex then return def._tex end
        end
    end
    local bar = stats[name]
    if not bar then return nil end
    local t = bar._tex
    if not t then
        if bar.icon then t = getTexture(bar.icon) end
        if not t then t = getTexture("media/ui/ss-" .. name .. ".png") end
        if not t then t = getTexture("media/ui/ss-unknow.png") end
        bar._tex = t
    end
    return t
end

-- horizontal layout: [icon][bar], the window gets the icon column on the left
local oldAdjust = SSBar.adjustWindowSize
function SSBar:adjustWindowSize()
    oldAdjust(self)
    if not self.config.isVertical then
        local iconW = showIcons() and (self.config.barWidth + GAP) or 0
        self:setWidth(self.barLength + iconW + 6)
    elseif not showIcons() then
        self:setHeight(self.barLength + 6)
    end
end

-- Simple Status' own panel background is replaced by the rounded one (drawn in renderHBars / renderVBars)
local oldPrerender = SSBar.prerender
function SSBar:prerender()
    self.background = false
    oldPrerender(self)
end

-- temperature bars (body temperature, body heat): Simple Status draws the game's square heat bar; here it is a
-- rounded bar like the rest with a softer blue-green-yellow-red gradient, darkened outside the current value
local TEMP_RADIUS, TEMP_DARK, TEMP_FADE = 20, 0.6, 10

-- darkens one end of a rounded bar, from the rounded end up to "len", with a straight soft edge inside
-- (a whole rounded pill there looked like an oval). side: "L", "R" (horizontal), "B", "T" (vertical)
local function darkEnd(self, side, x, y, w, h, len)
    local horizontal = side == "L" or side == "R"
    local cap = horizontal and math.floor(h / 2) or math.floor(w / 2)
    if len < cap then return end
    local fade = math.min(TEMP_FADE, len - cap)
    local solid = len - cap - fade
    local a = TEMP_DARK
    if side == "L" then
        self:drawTextureScaled(T("Fill_L"), x, y, cap, h, a, 0, 0, 0)
        if solid > 0 then self:drawTextureScaled(T("Fill_M"), x + cap, y, solid, h, a, 0, 0, 0) end
        if fade > 0 then self:drawTextureScaled(T("ssnlFade_R"), x + cap + solid, y, fade, h, a, 0, 0, 0) end
    elseif side == "R" then
        self:drawTextureScaled(T("Fill_R"), x + w - cap, y, cap, h, a, 0, 0, 0)
        if solid > 0 then self:drawTextureScaled(T("Fill_M"), x + w - cap - solid, y, solid, h, a, 0, 0, 0) end
        if fade > 0 then self:drawTextureScaled(T("ssnlFade_L"), x + w - len, y, fade, h, a, 0, 0, 0) end
    elseif side == "B" then
        self:drawTextureScaled(T("Fill_B"), x, y + h - cap, w, cap, a, 0, 0, 0)
        if solid > 0 then self:drawTextureScaled(T("Fill_VM"), x, y + h - cap - solid, w, solid, a, 0, 0, 0) end
        if fade > 0 then self:drawTextureScaled(T("ssnlFade_U"), x, y + h - len, w, fade, a, 0, 0, 0) end
    else -- "T"
        self:drawTextureScaled(T("Fill_T"), x, y, w, cap, a, 0, 0, 0)
        if solid > 0 then self:drawTextureScaled(T("Fill_VM"), x, y + cap, w, solid, a, 0, 0, 0) end
        if fade > 0 then self:drawTextureScaled(T("ssnlFade_D"), x, y + cap + solid, w, fade, a, 0, 0, 0) end
    end
end

-- temperature bars (body temperature, body heat): Simple Status draws the game's square heat bar; here it is a
-- rounded bar like the rest with a softer blue-green-yellow-red gradient, darkened away from the current value
local function drawTempBar(self, percent, x, y, barl, barw)
    threePatch(self, "Track_", x, y, barl, barw, 1.0, 1.0, 1.0, 1.0)
    threePatch(self, "ssnlTemp_", x, y, barl, barw, 0.85, 1.0, 1.0, 1.0)
    local v = round(PZMath.clampFloat(percent * barl, TEMP_RADIUS, barl - TEMP_RADIUS))
    darkEnd(self, "L", x, y, barl, barw, v - TEMP_RADIUS)
    darkEnd(self, "R", x, y, barl, barw, barl - v - TEMP_RADIUS)
end

function SSBar:renderHBars()
    local barInfo = self.barInfo
    local h = self.config.barWidth
    local icons = showIcons()
    local barX = icons and (3 + h + GAP) or 3
    local barL = self.barLength
    if self.width ~= barL + barX + 3 then self:adjustWindowSize() end

    local a = panelAlpha()
    if a > 0 then ninePatch(self, 0, 0, self.width, self.height, a, 0, 0, 0) end
    local colours = self.ssnlColours or {}

    for i, v in ipairs(barInfo) do
        local title, valueText, c, percent, _type, name, ruler = v[1], v[2], v[3], v[4], v[5], v[6], v[7]
        local y = (h + 3) * i - h

        if icons then
            local icon = iconOf(name)
            if icon then self:drawTextureScaled(icon, 3, y, h, h, 1.0, 1.0, 1.0, 1.0) end
        end
        c = colours[i] or c

        if _type == "temp" then
            drawTempBar(self, percent, barX, y, barL, h)
        else
            threePatch(self, "Track_", barX, y, barL, h, 1.0, 1.0, 1.0, 1.0)
            local fillW = round(percent * barL)
            if fillW > 0 then
                -- below the caps' width the 3-patch squeezes them: keep a minimum so it stays round
                threePatch(self, "Fill_", barX, y, math.max(fillW, math.min(barL, h)), h, 0.8, c.r, c.g, c.b)
            end
            if ruler and self.config.isRulerOn then
                for _, r in ipairs(ruler) do
                    self:drawRuler(barX, y, r / 100.0)
                end
            end
        end
        self:drawTextWithShadow(title, barX + 6, y)
        self:drawTextWithShadow(valueText, barX + barL - getTextManager():MeasureStringX(self.font, valueText) - 8, y)
    end
end

-- the same temperature bar standing up: hot at the top, cold at the bottom
local function drawTempBarV(self, percent, x, y, barw, barl)
    threePatchV(self, "Track_", x, y, barw, barl, 1.0, 1.0, 1.0, 1.0)
    threePatchV(self, "ssnlTemp_", x, y, barw, barl, 0.85, 1.0, 1.0, 1.0)
    local v = round(PZMath.clampFloat(percent * barl, TEMP_RADIUS, barl - TEMP_RADIUS))   -- from the bottom
    darkEnd(self, "B", x, y, barw, barl, v - TEMP_RADIUS)
    darkEnd(self, "T", x, y, barw, barl, barl - v - TEMP_RADIUS)
end

-- vertical layout: the same columns as Simple Status (so its mouse-over tooltip still finds them), with the
-- rounded track and fill growing from the bottom, the icon under each bar and the same options as horizontal
function SSBar:renderVBars()
    local barInfo = self.barInfo
    local w = self.config.barWidth
    local barL = self.barLength
    local icons = showIcons()
    local wantH = icons and (barL + w + 9) or (barL + 6)
    if self.height ~= wantH then self:adjustWindowSize() end

    local a = panelAlpha()
    if a > 0 then ninePatch(self, 0, 0, self.width, self.height, a, 0, 0, 0) end
    local colours = self.ssnlColours or {}

    for i, v in ipairs(barInfo) do
        local c, percent, _type, name, ruler = v[3], v[4], v[5], v[6], v[7]
        local x = (w + 3) * i - w
        c = colours[i] or c

        if _type == "temp" then
            drawTempBarV(self, percent, x, 3, w, barL)
        else
            threePatchV(self, "Track_", x, 3, w, barL, 1.0, 1.0, 1.0, 1.0)
            local fillH = round(percent * barL)
            if fillH > 0 then
                fillH = math.max(fillH, math.min(barL, w))
                threePatchV(self, "Fill_", x, 3 + barL - fillH, w, fillH, 0.8, c.r, c.g, c.b)
            end
        end
        if ruler and self.config.isRulerOn and _type ~= "temp" then
            for _, r in ipairs(ruler) do
                self:drawRuler(x, 3, r / 100.0)
            end
        end
        if icons then
            local icon = iconOf(name)
            if icon then self:drawTextureScaled(icon, x, barL + 6, w, w, 1.0, 1.0, 1.0, 1.0) end
        end
    end

    -- name and value of the bar under the mouse, as Simple Status shows it
    local index, tx, ty = self:getHoverBar(w)
    if index and tx and ty and barInfo[index] then
        local bar = barInfo[index]
        self:drawTextWithShadow(bar[1] .. " : " .. bar[2], tx - 5, ty - w - 5)
    end
end

-- ---------------------------------------------------------------------------------------------------------------
-- right-click menu: same rounded look, and an icon on every option. Simple Status' menu is the game's
-- context menu; only the menus it opens are marked (the mark goes away when the game clears the menu for
-- anything else), so other right-click menus keep their normal look. An option that is off shows its icon
-- dimmed, one that is on shows it lit with a small green tick.
local MENU_ICON = {
    optClickVertical = OWN .. "vertical.png",
    optClickRuler = OWN .. "ruler.png",
}
local FONT_ICON = { Small = OWN .. "font_small.png", Medium = OWN .. "font_medium.png", Large = OWN .. "font_large.png" }
local menuTex = {}
local function MT(path)
    if menuTex[path] == nil then menuTex[path] = getTexture(path) or false end
    return menuTex[path] or nil
end
local DIM = { r = 0.35, g = 0.35, b = 0.38 }

local function decorate(bar, menu)
    menu.ssnlNeat = true
    for _, o in ipairs(menu.options or {}) do
        local t
        local f = o.onSelect
        if f == nil and o.subOption ~= nil then
            -- "[ Options ]" in the main menu, "Font size" in the options
            t = MT(menu.parent == nil and (OWN .. "options.png") or (OWN .. "fontsize.png"))
        elseif f == bar.optClick or f == bar.optClickToggle then
            t = iconOf(o.param1)
        elseif f == bar.optClickFontSize then
            t = MT(FONT_ICON[o.param1] or (OWN .. "fontsize.png"))
        elseif f == bar.optClickVertical then
            -- one option for both: the icon shows the layout in use
            t = MT(bar.config.isVertical and MENU_ICON.optClickVertical or (OWN .. "horizontal.png"))
            o.checkMark = nil
        elseif f == bar.optClickRuler then
            t = MT(MENU_ICON.optClickRuler)
        end
        if t then o.iconTexture = t end
        if o.checkMark ~= nil then
            o.ssnlOn = o.checkMark and true or false
            o.checkMark = nil
            if o.iconTexture and not o.ssnlOn then o.color = DIM end
        end
    end
end

local oldOpenMenu = SSBar.openSettingsMenu
if oldOpenMenu then
    function SSBar:openSettingsMenu()
        oldOpenMenu(self)
        -- "Vertical" becomes "Vertical / Horizontal", also with the game's own menu look
        pcall(function()
            local root = getPlayerContextMenu(self.player:getPlayerNum())
            for _, o in ipairs(root and root.options or {}) do
                if o.onSelect == self.optClickVertical then o.name = getText("UI_SSNL_Orientation") end
            end
        end)
        if not neatMenu() then return end
        local ok, err = pcall(function()
            local root = getPlayerContextMenu(self.player:getPlayerNum())
            if not root or root:isEmpty() then return end
            decorate(self, root)
            for _, sub in pairs(root.instanceMap or {}) do decorate(self, sub) end
        end)
        if not ok then print("[SimpleStatusNeatLook] menu: " .. tostring(err)) end
    end
end

local oldClear = ISContextMenu.clear
function ISContextMenu:clear()
    self.ssnlNeat = nil
    return oldClear(self)
end

local function noop() end
local oldMenuRender = ISContextMenu.render
function ISContextMenu:render()
    if not self.ssnlNeat or self:isEmpty() then return oldMenuRender(self) end

    local dy = (self:getScrollHeight() > self:getScrollAreaHeight()) and self.scrollIndicatorHgt or 0
    ninePatch(self, 0, dy - self:getYScroll(), self.width, self.height - dy * 2, 0.9, 0.06, 0.06, 0.07)

    -- the game's menu drawing, with its square background, icon column and borders left out and the
    -- highlighted option drawn as a rounded pill
    local realRect = ISContextMenu.drawRect
    local itemHgt, width = self.itemHgt, self.width
    self.drawRect = function(me, x, y, w, h, a, r, g, b)
        if w == width and h == itemHgt then
            if r == 1 and g == 1 and b == 1 then
                threePatch(me, "Fill_", 3, y + 2, w - 6, h - 4, a * 0.35, 1, 1, 1)          -- blinking option
            elseif a >= 0.5 then
                threePatch(me, "Fill_", 3, y + 2, w - 6, h - 4, 0.55, 0.3, 0.5, 0.8)        -- mouse over
            else
                threePatch(me, "Fill_", 3, y + 2, w - 6, h - 4, 0.3, 0.3, 0.3, 0.35)       -- mouse over, disabled
            end
        elseif h == 1 or h == self.scrollIndicatorHgt then
            realRect(me, x, y, w, h, a, r, g, b)                                           -- separator, scroll bars
        end
    end
    self.drawRectBorder = noop
    self.drawRectBorderStatic = noop
    local ok, err = pcall(oldMenuRender, self)
    self.drawRect = nil
    self.drawRectBorder = nil
    self.drawRectBorderStatic = nil
    if not ok then print("[SimpleStatusNeatLook] menu render: " .. tostring(err)); return end

    -- ticks for the options that are on
    local iconSize = itemHgt - 12
    local tick = self.tickTexture
    local gc = getCore():getGoodHighlitedColor()
    local y = self.padTopBottom + dy
    local bottom = self.scrollIndicatorHgt + self.padTopBottom + self:getScrollAreaHeight()
    local s = math.floor(iconSize * 0.6)
    for _, o in ipairs(self.options) do
        local sy = y + self:getYScroll()
        if o.ssnlOn and tick and sy >= 0 and sy + itemHgt <= bottom then
            self:drawTextureScaledAspect(tick, 2 + iconSize - s + 3, y + 6 + iconSize - s + 3, s, s, 1, gc:getR(), gc:getG(), gc:getB())
        end
        y = y + itemHgt
    end
end

print("[SimpleStatusNeatLook] loaded")
