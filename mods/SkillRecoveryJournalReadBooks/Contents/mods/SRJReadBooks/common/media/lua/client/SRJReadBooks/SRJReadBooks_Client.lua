-- Multiplayer: the server restored the reading progress; mirror it locally so the inventory
-- (game checks and Item Status CleanUI bars) shows it straight away.
require "SRJReadBooks/SRJReadBooks_Shared"
local B = SRJReadBooks

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= "SRJReadBooks" or command ~= "apply" or type(args) ~= "table" then return end
    local player = getSpecificPlayer(0)
    if not player or type(args.d) ~= "table" then return end
    local ok, err = pcall(B.applyState, player, args.d, tonumber(args.pct) or B.pct())
    if not ok then print("[SRJReadBooks] " .. tostring(err)) end
    if ISInventoryPage then ISInventoryPage.renderDirty = true end
end)
