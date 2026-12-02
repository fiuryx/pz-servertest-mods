-- Wrecker Crane (B42) - Lua only, no Java
-- Tow trucks such as KI5's M62 Wrecker, '76 Chevy C30/K30 Wrecker and '93 Ford F450 Wrecker have a "hook"
-- attachment at the end of their boom. Every vehicle with that attachment gets the crane. With this mod:
--   * Hook with the crane: a car, wreck or burnt car whose front or rear is near the hook (a little more
--     margin than a normal trailer hitch) is hooked to the boom and towed, using the game's own towing.
--   * Put upright: a flipped vehicle near the truck is hooked for a moment, which puts it back on its
--     wheels (the game sets a vehicle upright when it is hitched), and then released.
--   * Release: unhooks what the crane is towing.
-- Everything goes through the game's own "vehicle" server commands (attachTrailer / detachTrailer), so it
-- works in multiplayer with nothing on the server side.

M62WreckerCrane = M62WreckerCrane or {}
local C = M62WreckerCrane

local function sandbox(name, default)
    local sv = SandboxVars and SandboxVars.M62WreckerCrane
    local v = sv and sv[name]
    if type(v) ~= "number" then return default end
    return v
end

function C.isCrane(vehicle)
    if not vehicle then return false end
    local ok, has = pcall(function() return vehicle:getScript():getAttachmentById("hook") ~= nil end)
    return ok and has
end

local function isTrailer(vehicle)
    local n = vehicle:getScriptName() or ""
    return string.find(string.lower(n), "trailer") ~= nil
end

local function attachPos(vehicle, name)
    local ok, script = pcall(function() return vehicle:getScript() end)
    if not ok or not script or not script:getAttachmentById(name) then return nil end
    local ok2, pos = pcall(function() return vehicle:getAttachmentWorldPos(name, Vector3f.new()) end)
    if ok2 then return pos end
    return nil
end

local function dist2d(a, b)
    local dx, dy = a:x() - b:x(), a:y() - b:y()
    return math.sqrt(dx * dx + dy * dy)
end

function C.isUpsideDown(vehicle)
    local ok, r = pcall(function()
        local top = vehicle:getWorldPos(0, 1, 0, Vector3f.new())
        local center = vehicle:getWorldPos(0, 0, 0, Vector3f.new())
        return top:z() < center:z() + 0.3
    end)
    return ok and r
end

local function nearbyVehicles(crane, radius)
    local out = {}
    local sq = crane:getSquare()
    if not sq then return out end
    local cell = getCell()
    for y = sq:getY() - radius, sq:getY() + radius do
        for x = sq:getX() - radius, sq:getX() + radius do
            local s = cell:getGridSquare(x, y, sq:getZ())
            if s then
                local list = s:getMovingObjects()
                for i = 0, list:size() - 1 do
                    local o = list:get(i)
                    if instanceof(o, "BaseVehicle") and o ~= crane then out[o] = true end
                end
            end
        end
    end
    return out
end

local function free(v)
    return not v:getVehicleTowing() and not v:getVehicleTowedBy()
end

-- closest vehicle with its front or rear near the hook: vehicle, its attachment, distance
function C.findHookable(crane)
    local hook = attachPos(crane, "hook")
    if not hook then return nil end
    local best, bestAtt, bestDist
    local range = sandbox("HookRange", 2.0)
    for v in pairs(nearbyVehicles(crane, 8)) do
        if free(v) and not isTrailer(v) and not C.isUpsideDown(v) then
            for _, att in ipairs({ "trailerfront", "trailer" }) do
                local p = attachPos(v, att)
                if p then
                    local d = dist2d(hook, p)
                    if d <= range and (not bestDist or d < bestDist) then best, bestAtt, bestDist = v, att, d end
                end
            end
        end
    end
    return best, bestAtt, bestDist
end

-- closest flipped vehicle near the truck
function C.findFlipped(crane)
    local hook = attachPos(crane, "hook") or crane:getWorldPos(0, 0, 0, Vector3f.new())
    local best, bestAtt, bestDist
    local range = sandbox("FlipRange", 6)
    for v in pairs(nearbyVehicles(crane, range + 4)) do
        if free(v) and C.isUpsideDown(v) then
            for _, att in ipairs({ "trailerfront", "trailer" }) do
                local p = attachPos(v, att)
                if p then
                    local d = dist2d(hook, p)
                    if d <= range and (not bestDist or d < bestDist) then best, bestAtt, bestDist = v, att, d end
                end
            end
        end
    end
    return best, bestAtt, bestDist
end

----------------------------------------------------------------------------------------------------
-- timed action: working the crane at the hook (client side; the hitch itself is the game's command)
----------------------------------------------------------------------------------------------------
require "TimedActions/ISBaseTimedAction"
M62CraneAction = ISBaseTimedAction:derive("M62CraneAction")

function M62CraneAction:isValid()
    if not self.crane or not self.target then return false end
    if self.mode == "release" then return self.crane:getVehicleTowing() ~= nil end
    return free(self.crane) and free(self.target)
end

function M62CraneAction:waitToStart()
    local p = attachPos(self.crane, "hook")
    if p then self.character:faceLocationF(p:x(), p:y()) end
    return self.character:shouldBeTurning()
end

function M62CraneAction:update()
    self.character:setMetabolicTarget(Metabolics.HeavyDomestic)
end

function M62CraneAction:start()
    self:setActionAnim("Loot")
    self:setAnimVariable("LootPosition", "Mid")
    self.sound = self.character:getEmitter():playSound("setTowChain")
end

function M62CraneAction:stopSound()
    if self.sound and self.character:getEmitter():isPlaying(self.sound) then
        self.character:stopOrTriggerSound(self.sound)
    end
end

function M62CraneAction:stop()
    self:stopSound()
    ISBaseTimedAction.stop(self)
end

function M62CraneAction:perform()
    self:stopSound()
    local player = self.character
    if self.mode == "release" then
        sendClientCommand(player, "vehicle", "detachTrailer", { vehicle = self.crane:getId() })
    else
        sendClientCommand(player, "vehicle", "attachTrailer", { vehicleA = self.crane:getId(), vehicleB = self.target:getId(),
            attachmentA = "hook", attachmentB = self.attachment })
        if self.mode == "flip" then
            -- the hitch puts it back on its wheels; release it a moment later
            ISTimedActionQueue.addAfter(self, M62CraneRelease:new(player, self.crane))
        end
    end
    ISBaseTimedAction.perform(self)
end

function M62CraneAction:new(character, crane, target, attachment, mode)
    local o = ISBaseTimedAction.new(self, character)
    o.crane, o.target, o.attachment, o.mode = crane, target, attachment, mode
    local secs = sandbox("HookTime", 8)
    if mode == "release" then secs = math.max(2, secs / 2) end
    o.maxTime = math.floor(secs * 50)
    if character:isTimedActionInstant() then o.maxTime = 1 end
    o.stopOnWalk, o.stopOnRun = true, true
    return o
end

-- short wait, then release the flipped vehicle that was just set upright
M62CraneRelease = ISBaseTimedAction:derive("M62CraneRelease")
function M62CraneRelease:isValid() return true end
function M62CraneRelease:update() end
function M62CraneRelease:start() end
function M62CraneRelease:stop() ISBaseTimedAction.stop(self) end
function M62CraneRelease:perform()
    if self.crane and self.crane:getVehicleTowing() then
        sendClientCommand(self.character, "vehicle", "detachTrailer", { vehicle = self.crane:getId() })
    end
    ISBaseTimedAction.perform(self)
end
function M62CraneRelease:new(character, crane)
    local o = ISBaseTimedAction.new(self, character)
    o.crane = crane
    o.maxTime = 100
    o.stopOnWalk, o.stopOnRun = false, false
    return o
end

----------------------------------------------------------------------------------------------------
-- menu
----------------------------------------------------------------------------------------------------
function C.run(playerObj, crane, target, attachment, mode)
    if not playerObj:getVehicle() then
        local p = attachPos(crane, "hook")
        if p then ISTimedActionQueue.add(ISPathFindAction:pathToLocationF(playerObj, p:x(), p:y(), p:z())) end
    end
    ISTimedActionQueue.add(M62CraneAction:new(playerObj, crane, target, attachment, mode))
end

local function vname(v)
    return ISVehicleMenu.getVehicleDisplayName and ISVehicleMenu.getVehicleDisplayName(v) or v:getScriptName()
end

function C.addSlices(playerObj, menu, crane)
    local towing = crane:getVehicleTowing()
    if towing then
        if crane:getTowAttachmentSelf() == "hook" then
            menu:addSlice(getText("IGUI_M62Crane_Release", vname(towing)), getTexture("media/ui/ZoomOut.png"),
                C.run, playerObj, crane, towing, nil, "release")
        end
        return
    end
    if crane:getVehicleTowedBy() then return end
    local flipped, fatt = C.findFlipped(crane)
    if flipped then
        menu:addSlice(getText("IGUI_M62Crane_Flip", vname(flipped)), getTexture("media/ui/ZoomIn.png"),
            C.run, playerObj, crane, flipped, fatt, "flip")
    end
    local v, att = C.findHookable(crane)
    if v then
        menu:addSlice(getText("IGUI_M62Crane_Hook", vname(v)), getTexture("media/ui/ZoomIn.png"),
            C.run, playerObj, crane, v, att, "hook")
    end
end

local function install()
    if C.installed or not ISVehicleMenu or not ISVehicleMenu.showRadialMenu then return end
    C.installed = true
    local orig = ISVehicleMenu.showRadialMenu
    ISVehicleMenu.showRadialMenu = function(playerObj, ...)
        local r = orig(playerObj, ...)
        local ok, err = pcall(function()
            local crane = playerObj:getVehicle()
            if not crane then crane = ISVehicleMenu.getVehicleToInteractWith(playerObj) end
            if not C.isCrane(crane) then return end
            if playerObj:getVehicle() and not crane:isDriver(playerObj) then return end
            local menu = getPlayerRadialMenu(playerObj:getPlayerNum())
            if menu then C.addSlices(playerObj, menu, crane) end
        end)
        if not ok then print("[M62WreckerCrane] " .. tostring(err)) end
        return r
    end
end

Events.OnGameStart.Add(install)
