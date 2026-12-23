-- Simple Lockpicking - Security Door Cards (B42)
-- Security doors are the doors whose tile has the "forceLocked" property (military bases, prisons,
-- hospitals...): the game always keeps them locked and gives them 2000 health. Simple Lockpicking
-- picks every door with a paperclip; with this add-on security doors need a card instead (ID card,
-- camera film, credit card, stolen credit card or badge, each one can be turned off in the sandbox options). Cards on the
-- Survival Key Ring are found too. Normal doors and vehicles are left to Simple Lockpicking.
SecurityDoorCards = SecurityDoorCards or {}
local SDC = SecurityDoorCards

-- ID cards first: they are the ones a player misses least if one snaps
SDC.CARDS = {
    { type = "Base.IDcard_Stolen", option = "AllowIDCard" },
    { type = "Base.IDcard", option = "AllowIDCard" },
    { type = "Base.IDcard_Male", option = "AllowIDCard" },
    { type = "Base.IDcard_Female", option = "AllowIDCard" },
    { type = "Base.IDcard_Blank", option = "AllowIDCard" },
    { type = "Base.CameraFilm", option = "AllowCameraFilm" },
    { type = "Base.CreditCard_Stolen", option = "AllowStolenCard" },
    { type = "Base.CreditCard", option = "AllowCreditCard" },
    { type = "Base.Badge", option = "AllowBadge" },
}

function SDC.option(name, default)
    local ok, v = pcall(function() return getSandboxOptions():getOptionByName("SecurityDoorCards." .. name):getValue() end)
    if ok and v ~= nil then return v end
    return default
end

function SDC.simpleOption(name, default)
    local ok, v = pcall(function() return getSandboxOptions():getOptionByName("simpleLockpicking." .. name):getValue() end)
    if ok and v ~= nil then return v end
    return default
end

function SDC.isSecurityDoor(door)
    if not door or not instanceof(door, "IsoDoor") then return false end
    local ok, r = pcall(function() return door:getProperties():has("forceLocked") end)
    return ok and r == true
end

function SDC.enabled()
    return SDC.option("Enabled", true) == true
end

-- is this item a card the options accept (paperclip too when allowed)?
function SDC.isTool(item)
    if not item then return false end
    local t = item:getFullType()
    for _, c in ipairs(SDC.CARDS) do
        if t == c.type then return SDC.option(c.option, true) == true end
    end
    if t == "Base.Paperclip" then return SDC.option("AllowPaperclip", false) == true end
    return false
end

-- first accepted card in the inventory, bags and key rings included (paperclip last, when allowed)
function SDC.findTool(inv)
    for _, c in ipairs(SDC.CARDS) do
        if SDC.option(c.option, true) == true then
            local it = inv:getFirstTypeRecurse(c.type)
            if it then return it end
        end
    end
    if SDC.option("AllowPaperclip", false) == true then
        return inv:getFirstTypeRecurse("Paperclip")
    end
    return nil
end

function SDC.isScrewdriver(item)
    if not item then return false end
    local ok, r = pcall(function() return item:hasTag(ItemTag.get(ResourceLocation.of("Screwdriver"))) end)
    if ok and r then return true end
    ok, r = pcall(function() return item:hasTag(ItemTag.SCREWDRIVER) end)
    return ok and r == true
end

function SDC.findScrewdriver(inv)
    local ok, r = pcall(function() return inv:getFirstTagRecurse(ItemTag.get(ResourceLocation.of("Screwdriver"))) end)
    if ok and r then return r end
    ok, r = pcall(function() return inv:getFirstTagRecurse(ItemTag.SCREWDRIVER) end)
    return ok and r or nil
end

function SDC.hasBurglar(character)
    local ok, r = pcall(function() return character:hasTrait(CharacterTrait.get(ResourceLocation.of("Burglar"))) end)
    if ok and r then return true end
    ok, r = pcall(function() return character:hasTrait(CharacterTrait.BURGLAR) end)
    return ok and r == true
end
