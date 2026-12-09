-- Inventory Desync Fix (B42 multiplayer) - client
-- In multiplayer the server owns every item; your game only shows the copy it receives. When an
-- action is cut half way (walking off, Esc, a zombie) or a bag is moved while its contents are being
-- re-sent, that copy can drift from the server's: items that are not really there (eggs, a cigarette)
-- or items in the wrong bag. Using them then fails silently because the server cannot find them.
-- This compares your inventory and the floor around you with the server's and corrects your copy:
-- automatically a moment after an action is cancelled or a nested-bag move, or on demand from the
-- right-click menu. Every difference found is written to the server log ("[InventoryDesyncFix]").
if not isClient() then return end
require "InventoryDesyncFix_Shared"
local IDF = InventoryDesyncFix

local WAIT_MS = 2500       -- quiet time after the last action before an automatic check
local MIN_GAP_MS = 6000    -- never more than one check every few seconds
local state = { dirty = false, lastEvent = 0, lastCheck = 0, token = 0, recent = {}, manual = false }

local function now() return getTimestampMs() end

local function remember(kind, action)
    local name = action and (action.Type or (getmetatable(action) and getmetatable(action).Type)) or "?"
    table.insert(state.recent, kind .. ":" .. tostring(name))
    while #state.recent > 6 do table.remove(state.recent, 1) end
end

local function busy(player)
    local q = ISTimedActionQueue.queues and ISTimedActionQueue.queues[player]
    if q and q.queue and #q.queue > 0 then return true end
    if player:hasTimedActions() then return true end
    local T = NCB42 and NCB42.Transfer
    if T and T.pending then
        for _, entry in pairs(T.pending) do
            if entry then return true end
        end
    end
    return false
end

function IDF.check(player, reason)
    player = player or getPlayer()
    if not player or player:isDead() then return end
    state.token = state.token + 1
    state.lastCheck = now()
    state.dirty = false
    local ids, parents = {}, {}
    IDF.snapshot(player:getInventory(), ids, parents, nil, nil, 0, 0)
    sendClientCommand(player, IDF.MODULE, "check", {
        token = state.token, ids = ids, parents = parents, floor = IDF.floorSnapshot(player),
        reason = reason or "auto", recent = table.concat(state.recent, ","),
    })
end

-- Remove an item from our copy only (it does not exist on the server).
local function dropGhost(player, item)
    if player:getPrimaryHandItem() == item then player:setPrimaryHandItem(nil) end
    if player:getSecondaryHandItem() == item then player:setSecondaryHandItem(nil) end
    pcall(function() if player:isEquippedClothing(item) then player:removeWornItem(item) end end)
    pcall(function() player:removeAttachedItem(item) end)
    local c = item:getContainer()
    if c then c:DoRemoveItem(item) end
end

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= IDF.MODULE or type(args) ~= "table" then return end
    local player = getPlayer()
    if not player then return end
    if command == "ghosts" and args.token == state.token then
        local n = 0
        if type(args.items) == "table" then
            local inv = player:getInventory()
            for _, id in ipairs(args.items) do
                local it = inv:getItemWithIDRecursiv(id)
                if it then dropGhost(player, it); n = n + 1 end
            end
        end
        if type(args.floor) == "table" then
            local cell = getCell()
            for _, row in ipairs(args.floor) do
                local sq = cell and cell:getGridSquare(row[1], row[2], row[3])
                if sq then
                    local wobs = sq:getWorldObjects()
                    for k = 4, #row do
                        for i = wobs:size() - 1, 0, -1 do
                            local wo = wobs:get(i)
                            if wo:getItem() and wo:getItem():getID() == row[k] then
                                sq:removeWorldObject(wo); n = n + 1
                                break
                            end
                        end
                    end
                end
            end
        end
        -- ghosts are gone: now the server can send what we are missing without "Dupe item ID"
        sendClientCommand(player, IDF.MODULE, "ready", { token = args.token })
        if n > 0 or (args.missing or 0) > 0 then
            ISInventoryPage.renderDirty = true
            pcall(function() HaloTextHelper.addText(player, getText("IGUI_IDF_Fixed", n + (args.missing or 0)), "", HaloTextHelper.getColorGreen()) end)
        elseif state.manual then
            pcall(function() HaloTextHelper.addText(player, getText("IGUI_IDF_AllGood"), "", HaloTextHelper.getColorGreen()) end)
        end
        state.manual = false
    end
end)

-- Automatic checks: after an action is cancelled, or after a nested-bag move by the server.
local function install()
    if IDF.installed then return end
    IDF.installed = true
    local origStop = ISBaseTimedAction.stop
    function ISBaseTimedAction:stop(...)
        if self.character and self.character == getPlayer() then
            state.dirty = true; state.lastEvent = now(); remember("stop", self)
        end
        return origStop(self, ...)
    end
    local origPerform = ISBaseTimedAction.perform
    function ISBaseTimedAction:perform(...)
        if self.character and self.character == getPlayer() then
            state.lastEvent = now(); remember("done", self)
        end
        return origPerform(self, ...)
    end
end
Events.OnGameStart.Add(install)

Events.OnServerCommand.Add(function(module, command)
    if module == "NestedContainersB42" and command == "result" then
        state.dirty = true; state.lastEvent = now(); table.insert(state.recent, "ncb42"); while #state.recent > 6 do table.remove(state.recent, 1) end
    end
end)

Events.OnTick.Add(function()
    if not state.dirty then return end
    local t = now()
    if t - state.lastEvent < WAIT_MS or t - state.lastCheck < MIN_GAP_MS then return end
    local player = getPlayer()
    if not player or busy(player) then state.lastEvent = t; return end
    IDF.check(player, "auto")
end)

-- On demand.
local function addOption(playerNum, context)
    if playerNum ~= 0 then return end
    local opt = context:addOption(getText("ContextMenu_IDF_Check"), nil, function()
        state.manual = true
        IDF.check(getPlayer(), "manual")
    end)
    pcall(function() opt.iconTexture = getTexture("media/ui/BetterContextMenuIcons/Info.png") end)
end
Events.OnFillWorldObjectContextMenu.Add(function(playerNum, context) addOption(playerNum, context) end)
Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context) addOption(playerNum, context) end)
