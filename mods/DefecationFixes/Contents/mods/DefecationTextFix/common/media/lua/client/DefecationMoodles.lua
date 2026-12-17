-- Defecation Fixes (B42) - moodles instead of Defecation's status windows
-- With Moodle Framework active (our "Moodle Framework - Modern Status" or the original), the need to defecate and
-- diarrhoea are shown as moodles (Modern Status indicators when Modern Status is active) and Defecation's two
-- status windows are no longer shown (the "Defecation Status" key does nothing). Without Moodle Framework,
-- nothing changes. Only reads Defecation's values; nothing in the game is changed.
--
-- Need (player modData "Defecate", 0 to 0.6), same steps Defecation uses:
--   the moodle only shows from 0.4, when you can defecate (lvl2; Defecation's yellow step from 0.2 is not
--   shown, there is nothing to do yet),
--   lvl3 from 0.48 (with panic you may soil yourself), lvl4 from 0.57 (you may soil yourself);
--   with diarrhoea lvl3 and lvl4 start 0.06 earlier, as in Defecation.
-- Diarrhoea (modData "DSick"): lvl2 without pills (with how much faster the need grows now), lvl1 while
-- antidiarrheal pills work ("DVitaminTime", one unit per 10 game minutes) or while it is passing (food
-- sickness under 10: the need no longer grows faster, you only soil yourself sooner).

if not (MF and MF.createMoodle) then return end

local NEED, SICK = "DefecationNeed", "DefecationDiarrhea"
local MAX = 0.6

MF.createMoodle(NEED)
MF.createMoodle(SICK)
if MF.setDisplayName then
    MF.setDisplayName(NEED, "IGUI_DefecationFix_Need")
    MF.setDisplayName(SICK, "IGUI_DefecationFix_Diarrhea")
end

local function num(v) return type(v) == "number" and v or 0 end

-- Moodle Framework draws the description as plain text: <LINE> from the texts becomes a new line
local function lines(text)
    return (tostring(text):gsub("%s*<LINE>%s*", "\n"))
end

local function showNumbers()
    local ok, v = pcall(function()
        local DF = require("DefecationFunctions")
        return DF.options.ShowNumericStatus:getValue()
    end)
    return not ok or v ~= false
end

local function setup(m, name)
    if m.dfxReady then return end
    m.dfxReady = true
    local pic = getTexture("media/ui/" .. name .. ".png")
    for lvl = 1, 4 do
        if pic then m:setPicture(2, lvl, pic) end
        m:setTitle(2, lvl, getText("Moodles_" .. name .. "_Bad_lvl" .. lvl))
    end
end

local function update(player)
    if not player or player:isDead() then return end
    local n = player:getPlayerNum()
    local md = player:getModData()
    local d = math.max(0, math.min(MAX, num(md["Defecate"])))
    local sick = md["DSick"] == true
    local s = sick and 0.06 or 0

    local need = MF.getMoodle(NEED, n)
    if need then
        setup(need, NEED)
        -- value 1 (empty) .. 0 (full); bad moodle below the thresholds
        local function th(x) return 1 - x / MAX end
        need:setThresholds(th(0.57 - s), th(0.48 - s), th(0.4), th(0.4))
        need:setValue(th(d))
        local lvl = need:getLevel()
        if lvl > 0 then
            local desc = getText("Moodles_" .. NEED .. "_Bad_desc_lvl" .. lvl)
            if showNumbers() then
                desc = desc .. "\n" .. getText("Moodles_" .. NEED .. "_Percent", math.floor(d / MAX * 100 + 0.5))
            end
            need:setDescription(2, lvl, lines(desc))
        end
    end

    local dia = MF.getMoodle(SICK, n)
    if dia then
        setup(dia, SICK)
        local pills = num(md["DVitaminTime"])
        -- as Defecation does: with food sickness from 10 the need grows (sickness x2 + 2) times faster, at most
        -- 4; below 10 the diarrhoea is passing (it only makes you soil yourself sooner)
        local fs = 0
        pcall(function() fs = player:getStats():get(CharacterStat.FOOD_SICKNESS) / 100 end)
        if not sick then
            dia:setValue(0.5)
        elseif pills > 0 then
            dia:setValue(0.35)    -- level 1
            dia:setTitle(2, 1, getText("Moodles_" .. SICK .. "_Bad_lvl1"))
            local mins = math.floor(pills * 10)
            dia:setDescription(2, 1, lines(getText("Moodles_" .. SICK .. "_Bad_desc_lvl1", math.floor(mins / 60), mins % 60)))
        elseif fs < 0.1 then
            dia:setValue(0.35)    -- level 1: passing
            dia:setTitle(2, 1, getText("Moodles_" .. SICK .. "_Mild"))
            dia:setDescription(2, 1, lines(getText("Moodles_" .. SICK .. "_Mild_desc")))
        else
            dia:setValue(0.25)    -- level 2
            local x = math.min(4, fs * 2 + 2)
            local times = string.format("%.1f", x):gsub("%.", ",")
            dia:setDescription(2, 2, lines(getText("Moodles_" .. SICK .. "_Bad_desc_lvl2", times)))
        end
    end
end

local function updateAll()
    for i = 0, getNumActivePlayers() - 1 do
        local p = getSpecificPlayer(i)
        if p then pcall(update, p) end
    end
end

Events.EveryOneMinute.Add(updateAll)
Events.OnCreatePlayer.Add(function(_, player) pcall(update, player) end)

-- Defecation's windows: kept (Defecation still calls them) but never shown
local function hide(win)
    if type(win) ~= "table" or win.dfxHidden or not win.setVisible then return end
    win.dfxHidden = true
    ISUIElement.setVisible(win, false)
    win.setVisible = function(self) ISUIElement.setVisible(self, false) end
end

Events.OnGameStart.Add(function()
    local ok, DF = pcall(require, "DefecationFunctions")
    if not ok or type(DF) ~= "table" then return end
    pcall(hide, DF.DefecationWindow)
    pcall(hide, DF.DefecationStatusMini)
    updateAll()
end)
