-- Defecation Fixes (B42) - part 4: "Defecate" on toilets
-- The Defecation mod puts "Defecate" for toilets only inside the toilet's own submenu, looking that
-- submenu up by name. In 42.22 the submenu is built in Java and the lookup can fail, so toilets
-- had no "Defecate" option (only the one on the ground, which needs toilet paper). This handler
-- runs after the mod's own: if a usable toilet was clicked and the option is missing, it adds it
-- (inside the toilet submenu when found, otherwise at the top level), using the mod's own actions
-- and the mod's own rules (need of at least 40 percent, toilet with water).
-- Part 7: the toilet option (the mod's or ours) is a submenu with the toilet paper, tissues, rags...
-- you carry, as outside: without any of them it is greyed out. What each one does is in
-- shared/DefecationToiletPaperFix.lua (paper used up, rag stays clean).

require "DefecationDropPantsAction"

local okDF, DF = pcall(require, "DefecationMain")
if not okDF or type(DF) ~= "table" then DF = nil end

local MOD_LABEL = "Defecate"   -- the text the Defecation mod uses for its toilet option

local function menuHas(menu, name, depth)
    if not menu or not menu.options or depth > 3 then return false end
    for _, o in pairs(menu.options) do
        if type(o) == "table" then
            if o.name == name then return true end
            if o.subOption and menu.getSubMenu then
                local ok, sub = pcall(function() return menu:getSubMenu(o.subOption) end)
                if ok and sub and menuHas(sub, name, depth + 1) then return true end
            end
        end
    end
    return false
end

local function moveableName(obj)
    local ok, name = pcall(function()
        local props = obj:getSprite():getProperties()
        if not props:has("CustomName") then return nil end
        local n = props:get("CustomName")
        if props:has("GroupName") then n = props:get("GroupName") .. " " .. n end
        return Translator.getMoveableDisplayName(n)
    end)
    return ok and name or nil
end

local function isUsableToilet(obj)
    local ok, res = pcall(function()
        local tex = obj:getTextureName()
        if not tex or not luautils.stringStarts(tex, "fixtures_bathroom_01") then return false end
        if not obj:hasWater() or obj:getFluidAmount() < 10.0 then return false end
        local props = obj:getSprite():getProperties()
        if not props:has("CustomName") then return false end
        return string.find(string.lower(props:get("CustomName")), "toilet") ~= nil
    end)
    return ok and res
end

local TP_LIST = { "RippedSheets", "SheetPaper2", "Tissue", "ToiletPaper", "Sponge", "Brochure", "Flier", "PaperNapkins2",
    "Paperwork", "GenericMail", "LetterHandwritten", "Newspaper", "Newspaper_New", "Newspaper_Knews_New",
    "Newspaper_Times_New", "Newspaper_Recent", "Newspaper_Dispatch_New", "Newspaper_Herald_New" }

local function paperItems(player)
    local out, inv = {}, player:getInventory()
    for _, t in ipairs(TP_LIST) do
        if inv:containsTypeRecurse(t) then
            local all = inv:getAllTypeRecurse(t)
            for i = 0, all:size() - 1 do table.insert(out, all:get(i)) end
        end
    end
    return out
end

local function onToilet(playerObj, toilet, item)
    if not item then return end
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item)
    if not toilet:getSquare() or not luautils.walkAdj(playerObj, toilet:getSquare(), true) then return end
    ISTimedActionQueue.add(ISWalkToTimedAction:new(playerObj, toilet:getSquare()))
    ISTimedActionQueue.add(DefecationDropPantsAction:new(playerObj, toilet, item))
end

-- turns `option` (in `menu`) into a submenu with one entry per paper item, like the ground option
local function paperSubmenu(menu, option, player, toilet)
    option.onSelect, option.target, option.param1, option.param2 = nil, nil, nil, nil
    local items = paperItems(player)
    if #items == 0 then
        option.notAvailable = true
        local tip = ISWorldObjectContextMenu.addToolTip()
        tip.description = getText("Tooltip_DefecateNeed")
        option.toolTip = tip
        return
    end
    local sub = ISContextMenu:getNew(menu)
    menu:addSubMenu(option, sub)
    local busy = DF and DF.playerDefecating
    for _, it in ipairs(items) do
        local o = sub:addOption(it:getName(), player, onToilet, toilet, it)
        o.notAvailable = busy
        local t = it:getType()
        if t == "ToiletPaper" then
            local pct = luautils.round(math.min((it:getCurrentUsesFloat() / 0.2) / 5 * 100, 20), 0)
            o.toolTip = ISWorldObjectContextMenu.addToolTip()
            o.toolTip.description = getText("ToiletPaper") .. ": " .. pct .. "% / 20%"
            if pct < 20 then o.notAvailable = true end
        elseif t == "Tissue" then
            local pct = luautils.round(math.min(it:getCurrentUsesFloat() * 100, 100), 0)
            o.toolTip = ISWorldObjectContextMenu.addToolTip()
            o.toolTip.description = getText("Tissue") .. ": " .. pct .. "% / 100%"
            if pct < 100 then o.notAvailable = true end
        end
    end
end

-- the mod's own toilet option ("Defecate", the toilet as first parameter), wherever it is
local function findModOption(menu, depth)
    if not menu or not menu.options or depth > 3 then return nil end
    for _, o in pairs(menu.options) do
        if type(o) == "table" then
            if o.name == MOD_LABEL and o.onSelect and instanceof(o.param1, "IsoObject") then return menu, o end
            if o.subOption and menu.getSubMenu then
                local ok, sub = pcall(function() return menu:getSubMenu(o.subOption) end)
                if ok and sub and sub ~= menu then
                    local m, f = findModOption(sub, depth + 1)
                    if m then return m, f end
                end
            end
        end
    end
    return nil
end

local function onFill(playerNum, context, worldObjects, test)
    if test or not context or not DefecationDropPantsAction then return end
    local player = getSpecificPlayer(playerNum)
    if not player or player:getVehicle() then return end
    local need = player:getModData()["Defecate"]
    if type(need) ~= "number" or need < 0.4 then return end
    -- the Defecation mod already added it: make it ask for toilet paper
    local modMenu, modOpt = findModOption(context, 0)
    if modMenu then
        paperSubmenu(modMenu, modOpt, player, modOpt.param1)
        return
    end
    if menuHas(context, MOD_LABEL, 0) then return end

    local sq = worldObjects[1] and worldObjects[1]:getSquare()
    if not sq then return end
    local toilet
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        if isUsableToilet(objs:get(i)) then toilet = objs:get(i) break end
    end
    if not toilet then return end

    -- Inside the toilet submenu if we can find it; otherwise at the top level.
    local names = {}
    local mn = moveableName(toilet); if mn then names[mn] = true end
    pcall(function() names[toilet:getFluidUiName()] = true end)
    local parent, label = context, getText("ContextMenu_Defecate") .. " (" .. (mn or "WC") .. ")"
    for _, o in pairs(context.options or {}) do
        if type(o) == "table" and o.name and names[o.name] and o.subOption then
            local ok, sub = pcall(function() return context:getSubMenu(o.subOption) end)
            if ok and sub then parent, label = sub, getText("ContextMenu_Defecate") end
            break
        end
    end

    local opt = parent:addOption(label, nil, nil)
    paperSubmenu(parent, opt, player, toilet)
    if DF and DF.playerDefecating then opt.notAvailable = true end
end

Events.OnFillWorldObjectContextMenu.Add(onFill)
