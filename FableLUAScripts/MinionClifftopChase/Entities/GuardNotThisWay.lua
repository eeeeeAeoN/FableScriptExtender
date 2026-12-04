-- GuardNotThisWay.lua
-- Entity script for GuardNotThisWay in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CGuardNotThisWay

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntityAttachToScript(me, S.GetQuestName(quest))

    local commentFreq = quest:RegisterTimer()
    quest:SetTimer(commentFreq, 0)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end

    local runOffPoint = quest:GetThingWithScriptName("M_SummonerRunOffPoint")

    while me:IsAlive() do
        hero = quest:GetHero()
        if quest:GetTimer(commentFreq) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 12.0) then
            if runOffPoint and not runOffPoint:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, runOffPoint, false)
            end
            me:PlayAnimation("AGGRESSIVE_POINTING", false, true, true)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(commentFreq)
                    me:ReleaseControl()
                    return
                end
            end

            hero = quest:GetHero()
            local cid = quest:AddNewConversation(me, false, false)
            if hero and not hero:IsNull() then
                quest:AddPersonToConversation(cid, hero)
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end
            quest:AddLineToConversation(cid, "TEXT_QST_045_GUARD_NOT_THIS_WAY_10", me, hero, false)
            quest:AddLineToConversation(cid, "TEXT_QST_045_GUARD_NOT_THIS_WAY_20", me, hero, false)

            if runOffPoint and not runOffPoint:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, runOffPoint, false)
            end
            me:PlayAnimation("AGGRESSIVE_POINTING", false, true, true)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(commentFreq)
                    me:ReleaseControl()
                    return
                end
            end

            quest:SetTimer(commentFreq, 15)
        end

        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(commentFreq)
            me:ReleaseControl()
            return
        end
    end

    quest:DeregisterTimer(commentFreq)
    me:ReleaseControl()
end
