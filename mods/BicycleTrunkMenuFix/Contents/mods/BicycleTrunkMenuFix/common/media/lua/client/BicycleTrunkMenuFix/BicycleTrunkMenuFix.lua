-- Bicycle Trunk Menu Fix (B42)
-- Bicycle! builds its "Put bicycle in trunk" / "Unlock trunk and put bicycle in" options by opening (and
-- unlocking) the trunk door of the nearby vehicle while the menu is being filled, so just right-clicking with
-- a bicycle in hand opened or unlocked the car. Here the door is put back as it was once the menu is built,
-- and the same open/unlock is done only when one of those options is chosen.
require "Bicycle/BicycleMenu"

local DOOR_PARTS = { "TrunkDoor", "DoorRear" }
local KEYS = { "ContextMenu_BicycleStoreTrunk", "ContextMenu_BicycleUnlockTrunkAndStore" }

local function doorsOf(player)
    local list = {}
    local ok = pcall(function()
        local vehicle = player:getVehicle() or player:getUseableVehicle() or player:getNearVehicle()
        if not vehicle then return end
        for _, id in ipairs(DOOR_PARTS) do
            local part = vehicle:getPartById(id)
            local door = part and part:getDoor()
            if door then
                table.insert(list, { door = door, open = door:isOpen(), locked = door:isLocked() })
            end
        end
    end)
    return ok and list or {}
end

local function install()
    if not BicycleMenu or not BicycleMenu.addEquippedContextOptions or BicycleMenu._BTMF then return end
    BicycleMenu._BTMF = true
    local orig = BicycleMenu.addEquippedContextOptions
    BicycleMenu.addEquippedContextOptions = function(player, context, worldobjects, ...)
        local before = player and doorsOf(player) or {}
        local r = orig(player, context, worldobjects, ...)
        -- what the menu did to each door: restore it now, redo it only if a trunk option is chosen
        local changes = {}
        for _, d in ipairs(before) do
            local ok = pcall(function()
                local openNow, lockedNow = d.door:isOpen(), d.door:isLocked()
                if openNow ~= d.open or lockedNow ~= d.locked then
                    table.insert(changes, { door = d.door, open = openNow, locked = lockedNow })
                    d.door:setLocked(d.locked)
                    d.door:setOpen(d.open)
                end
            end)
        end
        if #changes > 0 and context and context.options then
            local names = {}
            for _, k in ipairs(KEYS) do names[getText(k)] = true end
            for _, option in ipairs(context.options) do
                if names[option.name] and option.onSelect and not option._BTMF then
                    option._BTMF = true
                    local onSelect = option.onSelect
                    option.onSelect = function(...)
                        for _, c in ipairs(changes) do
                            pcall(function()
                                c.door:setLocked(c.locked)
                                c.door:setOpen(c.open)
                            end)
                        end
                        return onSelect(...)
                    end
                end
            end
        end
        return r
    end
end

install()
Events.OnGameStart.Add(install)
