-- Book Binders: colour of the binder. Right-click a binder > Binder colour... > click a square. The colour goes on
-- the cover of the icon (IconColorMask). In multiplayer the server sets it (the colour sent by
-- syncItemFields from a client is not the one the game saves) and sends it to everyone. Renaming is the game's own "Rename" (More > Rename), as for any bag.
require "BookBinders_Accept"
require "ISUI/ISButton"
require "ISUI/ISInventoryPage"

-- Colours: every skill book cover of the game (same colour as the book icons; books that share a
-- cover share a square) plus white, grey and black. Book colours are read from the game's own icons
-- (Item_Book1-14) and from the tint of the newer skill books (Book_Generic + ColorRed/Green/Blue).
BookBinders.COLORS = {
    { r = 147, g = 30,  b = 43,  key = "Red" },
    { r = 92,  g = 51,  b = 47,  skills = { "Husbandry" } },
    { r = 78,  g = 0,   b = 0,   skills = { "Butchering" } },
    { r = 153, g = 79,  b = 95,  skills = { "Electricity" } },
    { r = 244, g = 194, b = 194, skills = { "Tailoring" } },
    { r = 203, g = 104, b = 67,  skills = { "Pottery" } },
    { r = 224, g = 166, b = 75,  skills = { "Mechanics" } },
    { r = 153, g = 129, b = 79,  skills = { "Trapping" } },
    { r = 113, g = 86,  b = 58,  skills = { "Woodwork", "Maintenance" } },
    { r = 38,  g = 23,  b = 9,   skills = { "Glassmaking", "Tracking" } },
    { r = 171, g = 195, b = 100, skills = { "Masonry" } },
    { r = 79,  g = 153, b = 118, skills = { "Farming" } },
    { r = 53,  g = 104, b = 53,  skills = { "PlantScavenging" } },
    { r = 65,  g = 76,  b = 39,  skills = { "Reloading" } },
    { r = 108, g = 123, b = 116, skills = { "MetalWelding" } },
    { r = 55,  g = 95,  b = 107, skills = { "Cooking" } },
    { r = 135, g = 206, b = 250, skills = { "FlintKnapping" } },
    { r = 79,  g = 105, b = 153, skills = { "Doctor" } },
    { r = 58,  g = 69,  b = 72,  skills = { "Blacksmith" } },
    { r = 101, g = 79,  b = 153, skills = { "Fishing" } },
    { r = 206, g = 162, b = 253, skills = { "Carving" } },
    { r = 82,  g = 42,  b = 77,  skills = { "Aiming" } },
    { r = 23,  g = 9,   b = 38,  skills = { "LongBlade" } },
    { r = 225, g = 225, b = 220, key = "White" },
    { r = 120, g = 124, b = 130, key = "Grey" },
    { r = 40,  g = 40,  b = 44,  key = "Black" },
}

local function perkName(id)
    local ok, name = pcall(function()
        local perk = Perks.FromString(id)
        local info = perk and PerkFactory.getPerk(perk)
        return info and info:getName() or nil
    end)
    if ok and name and name ~= "" then return name end
    return id
end

local function colorLabel(c)
    if c.key then return getText("ContextMenu_BookBinder_Color_" .. c.key) end
    local names = {}
    for _, id in ipairs(c.skills) do names[#names + 1] = perkName(id) end
    return getText("ContextMenu_BookBinder_Color_Books", table.concat(names, ", "))
end

local function setColor(item, c, playerNum)
    local r, g, b = c.r / 255, c.g / 255, c.b / 255
    BookBinders.applyColor(item, r, g, b)
    if isClient() then
        -- The server sets and saves the colour and sends it to everyone (BookBinders_Server.lua).
        sendClientCommand(getSpecificPlayer(playerNum), "BookBinders", "setColor", { id = item:getID(), r = r, g = g, b = b })
    end
    local pdata = getPlayerData(playerNum)
    if pdata then
        pdata.playerInventory:refreshBackpacks()
        pdata.lootInventory:refreshBackpacks()
    end
end

-----------------------------------------------------------------------------------------------
-- Colour picker: a small window with a square for each colour. Click one to paint the binder;
-- click outside (or the X) to close it. The name of the colour under the mouse is shown below.
-----------------------------------------------------------------------------------------------
BookBinderColorPicker = ISPanel:derive("BookBinderColorPicker")

local COLS, SW, GAP, PAD = 7, 26, 4, 8

function BookBinderColorPicker:new(x, y, item, playerNum)
    local rows = math.ceil(#BookBinders.COLORS / COLS)
    local fh = getTextManager():getFontHeight(UIFont.Small)
    local w = PAD * 2 + COLS * SW + (COLS - 1) * GAP
    local h = PAD + fh + 6 + rows * SW + (rows - 1) * GAP + 6 + fh * 2 + PAD
    local o = ISPanel.new(self, x, y, w, h)
    o.item = item
    o.playerNum = playerNum
    o.hover = nil
    o.fh = fh
    o.backgroundColor = { r = 0.08, g = 0.08, b = 0.09, a = 0.95 }
    o.borderColor = { r = 0.6, g = 0.6, b = 0.6, a = 1 }
    o.moveWithMouse = true
    return o
end

function BookBinderColorPicker:gridTop()
    return PAD + self.fh + 6
end

function BookBinderColorPicker:indexAt(mx, my)
    local gx, gy = mx - PAD, my - self:gridTop()
    if gx < 0 or gy < 0 then return nil end
    local col, row = math.floor(gx / (SW + GAP)), math.floor(gy / (SW + GAP))
    if col >= COLS or gx - col * (SW + GAP) > SW or gy - row * (SW + GAP) > SW then return nil end
    local i = row * COLS + col + 1
    if i > #BookBinders.COLORS then return nil end
    return i
end

function BookBinderColorPicker:isCurrent(c)
    local it = self.item
    return math.abs(it:getColorRed() - c.r / 255) < 0.02 and math.abs(it:getColorGreen() - c.g / 255) < 0.02
        and math.abs(it:getColorBlue() - c.b / 255) < 0.02
end

function BookBinderColorPicker:render()
    ISPanel.render(self)
    self:drawText(getText("ContextMenu_BookBinder_Color"), PAD, PAD, 1, 1, 1, 1, UIFont.Small)
    self:drawText("X", self.width - PAD - getTextManager():MeasureStringX(UIFont.Small, "X"), PAD, 0.8, 0.8, 0.8, 1, UIFont.Small)
    local top = self:gridTop()
    for i, c in ipairs(BookBinders.COLORS) do
        local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
        local x, y = PAD + col * (SW + GAP), top + row * (SW + GAP)
        self:drawRect(x, y, SW, SW, 1, c.r / 255, c.g / 255, c.b / 255)
        if self:isCurrent(c) then
            self:drawRectBorder(x - 2, y - 2, SW + 4, SW + 4, 1, 1, 0.85, 0.2)
            self:drawRectBorder(x - 1, y - 1, SW + 2, SW + 2, 1, 1, 0.85, 0.2)
        elseif self.hover == i then
            self:drawRectBorder(x - 1, y - 1, SW + 2, SW + 2, 1, 1, 1, 1)
        else
            self:drawRectBorder(x, y, SW, SW, 0.6, 0, 0, 0)
        end
    end
    local rows = math.ceil(#BookBinders.COLORS / COLS)
    local ly = top + rows * SW + (rows - 1) * GAP + 6
    local c = self.hover and BookBinders.COLORS[self.hover]
    if c then
        local label = colorLabel(c)
        -- two lines at most: cut the text where it no longer fits
        local maxW = self.width - PAD * 2
        local line1, line2 = label, ""
        while getTextManager():MeasureStringX(UIFont.Small, line1) > maxW and string.find(line1, " ") do
            local cut = string.match(line1, "^.*() ")
            line2 = string.sub(line1, cut + 1) .. (line2 ~= "" and " " .. line2 or "")
            line1 = string.sub(line1, 1, cut - 1)
        end
        self:drawText(line1, PAD, ly, 0.85, 0.85, 0.85, 1, UIFont.Small)
        if line2 ~= "" then self:drawText(line2, PAD, ly + self.fh, 0.85, 0.85, 0.85, 1, UIFont.Small) end
    end
end

function BookBinderColorPicker:onMouseMove(dx, dy)
    ISPanel.onMouseMove(self, dx, dy)
    self.hover = self:indexAt(self:getMouseX(), self:getMouseY())
end

function BookBinderColorPicker:onMouseMoveOutside(dx, dy)
    ISPanel.onMouseMoveOutside(self, dx, dy)
    self.hover = nil
end

function BookBinderColorPicker:onMouseDown(x, y)
    local i = self:indexAt(x, y)
    if i then
        setColor(self.item, BookBinders.COLORS[i], self.playerNum)
        self:close()
        return true
    end
    if y < self:gridTop() and x > self.width - PAD - 16 then
        self:close()
        return true
    end
    return ISPanel.onMouseDown(self, x, y)
end

function BookBinderColorPicker:onMouseDownOutside(x, y)
    self:close()
end

function BookBinderColorPicker:close()
    self:setVisible(false)
    self:removeFromUIManager()
    if BookBinderColorPicker.instance == self then BookBinderColorPicker.instance = nil end
end

local function openPicker(item, playerNum)
    if BookBinderColorPicker.instance then BookBinderColorPicker.instance:close() end
    local p = BookBinderColorPicker:new(0, 0, item, playerNum)
    local x = math.min(getMouseX() + 10, getCore():getScreenWidth() - p.width - 4)
    local y = math.min(getMouseY() + 10, getCore():getScreenHeight() - p.height - 4)
    p:setX(math.max(0, x))
    p:setY(math.max(0, y))
    p:initialise()
    p:addToUIManager()
    p:setAlwaysOnTop(true)
    BookBinderColorPicker.instance = p
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local item = items and items[1]
    if item and not instanceof(item, "InventoryItem") then item = item.items and item.items[1] end
    if not item or not BookBinders.typeOf(item) then return end
    local o = context:addOption(getText("ContextMenu_BookBinder_Color") .. "...", item, openPicker, playerNum)
    o.color = { r = item:getColorRed(), g = item:getColorGreen(), b = item:getColorBlue(), a = 1 }
    local ok, tex = pcall(function() return item:getTex() end)
    if ok and tex then o.iconTexture = tex end
end)

-- The container buttons down the side of the inventory window show the bag's plain icon, without the
-- colour mask. For a binder, draw the cover mask on top in the binder's colour, like the item list does.
local maskTex = {}
local function getMask(item)
    local def = BookBinders.typeOf(item)
    local path = def and def.mask
    if not path then return nil end
    if maskTex[path] == nil then maskTex[path] = getTexture(path) or false end
    return maskTex[path] or nil
end

local function renderWithMask(self)
    ISButton.render(self)
    local item = self.bbBinder
    local mask = item and self.image and getMask(item)
    if not mask then return end
    local r, g, b = item:getColorRed(), item:getColorGreen(), item:getColorBlue()
    local alpha = self.textureColor and self.textureColor.a or 1
    if self.forcedWidthImage and self.forcedHeightImage then
        self:drawTextureScaledAspect(mask, (self.width / 2) - (self.forcedWidthImage / 2),
            (self.height / 2) - (self.forcedHeightImage / 2), self.forcedWidthImage, self.forcedHeightImage, alpha, r, g, b)
    elseif self.image:getWidthOrig() <= self.width and self.image:getHeightOrig() <= self.height then
        self:drawTextureScaled(mask, (self.width / 2) - (self.image:getWidthOrig() / 2),
            (self.height / 2) - (self.image:getHeightOrig() / 2), self.image:getWidthOrig(), self.image:getHeightOrig(), alpha, r, g, b)
    else
        self:drawTextureScaledAspect(mask, 0, 0, self.width, self.height, alpha, r, g, b)
    end
end

local origAddContainerButton = ISInventoryPage.addContainerButton
function ISInventoryPage:addContainerButton(container, texture, name, tooltip)
    local button = origAddContainerButton(self, container, texture, name, tooltip)
    if button then
        local item = container and container:getContainingItem()
        if item and BookBinders.typeOf(item) then
            button.bbBinder = item
            button.render = renderWithMask
        else
            button.bbBinder = nil
        end
    end
    return button
end


-- How full a binder is, shown with the normal weight of the paper inside: the game counts the
-- reduced weight, so a full binder (5 books) showed "1 / 5". The window title and the tooltip
-- of the container button show "5 / 5" instead.
local function isBinderContainer(inv)
    local it = inv and inv.getContainingItem and inv:getContainingItem()
    return it ~= nil and BookBinders.typeOf(it) ~= nil
end

local function round2(v)
    return math.floor(v * 100 + 0.5) / 100
end

Events.OnGameStart.Add(function()
    local origLoad = ISInventoryPage.loadWeight
    if type(origLoad) == "function" then
        ISInventoryPage.loadWeight = function(inv, ...)
            if isBinderContainer(inv) then
                local ok, w = pcall(BookBinders.paperWeight, inv)
                if ok then return w end
            end
            return origLoad(inv, ...)
        end
    end
    local origAdd = ISInventoryPage.addContainerButton
    ISInventoryPage.addContainerButton = function(self, container, texture, name, tooltip, ...)
        local button = origAdd(self, container, texture, name, tooltip, ...)
        if button and isBinderContainer(container) and type(button.tooltip) == "string" then
            pcall(function()
                -- the tooltip ends with "<weight> / <capacity>"
                local real = round2(BookBinders.paperWeight(container))
                local text, n = string.gsub(button.tooltip, "([\n ])[%d%.]+ / ([%d%.]+)$", "%1" .. tostring(real) .. " / %2")
                if n > 0 then button.tooltip = text end
            end)
        end
        return button
    end
end)

-- The tooltip of a container shows the icons of what is inside, but without their colour: the newer
-- skill books (carving, glassmaking...) share one white icon that the game tints. For a binder, the
-- colour mask of each of those icons is drawn again on top, in the colour of the book. The icons
-- follow the game's own layout: a row at the bottom, last item first, one icon per name.
require "ISUI/ISToolTipInv"

local function drawContentColours(self)
    local item, tip = self.item, self.tooltip
    if not item or not tip or not BookBinders.typeOf(item) then return end
    local inv = item:getItemContainer()
    if not inv or inv:getItems():isEmpty() then return end
    local pad = 5
    local size = math.max(16, getTextManager():getFontHeight(tip:getFont()))
    local tx, ty = tip:getX(), tip:getY()
    local y = ty + tip:getHeight() - pad - size
    local x = tx + pad
    local maxX = tx + tip:getWidth() - pad
    local ox, oy = self:getAbsoluteX(), self:getAbsoluteY()
    local seen = {}
    local items = inv:getItems()
    for i = items:size() - 1, 0, -1 do
        local it = items:get(i)
        local name = it:getName()
        if name == nil or not seen[name] then
            if name then seen[name] = true end
            local mask = it:getTextureColorMask()
            if mask then
                self:drawTextureScaledAspect(mask, x - ox, y - oy, size, size, 1,
                    it:getColorRed(), it:getColorGreen(), it:getColorBlue())
            end
            x = x + size + 1
            if x + size > maxX then break end
        end
    end
end

-- wrapped when the game starts, after other UI mods have set up their tooltip
Events.OnGameStart.Add(function()
    local origTipRender = ISToolTipInv.render
    function ISToolTipInv:render(...)
        local r = origTipRender(self, ...)
        pcall(drawContentColours, self)
        return r
    end
end)
