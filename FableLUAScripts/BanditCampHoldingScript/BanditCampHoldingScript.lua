-- BanditCampHoldingScript.lua
-- Ported from NScript::CQ_BanditCampHoldingScriptScript

local PathReached = false

function Init(quest)
    PathReached = false
end

function OnPersist(quest, context)
    PathReached = quest:PersistTransferBool(context, "PathReached", PathReached)
end

function Main(quest)
    if not PathReached then
        while not quest:IsLevelLoaded("BanditCampPath_1") do
            if not quest:NewScriptFrame() then return end
        end
        PathReached = true
    end

    while not quest:IsRegionLoaded("BanditCampPathEntrance") do
        if not quest:NewScriptFrame() then return end
    end

    local banditDoor = quest:GetThingWithScriptName("OakValeBanditRaidGate")
    if banditDoor and not banditDoor:IsNull() and not banditDoor:IsOpenDoor() then
        quest:OpenDoor(banditDoor)
    end
end
