-- Media Binders: a zip case for 10 CDs and a cardboard box for 10 VHS tapes, built on Book Binders.
-- Book Binders does the rest for every binder type: what is inside weighs a fifth, the colour picker
-- and coloured icon, the "10 / 10" count, and the discs or tapes shown in the item list and tooltip.
require "BookBinders_Accept"

local function mediaCategory(item)
    local ok, cat = pcall(function()
        local md = item:getMediaData()
        return md and md:getCategory() or nil
    end)
    if ok then return cat end
    return nil
end

local CD_TYPES = { ["Base.Disc_Retail"] = true }
local VHS_TYPES = { ["Base.VHS_Retail"] = true, ["Base.VHS_Home"] = true }

local function isCD(item)
    if not item or instanceof(item, "InventoryContainer") then return false end
    if CD_TYPES[item:getFullType()] then return true end
    return mediaCategory(item) == "CDs"
end

local function isVHS(item)
    if not item or instanceof(item, "InventoryContainer") then return false end
    if VHS_TYPES[item:getFullType()] then return true end
    local cat = mediaCategory(item)
    return cat == "Retail-VHS" or cat == "Home-VHS"
end

BookBinders.register("Base.CDBinder", {
    accepts = isCD, limit = 10, count = true,
    mask = "media/textures/Item_CDBinder_Mask.png",
})
BookBinders.register("Base.VHSBinder", {
    accepts = isVHS, limit = 10, count = true,
    mask = "media/textures/Item_VHSBinder_Mask.png",
})
