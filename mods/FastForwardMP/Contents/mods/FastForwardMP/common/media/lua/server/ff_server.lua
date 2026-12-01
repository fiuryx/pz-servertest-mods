local ISBaseTimedAction_new = ISBaseTimedAction.new;
local ff_timed_actions = {}
local ff_players = {}
local player_hash = "";
local ff_flipper = 0;
local anti_cheat_speed = 2;

-- Ensure shared helpers are loaded (ff_getPlayersHash, ff_getPlayers, ff_speeds)
require "ff_shared"

-- zombie.core.NetTimedAction#parse() -> LuaManager.caller.protectedCall(LuaManager.thread, functionObject, arguments);
function ISBaseTimedAction:new(...)
    local o = ISBaseTimedAction_new(self, ...);
    if (o and o.character and o.character.getOnlineID) then
        ff_timed_actions[o.character:getOnlineID()] = o;
    end
    return o;
end

local function ff_setSpeed(n)
    local speed = ff_speeds[n];
    if (not speed) then speed = ff_speeds[1] end

    -- Set game time also on server side
    local saved_multiplier = getGameTime():getTrueMultiplier();
    getGameTime():setMultiplier(speed.GameTime);
    local multiplier = getGameTime():getTrueMultiplier();
    getGameTime():setMultiplier(saved_multiplier);
    if (saved_multiplier == multiplier) then return end
    getGameTime():setMultiplier(speed.GameTime);

    -- Disable anti-cheat for type speed, so players won't get kicked
    if (n == 1) then
        local option = getServerOptions():getOptionByName("AntiCheatSpeed");
        if (option) then option:setValue(anti_cheat_speed) end
    else
        local option = getServerOptions():getOptionByName("AntiCheatSpeed");
        if (option) then anti_cheat_speed = option:getValue() end
        if (option) then option:setValue(4) end
    end

    -- Sync with other clients
    sendServerCommand("FastForward", "speed", speed);
end

-- When client sends request
local function OnClientCommand(module, command, player, args)
    if (module ~= "FastForward") then return end
    --print("FastForward: OnClientCommand -> ", module, " ", command, " ", args);

    if (command == "select") then
        args.pid = player:getOnlineID();
        if (not ff_players[args.pid]) then ff_players[args.pid] = {} end
        ff_players[args.pid].select = args.select;
        sendServerCommand("FastForward", "select", args);
    end

    if (command == "info") then
        local pid = player:getOnlineID();
        if (not ff_players[pid]) then ff_players[pid] = {} end
        sendServerCommand(player, "FastForward", "info", ff_players);
        sendServerCommand("FastForward", "online_players", ff_getPlayers());
        player_hash = ff_getPlayersHash();
    end

    -- zombie.core.NetTimedAction#parse() -> this.action.rawset("netAction", this);
    -- This wont work with books with pages and other stuff, because that is handled separately
    -- ISReadABook.lua (ISSUE) -> emulateAnimEvent(self.netAction, self.maxTime * 8.0 / numPages, "ReadAPage", nil)
    if (command == "action") then
        local action = ff_timed_actions[player:getOnlineID()];
        --if (action and (args.delta > 0)) then action.action:setJobDelta(args.delta) end
        if (action and (args.delta >= 1)) then action.netAction:forceComplete() end
    end
end

-- FastForward MP (fixed) - network desync fix
-- The original version moved the server clock with GameTime.setServerTimeShift()
-- so server timed actions would finish faster. Clients sync their clock to the
-- RAW server clock (TimeSync packet uses System.nanoTime), so any shift made
-- every vehicle/player packet look like it came from the future, and the shift
-- was never undone: players sharing a vehicle saw it in different places.
--
-- Now the server clock is never shifted. Instead, the end time of each running
-- timed action is moved (NetTimedAction:setDuration): it finishes sooner while
-- time is accelerated and freezes while paused.
--   endTime = startTime + realElapsed + (duration - virtualElapsed) / multiplier

if (isServer()) then GameTime.setServerTimeShift(0) end

local ff_tracked = {};
local ff_lastNow = nil;

local ISBaseTimedAction_new_track = ISBaseTimedAction.new;
function ISBaseTimedAction:new(...)
    local o = ISBaseTimedAction_new_track(self, ...);
    if (o and isServer()) then ff_tracked[o] = true end
    return o;
end

local function UpdateServerSystemTime()
    local now = GameTime.getServerTimeMills();
    if (not ff_lastNow) then ff_lastNow = now; return end
    local dt = now - ff_lastNow;
    ff_lastNow = now;
    if (dt <= 0) then return end

    local mult = getGameTime():getTrueMultiplier();
    if (mult <= 0) then mult = 0.0001 end

    for action, _ in pairs(ff_tracked) do
        local net = action.netAction;
        if (net == nil) then
            action.ffAge = (action.ffAge or 0) + dt;
            if (action.ffAge > 10000) then ff_tracked[action] = nil end
        else
            local ok, p = pcall(net.getProgress, net);
            if ((not ok) or (p == nil) or (p >= 1) or (p < 0)) then
                ff_tracked[action] = nil;
            elseif (action.ffState == nil) then
                if (mult ~= 1) then
                    -- learn start and duration from two progress samples
                    if (action.ffP0 == nil) then
                        action.ffP0 = p; action.ffT0 = now;
                    elseif (p > action.ffP0) then
                        local dur = (now - action.ffT0) / (p - action.ffP0);
                        action.ffState = { start = now - p * dur, dur = dur, virt = p * dur };
                    end
                end
            else
                local st = action.ffState;
                st.virt = st.virt + dt * mult;
                local remaining = st.dur - st.virt;
                if (remaining < 0) then remaining = 0 end
                local newDur = (now - st.start) + remaining / mult;
                if ((newDur > 0) and (newDur < 86400000)) then
                    pcall(net.setDuration, net, newDur);
                end
            end
        end
    end
end

-- Applies the speed every player voted for (any disagreement -> normal speed).
-- It was lost in 1.0 together with the old clock shift code: OnTick failed every tick and nothing worked.
local function UpdateServerMultiplier()
    local players = getOnlinePlayers();
    local previous = -1;

    --HMM, if players connect and disconnect at the same time this could break
    if (player_hash ~= ff_getPlayersHash()) then
        sendServerCommand("FastForward", "online_players", ff_getPlayers());
        player_hash = ff_getPlayersHash();
    end

    for i = 0, players:size()-1 do
        local pid = players:get(i):getOnlineID();
        if (ff_players[pid] and (previous == -1)) then previous = ff_players[pid].select end
        if (ff_players[pid] and (previous ~= ff_players[pid].select)) then ff_setSpeed(1); return end
    end

    if (previous == 0) then ff_flipper = math.fmod(ff_flipper+1, 2) end -- Delay sending speed 0 by 2 ticks
    if ((previous == 0) and (ff_flipper ~= 0)) then return end -- This is need for clients to have time to show and render pause panel
    if (previous ~= -1) then ff_setSpeed(previous) end
end

-- Food cooking does not follow the accelerated clock in Build 42 multiplayer:
-- the server only runs IsoCell.ProcessItems() (which drives Food.update ->
-- cookingTime) once every 5000 ms of REAL time, a throttle neither the game
-- multiplier nor our time shift affect. Singleplayer processes items every
-- frame. While time is accelerated we replicate that here, advancing every
-- cooking Food each tick so cooking keeps pace with the clock.

local function UpdateCooking()
    if (getGameTime():getTrueMultiplier() <= 1) then return end

    local w = getWorld();
    local cell = w and w:getCell();
    if (not cell) then return end
    local items = cell:getProcessItems();
    if (not items) then return end

    for i = 0, items:size() - 1 do
        local item = items:get(i)
        if item and instanceof(item, "Food") then item:update(); end
    end
end

-- map_t.bin serializes GameTime.multiplier; a save in FF/pause bakes the speed, and reload (post-crash) speeds up. Reset it on load.
local function OnGameTimeLoaded()
    getGameTime():setMultiplier(1);
end

local function OnTick(tick)
    UpdateServerMultiplier();
    UpdateServerSystemTime();
    UpdateCooking();
end

-- Listen to client requests on server-side
if (isServer()) then
    Events.OnClientCommand.Add(OnClientCommand);
    Events.OnGameTimeLoaded.Add(OnGameTimeLoaded);
    Events.OnTick.Add(OnTick);
end