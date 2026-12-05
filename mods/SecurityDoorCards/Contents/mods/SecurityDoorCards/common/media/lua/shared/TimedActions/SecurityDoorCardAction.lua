-- Simple Lockpicking - Security Door Cards: picking a security door with a card.
-- The card is in the primary hand and the screwdriver (when needed) in the secondary hand, like
-- Simple Lockpicking. The result is decided in complete(), which runs on the server in multiplayer:
-- the door is unlocked and synced for everyone, or the card is used up. The player then gets a
-- message from the server (multiplayer) or straight away (singleplayer).
require "TimedActions/ISBaseTimedAction"
require "SecurityDoorCards"
local SDC = SecurityDoorCards

SecurityDoorCardAction = ISBaseTimedAction:derive("SecurityDoorCardAction")

function SecurityDoorCardAction:isValid()
    if not self.door or not SDC.isSecurityDoor(self.door) then return false end
    if not SDC.isTool(self.character:getPrimaryHandItem()) then return false end
    if SDC.option("RequireScrewdriver", true) and not SDC.isScrewdriver(self.character:getSecondaryHandItem()) then
        return false
    end
    return true
end

function SecurityDoorCardAction:waitToStart()
    self.character:faceThisObject(self.door)
    return self.character:shouldBeTurning()
end

function SecurityDoorCardAction:update()
    self.character:faceThisObject(self.door)
end

function SecurityDoorCardAction:start()
    pcall(function() self.character:getEmitter():playSound("PickLock", self.door) end)
    self:setActionAnim(CharacterActionAnims.InsertBullets)
end

function SecurityDoorCardAction:stop()
    ISBaseTimedAction.stop(self)
end

function SecurityDoorCardAction:perform()
    ISBaseTimedAction.perform(self)
end

local function unlock(door)
    door:setLockedByKey(false)
    door:setIsLocked(false)
    pcall(function() door:setLocked(false) end)
    door:syncIsoObject(false, 0, nil, nil)
    local ok, list = pcall(buildUtil.getDoubleDoorObjects, door)
    if ok and list then
        for i = 1, #list do
            local o = list[i]
            o:setLockedByKey(false)
            pcall(function() o:setIsLocked(false) end)
            o:syncIsoObject(false, 0, nil, nil)
        end
    end
end

-- result to the player: "ok", "fail" or "broke"
function SDC.tellResult(character, result)
    if result == "ok" then
        pcall(function() character:getEmitter():playSound("UnlockDoor") end)
        character:Say(getText("IGUI_SDC_Unlocked"))
    elseif result == "broke" then
        pcall(function() character:getEmitter():playSound("SnapPaperclip") end)
        character:Say(getText("IGUI_SDC_CardBroke"))
    else
        character:Say(getText("IGUI_SDC_Fail"))
    end
end

function SecurityDoorCardAction:complete()
    local card = self.character:getPrimaryHandItem()
    if not SDC.isTool(card) then return false end
    local fail = SDC.option("FailChance", 25)
    if SDC.hasBurglar(self.character) then
        fail = fail - (SDC.simpleOption("BurglarBonus", 0) or 0)
    end
    fail = math.max(0, math.min(100, fail))
    local result
    if fail > 0 and ZombRand(100) < fail then
        result = "fail"
        if SDC.option("LoseCardOnFail", true) then
            result = "broke"
            local c = card:getContainer() or self.character:getInventory()
            pcall(function() self.character:removeFromHands(card) end)
            c:Remove(card)
            if isServer() then sendRemoveItemFromContainer(c, card) end
        end
    else
        result = "ok"
        unlock(self.door)
    end
    if isServer() then
        sendServerCommand(self.character, "SecurityDoorCards", "result", { result = result })
    else
        SDC.tellResult(self.character, result)
    end
    return true
end

function SecurityDoorCardAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    local speed = SDC.simpleOption("ActionSpeedMult", 1.0) or 1.0
    if speed <= 0 then speed = 1.0 end
    return math.max(1, math.floor(300 / speed * (SDC.option("TimeMult", 1.0) or 1.0)))
end

function SecurityDoorCardAction:new(character, door)
    local o = ISBaseTimedAction.new(self, character)
    o.door = door
    o.stopOnWalk = true
    o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o
end
