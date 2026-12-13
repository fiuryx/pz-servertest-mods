-- Break that Boulder! writes its right-click option in English inside its code ("Break Boulder (medium)",
-- "... - requires a pickaxe"), so it cannot be translated. This renames that option with translatable texts
-- after Break that Boulder! adds it, and shows the one without a pickaxe as not available.
if not BTB then pcall(require, "BTB_Config") end

local function sizeText(tier)
    local key = "UI_BTB_Size_" .. tostring(tier)
    local t = getText(key)
    return t ~= key and t or nil
end

-- every English label Break that Boulder! can write, with its translation
local function labels()
    local map = {}
    local base = BTB and BTB.OptionLabel or "Break Boulder"
    local need = getText("UI_BTB_NeedPickaxe")
    local function add(en, tr)
        map[en] = { name = tr }
        map[en .. " - requires a pickaxe"] = { name = tr .. " - " .. need, disabled = true }
    end
    add(base, getText("UI_BTB_Break"))
    for tier, info in pairs(BTB and BTB.Tiers or {}) do
        if info.label then
            add(base .. " (" .. info.label .. ")", getText("UI_BTB_Break") .. " (" .. (sizeText(tier) or info.label) .. ")")
        end
    end
    return map
end

local function rename(menu, map, seen)
    if not menu or seen[menu] then return end
    seen[menu] = true
    for _, o in ipairs(menu.options or {}) do
        local t = o.name and map[o.name]
        if t then
            o.name = t.name
            if t.disabled then o.notAvailable = true end
        end
        if o.subOption and menu.getSubMenu then rename(menu:getSubMenu(o.subOption), map, seen) end
    end
end

local function onFill(playerNum, context, worldobjects, test)
    if test or not context then return end
    pcall(rename, context, labels(), {})
end

Events.OnFillWorldObjectContextMenu.Add(onFill)
