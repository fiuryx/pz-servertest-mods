-- Moodle Framework - Modern Status (B42)
-- Our own moodle framework, written from scratch, with the same public API as Moodle Framework (mod id and file
-- name "MF_ISMoodle" too), so mods made for it keep working unchanged:
--   require "MF_ISMoodle"; MF.createMoodle(name); MF.getMoodle(name[, playerNum]):setValue(0..1)
--   moodle:setThresholds(bad4, bad3, bad2, bad1, good1, good2, good3, good4), getValue, getLevel,
--   getGoodBadNeutral (0 neutral, 1 good, 2 bad), setTitle / setDescription / setPicture / setBackground
--   (goodBadNeutral, level, value), setChevronCount, setChevronIsUp, doWiggle, getTitle, getDescription,
--   getPicture, suspend, activate.
-- Default thresholds: bad 0.4/0.3/0.2/0.1 and good 0.6/0.7/0.8/0.9 (0.5 is neutral). Texts default to the
-- translations Moodles_<name>_Good_lvlN / _Bad_lvlN and _desc_lvlN, the picture to media/ui/<size>/<name>.png
-- or media/ui/<name>.png.
-- Shown as Modern Status indicators when Modern Status is active (MF_ModernStatus.lua), otherwise as moodles in
-- the usual column, under the game's moodles (drawn here).

MF = MF or {}
MF.MoodlesStorage = MF.MoodlesStorage or {}     -- [playerNum][name] = moodle
MF.createdMoodleTypes = MF.createdMoodleTypes or {}
MF.createdOrder = MF.createdOrder or {}         -- names in creation order
MF.displayNames = MF.displayNames or {}         -- optional: name -> translation key or text for indicator lists
MF.TooLargeValue = 100000
MF.verbose = false

-- ---------------------------------------------------------------------------------------------------------
-- Moodle object (no UI of its own: drawn by the column below or by Modern Status)
-- ---------------------------------------------------------------------------------------------------------
local Moodle = {}
Moodle.__index = Moodle
MF.ISMoodle = Moodle

local function grid()
    return { [1] = {}, [2] = {} }
end

function Moodle:new(name, character)
    local o = setmetatable({}, self)
    o.name = name
    o.char = character
    o.playerNum = character and character:getPlayerNum() or 0
    o.value = 0.5
    o.disable = false
    o.chevronCount = 0
    o.chevronIsUp = true
    o.title, o.desc, o.pics, o.bkg = grid(), grid(), grid(), grid()
    o.wiggle = 0
    o:setThresholds(0.1, 0.2, 0.3, 0.4, 0.6, 0.7, 0.8, 0.9)
    MF.MoodlesStorage[o.playerNum] = MF.MoodlesStorage[o.playerNum] or {}
    MF.MoodlesStorage[o.playerNum][name] = o
    return o
end

function Moodle:setThresholds(bad4, bad3, bad2, bad1, good1, good2, good3, good4)
    -- a missing threshold means "never": it takes the next stronger one, or an unreachable value
    good4 = good4 or MF.TooLargeValue
    good3 = good3 or good4
    good2 = good2 or good3
    good1 = good1 or good2
    bad4 = bad4 or -MF.TooLargeValue
    bad3 = bad3 or bad4
    bad2 = bad2 or bad3
    bad1 = bad1 or bad2
    self.thBad = { bad1, bad2, bad3, bad4 }
    self.thGood = { good1, good2, good3, good4 }
end

function Moodle:getValue()
    if self.disable then return 0.5 end
    return self.value or 0.5
end

function Moodle:getGoodBadNeutral()
    local v = self:getValue()
    if v >= self.thGood[1] then return 1 end
    if v <= self.thBad[1] then return 2 end
    return 0
end

function Moodle:getLevel()
    local v = self:getValue()
    for lvl = 4, 1, -1 do
        if v >= self.thGood[lvl] or v <= self.thBad[lvl] then return lvl end
    end
    return 0
end

function Moodle:setValue(value)
    if self.disable then return end
    value = tonumber(value) or 0.5
    local oldLevel, oldGBN = self:getLevel(), self:getGoodBadNeutral()
    self.value = value
    -- kept on the player too, where mods made for Moodle Framework sometimes read it
    local ok = pcall(function()
        local md = self.char and self.char:getModData()
        if md then
            if type(md.Moodles) ~= "table" then md.Moodles = {} end
            md.Moodles[self.name] = { Level = self:getLevel(), GoodBadNeutral = self:getGoodBadNeutral(), Value = value }
        end
    end)
    if self:getLevel() ~= oldLevel or self:getGoodBadNeutral() ~= oldGBN then self:doWiggle() end
end

local function setIn(t, gbn, lvl, v)
    if gbn and gbn > 0 and gbn <= 2 and lvl and lvl > 0 and v ~= nil then t[gbn][lvl] = v end
end
function Moodle:setTitle(gbn, lvl, text) setIn(self.title, gbn, lvl, text) end
function Moodle:setDescription(gbn, lvl, text) setIn(self.desc, gbn, lvl, text) end
function Moodle:setDescritpion(gbn, lvl, text) setIn(self.desc, gbn, lvl, text) end  -- old spelling, still used
function Moodle:setPicture(gbn, lvl, tex) setIn(self.pics, gbn, lvl, tex) end
function Moodle:setBackground(gbn, lvl, tex) setIn(self.bkg, gbn, lvl, tex) end
function Moodle:setChevronCount(n) self.chevronCount = tonumber(n) or 0 end
function Moodle:setChevronIsUp(up) self.chevronIsUp = up and true or false end
function Moodle:doWiggle() if self:getGoodBadNeutral() ~= 0 then self.wiggle = 1 end end
function Moodle:suspend() self.disable = true end
-- returns this moodle's data and the player's table of all of them (modData "Moodles"), like Moodle Framework
function Moodle:getMoodleData()
    local all = {}
    pcall(function()
        local char = self.char or getSpecificPlayer(0)
        local md = char and char:getModData()
        if md and type(md.Moodles) == "table" then all = md.Moodles end
    end)
    if not self.thGood then return { Level = 0, GoodBadNeutral = 0, Value = 0.5 }, all end
    return { Level = self:getLevel(), GoodBadNeutral = self:getGoodBadNeutral(), Value = self:getValue() }, all
end
function Moodle:activate() self.disable = false end

local function side(gbn) return gbn == 1 and "Good" or "Bad" end

function Moodle:getTitle(gbn, lvl)
    gbn, lvl = gbn or self:getGoodBadNeutral(), lvl or self:getLevel()
    if gbn == 0 or lvl == 0 then return nil end
    return self.title[gbn][lvl] or getText("Moodles_" .. self.name .. "_" .. side(gbn) .. "_lvl" .. lvl)
end

function Moodle:getDescription(gbn, lvl)
    gbn, lvl = gbn or self:getGoodBadNeutral(), lvl or self:getLevel()
    if gbn == 0 or lvl == 0 then return nil end
    return self.desc[gbn][lvl] or getText("Moodles_" .. self.name .. "_" .. side(gbn) .. "_desc_lvl" .. lvl)
end

function MF.getSize()
    local core = getCore()
    local s = core:getOptionMoodleSize()
    local scale
    if s < 5.5 then scale = 0.5 + 0.5 * s
    elseif s < 6.5 then scale = 4
    else scale = 0.5 + 0.5 * core:getOptionFontSizeReal() end
    return math.floor(32 * scale)
end

local picCache = {}
local function defaultPicture(name, size)
    local key = name .. "@" .. size
    if picCache[key] == nil then
        picCache[key] = getTexture("media/ui/" .. size .. "/" .. name .. ".png")
            or getTexture("media/ui/" .. name .. ".png") or false
    end
    return picCache[key] or nil
end

function Moodle:getPicture(gbn, lvl)
    gbn, lvl = gbn or self:getGoodBadNeutral(), lvl or self:getLevel()
    local p = gbn > 0 and lvl > 0 and self.pics[gbn][lvl] or nil
    return p or defaultPicture(self.name, MF.getSize())
end

-- ---------------------------------------------------------------------------------------------------------
-- Public functions
-- ---------------------------------------------------------------------------------------------------------
function MF.createMoodle(name)
    if not name or MF.createdMoodleTypes[name] then return end
    MF.createdMoodleTypes[name] = true
    table.insert(MF.createdOrder, name)
    -- moodles for players already in the game (a mod loaded late) and for the ones that join
    for i = 0, getNumActivePlayers() - 1 do
        local p = getSpecificPlayer(i)
        if p then Moodle:new(name, p) end
    end
    if MF.onMoodleCreated then MF.onMoodleCreated(name) end
end

function MF.getMoodle(name, playerNum)
    if playerNum == nil then
        local p = getPlayer()
        playerNum = p and p:getPlayerNum() or 0
    end
    local t = MF.MoodlesStorage[playerNum]
    return t and t[name] or nil
end

-- optional, not in the original API: the name shown for a moodle in Modern Status' indicator list
function MF.setDisplayName(name, textOrKey)
    MF.displayNames[name] = textOrKey
end

-- translation key for the name (the registered one, or the moodle's first title), or the name itself
function MF.getDisplayKey(name)
    local n = MF.displayNames[name]
    if n then return n end
    for _, k in ipairs({ "Bad_lvl1", "Good_lvl1" }) do
        local key = "Moodles_" .. name .. "_" .. k
        local t = getText(key)
        if t and t ~= key then return key end
    end
    return name
end

function MF.getDisplayName(name)
    return getText(MF.getDisplayKey(name))
end

Events.OnCreatePlayer.Add(function(playerNum, player)
    for _, name in ipairs(MF.createdOrder) do
        local t = MF.MoodlesStorage[playerNum]
        if not (t and t[name] and t[name].char == player) then Moodle:new(name, player) end
    end
end)

-- names for ETW's moodles in Modern Status' list
MF.setDisplayName("AlcoholicWithdrawalMoodle", "IGUI_MF_AlcoholicWithdrawal")
MF.setDisplayName("SleepHealthMoodle", "IGUI_MF_SleepHealth")

-- ---------------------------------------------------------------------------------------------------------
-- Moodle column (when Modern Status is not active): under the game's moodles, right side of the screen
-- ---------------------------------------------------------------------------------------------------------
MF.useModernStatus = false   -- set by MF_ModernStatus.lua

local Column = ISUIElement:derive("MFMoodleColumn")
MF.Column = Column

local BG_COLOR = {
    [1] = { { 0.4, 0.6, 0.4 }, { 0.35, 0.7, 0.35 }, { 0.25, 0.8, 0.25 }, { 0.15, 0.9, 0.15 } },
    [2] = { { 0.6, 0.45, 0.4 }, { 0.7, 0.35, 0.3 }, { 0.8, 0.25, 0.2 }, { 0.9, 0.15, 0.1 } },
}

local function vanillaMoodlesShown(player)
    local n = 0
    pcall(function()
        local types = Registries.MOODLE_TYPE:values()
        local moodles = player:getMoodles()
        for i = 0, types:size() - 1 do
            local t = types:get(i)
            local lvl = moodles:getMoodleLevel(t)
            if (lvl ~= 0 and t ~= MoodleType.FOOD_EATEN) or lvl >= 3 then n = n + 1 end
        end
    end)
    return n
end

-- Lifestyle: Hobbies draws its moodles under the game's ones too (before the modded ones, unless its sandbox
-- option Debug.MoodlePriority is on)
local function lifestyleMoodlesShown(player)
    local n = 0
    pcall(function()
        if SandboxVars.Debug and SandboxVars.Debug.MoodlePriority then return end
        local t = player:getModData().LSMoodles
        if type(t) ~= "table" then return end
        for _, v in pairs(t) do
            if type(v) == "table" and v.Level and v.Level ~= 0 then n = n + 1 end
        end
    end)
    return n
end

function Column:new(playerNum)
    local o = ISUIElement.new(self, 0, 0, 1, 1)
    o.playerNum = playerNum
    o:setAlwaysOnTop(false)
    return o
end

function Column:activeMoodles()
    local list = {}
    local t = MF.MoodlesStorage[self.playerNum]
    if not t then return list end
    for _, name in ipairs(MF.createdOrder) do
        local m = t[name]
        if m and not m.disable and m:getGoodBadNeutral() ~= 0 then table.insert(list, m) end
    end
    return list
end

function Column:prerender()
    local player = getSpecificPlayer(self.playerNum)
    local list = (not MF.useModernStatus and player and not player:isDead()) and self:activeMoodles() or {}
    self.list = list
    local size = MF.getSize()
    self.size = size
    local step = 10 + size
    local x = getPlayerScreenLeft(self.playerNum) + getPlayerScreenWidth(self.playerNum) - 10 - size
    local y = getPlayerScreenTop(self.playerNum) + 120 + (vanillaMoodlesShown(player) + lifestyleMoodlesShown(player)) * step
    self:setX(x)
    self:setY(y)
    self:setWidth(size)
    self:setHeight(math.max(1, #list * step))
end

function Column:render()
    local list = self.list or {}
    if #list == 0 then return end
    local size = self.size
    local step = 10 + size
    local bg = getTexture("media/ui/Moodles/" .. size .. "/_Moodles_BGsolid.png")
    local border = getTexture("media/ui/Moodles/" .. size .. "/_Moodles_BGoutline.png")
    local mx, my = self:getMouseX(), self:getMouseY()
    local hover
    for i, m in ipairs(list) do
        local y = (i - 1) * step
        local gbn, lvl = m:getGoodBadNeutral(), m:getLevel()
        local wx = 0
        if m.wiggle > 0 then
            wx = math.sin(m.wiggle * 20) * 4 * m.wiggle
            m.wiggle = math.max(0, m.wiggle - 0.02)
        end
        local custom = m.bkg[gbn][lvl]
        local c = BG_COLOR[gbn][math.max(1, math.min(4, lvl))]
        if custom then
            -- a background set by a mod (Moodles in Lua's borders) already has its colour
            self:drawTextureScaled(custom, wx, y, size, size, 1, 1, 1, 1)
        elseif bg then
            self:drawTextureScaled(bg, wx, y, size, size, 1, c[1], c[2], c[3])
        end
        if border then self:drawTextureScaled(border, wx, y, size, size, 1, 1, 1, 1) end
        local pic = m:getPicture(gbn, lvl)
        if pic then self:drawTextureScaled(pic, wx, y, size, size, 1, 1, 1, 1) end
        for n = 1, math.min(3, m.chevronCount or 0) do
            local cy = y + size * 0.25 + 4 - n * 4
            local tex = getTexture(m.chevronIsUp and "media/ui/Moodle_chevron_up.png" or "media/ui/Moodle_chevron_down.png")
            if tex then self:drawTexture(tex, wx + size * 0.75, cy, 1, 1, 1, 1) end
        end
        if self:isMouseOver() and my >= y and my < y + size and mx >= 0 and mx <= size then hover = { m = m, y = y } end
    end
    if hover then
        local m = hover.m
        local title = m:getTitle() or ""
        local desc = (m:getDescription() or ""):gsub("<br>", "\n"):gsub("%s*<LINE>%s*", "\n")
        local tm = getTextManager()
        local w = tm:MeasureStringX(UIFont.Small, title)
        local lines = {}
        for line in (desc .. "\n"):gmatch("([^\n]*)\n") do
            if line ~= "" then table.insert(lines, line); w = math.max(w, tm:MeasureStringX(UIFont.Small, line)) end
        end
        local lh = tm:getFontHeight(UIFont.Small)
        local h = lh * (1 + #lines) + 6
        self:drawRect(-14 - w, hover.y, w + 10, h, 0.6, 0, 0, 0)
        self:drawTextRight(title, -9, hover.y + 2, 1, 1, 1, 1, UIFont.Small)
        for i, line in ipairs(lines) do
            self:drawTextRight(line, -9, hover.y + 2 + lh * i, 1, 1, 1, 0.7, UIFont.Small)
        end
    end
end

MF.columns = MF.columns or {}
Events.OnCreatePlayer.Add(function(playerNum)
    if MF.columns[playerNum] then MF.columns[playerNum]:removeFromUIManager() end
    local col = Column:new(playerNum)
    col:initialise()
    col:addToUIManager()
    MF.columns[playerNum] = col
end)
