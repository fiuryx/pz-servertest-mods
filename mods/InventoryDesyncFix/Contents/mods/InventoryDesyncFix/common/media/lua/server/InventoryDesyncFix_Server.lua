-- Inventory Desync Fix (B42 multiplayer) - server
-- Compares the snapshot a client sends with the server's own copy and corrects the client:
-- 1) tells it which items it shows but the server does not have there (it removes them locally);
-- 2) once it answers "ready", sends it the items it is missing with the game's own item packets.
-- Nothing on the server is ever changed.
if not isServer() then return end
require "InventoryDesyncFix_Shared"
local IDF = InventoryDesyncFix
local pending = {}

local function log(text)
    print("[InventoryDesyncFix] " .. text)
    if type(writeLog) == "function" then pcall(writeLog, "item", "[InventoryDesyncFix] " .. text) end
end

local function describe(item)
    if not item then return "?" end
    return item:getFullType() .. "#" .. tostring(item:getID())
end

local function onCheck(player, args)
    local cIds, cPar = args.ids or {}, args.parents or {}
    local clientParent = {}
    for k = 1, #cIds do clientParent[cIds[k]] = cPar[k] or 0 end
    local sIds, sPar, objs, conts = {}, {}, {}, {}
    IDF.snapshot(player:getInventory(), sIds, sPar, objs, conts, 0, 0)
    local serverParent = {}
    for k = 1, #sIds do serverParent[sIds[k]] = sPar[k] end

    -- items the client shows where the server has nothing (or has them in another bag)
    local ghosts, ghostText = {}, {}
    for k = 1, #cIds do
        local id = cIds[k]
        if serverParent[id] ~= clientParent[id] then
            ghosts[#ghosts + 1] = id
            ghostText[#ghostText + 1] = (objs[id] and describe(objs[id]) or ("#" .. tostring(id))) .. "@" .. tostring(clientParent[id])
        end
    end
    -- items the server has that the client lacks there; skip those whose bag is itself missing
    local missingSet, missing = {}, {}
    for k = 1, #sIds do
        local id = sIds[k]
        if clientParent[id] ~= serverParent[id] then missingSet[id] = true end
    end
    for k = 1, #sIds do
        local id = sIds[k]
        if missingSet[id] then
            local p, top = serverParent[id], true
            local guard = 0
            while p and p ~= 0 and guard < 16 do
                if missingSet[p] then top = false; break end
                p = serverParent[p]; guard = guard + 1
            end
            if top then missing[#missing + 1] = id end
        end
    end
    -- floor around the player: ids the client shows that the server does not have on that square
    local floorGhosts, nFloor, floorText = {}, 0, {}
    if type(args.floor) == "table" then
        local cell = getCell()
        for _, row in ipairs(args.floor) do
            local sq = cell and cell:getGridSquare(row[1], row[2], row[3])
            if sq and math.abs(sq:getX() - player:getX()) <= IDF.RADIUS + 1 and math.abs(sq:getY() - player:getY()) <= IDF.RADIUS + 1 then
                local have = {}
                local wobs = sq:getWorldObjects()
                for i = 0, wobs:size() - 1 do
                    local it = wobs:get(i):getItem()
                    if it then have[it:getID()] = true end
                end
                local out = { row[1], row[2], row[3] }
                for k = 4, #row do
                    if not have[row[k]] then out[#out + 1] = row[k]; nFloor = nFloor + 1; floorText[#floorText + 1] = "#" .. tostring(row[k]) end
                end
                if #out > 3 then floorGhosts[#floorGhosts + 1] = out end
            end
        end
    end

    -- Safety: if most of the client's copy looks wrong, something else is going on (e.g. it is still
    -- loading); only log it and change nothing.
    local suspicious = (#ghosts > 10 and #ghosts * 2 > #cIds) or (#missing > 10 and #missing * 2 > #sIds)
    local nClientFloor = 0
    if type(args.floor) == "table" then for _, row in ipairs(args.floor) do nClientFloor = nClientFloor + #row - 3 end end
    if nFloor > 5 and nFloor * 2 > nClientFloor then floorGhosts = {}; floorText[#floorText + 1] = "(floor skipped)" end
    if suspicious then
        log(string.format("%s: %d client-only / %d missing out of %d / %d items - looks like loading, nothing changed",
            player:getUsername(), #ghosts, #missing, #cIds, #sIds))
        ghosts, missing, ghostText = {}, {}, {}
    end

    pending[player:getUsername()] = { token = args.token, missing = missing, objs = objs, conts = conts }
    sendServerCommand(player, IDF.MODULE, "ghosts", { token = args.token, items = ghosts, floor = floorGhosts, missing = #missing })

    if #ghosts > 0 or #missing > 0 or nFloor > 0 then
        local mt = {}
        for _, id in ipairs(missing) do mt[#mt + 1] = describe(objs[id]) .. "@" .. tostring(serverParent[id]) end
        log(string.format("%s (%s, recent: %s): client-only %d [%s] | missing on client %d [%s] | floor ghosts %d [%s]",
            player:getUsername(), tostring(args.reason), tostring(args.recent),
            #ghosts, table.concat(ghostText, " "), #missing, table.concat(mt, " "), nFloor, table.concat(floorText, " ")))
    end
end

local function onReady(player, args)
    local p = pending[player:getUsername()]
    pending[player:getUsername()] = nil
    if not p or p.token ~= args.token then return end
    for _, id in ipairs(p.missing) do
        local item, cont = p.objs[id], p.conts[id]
        if item and cont and cont:contains(item) then
            sendAddItemToContainer(cont, item)
        end
    end
end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= IDF.MODULE or player == nil or type(args) ~= "table" then return end
    local fn = (command == "check" and onCheck) or (command == "ready" and onReady) or nil
    if fn then
        local ok, err = pcall(fn, player, args)
        if not ok then print("[InventoryDesyncFix] " .. command .. " failed: " .. tostring(err)) end
    end
end)
