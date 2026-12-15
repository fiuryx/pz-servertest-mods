-- Base Computer - shared part: identity of a computer, its saved settings, who may use it,
-- and the checks the server applies to what a client sends.
--
-- Settings live in global ModData "BaseComputer" on the server (or in single-player, in the save):
--   computers["x,y,z"] = {
--     owner   = username of whoever set it up first,
--     access  = "anyone" | "safehouse" | "personal",
--     shared  = profile,                      -- used by "anyone" and "safehouse"
--     personal = { [username] = profile },    -- used by "personal"
--   }
--   profile = {
--     zoneMode = "areas" | "building" | "safehouse",
--     areas    = { {x1, y1, x2, y2, z1, z2, name}, ... },
--     rules    = { [containerKey] = { role = "inbox" } },   -- inboxes for sorting
--   (storage settings are not kept here: they live on the furniture itself, in Manage Containers' format)
--     opts     = { vehicles = bool, floor = bool, skipTrash = bool, playerInv = bool,
--                  hidden = { [category] = true } },     -- categories left out of the totals
--   }
--   cache["x,y,z"] = { [containerKey] = snapshot }      -- last known contents of the base's containers,
--   snapshot = { n = name, x, y, z, t = world hours, i = { {fullType, name, category, count, weight}, ... } }
--   (lets the computer list what is stored in parts of the base that are not loaded right now)

BaseComputer = BaseComputer or {}
local BC = BaseComputer

BC.MODULE = "BaseComputer"
BC.DATA_KEY = "BaseComputer"
BC.MAX_AREAS = 12
BC.MAX_RULES = 300
BC.MAX_NAME = 32
BC.MAX_HIDDEN = 120
BC.MAX_CACHE = 800          -- containers remembered per computer
BC.MAX_CACHE_ITEMS = 250    -- kinds of item remembered per container
BC.CACHE_CHUNK = 60         -- containers per network message
BC.COMPUTER_NAMES = { ["Desktop Computer"] = true }

BC.ZONE_MODES = { "areas", "building", "safehouse" }
BC.ACCESS_MODES = { "anyone", "safehouse", "personal" }

local function isIn(list, value)
    for _, v in ipairs(list) do if v == value then return true end end
    return false
end

function BC.log(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring(select(i, ...)) end
    print("[BaseComputer] " .. table.concat(parts, " "))
end

function BC.sandbox(name, default)
    local vars = SandboxVars and SandboxVars.BaseComputer
    local v = vars and vars[name]
    if v == nil then return default end
    return v
end

-- Largest side of one area in tiles (sandbox, 10..200).
function BC.maxSide()
    local v = tonumber(BC.sandbox("MaxAreaSide", 80)) or 80
    return math.max(10, math.min(200, math.floor(v)))
end

---------------------------------------------------------------------------------------------------
-- The computer itself
---------------------------------------------------------------------------------------------------
-- The desktop computers of the game: the 8 sprites of the "Desktop" group (72-75 are the ones a player
-- places; 76-79 come with the map and their CustomName is a leftover placeholder), any other object of
-- that group (computers from tile packs), and anything named "Desktop Computer".
BC.COMPUTER_SPRITES = {}
for i = 72, 79 do BC.COMPUTER_SPRITES["appliances_com_01_" .. i] = true end

function BC.isComputer(obj)
    if not obj or not obj.getSprite then return false end
    local sprite = obj:getSprite()
    if not sprite then return false end
    local name = sprite.getName and sprite:getName()
    if name and BC.COMPUTER_SPRITES[name] then return true end
    local props = sprite:getProperties()
    if not props then return false end
    if props:has("GroupName") and props:get("GroupName") == "Desktop" then return true end
    return props:has("CustomName") and BC.COMPUTER_NAMES[props:get("CustomName")] == true
end

-- The square of an object; a moveable placed on top of furniture can have none, so it is looked up
-- by its position.
function BC.squareOf(obj)
    local sq = obj and obj.getSquare and obj:getSquare()
    if sq then return sq end
    if obj and obj.getX then
        return getCell():getGridSquare(math.floor(obj:getX()), math.floor(obj:getY()), math.floor(obj:getZ()))
    end
    return nil
end

-- True if a table has at least one entry (the game's Lua has no next()).
function BC.hasAny(t)
    if type(t) ~= "table" then return false end
    for _ in pairs(t) do return true end
    return false
end

function BC.key(x, y, z)
    return tostring(math.floor(x)) .. "," .. tostring(math.floor(y)) .. "," .. tostring(math.floor(z))
end

function BC.keyOf(obj)
    return BC.key(obj:getX(), obj:getY(), obj:getZ())
end

function BC.parseKey(key)
    local x, y, z = string.match(tostring(key or ""), "^(%-?%d+),(%-?%d+),(%-?%d+)$")
    if not x then return nil end
    return tonumber(x), tonumber(y), tonumber(z)
end

-- Electricity as the game checks it for appliances: generator, or grid power inside a room.
function BC.hasPower(square)
    if not square then return false end
    if square:haveElectricity() then return true end
    return square:hasGridPower() and square:getRoom() ~= nil
end

---------------------------------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------------------------------
function BC.newProfile()
    return { zoneMode = "building", areas = {}, rules = {},
        opts = { vehicles = false, floor = true, skipTrash = true, playerInv = false, hidden = {}, craftStore = true } }
end

function BC.root()
    local root = ModData.getOrCreate(BC.DATA_KEY)
    root.computers = root.computers or {}
    return root
end

function BC.record(key, create)
    local root = BC.root()
    local rec = root.computers[key]
    if not rec and create then
        rec = { access = "anyone", shared = BC.newProfile(), personal = {} }
        root.computers[key] = rec
    end
    return rec
end

-- Safehouse around a computer, from its coordinates (the square may not be loaded on the server).
function BC.safehouseAt(x, y)
    if not SafeHouse then return nil end
    local ok, house = pcall(function() return SafeHouse.getSafeHouse(x, y, 1, 1) end)
    if ok then return house end
    return nil
end

local function isAdmin(player)
    if not player then return false end
    if not isClient() and not isServer() then return true end      -- single-player
    local level = player.getAccessLevel and player:getAccessLevel()
    return level ~= nil and level ~= "" and string.lower(level) ~= "none"
end
BC.isAdmin = isAdmin

-- May this player use the computer at all?
function BC.canUse(rec, key, player)
    if not rec or isAdmin(player) then return true end
    local user = player:getUsername()
    if rec.owner == nil or rec.owner == user then return true end
    if rec.access == "safehouse" then
        local x, y = BC.parseKey(key)
        local house = x and BC.safehouseAt(x, y)
        if not house then return false end
        return house:getOwner() == user or house:getPlayers():contains(user)
    end
    return true
end

-- May this player change who can use it?
function BC.canAdmin(rec, player)
    if not rec or rec.owner == nil or isAdmin(player) then return true end
    return rec.owner == player:getUsername()
end

-- The profile this player sees on that computer.
function BC.profileFor(rec, player, create)
    if rec.access == "personal" then
        local user = player:getUsername() or "?"
        rec.personal = rec.personal or {}
        local p = rec.personal[user]
        if not p and create then
            p = BC.newProfile()
            rec.personal[user] = p
        end
        return p or BC.newProfile()
    end
    rec.shared = rec.shared or BC.newProfile()
    return rec.shared
end

---------------------------------------------------------------------------------------------------
-- Cleaning what a client sends (never trust the shape of a network table)
---------------------------------------------------------------------------------------------------
local function int(v, lo, hi)
    v = tonumber(v)
    if not v then return nil end
    v = math.floor(v)
    if lo and v < lo then v = lo end
    if hi and v > hi then v = hi end
    return v
end

local function cleanName(s)
    s = tostring(s or "")
    s = string.gsub(s, "[%c]", "")
    if #s > BC.MAX_NAME then s = string.sub(s, 1, BC.MAX_NAME) end
    return s
end

function BC.cleanProfile(p)
    local out = BC.newProfile()
    if type(p) ~= "table" then return out end
    if isIn(BC.ZONE_MODES, p.zoneMode) then out.zoneMode = p.zoneMode end
    local side = BC.maxSide()
    if type(p.areas) == "table" then
        for _, a in ipairs(p.areas) do
            if #out.areas >= BC.MAX_AREAS then break end
            if type(a) == "table" then
                local x1, y1, x2, y2 = int(a.x1), int(a.y1), int(a.x2), int(a.y2)
                local z1, z2 = int(a.z1, -32, 31), int(a.z2, -32, 31)
                if x1 and y1 and x2 and y2 and z1 and z2 then
                    local area = { x1 = math.min(x1, x2), y1 = math.min(y1, y2), x2 = math.max(x1, x2),
                        y2 = math.max(y1, y2), z1 = math.min(z1, z2), z2 = math.max(z1, z2), name = cleanName(a.name) }
                    if area.x2 - area.x1 < side and area.y2 - area.y1 < side then
                        out.areas[#out.areas + 1] = area
                    end
                end
            end
        end
    end
    if type(p.rules) == "table" then
        local n = 0
        for ckey, r in pairs(p.rules) do
            if n >= BC.MAX_RULES then break end
            if type(ckey) == "string" and #ckey < 120 and type(r) == "table" and r.role == "inbox" then
                out.rules[ckey] = { role = "inbox" }
                n = n + 1
            end
        end
    end
    if type(p.opts) == "table" then
        out.opts.vehicles = p.opts.vehicles == true
        out.opts.floor = p.opts.floor ~= false
        out.opts.skipTrash = p.opts.skipTrash ~= false
        out.opts.playerInv = p.opts.playerInv == true
        out.opts.craftStore = p.opts.craftStore ~= false
        if type(p.opts.hidden) == "table" then
            local n = 0
            for cat, v in pairs(p.opts.hidden) do
                if n >= BC.MAX_HIDDEN then break end
                if v == true and type(cat) == "string" and #cat < 64 then
                    out.opts.hidden[cat] = true
                    n = n + 1
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------------------------------
-- Remembered contents
---------------------------------------------------------------------------------------------------
function BC.cacheOf(key, create)
    local root = BC.root()
    root.cache = root.cache or {}
    local c = root.cache[key]
    if not c and create then
        c = {}
        root.cache[key] = c
    end
    return c
end

local function cleanSnap(s)
    if type(s) ~= "table" then return nil end
    local x, y, z = int(s.x), int(s.y), int(s.z, -32, 31)
    if not (x and y and z) or type(s.i) ~= "table" then return nil end
    local out = { n = cleanName(s.n), x = x, y = y, z = z, t = tonumber(s.t) or 0, h = tonumber(s.h), i = {} }
    for _, it in ipairs(s.i) do
        if #out.i >= BC.MAX_CACHE_ITEMS then break end
        if type(it) == "table" and type(it[1]) == "string" and #it[1] < 120 then
            out.i[#out.i + 1] = { it[1], cleanName(it[2]), tostring(it[3] or "Other"),
                int(it[4], 1, 100000) or 1, tonumber(it[5]) or 0 }
        end
    end
    return out
end

local function countKeys(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

-- Version of a computer's memory: goes up with every change, so a client that already has the current
-- one does not download it again.
function BC.cacheVersion(key)
    local root = BC.root()
    root.cacheVer = root.cacheVer or {}
    return root.cacheVer[key] or 0
end

local function bumpVersion(key)
    local prev = BC.cacheVersion(key)
    BC.root().cacheVer[key] = prev + 1
    return prev, prev + 1
end
BC.bumpCacheVersion = bumpVersion

-- put = { [containerKey] = snapshot }, drop = { containerKey, ... }. Returns the previous and new version.
function BC.cachePut(key, put, drop)
    local cache = BC.cacheOf(key, true)
    if type(drop) == "table" then
        for _, ckey in ipairs(drop) do
            if type(ckey) == "string" then cache[ckey] = nil end
        end
    end
    if type(put) == "table" then
        local n = countKeys(cache)
        for ckey, snap in pairs(put) do
            if type(ckey) == "string" and #ckey < 120 then
                local clean = cleanSnap(snap)
                if clean and (cache[ckey] or n < BC.MAX_CACHE) then
                    if not cache[ckey] then n = n + 1 end
                    cache[ckey] = clean
                end
            end
        end
    end
end

-- (cachePut ends above; the version goes up in BC.cachePutVersioned)
function BC.cachePutVersioned(key, put, drop)
    BC.cachePut(key, put, drop)
    return bumpVersion(key)
end

-- The cache of a computer cut in pieces small enough for one network message each.
function BC.cacheChunks(key)
    local cache = BC.cacheOf(key, false) or {}
    local chunks, cur, n = {}, {}, 0
    for ckey, snap in pairs(cache) do
        cur[ckey] = snap
        n = n + 1
        if n >= BC.CACHE_CHUNK then
            chunks[#chunks + 1] = cur
            cur, n = {}, 0
        end
    end
    if n > 0 or #chunks == 0 then chunks[#chunks + 1] = cur end
    return chunks
end

---------------------------------------------------------------------------------------------------
-- Commands. In multiplayer the server runs them (BC_Server.lua); in single-player the client calls
-- BC.handle directly. Returns the reply for the player, or nil.
---------------------------------------------------------------------------------------------------
local function reply(rec, key, player)
    local denied = not BC.canUse(rec, key, player)
    return {
        key = key,
        owner = rec.owner,
        access = rec.access,
        canAdmin = BC.canAdmin(rec, player),
        denied = denied,
        profile = (not denied) and BC.profileFor(rec, player, false) or nil,
    }
end

---------------------------------------------------------------------------------------------------
-- Zones: the boxes each computer covers, worked out by the client at the computer and kept here so
-- crafting from the base knows where the bases are without opening a computer.
---------------------------------------------------------------------------------------------------
BC.MAX_ZONE_BOXES = 16
BC.MAX_ZONE_SIDE = 400

local function cleanBoxes(boxes)
    if type(boxes) ~= "table" then return nil end
    local out = {}
    for _, b in ipairs(boxes) do
        if #out >= BC.MAX_ZONE_BOXES then break end
        if type(b) == "table" then
            local x1, y1, x2, y2 = int(b.x1), int(b.y1), int(b.x2), int(b.y2)
            local z1, z2 = int(b.z1, -32, 31), int(b.z2, -32, 31)
            if x1 and y1 and x2 and y2 and z1 and z2 and x2 >= x1 and y2 >= y1 and z2 >= z1
                and x2 - x1 <= BC.MAX_ZONE_SIDE and y2 - y1 <= BC.MAX_ZONE_SIDE then
                out[#out + 1] = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, z1 = z1, z2 = z2 }
            end
        end
    end
    return out
end

-- The zones of every computer this player may use: { { key, boxes, profile }, ... }
function BC.zonesFor(player)
    local out = {}
    local user = player:getUsername() or "?"
    for key, rec in pairs(BC.root().computers or {}) do
        if BC.canUse(rec, key, player) then
            local boxes
            if rec.access == "personal" then boxes = rec.pzones and rec.pzones[user] else boxes = rec.zone end
            if boxes and #boxes > 0 then
                out[#out + 1] = { key = key, boxes = boxes, profile = BC.profileFor(rec, player, false) }
            end
        end
    end
    return out
end

function BC.handle(player, command, args)
    if command == "zones" then return { zones = BC.zonesFor(player) } end
    if type(args) ~= "table" or type(args.key) ~= "string" or not BC.parseKey(args.key) then return nil end
    local key = args.key
    if command == "get" then
        local rec = BC.record(key, false)
        if not rec then
            return { key = key, access = "anyone", canAdmin = true, denied = false, profile = BC.newProfile(), fresh = true }
        end
        return reply(rec, key, player)
    end
    if command == "cachePut" then
        if BC.canUse(BC.record(key, false), key, player) then
            local prev, ver = BC.cachePutVersioned(key, args.put, args.drop)
            return { cacheVer = true, key = key, prev = prev, ver = ver }
        end
        return nil
    end
    local rec = BC.record(key, true)
    if not BC.canUse(rec, key, player) then return reply(rec, key, player) end
    if rec.owner == nil then rec.owner = player:getUsername() end
    if command == "setProfile" then
        local clean = BC.cleanProfile(args.profile)
        if rec.access == "personal" then
            rec.personal = rec.personal or {}
            rec.personal[player:getUsername() or "?"] = clean
        else
            rec.shared = clean
        end
    elseif command == "setZone" then
        local boxes = cleanBoxes(args.boxes) or {}
        if rec.access == "personal" then
            rec.pzones = rec.pzones or {}
            rec.pzones[player:getUsername() or "?"] = boxes
        else
            rec.zone = boxes
        end
        return nil
    elseif command == "setAccess" then
        if BC.canAdmin(rec, player) and isIn(BC.ACCESS_MODES, args.access) then
            rec.access = args.access
        end
    elseif command == "forget" then
        if BC.canAdmin(rec, player) then
            BC.root().computers[key] = nil
            if BC.root().cache then BC.root().cache[key] = nil end
            bumpVersion(key)
            return { key = key, access = "anyone", canAdmin = true, denied = false, profile = BC.newProfile(), fresh = true }
        end
    else
        return nil
    end
    return reply(rec, key, player)
end
