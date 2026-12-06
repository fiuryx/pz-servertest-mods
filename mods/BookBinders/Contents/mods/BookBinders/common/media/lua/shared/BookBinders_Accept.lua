-- Book Binders: what a binder takes, and nothing else:
--  * books: skill books, novels and other books (paperbacks, hardbacks, phone book, picture books...);
--  * magazines, comics and newspapers;
--  * recipe magazines, schematics, recipe clippings and sewing patterns.
-- Not loose paper or things to write on (sheets, graph paper, notepads, notebooks, journals, diaries,
-- menus), nor seed packets, brochures, fliers, mail, cards, photos or other binders.
-- The game checks this for every item moved in (also when moving many at once). How many fit is the
-- binder's capacity: 5 weight, so 5 skill books or 10 magazines.
BookBinders = BookBinders or {}

local CATEGORIES = { Literature = true, SkillBook = true, RecipeResource = true }

local NOT_BOOKS = {
    ["Base.SheetPaper2"] = true, ["Base.GraphPaper"] = true, ["Base.Notepad"] = true,
    ["Base.MenuCard"] = true, ["Base.Journal"] = true, ["Base.Notebook"] = true,
    ["Base.Diary1"] = true, ["Base.Diary2"] = true, ["Base.BookBinder"] = true,
}

function BookBinders.AcceptItem(container, item)
    if not item or not instanceof(item, "Literature") then return false end
    local t = item:getFullType()
    if NOT_BOOKS[t] then return false end
    local cat = item:getDisplayCategory()
    return cat ~= nil and CATEGORIES[cat] == true
end
