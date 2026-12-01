-- Debug Menu - Remove Brush Fix (B42.22)
-- The remove brush checks the floor flag with PropertyContainer:Is(), which no longer exists in
-- 42.22 (it is has() now), so removing objects failed with "Object tried to call nil in
-- removeEffect". Same function, with has() and removing items/corpses from a copy of the list
-- (removing while walking the live list skipped every second item).

local function hasFlag(props, flag)
    if not props then return false end
    if props.has then return props:has(flag) end
    if props.Is then return props:Is(flag) end
    return false
end

local function removeObject(obj)
    if isClient() then
        sledgeDestroy(obj)
    else
        obj:getSquare():transmitRemoveItemFromSquare(obj)
    end
end

local function removeEffect(self, _square)
    if not _square then return end
    local t = self.radioButtonBrushType
    if t:isSelected(1) or t:isSelected(2) then
        local items = {}
        local objs = _square:getObjects()
        for i = 0, objs:size() - 1 do
            local o = objs:get(i)
            if instanceof(o, "IsoWorldInventoryObject") then table.insert(items, o) end
        end
        for _, item in ipairs(items) do
            _square:transmitRemoveItemFromSquare(item)
            item:removeFromWorld()
            item:removeFromSquare()
            item:setSquare(nil)
        end
    end
    if t:isSelected(1) or t:isSelected(3) then
        local bodies = {}
        local moving = _square:getStaticMovingObjects()
        for i = 0, moving:size() - 1 do
            local o = moving:get(i)
            if instanceof(o, "IsoDeadBody") then table.insert(bodies, o) end
        end
        for _, body in ipairs(bodies) do _square:removeCorpse(body, false) end
    end
    if t:isSelected(1) or t:isSelected(4) then
        local sqObjs = _square:getObjects()
        local tbl = {}
        for i = 0, sqObjs:size() - 1 do
            if not instanceof(sqObjs:get(i), "IsoWorldInventoryObject") then
                table.insert(tbl, sqObjs:get(i))
            end
        end
        for _, v in ipairs(tbl) do
            local sprite = v:getSprite()
            if sprite and not hasFlag(sprite:getProperties(), IsoFlagType.solidfloor) and v:getSquare() then
                local groups = {
                    buildUtil.getStairObjects(v),
                    buildUtil.getDoubleDoorObjects(v),
                    buildUtil.getGarageDoorObjects(v),
                    buildUtil.getGraveObjects(v),
                }
                local done = false
                for _, g in ipairs(groups) do
                    if not done and g and #g > 0 then
                        for i = 1, #g do
                            if g[i] and g[i]:getSquare() then removeObject(g[i]) end
                        end
                        done = true
                    end
                end
                if not done then removeObject(v) end
            end
        end
    end
end

local function install()
    if not QNW_DMRemoveBrushUI or QNW_DMRemoveBrushUI._RBFix then return end
    QNW_DMRemoveBrushUI._RBFix = true
    QNW_DMRemoveBrushUI.removeEffect = removeEffect
end

install()
Events.OnGameStart.Add(install)
