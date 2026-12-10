-- Manage Containers: "put in assigned containers" uses the configured containers within the
-- radius, and the character walks to each one (nearest first) to put the items away.
require "ManageContainersRange/MCR_Core"
local R = ManageContainersRange

-- installed on game start, once every mod's Lua is loaded (our files load before Manage Containers')
local function install()
pcall(require, "ManageContainers/ISInventoryPaneContextMenu")
pcall(require, "ManageContainers/ConfigureContainer/ISConfigureContainerWindow")
if not ISInventoryPaneContextMenu or not ISInventoryPaneContextMenu.TransferItems or not ISConfigureContainerWindow
    or not ISConfigureContainerWindow.getContainerData then
    print("[ManageContainersRange] Manage Containers not found, hooks not installed")
    return
end
if R.mcInstalled then return end
R.mcInstalled = true

local origValid = ISInventoryPaneContextMenu.ValidNearbyContainers
local origTransfer = ISInventoryPaneContextMenu.TransferItems

local function configured(player)
    local uuid = ISConfigureContainerWindow:getStoredUUID(player, "playerContainerID", true)
    local out = {}
    for _, c in ipairs(R.nearbyContainers(player, false)) do
        local obj = c.obj
        local idx = obj:getContainerIndex(c.inv) + 1
        local data = ISConfigureContainerWindow.getContainerData(obj, idx, uuid)
        if data and data["containersFilters"] and data["containersFilters"][idx] and data["exclusiveSelection"] and data["exclusiveSelection"][idx] then
            local cats = {}
            for _, f in ipairs(data["containersFilters"][idx]) do cats[f] = true end
            local sel = data["exclusiveSelection"][idx]
            -- catSet: full-detail category keys, given by Manage Containers - Better Filters when it is active
            local catSet = data.mcbfSets and data.mcbfSets[idx]
            table.insert(out, { inv = c.inv, itemCats = cats, catSet = catSet, include = sel.Include or {}, exclude = sel.Exclude or {},
                remainingSpace = c.inv:getEffectiveCapacity(player) - c.inv:getContentsWeight(), assignedItems = {}, dist = c.dist })
        end
    end
    return out
end

-- the inventory buttons ask this often: cache the answer for a second
local validCache = {}
ISInventoryPaneContextMenu.ValidNearbyContainers = function(playerObj)
    if not R.enabled("ManageContainers") or not playerObj then return origValid(playerObj) end
    local now = getTimestampMs()
    local key = playerObj:getPlayerNum()
    local c = validCache[key]
    if c and now - c.t < 1000 then return c.v end
    local okc, list = pcall(configured, playerObj)
    local v = (okc and #list > 0) or origValid(playerObj)
    validCache[key] = { t = now, v = v }
    return v
end

local function flatten(items)
    local out = {}
    for _, b in ipairs(items or {}) do
        if instanceof(b, "InventoryItem") then table.insert(out, b)
        elseif b and b.items then
            for _, it in ipairs(ISInventoryPane.getActualItems(b.items)) do table.insert(out, it) end
        end
    end
    return out
end

local function accepts(c, item)
    local t = item:getFullType()
    if c.include[t] ~= nil then return true end
    if c.exclude[t] ~= nil then return false end
    if c.catSet and R.itemInSet then return R.itemInSet(c.catSet, item) == true end
    local cat = item:getDisplayCategory() or item:getCategory()
    return c.itemCats[cat] ~= nil
end

local function transfer(items, playerNum, unrestricted)
    local player = getSpecificPlayer(playerNum)
    local hotBar = getPlayerHotbar(playerNum)
    local conts = configured(player)
    if #conts == 0 then return origTransfer(items, playerNum, unrestricted) end
    -- most exclusive container first (fewest categories), like the original scoring
    for _, item in ipairs(flatten(items)) do
        local okItem = not item:isFavorite() and (unrestricted or (not item:isEquipped() and item:getType() ~= "KeyRing" and not (hotBar and hotBar:isInHotbar(item))))
        if okItem then
            local best, bestScore
            for _, c in ipairs(conts) do
                local w = item:getActualWeight()
                if c.remainingSpace > w and accepts(c, item) then
                    local n = 0
                    for _ in pairs(c.catSet or c.itemCats) do n = n + 1 end
                    local score = math.max(20 - n * 2, 0) * 1000 - (c.dist or 0)
                    if not best or score > bestScore then best, bestScore = c, score end
                end
            end
            if best then
                best.remainingSpace = best.remainingSpace - item:getActualWeight()
                table.insert(best.assignedItems, item)
            end
        end
    end
    -- containers are already nearest first: walk to each one and put its items in
    for _, c in ipairs(conts) do
        if #c.assignedItems > 0 then
            table.sort(c.assignedItems, function(a, b) return a:getActualWeight() < b:getActualWeight() end)
            if R.walkTo(player, c.inv) then
                for _, it in ipairs(c.assignedItems) do
                    ISTimedActionQueue.add(ISInventoryTransferAction:new(player, it, it:getContainer(), c.inv))
                end
            end
        end
    end
end

ISInventoryPaneContextMenu.TransferItems = function(items, playerNum, unrestricted)
    if not R.enabled("ManageContainers") then return origTransfer(items, playerNum, unrestricted) end
    local okt, err = pcall(transfer, items, playerNum, unrestricted)
    if not okt then
        print("[ManageContainersRange] " .. tostring(err))
        return origTransfer(items, playerNum, unrestricted)
    end
end
print("[ManageContainersRange] Manage Containers hooks installed")
end

Events.OnGameStart.Add(install)
