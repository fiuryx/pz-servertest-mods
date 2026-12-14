-- Base Computer - client: talks to the server, adds "Use computer" to the right-click menu and runs the
-- short timed action that switches the computer on and opens its window.
require "BaseComputer/BC_Shared"
require "TimedActions/ISBaseTimedAction"
require "TimedActions/ISTimedActionQueue"

local BC = BaseComputer
BC.states = BC.states or {}       -- key -> last reply from the server

---------------------------------------------------------------------------------------------------
-- Network (single-player runs the same commands locally)
---------------------------------------------------------------------------------------------------
local function onState(res)
    if type(res) ~= "table" or not res.key then return end
    BC.states[res.key] = res
    if BC.Window and BC.Window.onState then BC.Window.onState(res) end
end

---------------------------------------------------------------------------------------------------
-- Zones of the computers this player may use (for crafting from the base)
---------------------------------------------------------------------------------------------------
BC.zones = BC.zones or {}          -- { { key, boxes, profile }, ... }
-- Asked for only when crafting needs them (not at game start, not in the background), and again when a
-- computer changed or after a while.
local zonesFresh, zonesPending = false, false
local zonesAt = 0
BC.ZONES_MS = 300000

function BC.onZones(res)
    zonesPending = false
    zonesFresh = true
    zonesAt = getTimestampMs()
    BC.zones = (type(res) == "table" and res.zones) or {}
    if BC.Craft and BC.Craft.onZones then BC.Craft.onZones() end
end

function BC.requestZones(player)
    player = player or getPlayer()
    if not player or zonesPending then return end
    zonesPending = true
    if isClient() then
        sendClientCommand(player, BC.MODULE, "zones", {})
    else
        local ok, res = pcall(BC.handle, player, "zones", {})
        if ok then BC.onZones(res) else zonesPending = false end
    end
end

-- The boxes a computer covers, as the scan worked them out; sent only when they change.
local lastZone = {}
function BC.setZone(player, key, profile, boxes)
    local parts = {}
    for _, b in ipairs(boxes or {}) do
        parts[#parts + 1] = table.concat({ b.x1, b.y1, b.x2, b.y2, b.z1, b.z2 }, ",")
    end
    local sig = table.concat(parts, ";")
    local found = false
    for _, z in ipairs(BC.zones) do
        if z.key == key then
            z.boxes, z.profile, found = boxes, profile, true
        end
    end
    if not found and boxes and #boxes > 0 then BC.zones[#BC.zones + 1] = { key = key, boxes = boxes, profile = profile } end
    if lastZone[key] == sig then return end
    lastZone[key] = sig
    BC.send(player, "setZone", { key = key, boxes = boxes or {} })
    if BC.Craft and BC.Craft.onZones then BC.Craft.onZones() end
end

-- The zones known so far; asks the server for them when they are missing or old.
function BC.getZones(player)
    if not zonesFresh or getTimestampMs() - zonesAt > BC.ZONES_MS then BC.requestZones(player) end
    return BC.zones
end

function BC.zonesChanged() zonesFresh = false end

function BC.send(player, command, args)
    if isClient() then
        sendClientCommand(player, BC.MODULE, command, args)
    else
        local ok, res = pcall(BC.handle, player, command, args)
        if ok then
            if res and res.key then onState(res) end
        else
            BC.log("command failed:", command, tostring(res))
        end
    end
end

-- Remembered contents of a computer's base, rebuilt from the server's pieces.
BC.caches = BC.caches or {}       -- key -> { [containerKey] = snapshot }
BC.cacheVers = BC.cacheVers or {} -- key -> version of the copy we have (multiplayer)
local incoming = {}

local function cacheReady(key)
    if BC.Window and BC.Window.onCache then BC.Window.onCache(key) end
end

function BC.requestCache(player, key)
    if isClient() then
        incoming[key] = nil
        sendClientCommand(player, BC.MODULE, "cacheGet", { key = key, have = BC.caches[key] and BC.cacheVers[key] or nil })
    else
        local all = {}
        for ckey, snap in pairs(BC.cacheOf(key, false) or {}) do all[ckey] = snap end
        BC.caches[key] = all
        cacheReady(key)
    end
end

function BC.sendCache(player, key, put, drop)
    local cache = BC.caches[key] or {}
    BC.caches[key] = cache
    for _, ckey in ipairs(drop) do cache[ckey] = nil end
    for ckey, snap in pairs(put) do cache[ckey] = snap end
    if not isClient() then
        BC.cachePut(key, put, drop)
        return
    end
    -- in pieces, like the server's answer
    local piece, n = {}, 0
    for ckey, snap in pairs(put) do
        piece[ckey] = snap
        n = n + 1
        if n >= BC.CACHE_CHUNK then
            sendClientCommand(player, BC.MODULE, "cachePut", { key = key, put = piece })
            piece, n = {}, 0
        end
    end
    if n > 0 or #drop > 0 then
        sendClientCommand(player, BC.MODULE, "cachePut", { key = key, put = piece, drop = drop })
    end
end

local function onServerCommand(module, command, args)
    if module ~= BC.MODULE then return end
    if command == "cacheVer" then
        -- our own change was saved: our copy is the new version if it was the previous one
        if type(args) == "table" and args.key then
            if BC.cacheVers[args.key] == args.prev then BC.cacheVers[args.key] = args.ver else BC.cacheVers[args.key] = nil end
        end
        return
    end
    if command == "cache" then
        if type(args) ~= "table" or not args.key then return end
        if args.same then
            cacheReady(args.key)
            return
        end
        local inc = incoming[args.key]
        if not inc or args.part == 1 then
            inc = { data = {}, got = 0 }
            incoming[args.key] = inc
        end
        for ckey, snap in pairs(args.data or {}) do inc.data[ckey] = snap end
        inc.got = inc.got + 1
        if inc.got >= (args.parts or 1) then
            BC.caches[args.key] = inc.data
            BC.cacheVers[args.key] = args.ver
            incoming[args.key] = nil
            cacheReady(args.key)
        end
        return
    end
    if command == "zones" then
        BC.onZones(args)
        return
    end
    if command == "state" then
        onState(args)
    elseif command == "changed" and type(args) == "table" and args.key then
        BC.zonesChanged()
        -- someone else changed a computer: reload it if our window shows it
        local me = getPlayer()
        if BC.Window and BC.Window.isShowing and BC.Window.isShowing(args.key)
            and me and args.by ~= me:getUsername() then
            BC.send(me, "get", { key = args.key })
        end
    end
end
Events.OnServerCommand.Add(onServerCommand)

---------------------------------------------------------------------------------------------------
-- Finding the computer under the mouse
---------------------------------------------------------------------------------------------------
function BC.findComputer(worldobjects)
    for _, obj in ipairs(worldobjects or {}) do
        if BC.isComputer(obj) then return obj end
        local sq = obj and obj.getSquare and obj:getSquare()
        if sq then
            local objects = sq:getObjects()
            for i = 0, objects:size() - 1 do
                local o = objects:get(i)
                if BC.isComputer(o) then return o end
            end
        end
    end
    return nil
end

-- The computer object at a key, if that square is loaded and still has one.
function BC.computerAt(key)
    local x, y, z = BC.parseKey(key)
    if not x then return nil end
    local sq = getCell():getGridSquare(x, y, z)
    if not sq then return nil end
    local objects = sq:getObjects()
    for i = 0, objects:size() - 1 do
        local o = objects:get(i)
        if BC.isComputer(o) then return o end
    end
    return nil
end

function BC.needsPower()
    return BC.sandbox("NeedPower", true) ~= false
end

function BC.isPowered(computer)
    if not BC.needsPower() then return true end
    return computer ~= nil and BC.hasPower(computer:getSquare())
end

---------------------------------------------------------------------------------------------------
-- Timed action: sit at the keyboard for a moment, then the window opens
---------------------------------------------------------------------------------------------------
BC_UseComputerAction = ISBaseTimedAction:derive("BC_UseComputerAction")

function BC_UseComputerAction:isValid()
    return self.computer ~= nil and self.computer:getSquare() ~= nil
end

function BC_UseComputerAction:waitToStart()
    self.character:faceThisObject(self.computer)
    return self.character:shouldBeTurning()
end

function BC_UseComputerAction:update()
    self.character:faceThisObject(self.computer)
end

function BC_UseComputerAction:start()
    self:setActionAnim("Loot")
    self.character:SetVariable("LootPosition", "Mid")
end

function BC_UseComputerAction:stop()
    ISBaseTimedAction.stop(self)
end

function BC_UseComputerAction:perform()
    ISBaseTimedAction.perform(self)
    if not BC.isPowered(self.computer) then
        HaloTextHelper.addBadText(self.character, getText("UI_BC_NoPower"))
        return
    end
    if BC.Window then BC.Window.open(self.character, self.computer) end
end

function BC_UseComputerAction:new(character, computer)
    local o = ISBaseTimedAction.new(self, character)
    o.computer = computer
    o.maxTime = 40
    o.stopOnWalk = true
    o.stopOnRun = true
    return o
end

function BC.useComputer(player, computer)
    if not BC.isPowered(computer) then
        HaloTextHelper.addBadText(player, getText("UI_BC_NoPower"))
        return
    end
    if luautils.walkAdj(player, computer:getSquare(), false) then
        ISTimedActionQueue.add(BC_UseComputerAction:new(player, computer))
    end
end

---------------------------------------------------------------------------------------------------
-- Right-click menu
---------------------------------------------------------------------------------------------------
local function onFillWorldObjectContextMenu(playerNum, context, worldobjects, test)
    local computer = BC.findComputer(worldobjects)
    if not computer then return end
    if test then return true end
    local player = getSpecificPlayer(playerNum)
    local option = context:addOption(getText("UI_BC_UseComputer"), player, BC.useComputer, computer)
    local tex = getTexture("media/textures/BaseComputer/menu_icon.png")
    if tex then option.iconTexture = tex end
    if not BC.isPowered(computer) then
        option.notAvailable = true
        local tip = ISWorldObjectContextMenu.addToolTip()
        tip.description = getText("UI_BC_NoPowerTip")
        option.toolTip = tip
    end
end
Events.OnFillWorldObjectContextMenu.Add(onFillWorldObjectContextMenu)
