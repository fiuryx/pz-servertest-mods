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

-- ---------------------------------------------------------------------------------------------------------------
-- Default layout, also once per player (Modern Status' global setting "msenLayoutV1"): two matrices.
--   * "Barras" (bottom right): the values as bars with their icon on the left, name and value always shown,
--     in the order of the old Simple Status list.
--   * "Moodles" (top right, where the game's moodles were): the game's moodles (this mod) and the moodles of
--     other mods (Moodle Framework - Modern Status) as circles, each shown only from level 2, when something
--     has to be done; the column closes up so there are no gaps.
-- Every other indicator is hidden (it can be shown again from Modern Status' list). It replaces the player's
-- earlier matrices that one time; after that everything can be changed and this mod never touches it again.

local LAYOUT_FLAG = "msenLayoutV1"

-- each entry: the indicator type, or several names for the same indicator in different Modern Status versions
local BARS = {
    "MS_HealthIndicator", "MS_EnduranceIndicator", "MS_FatigueIndicator", "MS_PainIndicator",
    "MS_HungerIndicator", "MS_ThirstIndicator", "ISMSENDefecateStatusIndicator", "ISBathroomNeedStatusIndicator",
    "MS_UnhappynessIndicator", "MS_StressIndicator", "MS_PanicIndicator", "MS_BoredomIndicator",
    "MS_SicknessIndicator", "ISMSENFoodSicknessStatusIndicator", "MS_DrunkennessIndicator",
    "ISMSENZombieInfectionStatusIndicator", "ISMSENZombieFeverStatusIndicator", "ISMSENNicotineStatusIndicator",
    "ISMSENAlcoholStatusIndicator", "MS_TemperatureIndicator", "ISMSENBodyHeatStatusIndicator",
    "MS_WetnessIndicator", "MS_DirtinessIndicator", "MS_WeightIndicator",
    { "MS_CarryWeightIndicator", "ISCarryWeightStatusIndicator" }, "MS_CalorieIndicator",
}

local BAR_W, BAR_H, BAR_STEP = 155, 16, 21
local MOODLE_SIZE, MOODLE_STEP = 40, 46

local function setInd(playerIndex, ind, key, value)
    ind[key] = value
    MSConfig.updateIndicatorConfig(playerIndex, ind:getType(), key, value)
end

local function buildLayout(playerIndex)
    local MM = MS_MatrixManager
    local inds = StatusWidget.indicators and StatusWidget.indicators[playerIndex]
    if not (MM and MM.createMatrix and inds and MSConfig.updateMatrixConfigBatch) then return false end
    local global = MSConfig.getGlobalConfig(playerIndex)
    if not global or global[LAYOUT_FLAG] == true then return true end

    -- members, in order
    local bars, moodles, used = {}, {}, {}
    for _, e in ipairs(BARS) do
        for _, t in ipairs(type(e) == "table" and e or { e }) do
            if inds[t] and not used[t] then bars[#bars + 1] = inds[t]; used[t] = true; break end
        end
    end
    for _, t in ipairs(MSEN and MSEN.moodleTypes or {}) do
        if inds[t] and not used[t] then moodles[#moodles + 1] = inds[t]; used[t] = true end
    end
    local mfOrder = (MF and MF.createdOrder) or {}
    for _, name in ipairs(mfOrder) do
        local t = "MF_" .. name
        if inds[t] and not used[t] then moodles[#moodles + 1] = inds[t]; used[t] = true end
    end
    for t, ind in pairs(inds) do   -- moodles added some other way
        if not used[t] and type(t) == "string" and t:sub(1, 3) == "MF_" then moodles[#moodles + 1] = ind; used[t] = true end
    end
    if #bars == 0 then return false end

    local W, H = getCore():getScreenWidth(), getCore():getScreenHeight()
    local barsMatrix = MM.createMatrix(playerIndex, getText("IGUI_MSEN_MatrixBars"))
    local moodleMatrix = MM.createMatrix(playerIndex, getText("IGUI_MSEN_MatrixMoodles"))
    if not barsMatrix or not moodleMatrix then return false end

    -- the player's earlier matrices go (their indicators are released first)
    for _, id in ipairs(MM.getMatrixIds(playerIndex)) do
        if id ~= barsMatrix and id ~= moodleMatrix then pcall(MM.deleteMatrix, playerIndex, id) end
    end

    MSConfig.updateMatrixConfigBatch(playerIndex, {
        mode = "horizontal", columns = 1, sortDirection = "rows", horizontalDirection = "right", verticalDirection = "down",
        x = W - BAR_W - 15, y = math.max(140, H - 60 - #bars * BAR_STEP), deltaX = BAR_W + 30, deltaY = BAR_STEP,
        width = BAR_W, height = BAR_H, showIcon = true, showName = true, alwaysShowValue = true, iconPosition = "left",
        compactHiddenIndicators = true, autoHide = false, autoHideThreshold = 0, hidden = false, locked = false,
    }, barsMatrix)
    MSConfig.updateMatrixConfigBatch(playerIndex, {
        mode = "circular", columns = 1, sortDirection = "rows", horizontalDirection = "left", verticalDirection = "down",
        x = W - MOODLE_SIZE - 12, y = 130, deltaX = MOODLE_STEP, deltaY = MOODLE_STEP,
        width = MOODLE_SIZE, height = MOODLE_SIZE, showIcon = true, showName = false, alwaysShowValue = false,
        compactHiddenIndicators = true, autoHide = true, autoHideThreshold = 30, hidden = false, locked = false,
    }, moodleMatrix)

    MSConfig.beginBulkUpdate(playerIndex)
    for t, ind in pairs(inds) do
        if not used[t] then
            if ind.matrixLinked then MM.setIndicatorMatrix(playerIndex, ind, nil, true) end
            setInd(playerIndex, ind, "hidden", true)
            ind:setVisible(false)
        end
    end
    for _, ind in ipairs(bars) do
        if ind.matrixLinked then MM.setIndicatorMatrix(playerIndex, ind, nil, true) end
        setInd(playerIndex, ind, "hidden", false)
        setInd(playerIndex, ind, "showIcon", true)
        setInd(playerIndex, ind, "showName", true)
        setInd(playerIndex, ind, "alwaysShowValue", true)
        setInd(playerIndex, ind, "iconPosition", "left")
        setInd(playerIndex, ind, "autoHide", false)
    end
    for _, ind in ipairs(moodles) do
        if ind.matrixLinked then MM.setIndicatorMatrix(playerIndex, ind, nil, true) end
        setInd(playerIndex, ind, "hidden", false)
        setInd(playerIndex, ind, "showIcon", true)
        setInd(playerIndex, ind, "showName", false)
        setInd(playerIndex, ind, "alwaysShowValue", false)
        setInd(playerIndex, ind, "autoHide", true)
        setInd(playerIndex, ind, "autoHideThreshold", 30)
    end
    MSConfig.endBulkUpdate(playerIndex, true)

    for _, ind in ipairs(bars) do MM.setIndicatorMatrix(playerIndex, ind, barsMatrix, true) end
    for _, ind in ipairs(moodles) do MM.setIndicatorMatrix(playerIndex, ind, moodleMatrix, true) end
    MM.setSelectedMatrixId(playerIndex, barsMatrix)
    MM.applyAllMatrixLayouts(playerIndex)

    MSConfig.updateGlobalConfig(playerIndex, LAYOUT_FLAG, true)
    -- the other "first time" steps of this mod and Moodle Framework - Modern Status are already covered
    for _, ind in pairs(inds) do
        local t = ind:getType()
        MSConfig.updateIndicatorConfig(playerIndex, t, "msenMatrixChecked", true)
        MSConfig.updateIndicatorConfig(playerIndex, t, "mfMatrixChecked", true)
        MSConfig.updateIndicatorConfig(playerIndex, t, "msenAutoHideSet", true)
        MSConfig.updateIndicatorConfig(playerIndex, t, "mfAutoHideSet", true)
    end
    print("[ModernStatusExtraNeeds] default layout: " .. #bars .. " bars, " .. #moodles .. " moodles")
    return true
end

-- after every mod has added its indicators and Modern Status has placed them
local pending = {}
local function onTick()
    local any = false
    for playerIndex, ticks in pairs(pending) do
        any = true
        if ticks <= 0 then
            pending[playerIndex] = nil
            local ok, err = pcall(buildLayout, playerIndex)
            if not ok then print("[ModernStatusExtraNeeds] layout: " .. tostring(err)) end
        else
            pending[playerIndex] = ticks - 1
        end
    end
    if not any then Events.OnTick.Remove(onTick) end
end

Events.OnCreatePlayer.Add(function(playerIndex)
    if not (StatusWidget and MSConfig and MS_MatrixManager) then return end
    pending[playerIndex] = 90
    Events.OnTick.Remove(onTick)
    Events.OnTick.Add(onTick)
end)
