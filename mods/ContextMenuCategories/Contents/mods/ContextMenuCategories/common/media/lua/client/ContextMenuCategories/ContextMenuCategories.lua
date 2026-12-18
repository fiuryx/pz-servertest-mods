-- Context Menu Categories (B42)
-- Sorts the right-click menu (world and inventory) by category, once it is complete and just before it is
-- shown: frequent options first (the ones this player picks most), then quick actions, take / move, use /
-- equip, eat / drink / heal, craft, build / dismantle, farming / animals, vehicles, the game's other options,
-- other mods' options that could not be classified, and debug / admin last. Options keep their relative
-- order inside a group; submenus are left as they are. Each player can switch it off, switch off the
-- frequent options or the group titles in the mod options.
-- Lua only: it only moves options of the menu, nothing in the game is changed.

local CMC = {}
ContextMenuCategories = CMC

local MOD_ID = "ContextMenuCategories"
local USAGE_FILE = "usage.txt"
local FREQUENT_MIN = 3          -- times an option must have been picked to count as frequent
local FREQUENT_MAX = 3          -- frequent options shown at the top
local USAGE_KEEP = 300          -- remembered options (the least used are forgotten)

-- groups, in the order they are shown
CMC.GROUPS = { "frequent", "quick", "take", "use", "consume", "craft", "build", "farm", "vehicle", "general", "mods", "admin" }
local ORDER = {}
for i, g in ipairs(CMC.GROUPS) do ORDER[g] = i end

---------------------------------------------------------------------------------------------------
-- Mod options
---------------------------------------------------------------------------------------------------
local options = nil
local function setupOptions()
    if options or not (PZAPI and PZAPI.ModOptions) then return end
    options = PZAPI.ModOptions:create(MOD_ID, getText("UI_CMC_Title"))
    options:addTickBox("enabled", getText("UI_CMC_Enabled"), true, getText("UI_CMC_Enabled_tooltip"))
    options:addTickBox("frequent", getText("UI_CMC_Frequent"), true, getText("UI_CMC_Frequent_tooltip"))
    options:addTickBox("titles", getText("UI_CMC_Titles"), false, getText("UI_CMC_Titles_tooltip"))
end
setupOptions()

local function opt(id, default)
    local o = options and options:getOption(id)
    if not o then return default end
    return o:getValue() == true
end

---------------------------------------------------------------------------------------------------
-- Text helpers
---------------------------------------------------------------------------------------------------
local ACCENTS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n",
    ["à"] = "a", ["è"] = "e", ["ò"] = "o", ["ç"] = "c", ["â"] = "a", ["ê"] = "e", ["ô"] = "o" }

local function norm(s)
    s = tostring(s or ""):lower()
    for k, v in pairs(ACCENTS) do s = s:gsub(k, v) end
    s = s:gsub("<[^>]*>", " ")
    return " " .. s .. " "
end

-- the same option for any amount or item count: "coger 3 clavos" == "coger 5 clavos"
local function usageKey(name)
    local s = norm(name):gsub("%d+", ""):gsub("%(.-%)", ""):gsub("%s+", " ")
    return s
end

---------------------------------------------------------------------------------------------------
-- Where an option comes from: the function it calls, its name in the game's menu tables, its file
---------------------------------------------------------------------------------------------------
local fnNames = nil
local MENU_TABLES = { "ISWorldObjectContextMenu", "ISInventoryPaneContextMenu", "ISVehicleMenu", "ISFarmingMenu",
    "ISBlacksmithMenu", "ISCampingMenu", "ISTrapMenu", "ISRainBarrelMenu", "ISAnimalContextMenu",
    "AnimalContextMenu", "ISFishingMenu", "ISBuildMenu", "ISMoveableMenu", "ISLightSourceMenu",
    "ISGeneratorMenu", "ISHotbar", "ISRadioMenu", "ISTelevisionMenu", "ISFireplaceMenu", "ISBBQMenu",
    "ISBarricadeMenu", "ISPaintMenu", "ISPlumbItem", "ISEntityUI", "ISHandcraftMenu" }

local function buildNames()
    fnNames = {}
    for _, tname in ipairs(MENU_TABLES) do
        local t = _G[tname]
        if type(t) == "table" then
            for k, v in pairs(t) do
                if type(v) == "function" and type(k) == "string" then fnNames[v] = k:lower() end
            end
        end
    end
end

local function realFunction(option)
    local fn = option.onSelect
    if fn == nil then return nil end
    if ISContextMenu and fn == ISContextMenu.onGetUpAndThen then fn = option.param1 end
    if ISTimedActionQueue and fn == ISTimedActionQueue.queueActions then fn = option.param1 end
    return fn
end

local fileCache = setmetatable({}, { __mode = "k" })
local function isFromMod(fn)
    if type(fn) ~= "function" then return false end
    local c = fileCache[fn]
    if c ~= nil then return c end
    local ok, file = pcall(getFilenameOfClosure, fn)
    local fromMod = false
    if ok and file then
        file = tostring(file):gsub("\\", "/"):lower()
        fromMod = file:find("/workshop/", 1, true) ~= nil or file:find("/zomboid/mods/", 1, true) ~= nil
            or (file:find("/mods/", 1, true) ~= nil and file:find("/projectzomboid/media/", 1, true) == nil)
    end
    fileCache[fn] = fromMod
    return fromMod
end

---------------------------------------------------------------------------------------------------
-- Categories: by the function's name in the game's menus, and by the option's text (Spanish and English)
---------------------------------------------------------------------------------------------------
-- checked in this order; the first group with a match wins
local RULES = {
    { "admin", fn = { "debug", "admin", "cheat", "tilereport", "removeitemtool" },
        text = { "debug", "depuracion", "cheat", "admin" } },
    { "quick", fn = { "walkto", "getup", "siton", "sitground", "sleep", "onrest" },
        text = { " andar hasta", " caminar hasta", " ir hasta", " levantarse", " sentarse", " dormir", " descansar",
            " walk to", " get up", " sit on", " sit ", " sleep", " rest " } },
    { "vehicle", fn = { "vehicle", "trailer", "towing", "towbar", "hotwire", "carkey", "trunk" },
        text = { "vehiculo", "maletero", "remolc", " capo", "motor", "puente", "vehicle", " trunk", " tow",
            " hood", " engine", "trailer", "caravana" } },
    { "farm", fn = { "farm", "plow", "seed", "harvest", "animal", "milk", "shear", "butcher", "slaughter", "petanimal",
            "feed", "fish", "trap", "compost", "hutch", "trough", "furrow" },
        text = { "plant", "sembr", "semilla", "cosech", "regar", "surco", "arar ", "abon", "fertiliz", "animal",
            "esquil", "sacrific", "despiez", "acariciar", "aliment", "gallin", "conejo",
            "pesca", "trampa", "compost", "comedero", "abrevadero", "seed", "harvest", "plow", "furrow", "milk",
            "shear", "butcher", "slaughter", " pet ", " feed", "fishing", " fish", " trap", "chicken" } },
    { "build", fn = { "build", "dismantle", "disassemble", "scrap", "barricade", "plaster", "paint", "wallpaper",
            "destroy", "sledge", "demolish" },
        text = { "construir", "desmontar", "estructura", "structure", "colocacion libre", "free place", "desarmar", "barricad", "pintar", "escayol", "yeso", "papel pintado",
            "demoler", "destruir", "build", "dismantle", "disassemble", "barricade", "paint", "plaster",
            "destroy", "demolish", "scrap" } },
    { "craft", fn = { "craft", "recipe", "repair", "sew", "tailor", "rip", "forge", "smith", "entity" },
        text = { "fabricar", "receta", "reparar", "coser", "remend", "rasgar", "desinfect", "forjar", "afilar",
            "craft", "recipe", "repair", "sew ", "patch", "rip ", "disinfect", "sharpen", "forge" } },
    { "consume", fn = { "eat", "drink", "smoke", "bandage", "heal", "medic", "pill", "health", "cook" },
        text = { "comer", "beber", "fumar", "vend", "curar", "tratar", "medic", "pastilla", "cocinar", "inyect",
            " eat", "drink", "smoke", "bandage", " heal", "treat", "pill", "cook", "inject" } },
    { "take", fn = { "grab", "pickup", "transfer", "drop", "move", "loot", "place", "take", "store", "putin" },
        text = { "coger", "recoger", "agarrar", "llevar", "soltar", "dejar", "mover", "transferir", "colocar",
            "poner en", "meter", "guardar", "sacar", "tirar", "grab", "pick up", "drop", "move", "transfer",
            "place", "put ", "loot", " take", "store" } },
    { "use", fn = { "equip", "wear", "read", "open", "close", "lock", "toggle", "turnon", "turnoff", "light",
            "fill", "empty", "pour", "wash", "rename", "inspect", "check", "info", "insert", "attach", "detach",
            "radio", "television", "generator", "battery", "listen" },
        text = { "equip", "ponerse", "quitarse", "vestir", "leer", "abrir", "cerrar", "bloquear", "desbloquear",
            "encender", "apagar", "llenar", "vaciar", "verter", "lavar", "renombrar", "inspeccionar", "examinar",
            "comprobar", "informacion", "insertar", "acoplar", "escuchar", "usar", "configur", "ajustes", "settings", " wear", " read", "open",
            "close", " lock", "unlock", "turn on", "turn off", " fill", " empty", " pour", " wash", "rename",
            "inspect", " check", " info", "insert", "attach", "detach", " use", "listen" } },
}

local function matches(s, list)
    if not s then return false end
    for _, k in ipairs(list) do
        if s:find(k, 1, true) then return true end
    end
    return false
end

-- the option's group
local function classify(option)
    if option.cmcDebug then return "admin" end
    local fn = realFunction(option)
    local fname = fn and fnNames and fnNames[fn] or nil
    local text = norm(option.name)
    for _, r in ipairs(RULES) do
        if matches(fname, r.fn) or matches(text, r.text) then return r[1] end
    end
    if fn and isFromMod(fn) then return "mods" end
    return "general"
end

---------------------------------------------------------------------------------------------------
-- Frequent options: how often each player picks each option (kept in the mod's storage on this computer)
---------------------------------------------------------------------------------------------------
local usage = nil
local dirty = false

local function storage()
    if getModStorage then
        local ok, s = pcall(getModStorage)
        if ok and s then return s end
    end
    return nil
end

local function loadUsage()
    if usage then return end
    usage = {}
    pcall(function()
        local s = storage()
        local r = s and s:reader(USAGE_FILE) or getFileReader(USAGE_FILE, false)
        if not r then return end
        local line = r:readLine()
        while line do
            local n, key = line:match("^(%d+)\t(.+)$")
            if n then usage[key] = tonumber(n) end
            line = r:readLine()
        end
        r:close()
    end)
end

local function saveUsage()
    if not dirty or not usage then return end
    dirty = false
    local list = {}
    for k, n in pairs(usage) do list[#list + 1] = { k = k, n = n } end
    table.sort(list, function(a, b) return a.n > b.n end)
    pcall(function()
        local s = storage()
        local w = s and s:writer(USAGE_FILE) or getFileWriter(USAGE_FILE, true, false)
        for i = 1, math.min(#list, USAGE_KEEP) do
            w:write(list[i].n .. "\t" .. list[i].k .. "\r\n")
        end
        w:close()
    end)
end

local function count(key)
    loadUsage()
    usage[key] = (usage[key] or 0) + 1
    dirty = true
end

---------------------------------------------------------------------------------------------------
-- Sorting a menu
---------------------------------------------------------------------------------------------------
local function titleOption(menu, group)
    local o = menu:allocOption("-- " .. getText("UI_CMC_Group_" .. group) .. " --", nil, nil)
    o.iconTexture = nil
    o.color = nil
    o.isDisabled = true
    o.cmcTitle = true
    return o
end

function CMC.sort(menu)
    if not menu or not menu.options or menu.cmcSorted then return end
    menu.cmcSorted = true
    if not opt("enabled", true) then return end
    local n = menu.numOptions - 1
    if n < 3 then return end
    if not fnNames then buildNames() end
    loadUsage()

    local frequentOn = opt("frequent", true)
    local list = {}
    for i = 1, n do
        local o = menu.options[i]
        if not o then return end -- not a plain list: leave it alone
        local g = o.isDefaultOption and "pinned" or classify(o)
        list[#list + 1] = { o = o, g = g, i = i, key = usageKey(o.name) }
    end

    -- frequent: the most picked options of this menu (not submenus, not debug)
    if frequentOn then
        local cands = {}
        for _, e in ipairs(list) do
            local n2 = usage[e.key] or 0
            if n2 >= FREQUENT_MIN and e.o.subOption == nil and e.g ~= "admin" and e.g ~= "pinned"
                and not e.o.notAvailable and not e.o.isDisabled then
                cands[#cands + 1] = { e = e, n = n2 }
            end
        end
        table.sort(cands, function(a, b) return a.n > b.n end)
        for i = 1, math.min(FREQUENT_MAX, #cands) do cands[i].e.g = "frequent" end
    end

    table.sort(list, function(a, b)
        local ga = a.g == "pinned" and 0 or ORDER[a.g]
        local gb = b.g == "pinned" and 0 or ORDER[b.g]
        if ga ~= gb then return ga < gb end
        return a.i < b.i
    end)

    -- group titles, only when there is more than one group
    local groups, seen = 0, {}
    for _, e in ipairs(list) do
        if e.g ~= "pinned" and not seen[e.g] then seen[e.g] = true; groups = groups + 1 end
    end
    local titles = opt("titles", false) and groups > 1

    local out = {}
    local last = nil
    for _, e in ipairs(list) do
        if titles and e.g ~= "pinned" and e.g ~= last then out[#out + 1] = titleOption(menu, e.g) end
        last = e.g
        out[#out + 1] = e.o
        -- count the option when it is picked
        if frequentOn and e.o.onSelect and not e.o.cmcCounted then
            e.o.cmcCounted = true
            local orig, key = e.o.onSelect, e.key
            e.o.onSelect = function(...)
                count(key)
                return orig(...)
            end
        end
    end

    for i = 1, #out do
        menu.options[i] = out[i]
        out[i].id = i
    end
    for i = #out + 1, n + 1 do menu.options[i] = nil end
    menu.numOptions = #out + 1
    menu:calcHeight()
    menu:setWidth(menu:calcWidth())
end

---------------------------------------------------------------------------------------------------
-- Hooks
---------------------------------------------------------------------------------------------------
local function markPending(context)
    if type(context) == "table" and context.options then
        context.cmcPending = true
        context.cmcSorted = false
    end
end

function CMC.install()
    -- debug options are marked (their text does not always say so)
    if ISContextMenu and ISContextMenu.addDebugOption and ISContextMenu.addDebugOption ~= CMC.wDebug then
        local orig = ISContextMenu.addDebugOption
        CMC.wDebug = function(self, ...)
            local o = orig(self, ...)
            if type(o) == "table" then o.cmcDebug = true end
            return o
        end
        ISContextMenu.addDebugOption = CMC.wDebug
    end
    -- the menus to sort: the world's and the inventory's
    if ISWorldObjectContextMenu and ISWorldObjectContextMenu.createMenu ~= CMC.wWorld then
        local orig = ISWorldObjectContextMenu.createMenu
        CMC.wWorld = function(player, worldobjects, x, y, test, ...)
            local r = orig(player, worldobjects, x, y, test, ...)
            if not test then markPending(r) end
            return r
        end
        ISWorldObjectContextMenu.createMenu = CMC.wWorld
    end
    if ISInventoryPaneContextMenu and ISInventoryPaneContextMenu.createMenu ~= CMC.wInv then
        local orig = ISInventoryPaneContextMenu.createMenu
        CMC.wInv = function(...)
            local r = orig(...)
            markPending(r)
            return r
        end
        ISInventoryPaneContextMenu.createMenu = CMC.wInv
    end
    -- sorted at the last moment, after every mod has added its options
    if ISContextMenu and ISContextMenu.prerender and not CMC.wPrerender then
        local orig = ISContextMenu.prerender
        CMC.wPrerender = function(self, ...)
            if self.cmcPending then
                self.cmcPending = false
                pcall(CMC.sort, self)
            end
            return orig(self, ...)
        end
        ISContextMenu.prerender = CMC.wPrerender
    end
    -- a menu that is cleared and filled again is sorted again
    if ISContextMenu and ISContextMenu.clear and not CMC.wClear then
        local orig = ISContextMenu.clear
        CMC.wClear = function(self, ...)
            self.cmcSorted = false
            self.cmcPending = false
            return orig(self, ...)
        end
        ISContextMenu.clear = CMC.wClear
    end
end

CMC.install()
Events.OnGameStart.Add(function()
    CMC.install()
    buildNames()
    loadUsage()
end)
Events.EveryTenMinutes.Add(saveUsage)
Events.OnSave.Add(saveUsage)
Events.OnMainMenuEnter.Add(saveUsage)
