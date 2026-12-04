-- GuardMotherEscape.lua
-- Entity script for GuardMotherEscape in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CGuardMotherEscape

local SCRIPT_AI_PRIORITY_HIGH       = 4
local PRISON_GUARD_MUMBLE_DISTANCE  = 30.0

function Main(quest, me)
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsEnemyOfThing(me, hero)
    end

    while true do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:CanThingBe_Seen_ByOtherThing(hero, me) or quest:CanThingBe_Heard_ByOtherThing(hero, me) then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_055_GUARD_SURPRISED_BY_HERO", me, hero, false)
                quest:GiveThingBestEnemyTarget(me, hero)
                me:ReleaseControl()
                return
            elseif quest:IsDistanceBetweenThingsUnder(hero, me, PRISON_GUARD_MUMBLE_DISTANCE) and math.random(0, 499) == 0 then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_055_GUARD_MOANING_ABOUT_STUFF", me, hero, false)
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end
end
