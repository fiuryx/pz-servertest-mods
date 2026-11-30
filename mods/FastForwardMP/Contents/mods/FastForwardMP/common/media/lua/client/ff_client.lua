local multiplier = getGameTime():getTrueMultiplier();
local ff_online_players = ff_getPlayers();
local ff_players = {}
local ff_panel = nil;
local ff_mpause = nil;
local update = false;

local function OnCreatePlayer(id, player)
    -- OnCreatePlayer fires repeatedly on B42 (menu return, resync, respawn).
    -- Drop any previous panel first so we don't leak dead panels into the
    -- UIManager on every re-creation.
    if (ff_panel) then ff_panel:removeFromUIManager() end
    if (ff_mpause) then ff_mpause:removeFromUIManager() end

    ff_mpause = FFMPause:new();
    ff_panel = FFPanel:new(player, ff_mpause, bc_pause, bc_play, bc_x1, bc_x2, bc_wait, bc_force);
    ff_panel:addToUIManager();
    ff_mpause:addToUIManager();
    update = true;
end

local function OnPlayerMove(player)
    if not instanceof(player, "IsoPlayer") then return end
    local isMe = (player:getOnlineID() == getPlayer():getOnlineID());
    if (not isMe) then return end
    ff_panel:setSelected(1);
end

local function OnCharacterDeath(character)
    if not instanceof(character, "IsoPlayer") then return end
    local isMe = (character:getOnlineID() == getPlayer():getOnlineID());
    if (not isMe) then return end

    ff_panel:setSelected(1);
    ff_panel:removeFromUIManager();
    ff_mpause:removeFromUIManager();
end

-- Yea, if time is changed on server upon joining the UI will be just fast
-- And you can't really do anything with that, since while user didn't press START
-- There is no player ingame, so you cannot send, recive commands, and even detect that player connected
local function OnGameTimeLoaded()
    getGameTime():setMultiplier(1);
end

local function OnKeyPressed(key)
	if (not MainScreen.instance or not MainScreen.instance.inGame or MainScreen.instance:getIsVisible()) then return end

	if (key == getCore():getKey("Pause")) then
		ff_panel:setSelected(0);
	elseif (key == getCore():getKey("Normal Speed")) then
		ff_panel:setSelected(1);
	elseif (key == getCore():getKey("Fast Forward x1")) then
		ff_panel:setSelected(2);
	elseif (key == getCore():getKey("Fast Forward x2")) then
		ff_panel:setSelected(3);
	elseif (key == getCore():getKey("Fast Forward x3")) then
		ff_panel:setSelected(4);
	end
end

local function OnTick(ticks)
    if (not ff_panel) then return end

    -- The engine hides the HUD (setVisible(false)) when the pause/esc menu
    -- opens, but only restores its own vanilla elements afterwards. Our panel
    -- stays hidden forever. While the player is in-game and no menu is up,
    -- force it back to visible.
    if (MainScreen.instance and MainScreen.instance.inGame and not MainScreen.instance:getIsVisible()) then
        if (not ff_panel:isVisible()) then ff_panel:setVisible(true) end
    end

	if (ff_isZombieNearby() and (ff_panel:getSelected() > 1)) then
        getGameTime():setMultiplier(ff_speeds[1].GameTime);
        ff_panel:setSelected(1);
    end

    if (multiplier ~= getGameTime():getTrueMultiplier()) then
        multiplier = getGameTime():getTrueMultiplier();

        if (multiplier >= ff_speeds[4].GameTime) then
            ff_panel:setSelected(4);
        elseif (multiplier >= ff_speeds[3].GameTime) then
            ff_panel:setSelected(3);
        elseif (multiplier >= ff_speeds[2].GameTime) then
            ff_panel:setSelected(2);
        elseif (multiplier >= ff_speeds[1].GameTime) then
            ff_panel:setSelected(1);
        elseif (multiplier >= ff_speeds[0].GameTime) then
            ff_panel:setSelected(0);
        end
    end

    -- Update player counter for fast forward
    if (ff_panel and isClient() and getPlayer()) then
        local count = 0;

        for _, player in pairs(ff_online_players.players or {}) do
            if (ff_players[player.id] and (ff_panel:getSelected() == ff_players[player.id].select)) then count = count+1; end
        end

        ff_panel:setTooltip(count .. "/" .. ff_online_players.count);
        ff_panel.ff_mpause.visible = (ff_panel:getSelected() == 0) and (count == ff_online_players.count);
    end

    -- Just why the fuck I cannot send data when character is being created
    -- Like what idiot did make this shit coded game

	if (update) then
        ff_panel:setSelected(1);
        ff_sendSpeed(ff_panel:getSelected());
        sendClientCommand("FastForward", "info", {});
    end

    -- Sync actions with server
    --if (ff_panel:getSelected() == 1) then return end --Cannot use this, otherwise endTime wont be updated on server-side, if we reset speed in middle of action
    local action = ISTimedActionQueue.getTimedActionQueue(getPlayer()).current;
    if ((not action) or (action:getJobDelta() < 1)) then return end --WILL ONLY SEND DELTA = 1
    --sendClientCommand("FastForward", "action", { delta = action:getJobDelta() });
end

local function OnServerCommand(module, command, args)
    if (module ~= "FastForward") then return end
    print("FastForward: OnServerCommand -> ", module, " ", command, " ", args);

    if (command == "select") then ff_players[args.pid] = args; OnTick(0); end
    if (command == "select" and args.force) then ff_panel:setSelected(args.select) end
    if (command == "speed") then ff_client_setSpeed(args.GameTime); end
    if (command == "info") then ff_players = args; update = false; OnTick(0); end
    if (command == "online_players") then ff_online_players = args; OnTick(0); end
end

function ff_client_setSpeed(multiplier)
    getGameTime():setMultiplier(multiplier);
    if (multiplier < 0.1) then getSoundManager():pauseSoundAndMusic(true) end
    if (multiplier < 0.1) then getSoundManager():setMusicState("PauseMenu") end
    if (multiplier > 0.1) then getSoundManager():setMusicState("InGame") end
    if (multiplier > 0.1) then getSoundManager():resumeSoundAndMusic() end
    OnTick(0);
end

function ff_sendSpeed(n, force)
    local args = { pid = getPlayer():getOnlineID(), select = n, force = force }
    ff_players[args.pid] = args;
    sendClientCommand("FastForward", "select", args);
end

function bc_pause() ff_sendSpeed(0, false) end
function bc_play() ff_sendSpeed(1, false) end
function bc_x1() ff_sendSpeed(2, false) end
function bc_x2() ff_sendSpeed(3, false) end
function bc_wait() ff_sendSpeed(4, false) end
function bc_force() ff_sendSpeed(ff_panel:getSelected(), true) end

if (isClient()) then
    Events.OnGameTimeLoaded.Add(OnGameTimeLoaded);
    Events.OnCreatePlayer.Add(OnCreatePlayer);
    --Events.OnPlayerMove.Add(OnPlayerMove);
    Events.OnCharacterDeath.Add(OnCharacterDeath);
    Events.OnKeyPressed.Add(OnKeyPressed);
    Events.OnServerCommand.Add(OnServerCommand);
    Events.OnTick.Add(OnTick);
end