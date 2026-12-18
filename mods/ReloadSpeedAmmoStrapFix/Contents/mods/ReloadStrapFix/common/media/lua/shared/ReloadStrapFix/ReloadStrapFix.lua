-- Reload Speed Ammo Strap Fix
-- Vanilla ISReloadWeaponAction.setReloadSpeed checks the worn ammo strap with strap:getClothingItemName() even
-- when no strap is worn: if the character has equipped gear tagged to speed up reloads (a vest, pouch or bandolier
-- from a mod) of another kind than the gun (fast shells with a pistol, fast magazines with a shotgun...), strap is
-- nil and the reload or unload errors ("getClothingItemName of non-table: null"). With no strap worn the speed is
-- worked out here with the same rules and a safe strap check; with a strap the installed function runs as always.
local function safeSpeed(character, rack)
    local speed = 0.8
    if rack then
        speed = speed + character:getPerkLevel(Perks.Reloading) * 0.04
    else
        speed = speed + character:getPerkLevel(Perks.Reloading) * 0.10
        speed = speed - character:getMoodles():getMoodleLevel(MoodleType.PANIC) * 0.05
    end
    local gun = character:getPrimaryHandItem()
    local strap = character:getWornItem(ItemBodyLocation.AMMO_STRAP)
    local strapName = strap and strap:getClothingItem() and strap:getClothingItemName() or nil
    local function has(tag) return character:hasEquippedTag(tag) or character:hasWornTag(tag) end
    local found = false
    if gun and gun.getAmmoType then
        if gun:getAmmoType() == AmmoType.SHOTGUN_SHELLS then
            found = has(ItemTag.RELOAD_FAST_SHELLS) or strapName == "AmmoStrap_Shells"
        elseif gun:getMagazineType() then
            found = has(ItemTag.RELOAD_FAST_MAGAZINES)
        else
            found = has(ItemTag.RELOAD_FAST_BULLETS) or strapName == "AmmoStrap_Bullets"
        end
    end
    if found then speed = speed * 1.15 end
    local vehicle = character:getVehicle()
    if vehicle and vehicle:getDriver() == character then speed = speed * 0.8 end
    character:setVariable("ReloadSpeed", speed)
end

local function install()
    if not ISReloadWeaponAction or not ISReloadWeaponAction.setReloadSpeed then
        pcall(require, "TimedActions/ISReloadWeaponAction")
    end
    if not ISReloadWeaponAction or not ISReloadWeaponAction.setReloadSpeed then return end
    if ISReloadWeaponAction._ReloadStrapFix then return end
    ISReloadWeaponAction._ReloadStrapFix = true
    local orig = ISReloadWeaponAction.setReloadSpeed
    ISReloadWeaponAction.setReloadSpeed = function(character, rack)
        local strap = character and character:getWornItem(ItemBodyLocation.AMMO_STRAP)
        if strap then return orig(character, rack) end
        return safeSpeed(character, rack)
    end
    print("[ReloadStrapFix] installed")
end

install()
Events.OnGameBoot.Add(install)
Events.OnGameStart.Add(install)
if Events.OnServerStarted then Events.OnServerStarted.Add(install) end
