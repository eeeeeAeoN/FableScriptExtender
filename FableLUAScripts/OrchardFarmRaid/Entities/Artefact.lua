-- Artefact.lua
-- Entity script for Orchard Farm crates ("Artefact")
-- Port of NScript::CQ_OrchardFarmRaidScript::CArtefact

function Init(quest, me)
    local count = (quest:GetStateInt("CrateCount") or 0) + 1
    quest:SetStateInt("CrateCount", count)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function Main(quest, me)
    local stolenPos = quest:GetThingWithScriptName("BanditTeamCrateDrop")
    if not stolenPos or stolenPos:IsNull() then
        return
    end

    local heroInsideDropRadius = false

    while me:IsAlive() do
        if quest:IsDistanceBetweenThingsUnder(me, stolenPos, 3.0) then
            if me:IsBeingCarriedBy("SCRIPT_NAME_HERO") then
                if not heroInsideDropRadius then
                    heroInsideDropRadius = true
                end
            else
                local count = quest:GetStateInt("CrateCount") or 0
                if count > 0 then
                    quest:SetStateInt("CrateCount", count - 1)
                end
                quest:SetMasterGameState("OFBRCratesStolen", true)
                quest:RemoveThing(me, false, true)
                return
            end
        else
            heroInsideDropRadius = false
        end

        if not quest:NewScriptFrame(me) then return end
    end
end
