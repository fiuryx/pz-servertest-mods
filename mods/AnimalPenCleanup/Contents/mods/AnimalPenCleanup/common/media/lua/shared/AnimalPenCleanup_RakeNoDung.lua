-- Rake Feathers & Shovel Dung: in the base game rakes also pick up dung ("Rake > Pick up dung"). With this mod the
-- rake is for feathers and the shovel for dung, so the rakes lose the "take dung" tag (on the client and the server).
local RAKES = { "Base.LeafRake", "Base.Rake" }

local function apply()
    local sm = getScriptManager and getScriptManager()
    if not sm or not ItemTag or not ItemTag.TAKE_DUNG then return end
    for _, fullType in ipairs(RAKES) do
        local script = sm:FindItem(fullType)
        local tags = script and script.getTags and script:getTags()
        if tags and tags:contains(ItemTag.TAKE_DUNG) then
            tags:remove(ItemTag.TAKE_DUNG)
            print("[AnimalPenCleanup] " .. fullType .. " no longer picks up dung")
        end
    end
end

apply()
Events.OnGameBoot.Add(apply)
if Events.OnServerStarted then Events.OnServerStarted.Add(apply) end
