-- Simple Lockpicking - Security Door Cards: menu and messages.
-- Simple Lockpicking's "Pick Lock" calls SimpleLockpicking.tryPickLock; for security doors it now asks
-- for a card. The option is renamed on security doors so the player knows a card is needed.
require "SecurityDoorCards"
require "TimedActions/SecurityDoorCardAction"
local SDC = SecurityDoorCards

local function say(player, key) player:Say(getText(key)) end

local function tryCard(playerID, door)
    local player = getSpecificPlayer(playerID)
    local inv = player:getInventory()
    local card = SDC.findTool(inv)
    local needScrew = SDC.option("RequireScrewdriver", true)
    local screw = needScrew and SDC.findScrewdriver(inv) or nil
    if not card and needScrew and not screw then return say(player, "IGUI_SDC_NeedCardAndScrew") end
    if not card then return say(player, "IGUI_SDC_NeedCard") end
    if needScrew and not screw then return say(player, "IGUI_NeedScrew") end
    if not luautils.walkAdjWindowOrDoor(player, door:getSquare(), door) then return end
    ISInventoryPaneContextMenu.transferIfNeeded(player, card)
    ISWorldObjectContextMenu.equip(player, player:getPrimaryHandItem(), card, true, false)
    if screw then
        ISInventoryPaneContextMenu.transferIfNeeded(player, screw)
        ISWorldObjectContextMenu.equip(player, player:getSecondaryHandItem(), screw, false, false)
    end
    ISTimedActionQueue.add(SecurityDoorCardAction:new(player, door))
end

local function install()
    if not SimpleLockpicking or SimpleLockpicking._SDC then return end
    SimpleLockpicking._SDC = true
    local orig = SimpleLockpicking.tryPickLock
    SimpleLockpicking.tryPickLock = function(playerID, vehicle, door)
        if not vehicle and SDC.enabled() and SDC.isSecurityDoor(door) then
            return tryCard(playerID, door)
        end
        return orig(playerID, vehicle, door)
    end
    -- the menu option keeps a reference to tryPickWorldLock, which calls tryPickLock through the table

    Events.OnFillWorldObjectContextMenu.Add(function(playerID, context, worldObjects, test)
        if test or not SDC.enabled() then return end
        local security = false
        for _, obj in ipairs(worldObjects) do
            if SDC.isSecurityDoor(obj) and (obj:isLockedByKey() or obj:isLocked()) then security = true break end
        end
        if not security then return end
        local name = getText("ContextMenu_PickLock")
        for _, option in ipairs(context.options or {}) do
            if option.name == name then
                option.name = getText("ContextMenu_SDC_PickSecurity")
                pcall(function()
                    local tex = getTexture("media/textures/Item_CreditCard.png") or getTexture("Item_CreditCard")
                    if tex then option.iconTexture = tex end
                end)
                break
            end
        end
    end)
end
Events.OnGameStart.Add(install)

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= "SecurityDoorCards" or command ~= "result" or type(args) ~= "table" then return end
    local player = getPlayer()
    if player then SDC.tellResult(player, args.result) end
end)
