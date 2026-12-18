-- After AutoCook has finished a dish, put it in the nearest free oven or microwave within the radius and turn it
-- on. The server watches the dish and turns the appliance off as soon as it is cooked (see ACR_Server).
require "AutoCookRange/ACR_Core"
require "TimedActions/ISBaseTimedAction"
local R = AutoCookRange

local function say(player, key)
    if HaloTextHelper and HaloTextHelper.addText then
        HaloTextHelper.addText(player, getText(key), "", HaloTextHelper.getColorWhite())
    else
        player:setHaloNote(getText(key), 255, 255, 255, 300)
    end
end

-- instant action queued after the transfer: asks the server to start the appliance
ACRStartCooking = ISBaseTimedAction:derive("ACRStartCooking")
function ACRStartCooking:isValid() return self.stove ~= nil and self.food ~= nil end
function ACRStartCooking:update() end
function ACRStartCooking:start() end
function ACRStartCooking:stop() ISBaseTimedAction.stop(self) end
function ACRStartCooking:perform()
    ISBaseTimedAction.perform(self)
    local c = self.food:getContainer()
    if c ~= self.inv then return end -- the transfer did not happen
    sendClientCommand(self.character, "AutoCookRange", "startCook",
        { x = self.stove:getX(), y = self.stove:getY(), z = self.stove:getZ(), id = self.food:getID() })
    say(self.character, self.stove:isMicrowave() and "IGUI_CSR_CookingMicrowave" or "IGUI_CSR_CookingOven")
end
function ACRStartCooking:new(character, stove, inv, food)
    local o = ISBaseTimedAction.new(self, character)
    o.stove, o.inv, o.food = stove, inv, food
    o.stopOnWalk, o.stopOnRun = false, false
    o.maxTime = 1
    return o
end

local function needsCooking(food)
    return food and instanceof(food, "Food") and food:isCookable() and not food:isCooked() and not food:isBurnt()
end

-- Dishes cooked in metal (pots, pans, saucepans, roasting pans, trays, tins) catch fire in a microwave.
-- The game marks them with the base:hasmetal tag; MetalValue and the container they turn back into
-- are checked too, for dishes from mods that lack the tag.
local METAL_WORDS = { "pot", "pan", "skillet", "wok", "tray", "tin", "kettle", "can" }
local function hasMetal(food)
    local ok, r = pcall(function()
        if food:getMetalValue() > 0 then return true end
        if ItemTag and ItemTag.HAS_METAL and food:hasTag(ItemTag.HAS_METAL) then return true end
        local tags = food:getTags()
        if tags then tags = ArrayList.new(tags) end -- a Java Set in 42.22: copy it to read by index
        if tags then
            for i = 0, tags:size() - 1 do
                if string.find(string.lower(tostring(tags:get(i))), "hasmetal", 1, true) then return true end
            end
        end
        local rep = food:getReplaceOnUse()
        if rep then
            rep = string.lower(tostring(rep))
            for _, w in ipairs(METAL_WORDS) do
                if string.find(rep, w, 1, true) then return true end
            end
        end
        return false
    end)
    -- if we can't tell, keep it out of the microwave
    return (not ok) or r == true
end

-- nearest free, powered oven (preferred) or microwave (only without metal) with room for the dish
function R.findAppliance(player, food)
    local best
    for _, c in ipairs(R.nearbyContainers(player, false)) do
        local obj = c.obj
        if instanceof(obj, "IsoStove") and not obj:Activated() and c.inv:isPowered() then
            local micro = obj:isMicrowave()
            if not (micro and hasMetal(food)) and c.inv:hasRoomFor(player, food) then
                local score = c.dist + (micro and 4 or 0)
                if not best or score < best.score then best = { obj = obj, inv = c.inv, score = score } end
            end
        end
    end
    return best
end

-- Kitchen timer: if there is one (Base.Timer) in the inventory or in a container within the radius, the
-- character takes it first and, once the oven is on, it counts down the same minutes as the oven, shown
-- in its name ("Kitchen Timer (12 min)"). When it reaches 0 it rings and says the dish is ready.
local TIMER_TYPE = "Base.Timer"
R.timers = R.timers or {} -- [item id] = { endAge, name, micro }

local function freeTimerIn(inv, recurse)
    local list = recurse and inv:getAllTypeRecurse(TIMER_TYPE) or inv:getAllType(TIMER_TYPE)
    for i = 0, list:size() - 1 do
        local t = list:get(i)
        if not R.timers[t:getID()] then return t end
    end
    return nil
end

local function fetchTimer(player)
    if not R.enabled("KitchenTimer") then return end
    if freeTimerIn(player:getInventory(), true) then return end
    for _, c in ipairs(R.nearbyContainers(player, true)) do
        local t = freeTimerIn(c.inv)
        if t then
            R.walkTo(player, t:getContainer())
            ISTimedActionQueue.add(ISInventoryTransferAction:new(player, t, t:getContainer(), player:getInventory()))
            return
        end
    end
end

local function findItem(player, id)
    local inv = player:getInventory()
    local ok, it = pcall(function() return inv:getItemWithIDRecursiv(id) end)
    if ok and it then return it end
    return nil
end

function R.startTimer(player, minutes, micro, key)
    if not player or not minutes or not R.enabled("KitchenTimer") then return end
    local t = freeTimerIn(player:getInventory(), true)
    if not t then return end
    R.timers[t:getID()] = {
        endAge = getGameTime():getWorldAgeHours() + minutes / 60,
        name = t:getName(), micro = micro, key = key,
    }
    R.updateTimers()
end

-- rings with the sound of the oven or the microwave it is timing (only heard by you)
local function ring(player, data)
    say(player, data.micro and "IGUI_CSR_TimerDoneMicrowave" or "IGUI_CSR_TimerDoneOven")
    pcall(function()
        player:getEmitter():playSound(data.micro and "MicrowaveTimerExpired" or "StoveTimerExpired")
    end)
end

function R.updateTimers()
    local player = getPlayer()
    if not player then return end
    local now = getGameTime():getWorldAgeHours()
    for id, data in pairs(R.timers) do
        local item = findItem(player, id)
        local left = math.ceil((data.endAge - now) * 60)
        if left <= 0 then
            if item then item:setName(data.name) end
            R.timers[id] = nil
            ring(player, data)
        elseif item then
            item:setName(getText("IGUI_CSR_TimerLeft", data.name, left))
        end
    end
end
Events.EveryOneMinute.Add(R.updateTimers)

-- the server gave the appliance more minutes (the dish was not cooked yet): the kitchen timer shows the same
function R.setTimer(key, minutes)
    minutes = tonumber(minutes)
    if not key or not minutes then return end
    local now = getGameTime():getWorldAgeHours()
    for _, data in pairs(R.timers) do
        if data.key == key then data.endAge = now + minutes / 60 end
    end
    R.updateTimers()
end

-- the dish is cooked and the appliance turned itself off: the kitchen timer timing it rings now
function R.cookDone(key)
    if not key then return end
    local now = getGameTime():getWorldAgeHours()
    for _, data in pairs(R.timers) do
        if data.key == key then data.endAge = now end
    end
    R.updateTimers()
end

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= "AutoCookRange" or type(args) ~= "table" then return end
    if command == "cookStarted" then
        R.startTimer(getPlayer(), tonumber(args.minutes), args.micro, args.key)
    elseif command == "cookDone" then
        R.cookDone(args.key)
    elseif command == "cookTimer" then
        R.setTimer(args.key, args.minutes)
    end
end)

function R.cookInAppliance(player, food)
    if not player or not needsCooking(food) then return end
    if not player:getInventory():contains(food) then return end
    local best = R.findAppliance(player, food)
    if not best then
        say(player, "IGUI_CSR_NoAppliance")
        return
    end
    fetchTimer(player)
    R.walkTo(player, best.inv)
    ISTimedActionQueue.add(ISInventoryTransferAction:new(player, food, player:getInventory(), best.inv))
    ISTimedActionQueue.add(ACRStartCooking:new(player, best.obj, best.inv, food))
end
