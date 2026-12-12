-- Server side of "cook in the oven/microwave": turns the appliance on with its timer set so that it turns off by
-- itself when the dish is cooked and before it can burn (vanilla timer, same as setting it by hand).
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

-- Minutes for the timer. The dish only cooks once the appliance is hot, so the timer goes halfway between
-- "cooked" and "burnt": the heating time and the heat left after switching off both fit in that margin.
local function timerMinutes(food, micro)
    local done = food:getCookingTime() or 0
    local toCook = math.max(1, (food:getMinutesToCook() or 0) - done)
    local toBurn = (food:getMinutesToBurn() or 0) - done
    local minutes
    if toBurn > toCook + 2 then
        minutes = toCook + (toBurn - toCook) / 2
    else
        minutes = toCook * 1.5 + 10
    end
    minutes = math.ceil(minutes)
    return math.max(1, math.min(minutes, micro and 60 or 120))
end

-- Dishes being cooked, by appliance: the timer above is only the longest wait. The dish usually cooks sooner (the
-- appliance gets hot quickly), so every minute we check it and turn the appliance off as soon as it is cooked; the
-- player's kitchen timer rings then too.
local cooking = {}

local function keyOf(x, y, z) return x .. "," .. y .. "," .. z end

local function notifyDone(player, key, micro)
    if not player then return end
    if isServer() then
        pcall(sendServerCommand, player, "AutoCookRange", "cookDone", { key = key, micro = micro })
    elseif AutoCookRange and AutoCookRange.cookDone then
        AutoCookRange.cookDone(key)
    end
end

local function checkCooking()
    for key, e in pairs(cooking) do
        local stove = findStove(e.x, e.y, e.z)
        local c = stove and stove:getContainer()
        local food = c and c:getItemById(e.id)
        if not stove or not stove:Activated() or not food then
            cooking[key] = nil
        elseif food:isCooked() or food:isBurnt() then
            stove:setActivated(false)
            cooking[key] = nil
            notifyDone(e.player, key, e.micro)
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
    local minutes = timerMinutes(food, micro)
    stove:setTimer(minutes * 60)
    stove:setMaxTemperature(micro and 100 or 200)
    stove:Toggle()
    local key = keyOf(args.x, args.y, args.z)
    cooking[key] = { x = args.x, y = args.y, z = args.z, id = args.id, player = player, micro = micro }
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
