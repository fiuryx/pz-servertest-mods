-- Rake Feathers & Shovel Dung: gathers the feathers (rake) or the animal dung (shovel) lying on the ground around a
-- square into a bag or sack the character carries. complete() runs on the server in multiplayer.
require "TimedActions/ISBaseTimedAction"

AnimalPenCleanup = AnimalPenCleanup or {}
local A = AnimalPenCleanup

A.RAKES = { LeafRake = true, Rake = true }
A.BAG_WORDS = { "garbagebag", "sandbag", "sack", "plasticbag", "bag" }

local function hasTag(item, name)
    local tag = ItemTag and ItemTag[name]
    return tag ~= nil and item:hasTag(tag)
end

function A.isRake(item)
    return item ~= nil and A.RAKES[item:getType()] == true and not item:isBroken()
end

function A.isShovel(item)
    return item ~= nil and not A.RAKES[item:getType()] and hasTag(item, "TAKE_DUNG") and not item:isBroken()
end

function A.isFeather(item)
    return hasTag(item, "FEATHER") or string.find(item:getType(), "Feather", 1, true) ~= nil
end

function A.isDung(item)
    if string.sub(item:getType(), 1, 5) == "Dung_" then return true end
    local s = item:getScriptItem()
    local ok, v = pcall(function() return s.isDung end)
    return ok and v == true
end

function A.matches(kind, item)
    if not item then return false end
    if kind == "feathers" then return A.isFeather(item) end
    return A.isDung(item)
end

-- a bag or sack carried in the hands or in the main inventory (not one worn on the body)
function A.findBag(character)
    local best, bestRank
    local function consider(item)
        if not item or not instanceof(item, "InventoryContainer") then return end
        local worn = character:getWornItems()
        for i = 0, worn:size() - 1 do
            if worn:get(i):getItem() == item then return end
        end
        local t = string.lower(item:getType())
        local rank = #A.BAG_WORDS + 1
        for i, w in ipairs(A.BAG_WORDS) do
            if string.find(t, w, 1, true) then rank = i; break end
        end
        if rank > #A.BAG_WORDS then return end
        if not best or rank < bestRank then best, bestRank = item, rank end
    end
    consider(character:getPrimaryHandItem())
    consider(character:getSecondaryHandItem())
    local items = character:getInventory():getItems()
    for i = 0, items:size() - 1 do consider(items:get(i)) end
    return best
end

function A.findTool(character, kind)
    local test = kind == "feathers" and A.isRake or A.isShovel
    local p = character:getPrimaryHandItem()
    if test(p) then return p end
    return character:getInventory():getFirstEvalRecurse(test)
end

local function itemsOn(s, kind, out)
    local wobs = s:getWorldObjects()
    for i = 0, wobs:size() - 1 do
        local wo = wobs:get(i)
        if A.matches(kind, wo:getItem()) then table.insert(out, wo) end
    end
end

-- world items to gather on the squares within `radius` of sq
function A.targets(sq, kind, radius)
    local out = {}
    if not sq then return out end
    local cell = getCell()
    for x = sq:getX() - radius, sq:getX() + radius do
        for y = sq:getY() - radius, sq:getY() + radius do
            local s = cell:getGridSquare(x, y, sq:getZ())
            if s then itemsOn(s, kind, out) end
        end
    end
    return out
end

local function sv() return SandboxVars and SandboxVars.AnimalPenCleanup or {} end

function A.radius()
    local r = tonumber(sv().Radius) or 8
    if r < 1 then r = 1 elseif r > 30 then r = 30 end
    return math.floor(r)
end

-- the animal zone (and the zones joined to it) holding sq, when there is one and the option is on
function A.animalZones(sq)
    if sv().UseAnimalZone == false or not sq or not DesignationZoneAnimal then return nil end
    local ok, zone = pcall(DesignationZoneAnimal.getZone, sq:getX(), sq:getY(), sq:getZ())
    if not ok or not zone then return nil end
    local list
    ok, list = pcall(DesignationZoneAnimal.getAllDZones, ArrayList.new(), zone, nil)
    local zones = {}
    if ok and list and list:size() > 0 then
        for i = 0, list:size() - 1 do table.insert(zones, list:get(i)) end
    else
        table.insert(zones, zone)
    end
    return zones
end

-- everything to gather for a click on sq: the whole animal zone, or the squares within the radius
function A.areaTargets(sq, kind)
    local zones = A.animalZones(sq)
    if not zones then return A.targets(sq, kind, A.radius()), false end
    local out, seen = {}, {}
    local cell = getCell()
    for _, z in ipairs(zones) do
        for x = z:getX(), z:getX() + z:getW() - 1 do
            for y = z:getY(), z:getY() + z:getH() - 1 do
                local key = x .. "," .. y
                if not seen[key] then
                    seen[key] = true
                    local s = cell:getGridSquare(x, y, sq:getZ())
                    if s then itemsOn(s, kind, out) end
                end
            end
        end
    end
    return out, true
end

ISAnimalPenCleanup = ISBaseTimedAction:derive("ISAnimalPenCleanup")

function ISAnimalPenCleanup:isValid()
    return self.tool ~= nil and self.bag ~= nil and self.character:getInventory():containsRecursive(self.bag)
end

function ISAnimalPenCleanup:waitToStart()
    self.character:faceLocation(self.square:getX(), self.square:getY())
    return self.character:shouldBeTurning()
end

function ISAnimalPenCleanup:update()
    self.character:faceLocation(self.square:getX(), self.square:getY())
    self.character:setMetabolicTarget(Metabolics.LightWork)
end

function ISAnimalPenCleanup:start()
    self:setActionAnim("ScrubFloor_Mop")
    self:setOverrideHandModels(self.tool, nil)
    self.sound = self.character:playSound("CleanBloodScrub")
end

function ISAnimalPenCleanup:stopSound()
    if self.sound and self.character:getEmitter():isPlaying(self.sound) then
        self.character:stopOrTriggerSound(self.sound)
    end
end

function ISAnimalPenCleanup:stop()
    self:stopSound()
    ISBaseTimedAction.stop(self)
end

function ISAnimalPenCleanup:perform()
    self:stopSound()
    ISInventoryPage.renderDirty = true
    ISBaseTimedAction.perform(self)
end

function ISAnimalPenCleanup:complete()
    local inv = self.bag:getItemContainer()
    if not inv then return false end
    for _, wo in ipairs(A.targets(self.square, self.kind, 1)) do
        local item = wo:getItem()
        if not inv:hasRoomFor(self.character, item) then break end
        local sq = wo:getSquare()
        if sq then sq:transmitRemoveItemFromSquare(wo) end
        wo:removeFromWorld()
        wo:removeFromSquare()
        wo:setSquare(nil)
        item:setWorldItem(nil)
        inv:AddItem(item)
        sendAddItemToContainer(inv, item)
    end
    return true
end

function ISAnimalPenCleanup:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    return 40 + 12 * math.min(20, self.count or 1)
end

function ISAnimalPenCleanup:new(character, square, kind, tool, bag, count)
    local o = ISBaseTimedAction.new(self, character)
    o.square = square
    o.kind = kind
    o.tool = tool
    o.bag = bag
    o.count = count
    o.maxTime = o:getDuration()
    o.stopOnWalk = true
    o.stopOnRun = true
    return o
end
