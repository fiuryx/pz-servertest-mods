-- AutoCook: ingredients from containers within the radius, walking to take them and to put
-- the unused ones back.
require "AutoCookRange/ACR_Core"
require "AutoCookRange/ACR_Cook"
require "AutoCookRange/ACR_Water"
local R = AutoCookRange

-- installed on game start, once every mod's Lua is loaded
local function install()
if not AutoCook or not AutoCook.continue then pcall(require, "AutoCook") end
if not AutoCook or not AutoCook.continue then
    print("[AutoCookRange] AutoCook not found, hooks not installed")
    return
end
if R.acInstalled then return end
R.acInstalled = true
R.origGetContainers = R.origGetContainers or ISInventoryPaneContextMenu.getContainers

-- containers used while AutoCook is choosing: reachable ones plus the ones within the radius
local function extendedContainers(player, getFn)
    local set, list = R.reachable(player, getFn)
    local out = ArrayList.new()
    if list then for i = 0, list:size() - 1 do out:add(list:get(i)) end end
    for _, c in ipairs(R.nearbyContainers(player, true)) do
        if not set[c.inv] then out:add(c.inv); set[c.inv] = true end
    end
    return out
end

R.extendedContainers = extendedContainers

local extending = false
local function withExtended(player, fn, ...)
    -- already inside (AutoCook calling itself): the extended list is in place
    if extending or not R.enabled("AutoCook") then return fn(...) end
    local orig = ISInventoryPaneContextMenu.getContainers
    ISInventoryPaneContextMenu.getContainers = function(character)
        if character == player then return extendedContainers(character, orig) end
        return orig(character)
    end
    extending = true
    local res = { pcall(fn, ...) }
    extending = false
    ISInventoryPaneContextMenu.getContainers = orig
    if not res[1] then print("[AutoCookRange] " .. tostring(res[2])); return end
    return unpack(res, 2)
end

local origContinue = AutoCook.continue
function AutoCook:continue()
    -- soup, stew...: fill the pot at the nearest water source first, then AutoCook goes on
    if R.enabled("AutoCook") and R.enabled("FillWater") and not self.csrWaterTried then
        local okw, queued = pcall(R.queueFillWater, self)
        if not okw then print("[AutoCookRange] " .. tostring(queued)) end
        if okw and queued then return end
    end
    return withExtended(self.playerObj, origContinue, self)
end

-- spices: a cap per dish set by the server (also when underweight, where AutoCook used every spice it found)
-- and no spice twice in the same dish
local origAllowSpice = AutoCook.allowSpice
function AutoCook:allowSpice(item)
    local sv = SandboxVars and SandboxVars.AutoCookRange or {}
    local cap = tonumber(sv.MaxSpices)
    if cap and (self.nbSpices or 0) >= cap then return false end
    if sv.OneOfEachSpice ~= false and item and item.getFullType and self.getNumberAlreadyUsed
        and self:getNumberAlreadyUsed(item:getFullType()) > 0 then
        return false
    end
    return origAllowSpice(self, item)
end

local origQueueAddItem = AutoCook.queueAddItem
function AutoCook:queueAddItem(usedItem)
    if R.enabled("AutoCook") then
        local inv = self.playerObj:getInventory()
        if usedItem and not inv:contains(usedItem) and usedItem:getContainer() then
            R.walkTo(self.playerObj, usedItem:getContainer())
        end
    end
    return origQueueAddItem(self, usedItem)
end

local origReturn = AutoCook.returnItemsToOriginalContainer
function AutoCook:returnItemsToOriginalContainer()
    if not R.enabled("AutoCook") then return origReturn(self) end
    -- group by container (nearest first) and walk to each one before putting its items back
    local groups, order = {}, {}
    for _, s in pairs(self.returnToContainer or {}) do
        local c = s.sourceContainer
        if c then
            if not groups[c] then groups[c] = {}; table.insert(order, c) end
            table.insert(groups[c], s)
        end
    end
    local p = self.playerObj
    table.sort(order, function(a, b)
        local pa, pb = a:getParent(), b:getParent()
        if not pa or not pb or not pa.getSquare or not pb.getSquare or not pa:getSquare() or not pb:getSquare() then return false end
        return p:DistToSquared(pa:getX(), pa:getY()) < p:DistToSquared(pb:getX(), pb:getY())
    end)
    local all = self.returnToContainer
    for _, c in ipairs(order) do
        R.walkTo(p, c)
        self.returnToContainer = groups[c]
        origReturn(self)
    end
    self.returnToContainer = all
end

-- The AutoCook menu option is built with the reachable containers only: when it says there is
-- nothing to cook with, count again with the containers within the radius and enable it.
local function fixMenu(playerNum, context, items)
    if not R.enabled("AutoCook") or not context or not context.options then return end
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local baseItem = items and items[1]
    if baseItem and not instanceof(baseItem, "InventoryItem") then baseItem = baseItem.items and baseItem.items[1] end
    if baseItem and not instanceof(baseItem, "InventoryItem") then baseItem = nil end
    local offered = {}
    local list
    for _, option in ipairs(context.options) do
        local ac = option.target
        if option.notAvailable and type(ac) == "table" and getmetatable(ac) and ac.recipe and ac.baseItem and option.onSelect == AutoCook.continue then
            list = list or extendedContainers(player)
            local okc, items = pcall(function() return ac.recipe:getItemsCanBeUse(player, ac.baseItem, list) end)
            local count = 0
            if okc and items then
                for i = 0, items:size() - 1 do
                    local it = items:get(i)
                    if not ac.acceptIngredient or ac:acceptIngredient(it, ac.baseItem, ac.recipe) then count = count + 1 end
                end
            end
            if count > 0 then
                option.notAvailable = false
                if option.toolTip then
                    local fromName = getText("ContextMenu_EvolvedRecipe_" .. ac.recipe:getUntranslatedName())
                    option.toolTip.description = getText("ContextMenu_AutoCook_Tooltip", count, fromName)
                end
            end
        end
        -- a recipe that needs water (soup, stew...) in an empty pot: available if there is water within the radius
        if type(ac) == "table" and getmetatable(ac) and ac.recipe and ac.baseItem and option.onSelect == AutoCook.continue then
            offered[tostring(ac.recipe:getName())] = true
            if option.notAvailable and R.enabled("FillWater") then
                local okw, tip = pcall(R.waterTooltip, player, ac.recipe, ac.baseItem)
                if okw and tip then
                    option.notAvailable = false
                    if option.toolTip then option.toolTip.description = tip end
                end
            end
        end
    end
    -- recipes that need water may not be offered at all for an empty pot: add their AutoCook option
    if R.enabled("FillWater") and baseItem and AutoCook.new then
        local all = getEvolvedRecipes and getEvolvedRecipes()
        local full, short = baseItem:getFullType(), baseItem:getType()
        for i = 0, (all and all:size() or 0) - 1 do
            local recipe = all:get(i)
            local base = tostring(recipe:getBaseItem() or "")
            local key = tostring(recipe:getName())
            if not offered[key] and (base == full or base == short or ("Base." .. base) == full)
                and not recipe:isResultItem(baseItem) then
                local okw, tip = pcall(R.waterTooltip, player, recipe, baseItem)
                if okw and tip then
                    offered[key] = true
                    local ac = AutoCook:new(player, recipe, baseItem)
                    local fromName = getText("ContextMenu_EvolvedRecipe_" .. recipe:getUntranslatedName())
                    local option = context:addOption(getText("ContextMenu_AutoCook_From_Category", fromName), ac, AutoCook.continue)
                    local tooltip = ISInventoryPaneContextMenu.addToolTip()
                    tooltip:setName(recipe:getName())
                    tooltip.description = tip
                    option.toolTip = tooltip
                end
            end
        end
    end
end
Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local okf, err = pcall(fixMenu, playerNum, context, items)
    if not okf then print("[AutoCookRange] " .. tostring(err)) end
end)
-- when the dish is finished, cook it in the nearest free oven/microwave
local origStop = AutoCook.stopAutoCook
function AutoCook:stopAutoCook()
    local r = origStop(self)
    if R.enabled("Appliance") then
        local okc, err = pcall(R.cookInAppliance, self.playerObj, self.baseItem)
        if not okc then print("[AutoCookRange] " .. tostring(err)) end
    end
    return r
end
print("[AutoCookRange] AutoCook hooks installed")
end

Events.OnGameStart.Add(install)
