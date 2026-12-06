-- Book Binders: what a binder takes, and nothing else:
--  * books: skill books, novels and other books (paperbacks, hardbacks, phone book, picture books...);
--  * magazines, comics and newspapers;
--  * recipe magazines, schematics, recipe clippings and sewing patterns;
--  * paper and things to write on: sheets, graph paper, notepads, notebooks, journals, diaries, menus.
-- Not seed packets, brochures, fliers, mail, cards, photos or other binders.
-- The game checks this for every item moved in (also when moving many at once). How many fit is the
-- binder's capacity: 5 weight, so 5 skill books or 10 magazines.
BookBinders = BookBinders or {}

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
            if CATEGORIES[cat] then return true, cat end
            for name in pairs(CATEGORIES) do
                if string.find(cat, name, 1, true) then return true, cat end
            end
        end
    end
    return false, tostring(cats[1]) .. "/" .. tostring(cats[2])
end

local lastLog = {}
local function log(item, ok, why)
    local t = item and item:getFullType() or "nil"
    local key = t .. tostring(ok)
    local now = getTimestampMs()
    if lastLog[key] and now - lastLog[key] < 2000 then return end
    lastLog[key] = now
    print("[BookBinders] " .. t .. " -> " .. tostring(ok) .. " (" .. tostring(why) .. ")")
end

function BookBinders.AcceptItem(container, item)
    if not item then return false end
    local ok, res, why = pcall(function()
        if not item:IsLiterature() then return false, "not literature" end
        local t = item:getFullType()
        if NOT_BOOKS[t] then return false, "excluded" end
        local yes, cat = acceptedCategory(item)
        if yes then return true, cat end
        return false, "category " .. cat
    end)
    if not ok then
        print("[BookBinders] AcceptItem error: " .. tostring(res))
        return false
    end
    log(item, res, why)
    return res == true
end
