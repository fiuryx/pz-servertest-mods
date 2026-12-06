-- Book Binders: colour of the binder. Right-click a binder > Binder colour > pick one. The colour goes on
-- the cover of the icon (IconColorMask). In multiplayer the server sets it (the colour sent by
-- syncItemFields from a client is not the one the game saves) and sends it to everyone. Renaming is the game's own "Rename" (More > Rename), as for any bag.
require "BookBinders_Accept"
require "ISUI/ISButton"
require "ISUI/ISInventoryPage"

BookBinders.COLORS = {
    { key = "Red",       r = 178, g = 44,  b = 44  },
    { key = "Orange",    r = 214, g = 112, b = 34  },
    { key = "Yellow",    r = 222, g = 186, b = 46  },
    { key = "Green",     r = 62,  g = 140, b = 70  },
    { key = "Teal",      r = 42,  g = 128, b = 128 },
    { key = "Blue",      r = 52,  g = 86,  b = 150 },
    { key = "Purple",    r = 110, g = 64,  b = 150 },
    { key = "Pink",      r = 206, g = 98,  b = 150 },
    { key = "Brown",     r = 118, g = 78,  b = 44  },
    { key = "Grey",      r = 120, g = 124, b = 130 },
    { key = "Black",     r = 40,  g = 40,  b = 44  },
    { key = "White",     r = 225, g = 225, b = 220 },
}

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

local function swatch(c)
    return { r = c.r / 255, g = c.g / 255, b = c.b / 255, a = 1 }
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local item = items and items[1]
    if item and not instanceof(item, "InventoryItem") then item = item.items and item.items[1] end
    if not item or item:getFullType() ~= "Base.BookBinder" then return end
    local parent = context:addOption(getText("ContextMenu_BookBinder_Color"))
    local sub = ISContextMenu:getNew(context)
    context:addSubMenu(parent, sub)
    for _, c in ipairs(BookBinders.COLORS) do
        local o = sub:addOption(getText("ContextMenu_BookBinder_Color_" .. c.key), item, setColor, c, playerNum)
        o.color = swatch(c)
    end
end)

-- The container buttons down the side of the inventory window show the bag's plain icon, without the
-- colour mask. For a binder, draw the cover mask on top in the binder's colour, like the item list does.
local maskTex
local function getMask()
    if maskTex == nil then
        maskTex = getTexture("media/textures/Item_BookBinder_Mask.png") or false
    end
    return maskTex or nil
end

local function renderWithMask(self)
    ISButton.render(self)
    local item = self.bbBinder
    local mask = item and self.image and getMask()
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
        if item and item:getFullType() == "Base.BookBinder" then
            button.bbBinder = item
            button.render = renderWithMask
        else
            button.bbBinder = nil
        end
    end
    return button
end

-- Moving several items into a binder at once: after the first one, another mod's check on the move
-- says the next items are not valid (every vanilla check passes: the item is still in its source, the
-- binder takes it and has room, and the server would accept the move), so only one item was moved.
-- For a binder, accept the move when those vanilla checks pass. The server still checks every move.
require "TimedActions/ISInventoryTransferAction"
local origIsValid = ISInventoryTransferAction.isValid
function ISInventoryTransferAction:isValid(...)
    if origIsValid(self, ...) then return true end
    local item, src, dst = self.item, self.srcContainer, self.destContainer
    if not item or not src or not dst or not self.started then return false end
    local bag = dst:getContainingItem()
    if not bag or bag:getFullType() ~= BookBinders.TYPE then return false end
    local ok = false
    pcall(function()
        ok = src:contains(item) and not item:getIsCraftingConsumed()
            and dst:isItemAllowed(item) and dst:hasRoomFor(self.character, item)
            and isItemTransactionConsistent(item, src, dst, nil, self.character)
            and not self.isTransferIntoVehicleSeatFromOutside
    end)
    if ok then self.dontAdd = false end
    return ok
end
