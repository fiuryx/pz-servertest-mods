-- Debug Menu - B42 MP Fixes: tile brush in multiplayer
-- The tile brush (Debug Menu's tiles brush and the game's own Brush Tool) places tiles with
-- ISBrushToolTileCursor:create, which runs ISMoveableSpriteProps:placeMoveableInternal on the
-- client. That function only sends the change to other players when it runs on the server, so
-- on a dedicated server the new grass, gravel, floors or objects were only seen by the admin
-- who painted them and were gone after a restart.
-- In multiplayer each painted square is sent to the server, which places the tile and sends it
-- to everyone (see server/DebugMenuMPFixes/DebugMenuMPFixes_BrushSyncServer.lua).

if not isClient() then return end

local function install()
    if not ISBrushToolTileCursor or ISBrushToolTileCursor.mpSyncFixed then return end
    ISBrushToolTileCursor.mpSyncFixed = true
    local original = ISBrushToolTileCursor.create
    function ISBrushToolTileCursor:create(x, y, z, north, sprite, ...)
        sprite = sprite or self.spriteName
        if not isClient() or type(sprite) ~= "string" or x == nil or y == nil then
            return original(self, x, y, z, north, sprite, ...)
        end
        local player = self.character or getPlayer()
        sendClientCommand(player, "DebugMenuMPFixes", "brushTile", { x = x, y = y, z = z or 0, sprite = sprite })
    end
end

Events.OnGameStart.Add(install)
