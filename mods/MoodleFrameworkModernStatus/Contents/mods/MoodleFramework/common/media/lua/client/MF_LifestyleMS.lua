-- Moodle Framework - Modern Status (B42): Lifestyle: Hobbies moodles in Modern Status
-- Lifestyle draws its moodles (beauty, music, party, homesick, comfort...) in a column of its own. With Modern
-- Status active they become moodles of this framework, so Modern Status shows them as indicators like the rest,
-- and Lifestyle's column draws nothing (its moodles keep working: Lifestyle still updates them, only the drawing
-- is skipped). The ones Modern Status already shows with its own indicator (bladder, hygiene) are left to it.
-- Without Modern Status nothing changes: Lifestyle's column stays as it is.
-- Same rules as Lifestyle: level from the value (0.15 / 0.3 / 0.5 / 0.7), same icons, titles and descriptions.

local function active(id)
    local ok, res = pcall(function() return getActivatedMods():contains(id) end)
    return ok and res == true
end

local function modernStatus()
    return StatusWidget ~= nil and MSConfig ~= nil and MS_StatusIndicator ~= nil
end

-- Lifestyle moodle -> Modern Status indicator class that already shows it
local COVERED = {
    BladderNeed = "ISBathroomNeedStatusIndicator",
    HygieneBad = "ISHygieneNeedStatusIndicator",
    HygieneGood = "ISHygieneNeedStatusIndicator",
}

local PREFIX = "LS_"
local list = {}      -- { name, align = 1 good / 2 bad, tiers, icon }

local function lsLevel(v)
    v = tonumber(v) or 0
    if v >= 0.7 then return 4 elseif v >= 0.5 then return 3 elseif v >= 0.3 then return 2 elseif v >= 0.15 then return 1 end
    return 0
end

local texCache = {}
local function icon(file)
    if texCache[file] == nil then
        texCache[file] = getTexture("media/ui/moodles/128/" .. file) or getTexture("media/ui/moodles/" .. file) or false
    end
    return texCache[file] or nil
end

-- same choice of icon and texts as Lifestyle (LSMoodleManager getMoodleIconText)
local function iconAndText(d, lvl, md)
    local n, tiers, mode = d.name, d.tiers, d.icon
    local file, title, desc = n .. ".png", "Moodles_" .. n .. "_L1", "Moodles_" .. n .. "_L1_desc"
    if mode ~= 3 then
        if lvl == 4 and (tiers == 3 or mode == 1) then
            file, title, desc = n .. "3.png", "Moodles_" .. n .. "_L4", "Moodles_" .. n .. "_L4_desc"
        elseif lvl >= 3 and (tiers >= 2 or mode == 1) then
            file, title, desc = n .. "2.png", "Moodles_" .. n .. "_L3", "Moodles_" .. n .. "_L3_desc"
        elseif lvl >= 2 and (tiers >= 1 or mode == 1) then
            file, title, desc = n .. "1.png", "Moodles_" .. n .. "_L2", "Moodles_" .. n .. "_L2_desc"
        end
        if mode == 1 then file = n .. ".png"
        elseif mode == 2 then title, desc = "Moodles_" .. n .. "_L1", "Moodles_" .. n .. "_L1_desc" end
    end
    local add = ""
    if n == "WasTaughtSkill" and md.WasTaughtLast then add = " (" .. getText("IGUI_perks_" .. tostring(md.WasTaughtLast)) .. ")" end
    return icon(file), getText(title) .. add, getText(desc)
end

local function update(player)
    if not player or player:isDead() then return end
    local md = player:getModData()
    local data = md.LSMoodles
    if type(data) ~= "table" then return end
    local n = player:getPlayerNum()
    for _, d in ipairs(list) do
        local m = MF.getMoodle(PREFIX .. d.name, n)
        local e = data[d.name]
        if m and type(e) == "table" then
            local lvl = lsLevel(e.Value)
            if lvl == 0 then
                if m:getValue() ~= 0.5 then m:setValue(0.5) end
            else
                local pic, title, desc = iconAndText(d, lvl, md)
                if pic then m:setPicture(d.align, lvl, pic) end
                m:setTitle(d.align, lvl, title)
                m:setDescription(d.align, lvl, desc)
                -- good: 0.65 / 0.75 / 0.85 / 0.95, bad: 0.35 / 0.25 / 0.15 / 0.05 (default thresholds)
                local v = d.align == 1 and (0.55 + lvl * 0.1) or (0.45 - lvl * 0.1)
                if math.abs(m:getValue() - v) > 0.001 then m:setValue(v) end
            end
        end
    end
end

-- Lifestyle's moodle elements keep running (they update the moodle levels Lifestyle uses) but draw nothing
local muted = setmetatable({}, { __mode = "k" })
local function noop() end
local function muteColumn()
    local ui = UIManager.getUI()
    if not ui then return end
    for i = 0, ui:size() - 1 do
        local el = ui:get(i)
        local t = el and el.getTable and el:getTable()
        if type(t) == "table" and t.Type == "ISMoodles" and t.mouseOverMoodle and not muted[t] then
            muted[t] = true
            t.drawTextureScaled = noop
            t.drawTexture = noop
            t.drawRect = noop
            t.drawText = noop
            t.drawTextRight = noop
            t.mouseOverMoodle = noop
        end
    end
end

local ticks = 0
local function onTick()
    ticks = ticks + 1
    if ticks % 20 ~= 0 then return end
    if ticks % 300 == 0 then pcall(muteColumn) end
    for i = 0, getNumActivePlayers() - 1 do
        local p = getSpecificPlayer(i)
        if p then pcall(update, p) end
    end
end

local function start()
    if not (MF and MF.createMoodle) or not modernStatus() or not active("LifestyleHobbies") then return end
    local ok, props = pcall(require, "Properties/MoodleProperties")
    if not ok or type(props) ~= "table" then return end
    for _, v in ipairs(props) do
        local cls = v.name and COVERED[v.name]
        if v.name and not (cls and _G[cls]) then
            local d = { name = v.name, align = v.Alignment == "Good" and 1 or 2, tiers = tonumber(v.Tiers) or 0, icon = tonumber(v.Icon) or 0 }
            table.insert(list, d)
            MF.createMoodle(PREFIX .. d.name)
            if MF.setDisplayName then MF.setDisplayName(PREFIX .. d.name, "Lifestyle: " .. getText("Moodles_" .. d.name .. "_L1")) end
        end
    end
    if #list == 0 then return end
    MF.lifestyleInModernStatus = true
    Events.OnTick.Add(onTick)
    Events.OnCreatePlayer.Add(function() ticks = 0; pcall(muteColumn) end)
    Events.OnGameStart.Add(function() pcall(muteColumn) end)
end

-- before the players are created, so Modern Status makes their indicators with the rest
Events.OnGameBoot.Add(function()
    local ok, err = pcall(start)
    if not ok then print("[MoodleFramework-MS] Lifestyle: " .. tostring(err)) end
end)
