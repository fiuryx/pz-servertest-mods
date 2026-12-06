-- Book Binders: what a binder takes, and nothing else:
--  * books: skill books, novels and other books (paperbacks, hardbacks, phone book, picture books...);
--  * magazines, comics and newspapers;
--  * recipe magazines, schematics, recipe clippings and sewing patterns;
--  * paper and things to write on: sheets, graph paper, notepads, notebooks, journals, diaries, menus.
-- Not seed packets, brochures, fliers, mail, cards, photos or other binders.
-- The game checks this for every item moved in (also when moving many at once).
-- How many fit: 5 weight of paper at its normal weight (5 skill books or 10 magazines). Inside a binder
-- the paper only weighs a fifth (BookBinders_Weight.lua), so the limit is counted here with the normal
-- weights instead of the container capacity.
BookBinders = BookBinders or {}
BookBinders.TYPE = "Base.BookBinder"
BookBinders.LIMIT = 5
BookBinders.FACTOR = 0.2

-- Temporary diagnostic log (throttled), to find why several books are not moved at once.
local lastDebug = {}
function BookBinders.debug(msg)
    local now = getTimestampMs()
    if lastDebug[msg] and now - lastDebug[msg] < 3000 then return end
    lastDebug[msg] = now
    print("[BookBinders] " .. (isServer() and "server " or "client ") .. msg)
end

local CATEGORIES = { Literature = true, SkillBook = true, RecipeResource = true }

local NOT_BOOKS = {
    ["Base.BookBinder"] = true,
}

-- Other mods may rename display categories (e.g. "LiteratureSkillBook"), so check the item script's own
-- category first and then look for the category names inside whatever the item says.
local function acceptedCategory(item)
    local script = item:getScriptItem()
    local cats = { script and script:getDisplayCategory() or nil, item:getDisplayCategory() }
    for _, cat in ipairs(cats) do
        if cat and cat ~= "" then
            if CATEGORIES[cat] then return true end
            for name in pairs(CATEGORIES) do
                if string.find(cat, name, 1, true) then return true end
            end
        end
    end
    return false
end

-- Normal weight of an item (its script weight), whatever it weighs now inside a binder.
function BookBinders.baseWeight(item)
    local script = item:getScriptItem()
    local w = script and script:getActualWeight() or nil
    if w == nil or w <= 0 then w = item:getActualWeight() end
    return w
end

function BookBinders.isPaper(item)
    if not item or not item:IsLiterature() then return false end
    if NOT_BOOKS[item:getFullType()] then return false end
    return acceptedCategory(item)
end

local function check(container, item)
    if not BookBinders.isPaper(item) then
        BookBinders.debug("reject " .. item:getFullType() .. ": not paper")
        return false
    end
    local total = BookBinders.baseWeight(item)
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if it ~= item then total = total + BookBinders.baseWeight(it) end
    end
    local ok = total <= BookBinders.LIMIT + 0.001
    if not ok then BookBinders.debug("reject " .. item:getFullType() .. ": full (" .. tostring(total) .. ")") end
    return ok
end

function BookBinders.AcceptItem(container, item)
    if not item or not container then return false end
    local ok, res = pcall(check, container, item)
    if not ok then
        print("[BookBinders] AcceptItem error: " .. tostring(res))
        return false
    end
    return res == true
end

-- Colour of a binder (0-1). The saved colour is the item's Color object, so set it as well as the
-- colour fields, and keep a copy in modData so it can be put back if it is ever lost.
function BookBinders.applyColor(item, r, g, b)
    item:setColorRed(r)
    item:setColorGreen(g)
    item:setColorBlue(b)
    item:setColor(Color.new(r, g, b, 1))
    item:setCustomColor(true)
    item:getModData().bbColor = { r = r, g = g, b = b }
end

-- Puts back the colour kept in modData if the item's saved colour does not match it. True if changed.
function BookBinders.checkColor(item)
    local c = item:getModData().bbColor
    if type(c) ~= "table" or not c.r then return false end
    local col = item:getColor()
    if col and math.abs(col:getR() - c.r) < 0.01 and math.abs(col:getG() - c.g) < 0.01
        and math.abs(col:getB() - c.b) < 0.01 and item:isCustomColor() then
        return false
    end
    BookBinders.applyColor(item, c.r, c.g, c.b)
    return true
end

-- Finds an item by ID in a player's inventory or in the containers and floor around them.
function BookBinders.findItemNear(player, id, radius)
    local item = player:getInventory():getItemWithIDRecursiv(id)
    if item then return item end
    radius = radius or 3
    local cell = getCell()
    local px, py, pz = math.floor(player:getX()), math.floor(player:getY()), math.floor(player:getZ())
    for x = px - radius, px + radius do
        for y = py - radius, py + radius do
            local sq = cell:getGridSquare(x, y, pz)
            if sq then
                local wobs = sq:getWorldObjects()
                for i = 0, wobs:size() - 1 do
                    local it = wobs:get(i):getItem()
                    if it then
                        if it:getID() == id then return it end
                        if instanceof(it, "InventoryContainer") then
                            local found = it:getInventory():getItemWithIDRecursiv(id)
                            if found then return found end
                        end
                    end
                end
                local objs = sq:getObjects()
                for i = 0, objs:size() - 1 do
                    local obj = objs:get(i)
                    for c = 0, obj:getContainerCount() - 1 do
                        local found = obj:getContainerByIndex(c):getItemWithIDRecursiv(id)
                        if found then return found end
                    end
                end
            end
        end
    end
    local vehicle = player:getVehicle()
    if vehicle then
        for p = 0, vehicle:getPartCount() - 1 do
            local part = vehicle:getPartByIndex(p)
            local cont = part and part:getItemContainer()
            if cont then
                local found = cont:getItemWithIDRecursiv(id)
                if found then return found end
            end
        end
    end
    return nil
end
