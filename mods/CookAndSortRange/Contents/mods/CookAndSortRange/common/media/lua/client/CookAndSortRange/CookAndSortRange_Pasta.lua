-- AutoCook for pasta and rice from an empty saucepan or pot. Vanilla needs two steps: the recipe that puts the
-- pasta (or rice) in the pot with water, and only then AutoCook on the "pot of water with pasta". Here one option
-- does it all: take the pot, fill it at the nearest water source within the radius if needed, take the pasta,
-- do the recipe, and start AutoCook on the result.
require "CookAndSortRange/CookAndSortRange_Core"
require "CookAndSortRange/CookAndSortRange_Water"
require "TimedActions/ISBaseTimedAction"
local R = CookAndSortRange

-- base item -> what can go in it: craft recipe, water it takes, ingredient, and the item(s) it makes
local DEFS = {
    ["Base.Saucepan"] = {
        { recipe = "PlacePastaInSaucepan2", water = 0.6, tag = "base:pasta", result = "Base.WaterSaucepanPasta" },
        { recipe = "PlaceRiceInSaucepan2", water = 0.6, item = "Base.Rice", result = "Base.WaterSaucepanRice" },
    },
    ["Base.SaucepanCopper"] = {
        { recipe = "PlacePastaInSaucepan2", water = 0.6, tag = "base:pasta", result = "Base.WaterSaucepanPastaCopper" },
        { recipe = "PlaceRiceInSaucepan2", water = 0.6, item = "Base.Rice", result = "Base.WaterSaucepanRiceCopper" },
    },
    ["Base.Pot"] = {
        { recipe = "PlacePastaInCookingPot2", water = 1.5, tag = "base:pasta", result = "Base.WaterPotPasta" },
        { recipe = "PlaceRiceInCookingPot2", water = 1.5, item = "Base.Rice", result = "Base.WaterPotRice" },
    },
    ["Base.PotForged"] = {
        { recipe = "PlacePastaInCookingPot2", water = 1.5, tag = "base:pasta", result = "Base.WaterPotForgedPasta" },
        { recipe = "PlaceRiceInCookingPot2", water = 1.5, item = "Base.Rice", result = "Base.WaterPotForgedRice" },
    },
}

local function call(obj, name, ...)
    local f = obj and obj[name]
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, obj, ...)
    if ok then return v end
    return nil
end

local function say(player, text)
    if HaloTextHelper and HaloTextHelper.addText then
        HaloTextHelper.addText(player, text, "", HaloTextHelper.getColorWhite())
    else
        player:setHaloNote(text, 255, 255, 255, 300)
    end
end

-- the evolved recipe (PastaPan, RicePot...) whose base item is the result
local function evolvedFor(resultType)
    local all = getEvolvedRecipes and getEvolvedRecipes()
    for i = 0, (all and all:size() or 0) - 1 do
        local r = all:get(i)
        local base = tostring(r:getBaseItem() or "")
        if base == resultType or ("Base." .. base) == resultType then return r end
    end
    return nil
end

-- water in the pot: litres of water (nil if it holds something else)
local function waterIn(item)
    local fc = call(item, "getFluidContainer")
    if not fc then return nil end
    if call(fc, "isEmpty") then return 0 end
    if call(fc, "isMixture") then return nil end
    local p = call(fc, "getPrimaryFluid")
    if p ~= Fluid.Water and p ~= Fluid.TaintedWater then return nil end
    return call(fc, "getAmount") or 0
end

-- item types that carry a tag (pasta: spaghetti, macaroni...), from the item scripts, cached
local tagTypes = {}
local function typesWithTag(tag)
    if tagTypes[tag] then return tagTypes[tag] end
    local out = {}
    -- getTags() is a Java Set in 42.22 (no get()), so it is copied to an ArrayList before reading it.
    pcall(function()
        local all = getScriptManager():getAllItems()
        for i = 0, all:size() - 1 do
            local s = all:get(i)
            local tags = call(s, "getTags")
            if tags then
                local ok, list = pcall(ArrayList.new, tags)
                if ok and list then
                    for j = 0, list:size() - 1 do
                        if tostring(list:get(j)) == tag then table.insert(out, s:getFullName()); break end
                    end
                end
            end
        end
    end)
    if #out == 0 and tag == "base:pasta" then out = { "Base.Pasta", "Base.Macaroni" } end
    tagTypes[tag] = out
    return out
end

local function findIngredient(def, list)
    local types = def.tag and typesWithTag(def.tag) or { def.item }
    for i = 0, list:size() - 1 do
        local c = list:get(i)
        for _, t in ipairs(types) do
            local it = call(c, "getFirstTypeRecurse", t)
            if it then return it end
        end
    end
    return nil
end

local function inventoryIds(player, fullType)
    local ids = {}
    local items = player:getInventory():getAllTypeRecurse(fullType)
    for i = 0, items:size() - 1 do ids[items:get(i):getID()] = true end
    return ids
end

-- waits for the pot the recipe made (in MP it reaches the inventory a little later) and starts AutoCook on it
CSRStartAutoCook = ISBaseTimedAction:derive("CSRStartAutoCook")
function CSRStartAutoCook:isValid() return true end
function CSRStartAutoCook:update() end
function CSRStartAutoCook:start() end
function CSRStartAutoCook:stop() ISBaseTimedAction.stop(self) end
function CSRStartAutoCook:perform()
    ISBaseTimedAction.perform(self)
    local player = self.character
    local items = player:getInventory():getAllTypeRecurse(self.resultType)
    local made
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if not self.known[it:getID()] then made = it; break end
    end
    if not made then
        if self.waits < 20 then
            ISTimedActionQueue.add(CSRStartAutoCook:new(player, self.resultType, self.known, self.waits + 1))
        else
            say(player, getText("IGUI_CSR_PastaFailed"))
        end
        return
    end
    local evo = evolvedFor(self.resultType)
    if not evo or not AutoCook then return end
    local ac = AutoCook:new(player, evo, made)
    ac:continue()
end
function CSRStartAutoCook:new(character, resultType, known, waits)
    local o = ISBaseTimedAction.new(self, character)
    o.resultType, o.known, o.waits = resultType, known, waits or 0
    o.maxTime = (waits and waits > 0) and 10 or 1
    o.stopOnWalk, o.stopOnRun = false, false
    return o
end

-- runs the vanilla recipe (pasta in the pot of water) when the character gets here, then AutoCook
CSRPlaceInPot = ISBaseTimedAction:derive("CSRPlaceInPot")
function CSRPlaceInPot:isValid() return true end
function CSRPlaceInPot:update() end
function CSRPlaceInPot:start() end
function CSRPlaceInPot:stop() ISBaseTimedAction.stop(self) end
function CSRPlaceInPot:perform()
    ISBaseTimedAction.perform(self)
    local player, def = self.character, self.def
    local recipe = getScriptManager():getCraftRecipe(def.recipe)
    if not recipe then return end
    local queue = ISTimedActionQueue.getTimedActionQueue(player)
    local before = #queue.queue
    local known = inventoryIds(player, def.result)
    local ok, err = pcall(ISInventoryPaneContextMenu.OnNewCraft, self.pot, recipe, player:getPlayerNum(), false, 0)
    if not ok then print("[CookAndSortRange] " .. tostring(err)) end
    if #queue.queue == before then
        say(player, getText("IGUI_CSR_PastaFailed"))
        return
    end
    ISTimedActionQueue.add(CSRStartAutoCook:new(player, def.result, known, 0))
end
function CSRPlaceInPot:new(character, pot, def)
    local o = ISBaseTimedAction.new(self, character)
    o.pot, o.def = pot, def
    o.maxTime = 1
    o.stopOnWalk, o.stopOnRun = false, false
    return o
end

local function take(player, item)
    local c = item:getContainer()
    if c and not c:isInCharacterInventory(player) then R.walkTo(player, c) end
    ISInventoryPaneContextMenu.transferIfNeeded(player, item)
end

function R.startPasta(player, pot, def, ingredient, source)
    take(player, pot)
    if source then
        ISTimedActionQueue.add(CSRGoToWater:new(player, source))
        ISTimedActionQueue.add(ISTakeWaterAction:new(player, pot, source, call(source, "isTaintedWater")))
    end
    take(player, ingredient)
    ISTimedActionQueue.add(CSRPlaceInPot:new(player, pot, def))
end

local function addOptions(playerNum, context, items)
    if not R.enabled("AutoCook") or not R.enabled("FillWater") or not AutoCook or not context then return end
    local pot = items and items[1]
    if pot and not instanceof(pot, "InventoryItem") then pot = pot.items and pot.items[1] end
    if not pot or not instanceof(pot, "InventoryItem") then return end
    local defs = DEFS[pot:getFullType()]
    if not defs then return end
    if call(pot, "haveExtraItems") then return end
    local water = waterIn(pot)
    if not water then return end
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local list = R.extendedContainers and R.extendedContainers(player) or ISInventoryPaneContextMenu.getContainers(player)
    for _, def in ipairs(defs) do
        local evo = evolvedFor(def.result)
        local ingredient = evo and findIngredient(def, list)
        if ingredient then
            local source, tip
            if water < def.water then
                source = R.findWater(player, def.water - water)
                if source then
                    tip = getText("IGUI_CSR_FillWaterTooltip", call(source, "getFluidUiName") or "")
                end
            else
                tip = ""
            end
            local fromName = getText("ContextMenu_EvolvedRecipe_" .. evo:getUntranslatedName())
            local option = context:addOption(getText("ContextMenu_AutoCook_From_Category", fromName), player,
                R.startPasta, pot, def, ingredient, source)
            local tooltip = ISInventoryPaneContextMenu.addToolTip()
            tooltip:setName(evo:getName())
            if tip then
                tooltip.description = getText("IGUI_CSR_PastaTooltip", ingredient:getDisplayName()) .. (tip ~= "" and (" <LINE> " .. tip) or "")
            else
                option.notAvailable = true
                tooltip.description = getText("IGUI_CSR_NoWater")
            end
            option.toolTip = tooltip
        end
    end
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local ok, err = pcall(addOptions, playerNum, context, items)
    if not ok then print("[CookAndSortRange] " .. tostring(err)) end
end)
