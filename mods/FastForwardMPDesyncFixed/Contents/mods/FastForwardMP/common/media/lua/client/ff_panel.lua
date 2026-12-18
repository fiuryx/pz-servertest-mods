FFPanel = ISPanel:derive("FFPanel")

function FFPanel:prerender()
    self:setX(getPlayerScreenWidth(0) - self.width - 14);

    if (UIManager.getClock():isVisible()) then
        self:setY(16 + UIManager.getClock():getHeight());
    else
        self:setY(10);
    end

    if (not self.ffdone) then
        self.ffdone = true;
        self:addChild(self.Pause);
        self:addChild(self.Play);
        self:addChild(self.FastForward);
        self:addChild(self.FasterForward);
        self:addChild(self.Wait);
        self:addChild(self.Force);
    end

    local b1 = (not SandboxVars.FastForward.ForceAdminOnly) or (SandboxVars.FastForward.ForceAdminOnly and isAdmin());
    self.Force:setVisible(SandboxVars.FastForward.AllowForce and b1);
    self.Force:setWidth(self.Force:isVisible() and self.Force.image:getWidth() or 0);

    local result = nil;
    if (self.Force.width ~= 0) then result = self.Force end
    if (self.Wait.width ~= 0) then result = self.Wait end
    if (self.FasterForward.width ~= 0) then result = self.FasterForward end
    if (self.FastForward.width ~= 0) then result = self.FastForward end
    if (self.Play.width ~= 0) then result = self.Play end
    if (self.Pause.width ~= 0) then result = self.Pause end

    self:setWidth(self.Force.x + self.Force.width);
    self:drawText(self.tooltip, result.x, (self.Force.y + self.Force.height), 1, 1, 1, 1, self.tooltipFont);
    ISPanel.prerender(self);
end

function FFPanel:setSelected(n)
    if (n == 5) then self.Force:setSelected(true) end
    if (n == 5) then self.Force:setSelected(false) end

    if ((n < 0) or (n > 4)) then return end
    if ((n == 0) and (self.Pause:isSelected() or self.Pause.width == 0)) then return end
    if ((n == 1) and (self.Play:isSelected() or self.Play.width == 0)) then return end
    if ((n == 2) and (self.FastForward:isSelected() or self.FastForward.width == 0)) then return end
    if ((n == 3) and (self.FasterForward:isSelected() or self.FasterForward.width == 0)) then return end
    if ((n == 4) and (self.Wait:isSelected() or self.Wait.width == 0)) then return end

    self.Pause:setSelected(false);
    self.Play:setSelected(false);
    self.FastForward:setSelected(false);
    self.FasterForward:setSelected(false);
    self.Wait:setSelected(false);

    if (n == 0) then self.Pause:setSelected(true) end
    if (n == 1) then self.Play:setSelected(true) end
    if (n == 2) then self.FastForward:setSelected(true) end
    if (n == 3) then self.FasterForward:setSelected(true) end
    if (n == 4) then self.Wait:setSelected(true) end
end

function FFPanel:getSelected()
    if (self.Pause:isSelected()) then return 0 end
    if (self.Play:isSelected()) then return 1 end
    if (self.FastForward:isSelected()) then return 2 end
    if (self.FasterForward:isSelected()) then return 3 end
    if (self.Wait:isSelected()) then return 4 end
    return -1;
end

function FFPanel:setTooltip(tooltip)
    self.tooltip = tooltip;
end

function FFPanel:makeButton(tex1, tex2, num, x, callback)
    local style = (SandboxVars.FastForward.IconStyle == 2) and "b42" or "b41";
    local alpha = (SandboxVars.FastForward.IconStyle == 2) and 0.8 or 0.5;
    local baseX = (SandboxVars.FastForward.IconStyle == 2) and 3 or 0;
    local baseY = (SandboxVars.FastForward.IconStyle == 2) and 3 or 0;
    local extraX = (SandboxVars.FastForward.IconStyle == 2) and 6 or 0;
    local extraY = (SandboxVars.FastForward.IconStyle == 2) and 6 or 0;

    local tex_n = getTexture("media/textures/" .. style .. "/" .. tex1);
    local tex_a = getTexture("media/textures/" .. style .. "/" .. tex2);

    local w = ((tex_n and tex_n:getWidth()) or 0) + extraX;
    local h = ((tex_n and tex_n:getHeight()) or 0) + extraY;
    local btn = FFButton:new(num, x, 0, w, h, callback, tex_n, tex_a);
    if (not callback) then btn.width = 0 end
    btn.image:setX(baseX);
    btn.image:setY(baseY);
    btn.backgroundColor.a = alpha;
    return btn;
end

function FFPanel:new(player, ff_mpause, bc_pause, bc_play, bc_x1, bc_x2, bc_wait, bc_force)
    local o = {}
    o = ISPanel:new(10, 10, 0, 0);
    setmetatable(o, self)
    self.__index = self;

    self.Pause = self:makeButton("ff_pause.png", "ff_pause_a.png", 0, 0, bc_pause);
    self.Play = self:makeButton("ff_play.png", "ff_play_a.png", 1, self.Pause.x + self.Pause.width, bc_play);
    self.FastForward = self:makeButton("ff_x1.png", "ff_x1_a.png", 2, self.Play.x + self.Play.width, bc_x1);
    self.FasterForward = self:makeButton("ff_x2.png", "ff_x2_a.png", 3, self.FastForward.x + self.FastForward.width, bc_x2);
    self.Wait = self:makeButton("ff_wait.png", "ff_wait_a.png", 4, self.FasterForward.x + self.FasterForward.width, bc_wait);
    self.Force = self:makeButton("ff_force.png", "ff_force_a.png", 5, self.Wait.x + self.Wait.width, bc_force);

    o.player = player;
    o.ff_mpause = ff_mpause;
    o.ffdone = false;
    o.height = (self.Force.height * 2);
    o.background = false;
    o.borderColor = { r = 0, g = 0, b = 0, a = 0 };
    o.tooltipFont = (SandboxVars.FastForward.IconStyle == 2) and UIFont.Medium or UIFont.Small;
    o:setTooltip("1/" .. ff_getPlayersCount());
	return o;
end