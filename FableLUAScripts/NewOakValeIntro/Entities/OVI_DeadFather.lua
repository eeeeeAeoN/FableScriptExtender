-- OVI_DeadFather.lua
-- Entity script for OVI_DeadFather (Father's corpse after the bandit raid)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::COVI_DeadFather (Q_NewOakValeIntro.c)

function Init(quest, me)
    quest:Log("OVI_DeadFather: Init() started.")
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    quest:SetIsPushableByHero(me, false)
end

function Main(quest, me)
    quest:Log("OVI_DeadFather: Main() started.")

    -- Yield initial frame
    if not quest:NewScriptFrame(me) then return end

    -- Acquire scripted control
    me:AcquireControl()

    local dadMarker = quest:GetThingWithScriptName("MK_OVID_DAD")
    if dadMarker then
        quest:EntityTeleportToThing(me, dadMarker)
        quest:EntitySetFacingAngle(me, dadMarker:GetAngleXY())
    end

    me:PlayLoopingAnimation_NonBlocking("CS_DEAD_DAD", -1, false, false)

    -- Wait until hero discovers dead dad (set by PostAttackStuff in NewOakValeIntro.lua)
    while not quest:GetStateBool("DadFound") do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:MiniMapRemoveMarker(me)

    -- Remain dead until quest finishes / level unloads
    while true do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
