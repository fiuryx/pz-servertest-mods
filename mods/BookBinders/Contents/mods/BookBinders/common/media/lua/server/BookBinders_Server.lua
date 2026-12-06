-- Book Binders: the server sets a binder's colour, so it is saved, and sends it to everyone.
-- (syncItemFields from a client only changes the colour fields; the game saves the item's Color object,
-- so the colour was lost when the server restarted.)
require "BookBinders_Accept"

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= "BookBinders" or command ~= "setColor" or not args then return end
    local id, r, g, b = tonumber(args.id), tonumber(args.r), tonumber(args.g), tonumber(args.b)
    if not id or not r or not g or not b then return end
    local item = BookBinders.findItemNear(player, id)
    if not item or item:getFullType() ~= BookBinders.TYPE then
        print("[BookBinders] setColor: binder " .. tostring(id) .. " not found near " .. tostring(player:getUsername()))
        return
    end
    BookBinders.applyColor(item, math.max(0, math.min(1, r)), math.max(0, math.min(1, g)), math.max(0, math.min(1, b)))
    item:syncItemFields()
end)
