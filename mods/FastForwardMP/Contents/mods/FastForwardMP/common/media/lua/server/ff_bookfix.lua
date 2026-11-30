require "TimedActions/ISReadABook"

-- B42 MP advances a book's page counter through the recurring "ReadAPage" anim
-- event that ISReadABook:serverStart schedules via emulateAnimEvent. The engine
-- AnimEventEmulator deletes any emulated event 1,800,000 ms of server-clock after
-- it starts (getDurationMax), so on long day-length servers a single book read
-- outlasts that window: the page counter freezes mid-read (e.g. 126/220) and the
-- natural forceComplete-at-100% never fires. We re-register the event before the
-- cap removes it, which keeps pages advancing and lets the read finish normally.

local ISReadABook_animEvent = ISReadABook.animEvent;
local REARM_MS = 1200000;

function ISReadABook:animEvent(event, parameter)
    ISReadABook_animEvent(self, event, parameter);
    if ((event ~= "ReadAPage") or (not isServer())) then return end

    local numPages = self.item and self.item:getNumberOfPages() or 0;
    if (numPages <= 0) then return end
    local now = GameTime.getServerTimeMills();

    if (not self.mpffNextRearm) then
        self.mpffNextRearm = now + REARM_MS;
    elseif (now >= self.mpffNextRearm) then
        emulateAnimEvent(self.netAction, self.maxTime * 8.0 / numPages, "ReadAPage", nil);
        self.mpffNextRearm = now + REARM_MS;
    end
end
