-- FarmRearEntrance.lua
-- Entity script for rear entrance blocker/trigger
-- Port of NScript::CQ_OrchardFarmRaidScript::CFarmRearEntrance

function Init(quest, me)
    quest:EntitySetTargetable(me, false)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) then return end

    if me:IsAlive() and quest:GetStateBool("DoneIntroduction") then
        quest:RemoveThing(me, true, true)
    end
end
