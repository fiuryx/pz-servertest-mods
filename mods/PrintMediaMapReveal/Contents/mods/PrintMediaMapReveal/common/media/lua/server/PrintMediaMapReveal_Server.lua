-- Print Media Map Reveal (server): when a player joins, reveal the places of the fliers and
-- brochures that character had already read (once per character).
require "PrintMediaMapReveal_Shared"
local PMMR = PrintMediaMapReveal

local function revealRead(player)
    local n = 0
    for _, id in ipairs(PMMR.IDS) do
        local ok, read = pcall(function() return player:isPrintMediaRead(id) end)
        if ok and read and PMMR.reveal(player, id) then n = n + 1 end
    end
    return n
end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= "PrintMediaMapReveal" or command ~= "sync" or not player then return end
    local md = player:getModData()
    if md.PMMR_synced then return end
    md.PMMR_synced = true
    local n = revealRead(player)
    if n > 0 then
        print("[PrintMediaMapReveal] " .. tostring(player:getUsername()) .. ": " .. n .. " places from fliers already read")
        sendServerCommand(player, "PrintMediaMapReveal", "revealed", { count = n })
    end
end)
