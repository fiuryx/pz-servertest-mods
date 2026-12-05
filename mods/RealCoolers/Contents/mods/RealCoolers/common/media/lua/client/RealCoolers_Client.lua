-- Real Coolers: what the players see. Charges and coolers' state come from the server.
require "RealCoolers"
require "TimedActions/RCAdapterAction"
local RC = RealCoolers

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= "RealCoolers" or type(args) ~= "table" then return end
    if command == "state" then
        for _, e in ipairs(args.p or {}) do RC.cache[e.i] = e.c end
        for _, e in ipairs(args.c or {}) do RC.coolerCache[e.i] = e end
    elseif command == "adapters" then
        local reg = RC.adapters()
        for k in pairs(reg) do reg[k] = nil end
        for _, id in ipairs(args.a or {}) do reg[tostring(id)] = true end
    end
end)

Events.OnGameStart.Add(function()
    if isClient() then sendClientCommand(getPlayer(), "RealCoolers", "hello", {}) end
end)

local function stateName(c)
    if c >= 90 then return getText("IGUI_RC_Frozen") end
    if c >= 50 then return getText("IGUI_RC_Icy") end
    if c >= 20 then return getText("IGUI_RC_Cool") end
    if c > 0 then return getText("IGUI_RC_AlmostWarm") end
    return getText("IGUI_RC_Warm")
end

local function info(context, text)
    local o = context:addOption(text, nil, nil)
    o.notAvailable = true
    return o
end

local function packTexture()
    return getTexture("Item_Coldpack") or getTexture("media/textures/Item_Coldpack.png")
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    local item = items and items[1]
    if item and not instanceof(item, "InventoryItem") then item = item.items and item.items[1] end
    if not item then return end

    if RC.isPack(item) then
        local c = RC.getCharge(item)
        local o = info(context, getText("IGUI_RC_PackInfo", math.floor(c + 0.5), stateName(c)))
        o.iconTexture = packTexture()
        return
    end

    if RC.isCooler(item) then
        local st = RC.coolerCache[item:getID()]
        local text
        if st and st.m == "freezing" then
            text = getText("IGUI_RC_CoolerFreezing", st.e, st.h)
        elseif st and st.m == "cooling" and st.p == 1 then
            text = getText("IGUI_RC_CoolerAdapter")
        elseif st and st.m == "cooling" then
            text = getText("IGUI_RC_CoolerCooling", st.e, st.h)
        elseif st then
            text = getText("IGUI_RC_CoolerOff", st.e, RC.opt("PacksToCool", 2.0))
        else
            text = getText("IGUI_RC_CoolerUnknown")
        end
        info(context, text).iconTexture = packTexture()

        local inv = player:getInventory()
        if RC.hasAdapter(item) then
            info(context, getText("IGUI_RC_HasAdapter"))
            if inv:contains(item, true) then
                context:addOption(getText("ContextMenu_RC_RemoveAdapter"), player, function(p)
                    ISInventoryPaneContextMenu.transferIfNeeded(p, item)
                    ISTimedActionQueue.add(RCAdapterAction:new(p, item, false))
                end)
            end
        elseif inv:contains(item, true) and inv:getFirstTypeRecurse(RC.ADAPTER) then
            context:addOption(getText("ContextMenu_RC_InstallAdapter"), player, function(p)
                ISInventoryPaneContextMenu.transferIfNeeded(p, item)
                local adapter = p:getInventory():getFirstTypeRecurse(RC.ADAPTER)
                if adapter then ISInventoryPaneContextMenu.transferIfNeeded(p, adapter) end
                ISTimedActionQueue.add(RCAdapterAction:new(p, item, true))
            end)
        end
    end
end)
