-- Base Computer - NeatUI-looking pieces: window background, rounded buttons and list styling.
-- They use NeatUI Framework's textures and drawing helpers; without it they fall back to plain rectangles.
require "ISUI/ISButton"
require "ISUI/ISScrollingListBox"

local BC = BaseComputer
local W = {}
BC.Widgets = W

W.FONT = UIFont.Small
W.FH = getTextManager():getFontHeight(UIFont.Small)
W.FH_M = getTextManager():getFontHeight(UIFont.Medium)
W.PAD = math.max(6, math.floor(W.FH / 2))
W.ROW = W.FH + 8
W.BTN_H = W.FH + 10
W.ACCENT = { r = 0.95, g = 0.5, b = 0.1 }

local textures = {}
function W.tex(path)
    if textures[path] == nil then textures[path] = getTexture(path) or false end
    return textures[path] or nil
end

function W.nine(panel, path, x, y, w, h, r, g, b, a)
    local np = NinePatchTexture and NinePatchTexture.getSharedTexture(path)
    if np then
        np:render(panel:getAbsoluteX() + x, panel:getAbsoluteY() + y, w, h, r, g, b, a)
        return true
    end
    panel:drawRect(x, y, w, h, a, r * 0.15, g * 0.15, b * 0.15)
    return false
end

local BTN = "media/ui/NeatUI/Button/Button_FULL_"
function W.pill(panel, x, y, w, h, a, r, g, b)
    if NeatTool and NeatTool.ThreePatch and NeatTool.ThreePatch.drawHorizontal then
        local L, M, R = W.tex(BTN .. "L.png"), W.tex(BTN .. "M.png"), W.tex(BTN .. "R.png")
        if L and M and R then
            NeatTool.ThreePatch.drawHorizontal(panel, x, y, w, h, L, M, R, a, r, g, b)
            return
        end
    end
    panel:drawRect(x, y, w, h, a, r, g, b)
end

-- Window body + title bar, as Neat Rocco's / NeatUI windows draw them.
function W.drawWindow(panel, headerH)
    W.nine(panel, "media/ui/NeatUI/DefaultPanel/MainTitle_BG.png", 0, 0, panel.width, headerH, 0.25, 0.25, 0.25, 0.95)
    W.nine(panel, "media/ui/NeatUI/DefaultPanel/MainPanelBG_FlatTop.png", 0, headerH, panel.width,
        panel.height - headerH, 0.12, 0.12, 0.12, 0.92)
    panel:drawRect(0, headerH - 1, panel.width, 2, 1, 0, 0, 0)
end

function W.inner(panel, x, y, w, h)
    W.nine(panel, "media/ui/NeatUI/DefaultPanel/InnerPanel_BG.png", x, y, w, h, 0.18, 0.18, 0.18, 0.9)
end

---------------------------------------------------------------------------------------------------
-- Rounded button with text (and optional icon). bcActive = highlighted (selected tab, toggles on).
---------------------------------------------------------------------------------------------------
BC_NeatButton = ISButton:derive("BC_NeatButton")

function BC_NeatButton:new(x, y, w, h, title, target, onclick, icon)
    local o = ISButton.new(self, x, y, w, h, title, target, onclick)
    o:setDisplayBackground(false)
    o.bcIcon = icon
    o.bcActive = false
    return o
end

function BC_NeatButton:fitWidth(min)
    local w = getTextManager():MeasureStringX(W.FONT, self.title or "") + W.PAD * 3
    if self.bcIcon then w = w + self.height end
    self:setWidth(math.max(min or 0, w))
    return self
end

function BC_NeatButton:prerender()
    local en = self.enable ~= false
    local r, g, b = 0.28, 0.28, 0.28
    if self.bcActive then r, g, b = W.ACCENT.r, W.ACCENT.g, W.ACCENT.b end
    if en and self.pressed then r, g, b = r * 0.75, g * 0.75, b * 0.75
    elseif en and self:isMouseOver() then r, g, b = math.min(1, r * 1.35), math.min(1, g * 1.35), math.min(1, b * 1.35) end
    W.pill(self, 0, 0, self.width, self.height, en and 0.95 or 0.45, r, g, b)
end

function BC_NeatButton:render()
    local a = (self.enable ~= false) and 1 or 0.45
    local x = self.width / 2
    if self.bcIcon then
        local s = self.height - 8
        local tw = getTextManager():MeasureStringX(W.FONT, self.title or "")
        local total = s + 4 + tw
        local x0 = (self.width - total) / 2
        self:drawTextureScaledAspect(self.bcIcon, x0, 4, s, s, a, 1, 1, 1)
        self:drawText(self.title or "", x0 + s + 4, (self.height - W.FH) / 2, 1, 1, 1, a, W.FONT)
    else
        self:drawTextCentre(self.title or "", x, (self.height - W.FH) / 2, 1, 1, 1, a, W.FONT)
    end
end

---------------------------------------------------------------------------------------------------
-- Lists
---------------------------------------------------------------------------------------------------
function W.list(x, y, w, h, drawFn)
    local l = ISScrollingListBox:new(x, y, w, h)
    l:initialise()
    l:instantiate()
    l.itemheight = W.ROW
    l.font = W.FONT
    l.drawBorder = false
    l.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
    l.borderColor = { r = 1, g = 1, b = 1, a = 0.08 }
    l.doDrawItem = function(self, yy, item, alt)
        if yy + self:getYScroll() + self.itemheight < 0 or yy + self:getYScroll() >= self.height then
            return yy + self.itemheight
        end
        local sel = self.selected == item.index
        if sel then
            W.pill(self, 2, yy + 1, self.width - 4 - (self.vscroll and self.vscroll:isVisible() and 13 or 0),
                self.itemheight - 2, 0.55, W.ACCENT.r, W.ACCENT.g, W.ACCENT.b)
        elseif self.mouseoverselected == item.index then
            self:drawRect(2, yy + 1, self.width - 4, self.itemheight - 2, 0.12, 1, 1, 1)
        end
        drawFn(self, yy, item, sel)
        return yy + self.itemheight
    end
    return l
end

function W.style(widget)
    widget.backgroundColor = { r = 0, g = 0, b = 0, a = 0.55 }
    widget.borderColor = { r = 1, g = 1, b = 1, a = 0.25 }
    return widget
end
