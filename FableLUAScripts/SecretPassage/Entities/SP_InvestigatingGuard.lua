-- SP_InvestigatingGuard.lua
-- Entity script for SP_InvestigatingGuard in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CSP_InvestigatingGuard

local SCRIPT_AI_PRIORITY_HIGH = 4
local ENTITY_MOVE_WALK        = 0

function Main(quest, me)
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:CanThingBe_Seen_ByOtherThing(hero, me) or quest:CanThingBe_Heard_ByOtherThing(hero, me) then
                break
            end
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition(hero:GetPos(), 5.0, ENTITY_MOVE_WALK)
            end
            if math.random(0, 199) == 0 then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_055_GUARD_INVESTIGATING_NOISE", me, hero, false)
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:CanThingBe_Seen_ByOtherThing(hero, me) then
            quest:GiveThingBestEnemyTarget(me, hero)
            me:ReleaseControl()
            return
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
