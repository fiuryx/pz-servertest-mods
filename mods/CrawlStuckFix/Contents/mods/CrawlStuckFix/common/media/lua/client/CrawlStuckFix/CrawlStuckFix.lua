-- Crawl - Stuck Fix (B42)
-- Crawl (Tchernobill) only gets the character up when it has entered the vehicle's area and then left it, and
-- only through the "RiseAnimEnd" event of the getting-up animation. If the character never counts as being under
-- the vehicle, cannot move forward (something in the way, or the server keeps its position), or the event does not
-- arrive, it keeps crawling forever. Here the crawl always ends:
--   * it gets up when it has not moved for a moment, or after a maximum time crawling;
--   * if the getting-up animation does not finish the action, the action ends by itself a few seconds later.
-- Only the end of the action is touched; how you start crawling and how it moves are Crawl's own.

require "Actions/ISCrawlUnderVehicle"

local STUCK_MS = 2000      -- no forward progress for this long: get up
local MAX_MS = 15000       -- longest crawl (the longest trucks at crawling speed, with margin)
local RISE_MS = 4000       -- time allowed for the getting-up animation
local MIN_STEP2 = 0.05 * 0.05

if not ISCrawlUnderVehicle or ISCrawlUnderVehicle.CrawlStuckFix then return end
ISCrawlUnderVehicle.CrawlStuckFix = true

local function now() return getTimestampMs() end

local function getUp(self, t)
    if self.lastUpdateTime ~= nil and self.stopCrawl then
        self:setActionAnim(self.stopCrawl)
        self.lastUpdateTime = nil
    end
    self.csfRiseAt = self.csfRiseAt or t
end

local origUpdate = ISCrawlUnderVehicle.update
function ISCrawlUnderVehicle:update()
    local wasCrawling = self.lastUpdateTime ~= nil
    origUpdate(self)
    local t = now()
    local crawling = self.lastUpdateTime ~= nil

    -- Crawl itself started getting up: start the safety timer for the animation
    if wasCrawling and not crawling then self.csfRiseAt = self.csfRiseAt or t end

    if crawling then
        local x, y = self.character:getX(), self.character:getY()
        if not self.csfStart then
            self.csfStart, self.csfX, self.csfY, self.csfMoved = t, x, y, t
        else
            local dx, dy = x - self.csfX, y - self.csfY
            if dx * dx + dy * dy > MIN_STEP2 then
                self.csfX, self.csfY, self.csfMoved = x, y, t
            end
            if t - self.csfMoved > STUCK_MS or t - self.csfStart > MAX_MS then
                getUp(self, t)
            end
        end
    elseif self.csfRiseAt and t - self.csfRiseAt > RISE_MS then
        -- the getting-up animation never finished the action
        self.isInvalid = true
    elseif self.csfStart == nil and self.csfBegin and t - self.csfBegin > MAX_MS then
        -- never got to the crawling loop at all
        self.isInvalid = true
    end
end

local origStart = ISCrawlUnderVehicle.start
function ISCrawlUnderVehicle:start()
    self.csfBegin = now()
    origStart(self)
end
