-- Neat Rocco's UI colours its accept / add buttons green (0.2, 0.75, 0.2) and its cancel / remove / close
-- buttons red (0.8, 0.2, 0.2), written in its code, so they ignore the highlight colours chosen in the game's
-- Options > Accessibility. All of them go through NeatUI's NI_SquareButton:setActiveColor, so a button given
-- exactly that green or red is marked here, and when drawn it takes the game's good / bad highlight colour
-- (read every time, so a change in the options shows at once). Any other colour is left as it is.
require "neatui_framework/ui/ni_squarebutton"

if not NI_SquareButton or NI_SquareButton.nracPatched then return end
NI_SquareButton.nracPatched = true

local function same(a, b) return math.abs((a or -1) - b) < 0.001 end

local oldSetActiveColor = NI_SquareButton.setActiveColor
function NI_SquareButton:setActiveColor(r, g, b)
    oldSetActiveColor(self, r, g, b)
    if same(r, 0.2) and same(g, 0.75) and same(b, 0.2) then
        self.nracKind = "good"
    elseif same(r, 0.8) and same(g, 0.2) and same(b, 0.2) then
        self.nracKind = "bad"
    else
        self.nracKind = nil
    end
end

local function gameColour(kind)
    local core = getCore()
    local ok, c = pcall(function()
        if kind == "good" then return core:getGoodHighlitedColor() end
        return core:getBadHighlitedColor()
    end)
    if ok and c then return c:getR(), c:getG(), c:getB() end
end

local oldRender = NI_SquareButton.render
function NI_SquareButton:render()
    if self.nracKind and self.activeColor then
        local r, g, b = gameColour(self.nracKind)
        if r then
            self.activeColor.r, self.activeColor.g, self.activeColor.b = r, g, b
        end
    end
    return oldRender(self)
end
