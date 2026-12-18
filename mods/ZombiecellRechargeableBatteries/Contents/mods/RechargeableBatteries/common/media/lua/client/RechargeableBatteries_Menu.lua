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
        elseif RB.deadBatteryState and RB.deadBatteryState(item) then
            context:addOption(getText("ContextMenu_RB_TakeDeadBattery"), item, function(it)
                ISInventoryPaneContextMenu.transferIfNeeded(player, it)
                ISTimedActionQueue.add(RBTakeDeadBatteryAction:new(player, it))
            end)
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

-- Our "Insert rechargeable battery" recipes get the game's default recipe icon: show the battery instead.
-- The craft options carry their recipe as param1 (ISInventoryPaneContextMenu.addNewCraftingDynamicalContextMenu).
-- Registered at game start so it runs after the craft options are in the menu.
local RECIPES = { InsertRechargeableBattery = true, InsertRechargeableBatteryGB = true,
    InsertRechargeableBatteryGG = true, InsertRechargeableBatteryLynx = true }

local function recipeName(option)
    local r = option.param1
    -- Other options carry other objects as param1 (items, players...). Calling getName on one without
    -- that method is logged as an error even inside pcall, so only ask craft recipes.
    if r == nil or type(r) ~= "userdata" or not instanceof(r, "CraftRecipe") then return nil end
    local ok, n = pcall(function() return r:getName() end)
    return ok and n or nil
end

local function setIcons(context, tex, depth)
    if not context or not context.options or depth > 4 then return end
    for _, option in ipairs(context.options) do
        local n = recipeName(option)
        if n and RECIPES[n] then
            option.iconTexture = tex
            option.itemForTexture = nil
            option.color = nil
            if option.toolTip and option.toolTip.setTextureDirectly then
                pcall(function() option.toolTip:setTextureDirectly(tex) end)
            end
        end
        if option.subOption then setIcons(context:getSubMenu(option.subOption), tex, depth + 1) end
    end
end

Events.OnGameStart.Add(function()
    Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context)
        local tex = RB.itemTexture(RB.BATTERY)
        if tex then pcall(setIcons, context, tex, 0) end
    end)
end)

-- The charger holds at most RB.SLOTS batteries, also when many are moved at once from the inventory.
-- The game moves small items in batches (up to 20 per action) and, in multiplayer, the charger only
-- shows the new batteries once the server has moved them, so the accept function alone let a whole
-- batch in. Here each batch going into a charger is cut to the free slots.
local function isChargerContainer(container)
    local ok, r = pcall(function()
        local item = container and container:getContainingItem()
        return item and item:getFullType() == RB.CHARGER
    end)
    return ok and r == true
end

local function limitChargerTransfers()
    if not ISInventoryTransferAction or ISInventoryTransferAction._RB then return end
    ISInventoryTransferAction._RB = true
    local orig = ISInventoryTransferAction.perform
    ISInventoryTransferAction.perform = function(self, ...)
        pcall(function()
            local dest = self.destContainer
            if not isChargerContainer(dest) then return end
            local now = dest:getItems():size()
            if self._rbBase == nil then self._rbBase = now end
            self._rbSent = self._rbSent or 0
            local used = math.max(now, self._rbBase + self._rbSent)
            local free = math.max(0, RB.SLOTS - used)
            local q = self.queueList and self.queueList[1]
            if q and q.items then
                while #q.items > free do table.remove(q.items) end
                self._rbSent = self._rbSent + #q.items
                if free <= 0 then self.queueList = {} end
            end
        end)
        return orig(self, ...)
    end
end
Events.OnGameStart.Add(limitChargerTransfers)
