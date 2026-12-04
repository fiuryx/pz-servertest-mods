-- Defecation Fixes (B42) - soiled clothes mark on the server
-- The wash fix (client) sends "markSoiled" before washing clothes whose mark (modData DOriginalName)
-- was missing: the server's own wash (Defecation, setClothingWashed) reads it to give the clothes their
-- name back, and without it would fail.
if not isServer() then return end

local function findItem(character, id)
    local inv = character:getInventory()
    local item = inv:getItemById(id)
    if item then return item end
    local ok, r = pcall(function() return inv:getItemWithIDRecursiv(id) end)
    if ok and r then return r end
    return nil
end

Events.OnClientCommand.Add(function(module, command, character, args)
    if module ~= "DefecationFixes" or command ~= "markSoiled" or not character or not args then return end
    local item = args.id and findItem(character, args.id)
    if not item or type(args.name) ~= "string" or args.name == "" then return end
    local md = item:getModData()
    if md["DOriginalName"] == nil then md["DOriginalName"] = args.name end
end)
