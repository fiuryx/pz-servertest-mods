-- Skill Recovery Journal - Read Books: shared data helpers.
-- What is saved is exactly what the game (and Item Status CleanUI's reading bars) uses:
--   pages read of every book with pages  -> player:getAlreadyReadPages(fullType)
--   titled books read                    -> player:getReadLiterature()
--   fliers / newspapers read             -> player:isPrintMediaRead(id)
--   fully read books                     -> player:getAlreadyReadBook()
SRJReadBooks = SRJReadBooks or {}
local B = SRJReadBooks

function B.opt(name, default)
    local sv = SandboxVars and SandboxVars.SRJReadBooks
    local v = sv and sv[name]
    if v == nil then return default end
    return v
end

function B.pct()
    local p = tonumber(B.opt("Percentage", 80)) or 80
    return math.max(0, math.min(100, p)) / 100
end

-- iterate a Java collection / map keys. Some of these (the read literature set) are Java classes that
-- are not exposed to Lua, so their own methods can't be called: copy them into an ArrayList first.
local function each(obj, fn)
    if not obj then return end
    local list
    local isMap = tostring(obj):sub(1, 1) == "{"
    local ok = pcall(function()
        if isMap then list = ArrayList.new(obj:keySet()) else list = ArrayList.new(obj) end
    end)
    if not ok or not list then
        ok = pcall(function() list = obj.keySet and obj:keySet() or obj end)
        if not ok or not list or not list.size then return end
    end
    for i = 0, list:size() - 1 do fn(list:get(i)) end
end
B.each = each

-- fullType -> number of pages, for every item with pages (cached)
local pageTypes
local literatureCats = { Literature = true, SkillBook = true, Book = true, Magazine = true, RecipeResource = true }
function B.pageTypes()
    if pageTypes then return pageTypes end
    pageTypes = {}
    local all = getScriptManager():getAllItems()
    for i = 0, all:size() - 1 do
        local s = all:get(i)
        local ok, n = pcall(function() return s:getNumberOfPages() end)
        if not ok then
            -- no getter on the script: read it from an instance, only for reading items
            local okc, cat = pcall(function() return s:getDisplayCategory() end)
            if okc and literatureCats[cat] then
                local oki, inst = pcall(instanceItem, s:getFullName())
                if oki and inst then n = inst:getNumberOfPages() end
            end
        end
        if n and n > 0 then pageTypes[s:getFullName()] = n end
    end
    return pageTypes
end

-- skill book info (cached): { perk, lmin, lmax, maxMult } or false
local bookInfo = {}
local MULT_INDEX = { [1] = 1, [3] = 2, [5] = 3, [7] = 4, [9] = 5 }
function B.skillInfo(fullType)
    local c = bookInfo[fullType]
    if c ~= nil then return c end
    c = false
    pcall(function()
        local inst = instanceItem(fullType)
        local skill = inst and inst:getSkillTrained()
        local sb = skill and SkillBook and SkillBook[skill]
        if sb then
            local lmin = inst:getLvlSkillTrained()
            local idx = MULT_INDEX[lmin]
            c = { perk = sb.perk, lmin = lmin, lmax = inst:getMaxLevelTrained(),
                  maxMult = (idx and sb["maxMultiplier" .. idx]) or 1, pages = inst:getNumberOfPages() }
        end
    end)
    bookInfo[fullType] = c
    return c
end

-- what this character has read
function B.snapshot(player)
    local d = { v = 1, pages = {}, lit = {}, media = {}, books = {} }
    for ft, n in pairs(B.pageTypes()) do
        local r = player:getAlreadyReadPages(ft) or 0
        if r > 0 then d.pages[ft] = math.min(r, n) end
    end
    pcall(function() each(player:getReadLiterature(), function(t) table.insert(d.lit, tostring(t)) end) end)
    pcall(function() each(player:getReadPrintMedia(), function(id) table.insert(d.media, tostring(id)) end) end)
    pcall(function() each(player:getAlreadyReadBook(), function(ft) table.insert(d.books, tostring(ft)) end) end)
    return d
end

-- gives the character pct of the saved progress (never lowers what it already has).
-- Returns { fullType = pages } of the books that got pages.
function B.applyState(player, d, pct)
    local restored = {}
    local types = B.pageTypes()
    for ft, saved in pairs(d.pages or {}) do
        local n = types[ft]
        if n then
            local target = math.floor(math.min(saved, n) * pct)
            local now = player:getAlreadyReadPages(ft) or 0
            if target > now then player:setAlreadyReadPages(ft, target) end
            if math.max(target, now) > 0 then restored[ft] = math.max(target, now) end
        end
    end
    if B.opt("Literature", true) then
        for _, t in ipairs(d.lit or {}) do
            pcall(function() if not player:isLiteratureRead(t) then player:addReadLiterature(t) end end)
        end
        for _, id in ipairs(d.media or {}) do
            pcall(function() if not player:isPrintMediaRead(id) then player:addReadPrintMedia(id) end end)
        end
    end
    -- "fully read" list: books without pages, and books whose restored pages reach the end
    pcall(function()
        local list = player:getAlreadyReadBook()
        for _, ft in ipairs(d.books or {}) do
            local n = types[ft]
            local full = (not n) or ((player:getAlreadyReadPages(ft) or 0) >= n)
            if full and (n or B.opt("Literature", true)) and not list:contains(ft) then list:add(ft) end
        end
    end)
    return restored
end
