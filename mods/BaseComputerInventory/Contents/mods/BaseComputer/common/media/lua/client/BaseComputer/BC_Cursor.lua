-- Base Computer - marking an area: click one corner, then the opposite one (Esc cancels).
-- The cursor is an ISBuildingObject, which only exists once the server Lua has loaded, so the class is
-- created the first time it is needed.
require "BaseComputer/BC_Shared"

local BC = BaseComputer
local Cursor = {}
BC.Cursor = Cursor

local FILL_LIMIT = 2500
local floorSprite

local function tile(cls, x, y, z, r, g, b, a)
    if floorSprite == nil then floorSprite = ISBuildingObject.getFloorCursorSprite(cls) or false end
    if floorSprite then floorSprite:RenderGhostTileColor(x, y, z, r, g, b, a) end
end

local function rect(cls, x1, y1, x2, y2, z, r, g, b, a, fill)
    if fill and (x2 - x1 + 1) * (y2 - y1 + 1) <= FILL_LIMIT then
        for x = x1, x2 do for y = y1, y2 do tile(cls, x, y, z, r, g, b, a) end end
        return
    end
    for x = x1, x2 do
        tile(cls, x, y1, z, r, g, b, a)
        if y2 ~= y1 then tile(cls, x, y2, z, r, g, b, a) end
    end
    for y = y1 + 1, y2 - 1 do
        tile(cls, x1, y, z, r, g, b, a)
        if x2 ~= x1 then tile(cls, x2, y, z, r, g, b, a) end
    end
end

local function define()
    local C = ISBuildingObject:derive("BC_AreaCursor")

    function C:new(character, existing, onDone)
        local o = {}
        setmetatable(o, self)
        self.__index = self
        o:init()
        o:setSprite("")
        o:setNorthSprite("")
        o.character = character
        o.player = character:getPlayerNum()
        o.noNeedHammer = true
        o.skipBuildAction = true
        o.skipWalk2 = true
        o.canBeAlwaysPlaced = true
        o.dragNilAfterPlace = false
        o.existing = existing or {}
        o.onDone = onDone
        return o
    end

    function C:tooBig(x, y)
        if not self.corner then return false end
        local side = BC.maxSide()
        return math.abs(x - self.corner.x) + 1 > side or math.abs(y - self.corner.y) + 1 > side
    end

    function C:isValid(square)
        return square ~= nil and not self:tooBig(square:getX(), square:getY())
    end

    function C:render(x, y, z, square)
        for _, a in ipairs(self.existing) do
            if z >= a.z1 and z <= a.z2 then rect(C, a.x1, a.y1, a.x2, a.y2, z, 0.2, 0.9, 0.4, 0.5, false) end
        end
        if self.corner then
            local bad = self:tooBig(x, y)
            local r, g, b = 0.3, 1.0, 0.4
            if bad then r, g, b = 1.0, 0.25, 0.25 end
            rect(C, math.min(x, self.corner.x), math.min(y, self.corner.y), math.max(x, self.corner.x),
                math.max(y, self.corner.y), z, r, g, b, 0.4, true)
            tile(C, self.corner.x, self.corner.y, z, 1, 1, 0.3, 0.9)
        else
            tile(C, x, y, z, 1, 1, 0.3, 0.9)
        end
    end

    function C:create(x, y, z)
        if not self.corner then
            self.corner = { x = x, y = y, z = z }
            HaloTextHelper.addGoodText(self.character, getText("UI_BC_CursorSecond"))
            return
        end
        if self:tooBig(x, y) then
            HaloTextHelper.addBadText(self.character, getText("UI_BC_CursorTooBig", BC.maxSide()))
            return
        end
        local a = self.corner
        self.corner = nil
        getCell():setDrag(nil, self.player)
        if self.onDone then self.onDone(a.x, a.y, a.z, x, y, z) end
    end

    function C:deactivate()
        self.corner = nil
    end

    return C
end

function Cursor.start(player, existing, onDone)
    if not (ISBuildingObject and ISBuildingObject.derive) then return false end
    BC_AreaCursor = BC_AreaCursor or define()
    getCell():setDrag(BC_AreaCursor:new(player, existing, onDone), player:getPlayerNum())
    HaloTextHelper.addGoodText(player, getText("UI_BC_CursorFirst"))
    return true
end
