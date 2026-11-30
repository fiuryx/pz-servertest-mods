ff_speeds = {}

ff_speeds[0] = { GameSpeed = 0, GameTime = 0.0001, }
ff_speeds[1] = { GameSpeed = 1, GameTime = 1, }
ff_speeds[2] = { GameSpeed = 2, GameTime = 5, }
ff_speeds[3] = { GameSpeed = 3, GameTime = 20, }
ff_speeds[4] = { GameSpeed = 4, GameTime = 40, }

function ff_getDistance2D(_x1, _y1, _x2, _y2)
	local absX = math.abs(_x2 - _x1);
	local absY = math.abs(_y2 - _y1);
	return math.sqrt(absX^2 + absY^2);
end

function ff_isZombieNearby()
    if (getPlayer():isAsleep()) then return false end
    if (getPlayer():isGhostMode()) then return false end
    local x = getPlayer():getX();
    local y = getPlayer():getY();
    local z = getPlayer():getZ();
    local numVisibleZombies = getPlayer():getStats():getNumVisibleZombies();
    local n2 = ((numVisibleZombies > 4) and 7 or 4);
    local objects = getPlayer():getCell():getObjectListForLua();

    for i = 0, objects:size()-1 do
        local object = objects:get(i);

        if (instanceof(object, "IsoZombie") and (z == object:getZ())) then
            local x2 = object:getX();
            local y2 = object:getY();
            local distanceTo = ff_getDistance2D(x2, y2, x, y);
            if (distanceTo < n2) then return true end
        end
    end

    return false;
end

function ff_getPlayersCount()
    if (isClient() or isServer()) then return getOnlinePlayers():size() end
    return 1;
end

function ff_getPlayers()
    local ff_players = {};
    local players = getOnlinePlayers();

    local isOnline = (isClient() or isServer());
    ff_players.count = (isOnline and players:size() or 0);
    ff_players.players = {};

    if (not isOnline) then return ff_players end

    for i = 0, players:size()-1 do
        ff_players.players[i] = {};
        ff_players.players[i].id = players:get(i):getOnlineID();
    end

    return ff_players;
end

function ff_getPlayersHash()
    local players = getOnlinePlayers(); 
    local hash = tostring(players:size());

    for i = 0, players:size()-1 do
        hash = hash + tostring(players:get(i):getOnlineID());
    end

    return hash;
end