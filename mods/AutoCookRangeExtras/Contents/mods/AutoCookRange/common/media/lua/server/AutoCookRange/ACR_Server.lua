-- Server side of "cook in the oven/microwave": turns the appliance on with its timer set to the minutes the dish
-- needs at that temperature, turns it off as soon as the dish is cooked, and keeps the player's kitchen timer in step.
if isClient() then return end

local function findStove(x, y, z)
    local sq = getCell():getGridSquare(x, y, z)
    if not sq then return nil end
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        local o = objs:get(i)
        if instanceof(o, "IsoStove") then return o end
    end
    return nil
end

-- How the game cooks: the appliance heats up to its temperature (an oven at 200 C reaches it in a few minutes, a
-- microwave at once); the dish warms up towards it and, once hot enough, cooks at heat / 1.5 minutes per minute.
-- Appliance temperature T (C) gives heat (T + 100) / 100, at most 3: 200 C cooks twice as fast as written in
-- the recipe, 100 C (microwave) 1.33 times. Below about 60 C nothing cooks.
local WARMUP = { oven = 6, micro = 2 }

local function cookRate(stove)
    local t = stove:getMaxTemperature()
    if not t or t <= 0 then t = stove:isMicrowave() and 100 or 200 end
    return math.min(3, (t + 100) / 100) / 1.5
end

-- minutes until the dish is cooked, with the temperature it is set to
local function minutesLeft(food, stove)
    local left = math.max(0, (food:getMinutesToCook() or 0) - (food:getCookingTime() or 0))
    local rate = cookRate(stove)
    if rate <= 1.6 / 1.5 then rate = 1 end
    local heat = food.getHeat and food:getHeat() or 1
    local warm = 0
    if heat < 1.6 then warm = stove:isMicrowave() and WARMUP.micro or WARMUP.oven end
    local minutes = math.ceil(warm + left / rate) + 1
    return math.max(1, math.min(minutes, stove:isMicrowave() and 60 or 180))
end

-- Dishes being cooked, by appliance. Every minute: as soon as the dish is cooked the appliance turns off and the
-- player's kitchen timer rings; if the timer is about to run out and it is not cooked yet, both get the minutes
-- still needed, so the appliance and the kitchen timer always show the same time.
local cooking = {}

local function keyOf(x, y, z) return x .. "," .. y .. "," .. z end

local function tell(player, command, args)
    if not player then return end
    if isServer() then
        pcall(sendServerCommand, player, "AutoCookRange", command, args)
    elseif AutoCookRange then
        if command == "cookDone" and AutoCookRange.cookDone then AutoCookRange.cookDone(args.key) end
        if command == "cookTimer" and AutoCookRange.setTimer then AutoCookRange.setTimer(args.key, args.minutes) end
    end
end

local function checkCooking()
    local now = getGameTime():getWorldAgeHours()
    for key, e in pairs(cooking) do
        local stove = findStove(e.x, e.y, e.z)
        local c = stove and stove:getContainer()
        local food = c and c:getItemById(e.id)
        if not stove or not stove:Activated() or not food then
            cooking[key] = nil
        elseif food:isCooked() or food:isBurnt() then
            stove:setActivated(false)
            cooking[key] = nil
            tell(e.player, "cookDone", { key = key })
        elseif now >= e.endAge - 1.5 / 60 then
            local minutes = minutesLeft(food, stove)
            stove:setTimer(minutes * 60)
            e.endAge = now + minutes / 60
            tell(e.player, "cookTimer", { key = key, minutes = minutes })
        end
    end
end
Events.EveryOneMinute.Add(function()
    local ok, err = pcall(checkCooking)
    if not ok then print("[AutoCookRange] " .. tostring(err)) end
end)

local function startCook(player, args)
    if type(args) ~= "table" or not args.id then return end
    local stove = findStove(args.x, args.y, args.z)
    if not stove or stove:Activated() then return end
    local c = stove:getContainer()
    if not c or not c:isPowered() then return end
    local food = c:getItemById(args.id)
    if not food or not instanceof(food, "Food") or food:isCooked() or food:isBurnt() then return end
    local micro = stove:isMicrowave()
    stove:setMaxTemperature(micro and 100 or 200)
    local minutes = minutesLeft(food, stove)
    stove:setTimer(minutes * 60)
    stove:Toggle()
    local key = keyOf(args.x, args.y, args.z)
    cooking[key] = { x = args.x, y = args.y, z = args.z, id = args.id, player = player, micro = micro,
        endAge = getGameTime():getWorldAgeHours() + minutes / 60 }
    -- the player's kitchen timer counts down the same minutes (ACR_Cook.lua)
    if isServer() then
        sendServerCommand(player, "AutoCookRange", "cookStarted", { minutes = minutes, micro = micro, key = key })
    elseif AutoCookRange and AutoCookRange.startTimer then
        AutoCookRange.startTimer(player, minutes, micro, key)
    end
end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= "AutoCookRange" or command ~= "startCook" then return end
    local ok, err = pcall(startCook, player, args)
    if not ok then print("[AutoCookRange] " .. tostring(err)) end
end)
