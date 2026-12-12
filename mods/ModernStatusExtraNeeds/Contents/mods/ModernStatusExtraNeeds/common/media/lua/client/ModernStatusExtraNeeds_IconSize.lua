-- Modern Status - Extra Needs (B42) - icon size and text outline
-- Modern Status draws the icon of a bar 1.4 times the bar's thickness and the icon of a circle as big as the
-- circle, with no option to change it. This adds two sliders to the mod options (bars and circles, 50 to 200
-- percent). The icon keeps its place: next to a bar it grows away from the bar, inside a circle from its centre.
-- Only the drawing of the icon changes; nothing is saved in Modern Status' settings.
-- Also "Text outline": Modern Status draws the bar names with a 2-sided shadow (and values with 4), which reads
-- badly over light bar colours. With the option on (default), names and values get a full black outline
-- (8 sides) instead, same font and size.

local options = PZAPI.ModOptions:create("ModernStatusExtraNeeds", getText("UI_MSIconSize_Title"))
local barSize = options:addSlider("BarIconSize", getText("UI_MSIconSize_Bar"), 50, 200, 5, 100, getText("UI_MSIconSize_Bar_tooltip"))
local circleSize = options:addSlider("CircleIconSize", getText("UI_MSIconSize_Circle"), 50, 200, 5, 100, getText("UI_MSIconSize_Circle_tooltip"))
local outline = options:addTickBox("TextOutline", getText("UI_MSEN_TextOutline"), true, getText("UI_MSEN_TextOutline_tooltip"))

local function outlineOn()
    local ok, v = pcall(function() return outline:getValue() end)
    return not ok or v ~= false
end

local OFFSETS = { { -1, -1 }, { 0, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 0, 1 }, { 1, 1 } }

local function percent(opt)
    local ok, v = pcall(function() return opt:getValue() end)
    v = ok and tonumber(v) or 100
    return math.max(50, math.min(200, v)) / 100
end

local function install()
    if not MS_StatusIndicator or MS_StatusIndicator.msIconSizeInstalled then return end
    MS_StatusIndicator.msIconSizeInstalled = true
    local base = MS_StatusIndicator.drawTextureScaled or ISUIElement.drawTextureScaled

    MS_StatusIndicator.drawTextureScaled = function(self, tex, x, y, w, h, a, r, g, b)
        if tex ~= nil and tex == self.iconTexture and w == h and w > 0 then
            local k = self.isBarStyle and percent(barSize) or percent(circleSize)
            if k ~= 1 then
                local n = w * k
                local W, H = self.width or 0, self.height or 0
                -- keep the side that touches the indicator where it is
                if x + w <= 0.5 then x = x + w - n          -- left of a bar
                elseif x >= W - 0.5 then                    -- right of a bar: left edge stays
                else x = x + (w - n) / 2 end                -- centred
                if y + h <= 0.5 then y = y + h - n          -- above a bar
                elseif y >= H - 0.5 then                    -- below a bar: top edge stays
                else y = y + (h - n) / 2 end
                w, h = n, n
            end
        end
        return base(self, tex, x, y, w, h, a, r, g, b)
    end

    local baseText = MS_StatusIndicator.drawTextZoomed or ISUIElement.drawTextZoomed
    MS_StatusIndicator.drawTextZoomed = function(self, text, x, y, zoom, r, g, b, a, font)
        if outlineOn() then
            -- Modern Status' own black shadow passes are replaced by the outline drawn with the text
            if r == 0 and g == 0 and b == 0 then return end
            for _, o in ipairs(OFFSETS) do
                baseText(self, text, x + o[1], y + o[2], zoom, 0, 0, 0, a, font)
            end
        end
        return baseText(self, text, x, y, zoom, r, g, b, a, font)
    end
end

install()
Events.OnGameBoot.Add(install)
