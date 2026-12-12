-- Modern Status - Extra Needs (B42) - defaults
-- Once per player, the first time they play with this mod: turns on Modern Status' "Hide Vanilla Moodles", so
-- the game's moodles (and Moodles in Lua's) are left to Modern Status' indicators from the start. Modern Status
-- itself starts with it off. It is only a starting value: the player can turn it back on or off from Modern
-- Status' global settings (right click the Health button) or its key, and this mod never touches it again.

local FLAG = "msenDefaultsApplied"

local function applyDefaults(playerIndex)
    if not (MSConfig and MSConfig.getGlobalConfig and MSConfig.updateGlobalConfig) then return end
    local global = MSConfig.getGlobalConfig(playerIndex)
    if not global or global[FLAG] == true then return end
    MSConfig.updateGlobalConfig(playerIndex, FLAG, true)
    if global.hideOriginalMoodles == true or global.hideVanillaMoodles == true then return end
    MSConfig.updateGlobalConfig(playerIndex, "hideOriginalMoodles", true)
    local control = StatusWidget.globalControls and StatusWidget.globalControls[playerIndex]
    if control and control.applyHideOriginalMoodles then
        control:applyHideOriginalMoodles(true)
        -- same as Modern Status on load: keep applying it while other moodle mods finish building their UI
        if StatusWidget.pendingMoodleVisibility then
            StatusWidget.pendingMoodleVisibility[playerIndex] = { control = control, shouldHide = true, ticks = 180 }
        end
    end
end

Events.OnGameBoot.Add(function()
    if not (StatusWidget and StatusWidget.createUI) then return end
    local oldCreateUI = StatusWidget.createUI
    StatusWidget.createUI = function(playerIndex, player)
        oldCreateUI(playerIndex, player)
        local ok, err = pcall(applyDefaults, playerIndex)
        if not ok then print("[ModernStatusExtraNeeds] defaults: " .. tostring(err)) end
    end
end)
