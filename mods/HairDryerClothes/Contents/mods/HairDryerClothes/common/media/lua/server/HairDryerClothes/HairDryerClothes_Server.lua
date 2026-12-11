-- Hair Dryer Clothes Drying: in multiplayer the running hair dryer asks the server to make its noise, so zombies
-- around hear it (they are simulated on the server).
require "TimedActions/ISHairDryClothing"
local H = HairDryerClothes

local last = {}

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= "HairDryerClothes" or command ~= "noise" or not player then return end
    -- at most one noise every 2 seconds per player
    local now = getTimestampMs()
    local id = player:getOnlineID()
    if last[id] and now - last[id] < 2000 then return end
    last[id] = now
    local sq = player:getCurrentSquare()
    if sq then addSound(player, sq:getX(), sq:getY(), sq:getZ(), H.NOISE_RADIUS, H.NOISE_RADIUS) end
end)
