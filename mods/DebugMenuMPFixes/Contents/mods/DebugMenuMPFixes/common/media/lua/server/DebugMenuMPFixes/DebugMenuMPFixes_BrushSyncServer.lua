-- Debug Menu - B42 MP Fixes: tile brush in multiplayer (server side)
-- Places a tile painted by an admin with the brush, the same way the brush does in
-- singleplayer, so it is saved and sent to every player.

if isClient() then return end

local function allowed(player)
    if not player then return false end
    local ok, role = pcall(function() return player:getRole() end)
    if ok and role and Capability and Capability.UseBrushToolManager then
        local ok2, has = pcall(function() return role:getCapabilities():contains(Capability.UseBrushToolManager) end)
        if ok2 and has then return true end
    end
    local ok3, lvl = pcall(function() return player:getAccessLevel() end)
    if ok3 and type(lvl) == "string" and lvl ~= "" and string.lower(lvl) ~= "none" then return true end
    return false
end

local function placeTile(player, args)
    local x, y, z, sprite = tonumber(args.x), tonumber(args.y), tonumber(args.z) or 0, args.sprite
    if not x or not y or type(sprite) ~= "string" or not getSprite(sprite) then return end
    local square = getCell():getGridSquare(x, y, z)
    if not square and z > 0 then square = getCell():createNewGridSquare(x, y, z, true) end
    if not square then return end
    local objs = square:getObjects()
    for i = 0, objs:size() - 1 do
        local spr = objs:get(i):getSprite()
        if spr and spr:getName() == sprite then return end
    end
    local props = ISMoveableSpriteProps.new(IsoObject.new(square, sprite):getSprite())
    props.rawWeight = 10
    props:placeMoveableInternal(player, square, instanceItem("Base.Plank"), sprite)
end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= "DebugMenuMPFixes" or command ~= "brushTile" or type(args) ~= "table" then return end
    if not allowed(player) then
        print("[DebugMenuMPFixes] brush refused for " .. tostring(player and player:getUsername()))
        return
    end
    local ok, err = pcall(placeTile, player, args)
    if not ok then print("[DebugMenuMPFixes] brush: " .. tostring(err)) end
end)
