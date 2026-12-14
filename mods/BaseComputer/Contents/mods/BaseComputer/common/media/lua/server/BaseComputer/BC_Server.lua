-- Base Computer - multiplayer server: keeps every computer's settings and answers the clients.
-- After a change, every client is told which computer changed, so open windows reload it.
require "BaseComputer/BC_Shared"

if not isServer() then return end

local BC = BaseComputer

local function onClientCommand(module, command, player, args)
    if module ~= BC.MODULE or not player then return end
    if command == "cacheGet" then
        -- the remembered contents travel in several messages; the client puts them back together
        if type(args) ~= "table" or type(args.key) ~= "string" or not BC.parseKey(args.key) then return end
        if not BC.canUse(BC.record(args.key, false), args.key, player) then return end
        local ver = BC.cacheVersion(args.key)
        if tonumber(args.have) == ver then
            -- the client already has this version
            sendServerCommand(player, BC.MODULE, "cache", { key = args.key, same = true, ver = ver })
            return
        end
        local chunks = BC.cacheChunks(args.key)
        for i, chunk in ipairs(chunks) do
            sendServerCommand(player, BC.MODULE, "cache", { key = args.key, part = i, parts = #chunks, data = chunk, ver = ver })
        end
        return
    end
    local ok, res = pcall(BC.handle, player, command, args)
    if not ok then
        BC.log("command failed:", command, tostring(res))
        return
    end
    if not res then return end
    if command == "zones" then
        sendServerCommand(player, BC.MODULE, "zones", res)
        return
    end
    if res.cacheVer then
        sendServerCommand(player, BC.MODULE, "cacheVer", res)
        return
    end
    sendServerCommand(player, BC.MODULE, "state", res)
    if command ~= "get" then
        sendServerCommand(BC.MODULE, "changed", { key = res.key, by = player:getUsername() })
    end
end

Events.OnClientCommand.Add(onClientCommand)
