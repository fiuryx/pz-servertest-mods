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
--     opts     = { vehicles = bool, floor = bool, skipTrash = bool },
--   }

BaseComputer = BaseComputer or {}
local BC = BaseComputer

BC.MODULE = "BaseComputer"
BC.DATA_KEY = "BaseComputer"
BC.MAX_AREAS = 12
BC.MAX_RULES = 300
BC.MAX_NAME = 32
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
function BC.isComputer(obj)
    if not obj or not obj.getSprite then return false end
    local sprite = obj:getSprite()
    local props = sprite and sprite:getProperties()
    if not props or not props:has("CustomName") then return false end
    return BC.COMPUTER_NAMES[props:get("CustomName")] == true
end

function BC.key(x, y, z)
    return tostring(math.floor(x)) .. "," .. tostring(math.floor(y)) .. "," .. tostring(math.floor(z))
end

function BC.keyOf(obj)
    local sq = obj:getSquare()
    return BC.key(sq:getX(), sq:getY(), sq:getZ())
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
        opts = { vehicles = false, floor = true, skipTrash = true } }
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
    end
    return out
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

function BC.handle(player, command, args)
    if type(args) ~= "table" or type(args.key) ~= "string" or not BC.parseKey(args.key) then return nil end
    local key = args.key
    if command == "get" then
        local rec = BC.record(key, false)
        if not rec then
            return { key = key, access = "anyone", canAdmin = true, denied = false, profile = BC.newProfile(), fresh = true }
        end
        return reply(rec, key, player)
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
    elseif command == "setAccess" then
        if BC.canAdmin(rec, player) and isIn(BC.ACCESS_MODES, args.access) then
            rec.access = args.access
        end
    elseif command == "forget" then
        if BC.canAdmin(rec, player) then
            BC.root().computers[key] = nil
            return { key = key, access = "anyone", canAdmin = true, denied = false, profile = BC.newProfile(), fresh = true }
        end
    else
        return nil
    end
    return reply(rec, key, player)
end
