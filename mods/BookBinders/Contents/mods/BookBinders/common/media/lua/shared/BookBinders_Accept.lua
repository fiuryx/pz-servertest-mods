-- Book Binders: what a binder takes. Books (skill books and others), magazines, comics, newspapers and
-- recipe magazines / schematics; not seed packets, brochures, cards or other binders. How many fit is
-- the binder's capacity (5 weight: 5 skill books or 10 magazines).
BookBinders = BookBinders or {}

local ACCEPTED = { Literature = true, SkillBook = true, RecipeResource = true }

function BookBinders.AcceptItem(container, item)
    if not item or item:getFullType() == "Base.BookBinder" then return false end
    if not instanceof(item, "Literature") then return false end
    local cat = item:getDisplayCategory()
    return cat ~= nil and ACCEPTED[cat] == true
end
