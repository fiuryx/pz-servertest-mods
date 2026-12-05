-- Real Coolers: server side.
--  * Every 10 in-game minutes the cold packs near each player (their inventory, the floor and the
--    containers around them, nearby vehicles) are brought up to date: freezing, chilling or thawing.
--    Packs inside coolers are done by the cooler (RealCoolers_Logic.lua), every minute.
--  * Every minute the new charges and coolers' state go to the clients.
require "RealCoolers_Logic"
local RC = RealCoolers
local RADIUS = 12

local function eachItem(container, fn, depth)
    if not container or depth > 3 then return end
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        fn(it)
        if instanceof(it, "InventoryContainer") and not RC.isCooler(it) then
            eachItem(it:getItemContainer(), fn, depth + 1)
        end
    end
end

local function visit(pack, now, seen)
    local id = pack:getID()
    if seen[id] then return end
    seen[id] = true
    local loc = RC.locationOf(pack)
    if loc ~= "cooler" then RC.updatePack(pack, loc, now) end
end

local function scanAround(player, now, seen)
    local fn = function(it) if RC.isPack(it) then visit(it, now, seen) end end
    eachItem(player:getInventory(), fn, 0)
    local cell = getCell()
    local px, py, pz = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    for x = px - RADIUS, px + RADIUS do
        for y = py - RADIUS, py + RADIUS do
            local sq = cell:getGridSquare(x, y, pz)
            if sq then
                local objs = sq:getObjects()
                for i = 0, objs:size() - 1 do
                    local o = objs:get(i)
                    local n = o:getContainerCount()
                    for k = 0, n - 1 do eachItem(o:getContainerByIndex(k), fn, 1) end
                end
                local wobjs = sq:getWorldObjects()
                for i = 0, wobjs:size() - 1 do
                    local it = wobjs:get(i):getItem()
                    if it then
                        fn(it)
                        if instanceof(it, "InventoryContainer") and not RC.isCooler(it) then
                            eachItem(it:getItemContainer(), fn, 1)
                        end
                    end
                end
            end
        end
    end
    local vehicle = player:getVehicle()
    if vehicle then
        for i = 0, vehicle:getPartCount() - 1 do
            local c = vehicle:getPartByIndex(i):getItemContainer()
            if c then eachItem(c, fn, 1) end
        end
    end
end

local function onTenMinutes()
    local now = RC.now()
    local seen = {}
    local list = {}
    if isServer() then
        local players = getOnlinePlayers()
        for i = 0, (players and players:size() or 0) - 1 do table.insert(list, players:get(i)) end
    else
        for i = 0, 3 do
            local p = getSpecificPlayer(i)
            if p then table.insert(list, p) end
        end
    end
    for _, p in ipairs(list) do
        local ok, err = pcall(scanAround, p, now, seen)
        if not ok then print("[RealCoolers] scan error: " .. tostring(err)) end
    end
end
Events.EveryTenMinutes.Add(onTenMinutes)

local function flush()
    if RC.pendingCount <= 0 then return end
    local packs, coolers = {}, {}
    for id, c in pairs(RC.pending) do table.insert(packs, { i = id, c = c }) end
    for id, st in pairs(RC.pendingCoolers) do
        table.insert(coolers, { i = id, m = st.m, e = st.e, h = st.h, p = st.p })
    end
    RC.pending, RC.pendingCoolers, RC.pendingCount = {}, {}, 0
    if isServer() then
        sendServerCommand("RealCoolers", "state", { p = packs, c = coolers })
    else
        -- singleplayer: the client cache is the same table
        for _, e in ipairs(coolers) do RC.coolerCache[e.i] = e end
    end
end
Events.EveryOneMinute.Add(flush)

-- adapter registry changes (installed / removed) go to everyone at once
function RC.sendAdapters(player)
    if not isServer() then return end
    local list = {}
    for id, v in pairs(RC.adapters()) do if v then table.insert(list, id) end end
    if player then
        sendServerCommand(player, "RealCoolers", "adapters", { a = list })
    else
        sendServerCommand("RealCoolers", "adapters", { a = list })
    end
end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module == "RealCoolers" and command == "hello" then RC.sendAdapters(player) end
end)
