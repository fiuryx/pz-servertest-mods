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
    if not BookBinders.isPaper(item) then return false end
    local total = BookBinders.baseWeight(item)
    local items = container:getItems()
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        if it ~= item then total = total + BookBinders.baseWeight(it) end
    end
    return total <= BookBinders.LIMIT + 0.001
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
