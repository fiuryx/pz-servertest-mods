-- Rechargeable Batteries: charger window.
-- Right-click a charger lying on the floor or on furniture -> "Open AA charger". The window shows the
-- charger with its screen (charge bar and %% per slot, LEDs) and its 4 slots:
--   click a battery            -> take it to the inventory
--   click an empty slot        -> put in the emptiest battery you carry
--   "Take out charged" button  -> take every full battery
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "RechargeableBatteries"
local RB = RechargeableBatteries

RBChargerWindow = ISPanel:derive("RBChargerWindow")

local PANEL_W, PANEL_H = 450, 315
local TITLE_H, FOOT_H = 26, 44
local K = 0.75 -- the panel art is the 600x420 drawing at 75%
local SLOT_X = { 62, 192, 322, 452 }

local texPanel, texBattery, texLed

local function slotRect(i) -- bay area, panel coordinates
    local x0 = SLOT_X[i]
    return (x0 - 8) * K, 206 * K, 112 * K, 198 * K
end

function RBChargerWindow:getCharger()
    local obj = self.worldObj
    if not obj or not obj:getSquare() then return nil end
    local item = obj:getItem()
    if not RB.isCharger(item) then return nil end
    return item
end

function RBChargerWindow:getSlots()
    local charger = self:getCharger()
    local slots = {}
    if not charger then return slots end
    local items = charger:getItemContainer():getItems()
    for i = 0, math.min(items:size(), RB.SLOTS) - 1 do slots[i + 1] = items:get(i) end
    return slots
end

function RBChargerWindow:hasPower()
    local sq = self.worldObj and self.worldObj:getSquare()
    if not sq then return false end
    local ok, r = pcall(function() return sq:haveElectricity() end)
    if ok and r then return true end
    ok, r = pcall(function() return getWorld():isHydroPowerOn() and sq:getBuilding() ~= nil end)
    return ok and r == true
end

function RBChargerWindow:initialise()
    ISPanel.initialise(self)
end

function RBChargerWindow:createChildren()
    ISPanel.createChildren(self)
    self.closeButton = ISButton:new(self.width - 22, 4, 18, 18, "X", self, RBChargerWindow.close)
    self.closeButton:initialise()
    self.closeButton.borderColor = { r = 0, g = 0, b = 0, a = 0 }
    self:addChild(self.closeButton)
    self.takeButton = ISButton:new(10, TITLE_H + PANEL_H + 10, 180, 24, getText("UI_RB_TakeCharged"), self, RBChargerWindow.takeCharged)
    self.takeButton:initialise()
    self:addChild(self.takeButton)
end

-- walk next to the charger, then run fn
function RBChargerWindow:walkThen(fn)
    local sq = self.worldObj and self.worldObj:getSquare()
    if not sq then return end
    if luautils.walkAdj(self.player, sq, true) then fn() end
end

function RBChargerWindow:takeOut(item)
    local charger = self:getCharger()
    if not charger then return end
    local src, dst = charger:getItemContainer(), self.player:getInventory()
    self:walkThen(function()
        ISTimedActionQueue.add(ISInventoryTransferAction:new(self.player, item, src, dst))
    end)
end

function RBChargerWindow:putIn()
    local charger = self:getCharger()
    if not charger then return end
    -- the battery that needs the most charge
    local best, bestMissing = nil, 0.001
    local items = self.player:getInventory():getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if RB.isBattery(it) then
            local missing = RB.getHealth(it) - RB.getCharge(it)
            if missing > bestMissing then best, bestMissing = it, missing end
        end
    end
    if not best then
        self.player:Say(getText("UI_RB_NoBatteryToCharge"))
        return
    end
    local dst = charger:getItemContainer()
    self:walkThen(function()
        ISTimedActionQueue.add(ISInventoryTransferAction:new(self.player, best, self.player:getInventory(), dst))
    end)
end

function RBChargerWindow:takeCharged()
    for _, b in ipairs(self:getSlots()) do
        if RB.isBattery(b) and RB.hoursToFull(b) <= 0.01 then self:takeOut(b) end
    end
end

function RBChargerWindow:onMouseDown(x, y)
    ISPanel.onMouseDown(self, x, y)
    local px, py = x - 0, y - TITLE_H
    local slots = self:getSlots()
    for i = 1, RB.SLOTS do
        local sx, sy, sw, sh = slotRect(i)
        if px >= sx and px <= sx + sw and py >= sy and py <= sy + sh then
            if slots[i] then self:takeOut(slots[i]) else self:putIn() end
            return true
        end
    end
    return true
end

function RBChargerWindow:prerender()
    self:drawRect(0, 0, self.width, self.height, 0.92, 0.12, 0.13, 0.15)
    self:drawRectBorder(0, 0, self.width, self.height, 1, 0.4, 0.4, 0.4)
    self:drawText(getText("UI_RB_ChargerTitle"), 10, 5, 1, 1, 1, 1, UIFont.Small)
end

function RBChargerWindow:render()
    local oy = TITLE_H
    if texPanel then self:drawTexture(texPanel, 0, oy, 1, 1, 1, 1) end
    local power = self:hasPower()
    local slots = self:getSlots()
    for i = 1, RB.SLOTS do
        local x0 = SLOT_X[i]
        local b = slots[i]
        local r, g, bl = 0.27, 0.27, 0.27 -- LED off
        if b and RB.isBattery(b) then
            local charge, health = RB.getCharge(b), RB.getHealth(b)
            local full = RB.hoursToFull(b) <= 0.01
            if full then r, g, bl = 0.24, 0.9, 0.31 elseif power then r, g, bl = 1, 0.24, 0.2 end
            -- screen: bar (relative to the battery's capacity) and percentage
            local v = health > 0 and math.min(1, charge / health) or 0
            self:drawRect(x0 * K, oy + 70 * K, 96 * K * v, 20 * K, 1, 0.16, 0.24, 0.2)
            self:drawText(math.floor(charge * 100 + 0.5) .. "%", x0 * K, oy + 96 * K, 0.16, 0.24, 0.2, 1, UIFont.Small)
            if not full and power then
                self:drawText(string.format("%.1f h", RB.hoursToFull(b)), x0 * K + 44, oy + 96 * K, 0.16, 0.24, 0.2, 1, UIFont.Small)
            end
            if texBattery then self:drawTexture(texBattery, (x0 + 14) * K, oy + 214 * K, 1, 1, 1, 1) end
        end
        -- LED: a round light (dark ring under it so it also reads on the panel)
        local lx, ly, ls = (x0 + 40) * K, oy + 138 * K, 18 * K
        if texLed then
            self:drawTextureScaled(texLed, lx - 1, ly - 1, ls + 2, ls + 2, 1, 0.08, 0.08, 0.08)
            self:drawTextureScaled(texLed, lx, ly, ls, ls, 1, r, g, bl)
        else
            self:drawRect(lx, ly, ls, ls, 1, r, g, bl)
        end
    end
    local status = power and getText("UI_RB_Powered") or getText("UI_RB_NoPower")
    local c = power and { 0.5, 0.9, 0.5 } or { 1, 0.45, 0.4 }
    self:drawTextRight(status, self.width - 12, TITLE_H + PANEL_H + 14, c[1], c[2], c[3], 1, UIFont.Small)
end

function RBChargerWindow:update()
    ISPanel.update(self)
    local sq = self.worldObj and self.worldObj:getSquare()
    if not self:getCharger() or not sq or self.player:isDead()
        or self.player:DistToSquared(sq:getX() + 0.5, sq:getY() + 0.5) > 25 then
        self:close()
    end
end

function RBChargerWindow:close()
    self:setVisible(false)
    self:removeFromUIManager()
    if RBChargerWindow.instances then RBChargerWindow.instances[self.playerNum] = nil end
end

function RBChargerWindow:new(x, y, player, worldObj)
    local o = ISPanel:new(x, y, PANEL_W, TITLE_H + PANEL_H + FOOT_H)
    setmetatable(o, self)
    self.__index = self
    o.player = player
    o.playerNum = player:getPlayerNum()
    o.worldObj = worldObj
    o.moveWithMouse = true
    return o
end

function RBChargerWindow.open(player, worldObj)
    texPanel = texPanel or getTexture("media/ui/RechargeableBatteries/charger_panel.png")
    texBattery = texBattery or getTexture("media/ui/RechargeableBatteries/battery_slot.png")
    texLed = texLed or getTexture("media/ui/RechargeableBatteries/led.png")
    RBChargerWindow.instances = RBChargerWindow.instances or {}
    local n = player:getPlayerNum()
    local old = RBChargerWindow.instances[n]
    if old then old:close() end
    local x = getPlayerScreenLeft(n) + (getPlayerScreenWidth(n) - PANEL_W) / 2
    local y = getPlayerScreenTop(n) + (getPlayerScreenHeight(n) - (TITLE_H + PANEL_H + FOOT_H)) / 2
    local w = RBChargerWindow:new(x, y, player, worldObj)
    w:initialise()
    w:addToUIManager()
    RBChargerWindow.instances[n] = w
end

-- World right-click: "Open AA charger" for chargers on the clicked squares.
local function onFillWorld(playerNum, context, worldobjects, test)
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local done = {}
    for _, o in ipairs(worldobjects) do
        local sq = o and o.getSquare and o:getSquare()
        if sq and not done[sq] then
            done[sq] = true
            local objs = sq:getWorldObjects()
            for i = 0, objs:size() - 1 do
                local wo = objs:get(i)
                if wo and RB.isCharger(wo:getItem()) then
                    if test then return true end
                    local opt = context:addOption(getText("ContextMenu_RB_OpenCharger"), player, RBChargerWindow.open, wo)
                    opt.iconTexture = RB.itemTexture(RB.CHARGER)
                    return
                end
            end
        end
    end
end

Events.OnFillWorldObjectContextMenu.Add(onFillWorld)
