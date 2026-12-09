-- Print Media Map Reveal (client): a note over your head when a place is marked, and ask the
-- server to mark the places of fliers you read before this mod was installed.
require "PrintMediaMapReveal_Shared"
local PMMR = PrintMediaMapReveal

function PMMR.showNote(player, count)
    if not player then return end
    local text = (count and count > 1) and getText("IGUI_PMMR_RevealedMany", count) or getText("IGUI_PMMR_Revealed")
    local ok = pcall(function() HaloTextHelper.addGoodText(player, text) end)
    if not ok then player:setHaloNote(text, 120, 220, 120, 300) end
end

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= "PrintMediaMapReveal" or command ~= "revealed" then return end
    PMMR.showNote(getPlayer(), args and args.count)
end)

Events.OnCreatePlayer.Add(function(playerNum, player)
    if isClient() and playerNum == 0 then
        sendClientCommand(player, "PrintMediaMapReveal", "sync", {})
    end
end)
