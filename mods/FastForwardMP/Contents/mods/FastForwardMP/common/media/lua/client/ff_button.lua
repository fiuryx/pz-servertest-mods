FFImage = ISImage:derive("FFButton")

function FFImage:prerender()
    if (self.selected or self:isMouseOver()) then
        self.texture = self.texture_a;
    else
        self.texture = self.texture_n;
    end

    ISImage.prerender(self);
end

function FFImage:onMouseUp(x, y)
    self.parent.parent:setSelected(self.num);
end

function FFImage:setSelected(bSelected)
    self.selected = bSelected;
    if (bSelected) then self.onclick(self.target, self) end
end

function FFImage:isSelected()
    return self.selected;
end

function FFImage:new(num, x, y, w, h, onclick, texture_n, texture_a)
    local o = {}
    o = ISImage:new(x, y, w, h, texture_n);
    setmetatable(o, self)
    self.__index = self;

    o.texture_n = texture_n;
	o.texture_a = texture_a;
	o.onclick = onclick;
    o.selected = false;
    o.num = num;
	return o;
end



FFButton = ISPanel:derive("FFPanel")

function FFButton:prerender()
    if (not self.ffdone) then
        self.ffdone = true;
        self:addChild(self.image);
    end

    ISPanel.prerender(self);
end

function FFButton:setSelected(bSelected)
    self.image:setSelected(bSelected);
end

function FFButton:isSelected()
    return self.image:isSelected();
end

function FFButton:new(num, x, y, w, h, onclick, texture_n, texture_a)
    local o = {}
    o = ISPanel:new(x+2, y, w, h);
    setmetatable(o, self);
    self.__index = self;

    o.image = FFImage:new(num, 0, y, w, h, onclick, texture_n, texture_a);
    o.borderColor = { r = 0, g = 0, b = 0, a = 0 };
    o.ffdone = false;
	return o;
end