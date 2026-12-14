-- Base Computer - multiplayer server: keeps every computer's settings and answers the clients.
-- After a change, every client is told which computer changed, so open windows reload it.
require "BaseComputer/BC_Shared"

if not isServer() then return end

local BC = BaseComputer

local function onClientCommand(module, command, player, args)
    if module ~= BC.MODULE or not player then return end
    local ok, res = pcall(BC.handle, player, command, args)
    if not ok then
        BC.log("command failed:", command, tostring(res))
        return
    end
    if not res then return end
    sendServerCommand(player, BC.MODULE, "state", res)
    if command ~= "get" then
        sendServerCommand(BC.MODULE, "changed", { key = res.key, by = player:getUsername() })
    end
end

Events.OnClientCommand.Add(onClientCommand)
