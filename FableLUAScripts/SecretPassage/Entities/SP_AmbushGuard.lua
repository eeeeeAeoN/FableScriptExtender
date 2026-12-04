-- SP_AmbushGuard.lua
-- Entity script for SP_AmbushGuard in Q_SecretPassage
-- Ported from NScript::CQ_SecretPassageScript::CSP_AmbushGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull()
           and (quest:CanThingBe_Seen_ByOtherThing(hero, me) or quest:CanThingBe_Heard_ByOtherThing(hero, me)) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_055_GUARD_SURPRISED_BY_HERO", me, hero, false)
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
