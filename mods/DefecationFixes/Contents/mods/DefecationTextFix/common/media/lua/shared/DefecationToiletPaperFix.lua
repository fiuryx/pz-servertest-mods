-- Defecation Fixes (B42) - part 7: toilets need toilet paper (or a rag) too
-- The Defecation mod uses nothing when you defecate on a toilet. With this fix the toilet option asks
-- for the same items as defecating outside (see client/DefecationToiletFix.lua) and, when the action
-- completes, uses them up: toilet paper loses a fifth of the roll, tissues, napkins and paper are
-- gone, and a rag (ripped sheets) is rinsed in the toilet and stays clean.
-- Outside a toilet the mod itself already uses the item (a rag comes back dirty).
-- complete() runs on the server in multiplayer, so this file is shared.

local function consume(action)
    local chr, item = action.character, action.toiletPaper
    if not chr or not item then return end
    local t = item:getType()
    if t == "RippedSheets" then return end            -- rinsed in the toilet: stays clean
    local inv = chr:getInventory()
    if t == "ToiletPaper" then
        local tp = inv:getItemById(item:getID()) or inv:getFirstTypeRecurse("ToiletPaper")
        if tp then
            tp:setCurrentUsesFloat(math.max(0, tp:getCurrentUsesFloat() - 0.2))
            tp:syncItemFields()
        end
        return
    end
    local real = inv:getItemById(item:getID()) or item
    local c = real:getContainer() or inv
    c:Remove(real)
    sendRemoveItemFromContainer(c, real)
end

local function install()
    local A = rawget(_G, "DefecationAction")
    if not A or A._DFToiletPaper then return end
    A._DFToiletPaper = true
    local orig = A.complete
    A.complete = function(self, ...)
        local r = orig and orig(self, ...)
        if self.toiletObject ~= nil and not self.pooSelf then
            local ok, err = pcall(consume, self)
            if not ok then print("[DefecationFixes] " .. tostring(err)) end
        end
        if orig == nil then return true end
        return r
    end
end

install()
Events.OnGameBoot.Add(install)
Events.OnGameStart.Add(install)
if Events.OnServerStarted then Events.OnServerStarted.Add(install) end
