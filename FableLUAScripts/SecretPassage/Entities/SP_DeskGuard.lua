-- SP_DeskGuard.lua
-- Entity script for SP_DeskGuard in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CSP_DeskGuard

local SCRIPT_AI_PRIORITY_HIGH = 4

function Main(quest, me)
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:CanThingBe_Seen_ByOtherThing(hero, me) or quest:CanThingBe_Heard_ByOtherThing(hero, me) then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_055_GUARD_SURPRISED_BY_HERO", me, hero, false)
                quest:GiveThingBestEnemyTarget(me, hero)
                me:ReleaseControl()
                return
            elseif not me:IsPerformingScriptTask() and math.random(0, 499) == 0 then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_055_GUARD_WORKING_UNDERGROUND", me, hero, false)
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
