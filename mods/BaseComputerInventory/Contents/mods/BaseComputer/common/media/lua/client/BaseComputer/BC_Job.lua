-- Base Computer - a sorting job: trip after trip until everything is in its storage, with a small
-- progress panel and a Stop button. Moving the character by hand (which cancels the queued actions)
-- also stops it.
require "TimedActions/ISBaseTimedAction"
require "TimedActions/ISTimedActionQueue"
require "ISUI/ISPanel"
require "BaseComputer/BC_Sort"
require "BaseComputer/BC_Widgets"

local BC = BaseComputer
local Scan, Sort, W = BC.Scan, BC.Sort, BC.Widgets
local Job = {}
BC.Job = Job

Job.MAX_TRIPS = 40
local current = nil

local function T(key, ...) return getText(key, ...) end

---------------------------------------------------------------------------------------------------
-- Marks the end of a trip in the action queue
---------------------------------------------------------------------------------------------------
BC_SortTripAction = ISBaseTimedAction:derive("BC_SortTripAction")
function BC_SortTripAction:isValid() return true end
function BC_SortTripAction:perform()
    ISBaseTimedAction.perform(self)
    if current and current.trip == self.trip then current.tripDone = true end
end
function BC_SortTripAction:new(character, trip)
    local o = ISBaseTimedAction.new(self, character)
    o.trip = trip
    o.maxTime = 1
    o.stopOnWalk = false
    o.stopOnRun = false
    return o
end

-- Runs a function when the queue reaches it (used to chain the steps of a job).
BC_MarkAction = ISBaseTimedAction:derive("BC_MarkAction")
function BC_MarkAction:isValid() return true end
function BC_MarkAction:perform()
    ISBaseTimedAction.perform(self)
    if self.fn then self.fn() end
end
function BC_MarkAction:new(character, fn)
    local o = ISBaseTimedAction.new(self, character)
    o.fn = fn
    o.maxTime = 1
    o.stopOnWalk = false
    o.stopOnRun = false
    return o
end

---------------------------------------------------------------------------------------------------
-- Progress panel (also used by the crafting job: job.title, job.line(), job.result(), job.stop())
---------------------------------------------------------------------------------------------------
BC_SortPanel = ISPanel:derive("BC_SortPanel")

function BC_SortPanel:new(player)
    local w, h = W.FH * 22, W.FH * 3 + W.BTN_H + W.PAD * 3
    local pn = player:getPlayerNum()
    local x = getPlayerScreenLeft(pn) + (getPlayerScreenWidth(pn) - w) / 2
    local y = getPlayerScreenTop(pn) + W.FH * 6
    local o = ISPanel.new(self, x, y, w, h)
    o.background = false
    o.moveWithMouse = true
    return o
end

function BC_SortPanel:createChildren()
    ISPanel.createChildren(self)
    self.stopBtn = BC_NeatButton:new(0, self.height - W.BTN_H - W.PAD, 10, W.BTN_H, T("UI_BC_Stop"), self,
        function()
            if self.job and self.job.stop then self.job.stop("UI_BC_SortCancelled") else Job.stop("UI_BC_SortCancelled") end
        end)
    self.stopBtn:initialise()
    self.stopBtn:fitWidth(W.FH * 7)
    self.stopBtn:setX((self.width - self.stopBtn.width) / 2)
    self:addChild(self.stopBtn)
end

function BC_SortPanel:prerender()
    W.drawWindow(self, W.FH + 10)
end

function BC_SortPanel:render()
    ISPanel.render(self)
    local j = self.job
    if not j then return end
    self:drawText(j.title or T("UI_BC_SortTitle"), W.PAD, 5, 1, 1, 1, 1, W.FONT)
    local total = math.max(j.total, j.done)
    local line = j.finished and T(j.finished) or (j.line and j.line()) or T("UI_BC_SortProgress", j.done, total)
    self:drawTextCentre(line, self.width / 2, W.FH + 16, 1, 0.85, 0.5, 1, W.FONT)
    if j.finished then
        local result = j.result and j.result() or T("UI_BC_SortResult", j.done, j.protected, j.unmatched, j.full)
        self:drawTextCentre(result, self.width / 2,
            W.FH * 2 + 18, 0.85, 0.85, 0.85, 1, W.FONT)
        return
    end
    -- bar
    local bx, by, bw, bh = W.PAD * 2, W.FH * 2 + 20, self.width - W.PAD * 4, 6
    self:drawRect(bx, by, bw, bh, 0.6, 0, 0, 0)
    if total > 0 then
        self:drawRect(bx, by, bw * math.min(1, j.done / total), bh, 0.9, W.ACCENT.r, W.ACCENT.g, W.ACCENT.b)
    end
end

function BC_SortPanel:close()
    self:setVisible(false)
    self:removeFromUIManager()
end

---------------------------------------------------------------------------------------------------
-- The job
---------------------------------------------------------------------------------------------------
function Job.isRunning() return current ~= nil end

local function nextTrip(j)
    -- The base is read once (or comes from the computer's window); after that each trip only looks at
    -- the inboxes and storages it already knows, which are read live when the trip is planned.
    -- Parts of the base that were not loaded when it was read may be loaded now that the character
    -- walks around it: read it again then.
    local px, py = j.player:getX(), j.player:getY()
    local r, at = j.res, j.readPos
    if r and (r.missing or 0) > 0 and j.computer and BC.squareOf(j.computer) and (not at or math.abs(px - at.x) >= 8 or math.abs(py - at.y) >= 8) then
        j.res = nil
    end
    if not j.res then
        j.res = Scan.run(j.profile, j.computer, j.player, {})
        j.readPos = { x = px, y = py }
    elseif not j.readPos then
        j.readPos = { x = px, y = py }
    end
    local res = j.res
    local plan, reason = Sort.plan(j.player, j.profile, res, { source = j.source, carried = j.carried })
    if not plan then return Job.stop(reason) end
    j.unmatched, j.full, j.protected = plan.unmatched, plan.full, plan.protected
    if plan.moved == 0 then return Job.stop(j.trip == 0 and "UI_BC_SortNothingTitle" or "UI_BC_SortDone") end
    if j.trip >= Job.MAX_TRIPS then return Job.stop("UI_BC_SortDone") end
    j.total = j.done + plan.moved + plan.left
    j.trip = j.trip + 1
    j.tripDone = false
    j.pending = plan.moved
    for id in pairs(plan.picked) do j.carried[id] = true end
    Sort.run(j.player, plan)
    ISTimedActionQueue.add(BC_SortTripAction:new(j.player, j.trip))
end

function Job.start(player, profile, computer, source, carried, res)
    if current then Job.stop("UI_BC_SortCancelled") end
    if Job.closing then
        if Job.closing.panel then Job.closing.panel:close() end
        Job.closing = nil
    end
    local j = { player = player, profile = profile, computer = computer, source = source,
        done = 0, total = 0, trip = 0, carried = carried or {}, unmatched = 0, full = 0, protected = 0, res = res }
    current = j
    j.panel = BC_SortPanel:new(player)
    j.panel.job = j
    j.panel:initialise()
    j.panel:instantiate()
    j.panel:addToUIManager()
    nextTrip(j)
end

function Job.stop(reasonKey)
    local j = current
    if not j then return end
    current = nil
    if reasonKey == "UI_BC_SortCancelled" then ISTimedActionQueue.clear(j.player) end
    j.finished = reasonKey
    HaloTextHelper.addText(j.player, T(reasonKey or "UI_BC_SortDone"))
    if j.panel then j.panel.stopBtn:setVisible(false) end
    -- the panel stays a moment so the result can be read
    j.closeAt = getTimestampMs() + 7000
    Job.closing = j
end

local function onTick()
    local c = Job.closing
    if c and getTimestampMs() > c.closeAt then
        if c.panel then c.panel:close() end
        Job.closing = nil
    end
    local j = current
    if not j then return end
    if j.player:isDead() then return Job.stop("UI_BC_SortCancelled") end
    local q = ISTimedActionQueue.getTimedActionQueue(j.player)
    if q and q.queue and #q.queue > 0 then return end
    if j.tripDone then
        j.done = j.done + (j.pending or 0)
        j.pending = 0
        nextTrip(j)
    else
        -- the queue emptied before the trip ended: the player took over
        Job.stop("UI_BC_SortCancelled")
    end
end
Events.OnTick.Add(onTick)
