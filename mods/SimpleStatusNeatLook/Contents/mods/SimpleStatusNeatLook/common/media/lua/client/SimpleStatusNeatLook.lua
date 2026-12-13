-- Simple Status - Neat Look (B42)
-- Gives Simple Status' horizontal bars the look of NeatUI Framework mods (Neat Crafting, Neat Building...):
-- a rounded dark panel, rounded bars drawn with NeatUI's 3-patch and 9-patch tools, and each bar's icon on
-- its left (Simple Status only shows icons in vertical mode). Same values, colours, names, rulers, options
-- and key bindings as Simple Status; only the drawing of the horizontal bars and the panel changes. The
-- vertical mode is left as Simple Status draws it. Nothing is saved: removing the mod restores the old look.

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

local PANEL_ALPHA = 0.45
local GAP = 3           -- between icon and bar, and around the panel

local function threePatch(panel, prefix, x, y, w, h, a, r, g, b)
    if NeatTool and NeatTool.ThreePatch then
        if NeatTool.ThreePatch.drawHorizontal(panel, x, y, w, h, T(prefix .. "L"), T(prefix .. "M"), T(prefix .. "R"), a, r, g, b) then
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
        self:setWidth(self.barLength + self.config.barWidth + GAP + 6)
    end
end

-- Simple Status' own panel background is replaced by the rounded one (drawn in renderHBars)
local oldPrerender = SSBar.prerender
function SSBar:prerender()
    local vertical = self.config and self.config.isVertical
    if not vertical then self.background = false end
    oldPrerender(self)
    if vertical then self.background = true end
end

local function drawTempBar(self, percent, x, y, barl, barw)
    local gradientTex = getTexture("media/ui/BodyInsulation/heatbar_horz")
    local highlightTex = getTexture("media/ui/BodyInsulation/gradient_highlight")
    local radius, darkAlpha = 20, 0.6
    self:drawTextureScaled(gradientTex, x, y, barl, barw, 1.0, 1.0, 1.0, 1.0)
    local valOffset = round(PZMath.clampFloat(percent * barl, radius, barl - radius))
    if valOffset > radius then
        self:drawTextureScaled(nil, x, y, valOffset - radius, barw, darkAlpha, 0.0, 0.0, 0.0)
    end
    if valOffset < barl - radius then
        self:drawTextureScaled(nil, x + valOffset + radius, y, barl - valOffset - radius, barw, darkAlpha, 0.0, 0.0, 0.0)
    end
    local hx = round(PZMath.clampFloat(x + valOffset - radius, x, x + barl - radius * 2))
    self:drawTextureScaled(highlightTex, hx, y, 2 * radius, barw, darkAlpha, 0.0, 0.0, 0.0)
end

function SSBar:renderHBars()
    local barInfo = self.barInfo
    local h = self.config.barWidth
    local barX = 3 + h + GAP
    local barL = self.barLength

    ninePatch(self, 0, 0, self.width, self.height, PANEL_ALPHA, 0, 0, 0)

    for i, v in ipairs(barInfo) do
        local title, valueText, c, percent, _type, name, ruler = v[1], v[2], v[3], v[4], v[5], v[6], v[7]
        local y = (h + 3) * i - h

        local icon = iconOf(name)
        if icon then self:drawTextureScaled(icon, 3, y, h, h, 1.0, 1.0, 1.0, 1.0) end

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

print("[SimpleStatusNeatLook] loaded")
