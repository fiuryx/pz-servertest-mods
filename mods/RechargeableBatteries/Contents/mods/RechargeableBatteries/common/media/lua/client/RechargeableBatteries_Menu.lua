-- Rechargeable Batteries: context menu (open/close packs) and status lines for batteries and chargers.
require "RechargeableBatteries"
require "TimedActions/RBPackActions"
local RB = RechargeableBatteries

local function pct(v) return math.floor(v * 100 + 0.5) end

local function hoursText(h)
    local hh = math.floor(h)
    local mm = math.floor((h - hh) * 60 + 0.5)
    return string.format("%d:%02d", hh, mm)
end

local function info(context, text)
    local o = context:addOption(text, nil, nil)
    o.notAvailable = true
end

local function countBatteries(inv)
    local n, items = 0, inv:getItems()
    for i = 0, items:size() - 1 do
        if RB.isBattery(items:get(i)) then n = n + 1 end
    end
    return n
end

local function onFill(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local actual = ISInventoryPane.getActualItems(items)
    local inv = player:getInventory()
    for _, item in ipairs(actual) do
        if item:getFullType() == RB.CARTON then
            context:addOption(getText("ContextMenu_RB_OpenCarton"), item, function(it)
                ISInventoryPaneContextMenu.transferIfNeeded(player, it)
                ISTimedActionQueue.add(RBUnpackCartonAction:new(player, it))
            end)
            break
        elseif item:getFullType() == RB.PACK then
            context:addOption(getText("ContextMenu_RB_OpenPack"), item, function(it)
                ISInventoryPaneContextMenu.transferIfNeeded(player, it)
                ISTimedActionQueue.add(RBUnpackAction:new(player, it))
            end)
            if inv:contains(item) and #RB.findPacks(inv, item) >= RB.CARTON_PACKS then
                context:addOption(getText("ContextMenu_RB_MakeCarton", RB.CARTON_PACKS), item, function(it)
                    ISTimedActionQueue.add(RBPackCartonAction:new(player, it))
                end)
            end
            break
        elseif RB.isBattery(item) then
            info(context, getText("ContextMenu_RB_BatteryInfo", pct(RB.getCharge(item)), pct(RB.getHealth(item)),
                math.floor(RB.getCycles(item))))
            if inv:contains(item) and countBatteries(inv) >= RB.SLOTS then
                context:addOption(getText("ContextMenu_RB_MakePack"), item, function(it)
                    ISTimedActionQueue.add(RBPackAction:new(player, it))
                end)
            end
            break
        elseif RB.isCharger(item) then
            local c = item:getItemContainer()
            local list = c and c:getItems()
            local n = list and list:size() or 0
            info(context, getText("ContextMenu_RB_ChargerSlots", n, RB.SLOTS))
            for i = 0, n - 1 do
                local b = list:get(i)
                if RB.isBattery(b) then
                    local h = RB.hoursToFull(b)
                    if h <= 0.01 then
                        info(context, getText("ContextMenu_RB_SlotFull", i + 1, pct(RB.getCharge(b))))
                    else
                        info(context, getText("ContextMenu_RB_SlotCharging", i + 1, pct(RB.getCharge(b)), hoursText(h)))
                    end
                end
            end
            break
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(onFill)

-- Radios, walkie-talkies and TVs: the battery slot of the device window only accepts Base.Battery.
local function patchRadioWindow()
    if not RWMPower or RWMPower._RB then return end
    RWMPower._RB = true
    local origVerify = RWMPower.verifyItem
    RWMPower.verifyItem = function(self, item)
        if RB.isBattery(item) then return true end
        return origVerify(self, item)
    end
end
Events.OnGameStart.Add(patchRadioWindow)
