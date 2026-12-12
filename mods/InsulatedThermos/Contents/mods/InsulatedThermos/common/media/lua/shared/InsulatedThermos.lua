-- Insulated Thermos: the thermos (1 L) and the improvised thermos (0.5 L, half of everything). Runs where the game decides (the server in multiplayer, the game in single player).
-- * While a character carries it (inventory or a bag), what it holds keeps its heat: it only drifts
--   towards room temperature by HEAT_PER_HOUR, so a hot drink stays hot (and a cold one cold) for
--   about half a day. In an oven or a fridge the game heats or chills it as any other item.
-- * Pouring a drink into it mixes the heat of what was inside with the heat of what you pour.
-- * Drinking it hot cheers you up and warms you if you are cold; drinking it cold cools you down
--   if you are too hot.
-- Item heat: 1 = room temperature, more = hot (up to 3), less = cold (a fridge reaches about 0.2).
InsulatedThermos = InsulatedThermos or {}
local IT = InsulatedThermos
-- heatPerHour: how fast it drifts to room temperature; effect: share of the drink effect
-- 0.06 = a hot drink (2.0) takes about 12 hours to fall to 1.3 (not hot any more)
IT.TYPES = {
    ["Base.InsulatedThermos"] = { heatPerHour = 0.06, effect = 1.0 },
    ["Base.ImprovisedThermos"] = { heatPerHour = 0.12, effect = 0.5 }, -- half of everything
}
IT.HOT = 1.3
IT.COLD = 0.7

local function thermosDef(item)
    return item and item.getFullType and IT.TYPES[item:getFullType()] or nil
end
local function isThermos(item) return thermosDef(item) ~= nil end

local function fluidAmount(item)
    local fc = item:getFluidContainer()
    return fc and fc:getAmount() or 0
end

local function syncHeat(owner, item)
    if not isServer() then return end
    pcall(function() syncItemFields(owner, item) end)
end

-- keep the heat of the thermoses a character carries
local function keepHeat(player)
    if not player or player:isDead() then return end
    local now = getGameTime():getWorldAgeHours()
    for fullType, def in pairs(IT.TYPES) do
    local list = player:getInventory():getAllTypeRecurse(fullType)
    for i = 0, list:size() - 1 do
        local item = list:get(i)
        local md = item:getModData()
        if fluidAmount(item) <= 0 then
            md.ITheat, md.ITtime = nil, nil
        else
            local cur = item:getItemHeat()
            local h = md.ITheat
            -- first time, or heated/chilled/filled since the last minute: start from its heat now
            if not h or not md.ITtime or math.abs(cur - h) > 0.15 then h = cur end
            local dt = md.ITtime and math.max(0, now - md.ITtime) or 0
            local step = def.heatPerHour * dt
            if h > 1 then h = math.max(1, h - step) elseif h < 1 then h = math.min(1, h + step) end
            md.ITheat, md.ITtime = h, now
            if math.abs(cur - h) > 0.001 then
                item:setItemHeat(h)
                syncHeat(player, item)
            end
        end
    end
    end
end

Events.EveryOneMinute.Add(function()
    if isServer() then
        local players = getOnlinePlayers()
        for i = 0, players:size() - 1 do pcall(keepHeat, players:get(i)) end
    elseif not isClient() then
        pcall(keepHeat, getPlayer())
    end
end)

-- pouring into the thermos: mix the heat of both drinks
local function heatOf(owner)
    if not owner or not instanceof(owner, "InventoryItem") then return 1.0 end
    if owner:IsFood() or owner:IsDrainable() then return owner:getHeat() end
    return owner:getItemHeat()
end

require "Fluids/ISFluidTransferAction"
local origStart = ISFluidTransferAction.start
function ISFluidTransferAction:start()
    local target = self.target and self.target:getOwner()
    local keep = nil
    if isThermos(target) then keep = { heat = target:getItemHeat(), amount = fluidAmount(target) } end
    origStart(self)
    -- the game cools a hot target to room temperature when you pour: not a thermos
    if keep then target:setItemHeat(keep.heat); self.ITkeep = keep end
end

local origComplete = ISFluidTransferAction.complete
function ISFluidTransferAction:complete()
    local r = origComplete(self)
    pcall(function()
        local target = self.target:getOwner()
        if not isThermos(target) then return end
        local before = self.ITkeep or { heat = target:getItemHeat(), amount = 0 }
        local total = fluidAmount(target)
        local added = math.max(0, total - before.amount)
        if total <= 0 or added <= 0 then return end
        local h = (before.heat * before.amount + heatOf(self.source:getOwner()) * added) / total
        target:setItemHeat(h)
        local md = target:getModData(); md.ITheat, md.ITtime = h, getGameTime():getWorldAgeHours()
        syncHeat(self.character, target)
    end)
    return r
end

-- drinking from the thermos
local function drinkEffect(action)
    if isClient() then return end -- the server applies it
    local item = action.item
    if not isThermos(item) or not action.ITstartAmount then return end
    local drunk = action.ITstartAmount - fluidAmount(item)
    if drunk <= 0.01 then return end
    local k = math.min(1, drunk / 0.25) * thermosDef(item).effect -- full effect for each quarter litre
    local heat = action.ITheat or item:getItemHeat()
    local chr = action.character
    local stats = chr:getStats()
    local temp = stats:get(CharacterStat.TEMPERATURE)
    if heat >= IT.HOT then
        stats:remove(CharacterStat.UNHAPPINESS, 5 * k)
        stats:remove(CharacterStat.BOREDOM, 3 * k)
        if temp < 36.8 then stats:add(CharacterStat.TEMPERATURE, 0.3 * k) end
    elseif heat <= IT.COLD then
        if temp > 37.2 then
            stats:remove(CharacterStat.TEMPERATURE, 0.3 * k)
            stats:remove(CharacterStat.UNHAPPINESS, 3 * k)
        end
    end
end

require "TimedActions/ISDrinkFluidAction"
local origDrinkStart = ISDrinkFluidAction.start
function ISDrinkFluidAction:start()
    if isThermos(self.item) then
        self.ITstartAmount = fluidAmount(self.item)
        self.ITheat = self.item:getItemHeat()
    end
    return origDrinkStart(self)
end

local origDrinkComplete = ISDrinkFluidAction.complete
function ISDrinkFluidAction:complete()
    local r = origDrinkComplete(self)
    pcall(drinkEffect, self)
    return r
end

local origDrinkStop = ISDrinkFluidAction.stop
function ISDrinkFluidAction:stop()
    local r = origDrinkStop(self)
    pcall(drinkEffect, self)
    self.ITstartAmount = nil
    return r
end

-- Hang it from belts, bandoliers and bags like a bottle: the thermoses take the attachment type of the game's
-- water bottle (which mods with bottle slots give one), or of the canteen when no mod gives the bottle a slot.
local function attachLikeBottle()
    local sm = getScriptManager and getScriptManager()
    if not sm then return end
    local kind
    for _, fullType in ipairs({ "Base.WaterBottle", "Base.Canteen" }) do
        local ok, it = pcall(instanceItem, fullType)
        kind = ok and it and it.getAttachmentType and it:getAttachmentType() or nil
        if kind and kind ~= "" then break end
        kind = nil
    end
    if not kind then return end
    for fullType in pairs(IT.TYPES) do
        local script = sm:FindItem(fullType)
        if script then script:DoParam("AttachmentType = " .. kind) end
    end
    print("[InsulatedThermos] thermoses attach like " .. kind)
end
Events.OnGameBoot.Add(function() pcall(attachLikeBottle) end)
if Events.OnServerStarted then Events.OnServerStarted.Add(function() pcall(attachLikeBottle) end) end
