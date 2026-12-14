-- Base Computer - sorting: takes what is in the inbox containers and carries it to the storage that accepts
-- it. Storage is any furniture with storage settings (Manage Containers' format, set from the computer or
-- from Manage Containers).
-- The character does the work with the game's own walk and transfer actions, one trip per batch: as much
-- as fits in the inventory is collected, then delivered. Favourite items, bags with something inside and
-- anything the game does not allow to move are left alone.
require "BaseComputer/BC_Scan"
require "TimedActions/ISTimedActionQueue"
require "TimedActions/ISInventoryTransferUtil"
require "TimedActions/WalkToTimedAction"

local BC = BaseComputer
local Scan = BC.Scan
local Sort = {}
BC.Sort = Sort

Sort.MAX_ITEMS = 150

-- Every storage of the base: { live, accepts(item, category), specific, name }
function Sort.storages(profile, res, player)
    local out = {}
    for ckey, info in pairs(res.containers or {}) do
        local inbox = profile.rules and profile.rules[ckey] and profile.rules[ckey].role == "inbox"
        if info.mc and not inbox then
            local live = Scan.resolve(ckey)
            if live then
                local mc = info.mc
                out[#out + 1] = {
                    key = ckey, live = live, name = info.name, specific = mc.specific,
                    accepts = function(item, cat) return BC.Compat.mcAccepts(mc, item, cat) end,
                    room = live.container:getEffectiveCapacity(player) - live.container:getContentsWeight(),
                }
            end
        end
    end
    return out
end

function Sort.inboxes(profile, res)
    local out = {}
    for ckey, rule in pairs(profile.rules or {}) do
        if rule.role == "inbox" and res.containers and res.containers[ckey] then
            local live = Scan.resolve(ckey)
            if live then out[#out + 1] = { key = ckey, live = live, name = res.containers[ckey].name } end
        end
    end
    return out
end

local function movable(item)
    if item:isFavorite() or item:isEquipped() then return false end
    if item:isHidden() or item:isHumanCorpse() then return false end
    if isForceDropHeavyItem and isForceDropHeavyItem(item) then return false end
    if item:IsInventoryContainer() and not item:getInventory():getItems():isEmpty() then return false end
    return true
end

local function dist2(a, x, y)
    local dx, dy = a.live.square:getX() - x, a.live.square:getY() - y
    return dx * dx + dy * dy
end

-- Works out one trip. Returns plan = { pickups = { {inbox, items} }, drops = { {storage, items} },
-- moved, left, unmatched, full } or nil, reasonKey.
function Sort.plan(player, profile, res)
    local inboxes = Sort.inboxes(profile, res)
    if #inboxes == 0 then return nil, "UI_BC_SortNoInbox" end
    local storages = Sort.storages(profile, res, player)
    if #storages == 0 then return nil, "UI_BC_SortNoStorage" end

    local inv = player:getInventory()
    local carry = inv:getEffectiveCapacity(player) - inv:getContentsWeight()
    local plan = { pickups = {}, drops = {}, moved = 0, left = 0, unmatched = 0, full = 0 }
    local dropsByKey = {}
    local px, py = player:getX(), player:getY()

    for _, inbox in ipairs(inboxes) do
        BC.Compat.categorize(inbox.live.container)
        local picked = {}
        local items = inbox.live.container:getItems()
        for i = 0, items:size() - 1 do
            local item = items:get(i)
            if item and movable(item) then
                local cat = Scan.category(item)
                local w = item:getActualWeight()
                local best, bestScore
                local matched = false
                for _, st in ipairs(storages) do
                    if st.key ~= inbox.key and st.accepts(item, cat) then
                        matched = true
                        if st.room >= w and st.live.container:isItemAllowed(item) then
                            -- the most specific storage first, then the nearest
                            local score = st.specific * 100000 + dist2(st, px, py)
                            if not best or score < bestScore then best, bestScore = st, score end
                        end
                    end
                end
                if not matched then
                    plan.unmatched = plan.unmatched + 1
                elseif not best then
                    plan.full = plan.full + 1
                elseif plan.moved >= Sort.MAX_ITEMS or w > carry then
                    plan.left = plan.left + 1
                else
                    carry = carry - w
                    best.room = best.room - w
                    picked[#picked + 1] = item
                    local d = dropsByKey[best.key]
                    if not d then
                        d = { storage = best, items = {} }
                        dropsByKey[best.key] = d
                        plan.drops[#plan.drops + 1] = d
                    end
                    d.items[#d.items + 1] = item
                    plan.moved = plan.moved + 1
                end
            end
        end
        if #picked > 0 then plan.pickups[#plan.pickups + 1] = { inbox = inbox, items = picked } end
    end
    -- deliver the nearest storage first
    table.sort(plan.drops, function(a, b) return dist2(a.storage, px, py) < dist2(b.storage, px, py) end)
    return plan
end

local function walkTo(player, square)
    local target = luautils.getCorrectSquareForWall and luautils.getCorrectSquareForWall(player, square) or square
    local adjacent = AdjacentFreeTileFinder.Find(target, player)
    if not adjacent then return false end
    ISTimedActionQueue.add(ISWalkToTimedAction:new(player, adjacent))
    return true
end
Sort.walkTo = walkTo

-- Queues the trip. Returns the number of items that will be moved.
function Sort.run(player, plan)
    local inv = player:getInventory()
    ISTimedActionQueue.clear(player)
    local queued = 0
    for _, p in ipairs(plan.pickups) do
        if walkTo(player, p.inbox.live.square) then
            for _, item in ipairs(p.items) do
                local a = ISInventoryTransferUtil.newInventoryTransferAction(player, item, p.inbox.live.container, inv)
                if a then ISTimedActionQueue.add(a); queued = queued + 1 end
            end
        end
    end
    for _, d in ipairs(plan.drops) do
        if walkTo(player, d.storage.live.square) then
            for _, item in ipairs(d.items) do
                local a = ISInventoryTransferUtil.newInventoryTransferAction(player, item, inv, d.storage.live.container)
                if a then ISTimedActionQueue.add(a) end
            end
        end
    end
    return queued
end

---------------------------------------------------------------------------------------------------
-- Locating: highlight the furniture that holds an item, or walk to the nearest one
---------------------------------------------------------------------------------------------------
local lit = {}       -- { object, playerNum, untilMs }

local function now() return getTimestampMs() end

function Sort.highlight(player, places, seconds)
    local pn = player:getPlayerNum()
    local color = getCore():getGoodHighlitedColor()
    local untilMs = now() + (seconds or 12) * 1000
    local n = 0
    for _, p in ipairs(places) do
        if p.ckey then
            local live = Scan.resolve(p.ckey)
            if live and live.object then
                live.object:setHighlighted(pn, true, false)
                live.object:setHighlightColor(pn, color)
                live.object:setOutlineHighlight(pn, true)
                live.object:setOutlineHighlightCol(pn, color)
                lit[#lit + 1] = { object = live.object, pn = pn, untilMs = untilMs }
                n = n + 1
            end
        end
    end
    return n
end

local function clearExpired()
    if #lit == 0 then return end
    local t = now()
    for i = #lit, 1, -1 do
        local l = lit[i]
        if t >= l.untilMs then
            pcall(function()
                l.object:setHighlighted(l.pn, false)
                l.object:setOutlineHighlight(l.pn, false)
            end)
            table.remove(lit, i)
        end
    end
end
Events.OnTick.Add(clearExpired)

function Sort.goTo(player, place)
    local sq = place and getCell():getGridSquare(place.x, place.y, place.z)
    if not sq then return false end
    ISTimedActionQueue.clear(player)
    return walkTo(player, sq)
end
