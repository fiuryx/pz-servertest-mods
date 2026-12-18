-- Rechargeable Batteries: wear and exact charge of the batteries in a charger, sent by the server every
-- time it charges them (see server/RechargeableBatteries_Charging.lua).
require "RechargeableBatteries"

local function findCharger(args)
    local sq = getCell():getGridSquare(args.x, args.y, args.z)
    if not sq then return nil end
    local objs = sq:getWorldObjects()
    for i = 0, objs:size() - 1 do
        local item = objs:get(i):getItem()
        if item and item:getID() == args.charger then return item end
    end
    return nil
end

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= "RechargeableBatteries" or command ~= "chargerState" or type(args) ~= "table" then return end
    pcall(function()
        local charger = findCharger(args)
        local inv = charger and charger:getItemContainer()
        if not inv or type(args.b) ~= "table" then return end
        for _, st in pairs(args.b) do
            local b = inv:getItemWithID(st.id)
            if b then
                local md = b:getModData()
                if st.c ~= nil then md.rbCycles = st.c end
                if st.e ~= nil then md.rbExact = st.e end
            end
        end
    end)
end)
