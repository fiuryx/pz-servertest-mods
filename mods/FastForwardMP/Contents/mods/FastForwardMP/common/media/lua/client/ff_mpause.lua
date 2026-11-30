FFMPause = ISPanel:derive("FFPanel")

function FFMPause:prerender()
    if (self.visible) then
        self.text = getText("IGUI_GamePaused");
        self.width = getTextManager():MeasureStringX(UIFont.Small, self.text) + 32;
        self.lineHeight = getTextManager():getFontFromEnum(UIFont.Small):getLineHeight();
        self.height = math.ceil(self.lineHeight * 1.5);
        self:setX(getPlayerScreenWidth(0)/2 - self.width/2);
        self:setY(getPlayerScreenHeight(0)/2 - self.height/2);
    else
        self:setX(0);
        self:setY(0);
        self.width = 0;
        self.height = 0;
    end

    ISPanel.prerender(self);
end

function FFMPause:render()
    ISPanel.render(self);
    if (self.visible) then self:drawText(self.text, 16, ((self.height/2) - self.lineHeight/2), 1, 1, 1, 1, UIFont.Small); end
end

function FFMPause:new()
    local o = {}
    o = ISPanel:new(0, 0, 0, 0);
    setmetatable(o, self)
    self.__index = self;

    o.borderColor = { r = 0, g = 0, b = 0, a = 0 };
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.75};
	return o;
end