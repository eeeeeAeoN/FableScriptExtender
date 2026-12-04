-- PrisonEscapeGuard.lua
-- Entity script for PrisonEscapeGuard in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CPrisonEscapeGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_PRISON_GUARD")
end

function Main(quest, me)
    local S = PrisonEscapeRescueMotherState
    if not me:IsAlive() then return end

    local guardNum    = math.random(1, 2)
    local speechTimer = quest:RegisterTimer()
    quest:SetTimer(speechTimer, 0)

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:GetTimer(speechTimer) == 0 then
            if quest:CanThingBe_Seen_ByOtherThing(hero, me) or S.HitByHero(me) then
                if not S.AlarmSounded then
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(speechTimer)
                            return
                        end
                    end
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    me:PlayAnimation("ALARM", false, false, true)
                    quest:Pause(2.5)
                    quest:PlaySoundOnThing(me, "SND_RACEWHISTLE")
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            quest:DeregisterTimer(speechTimer)
                            return
                        end
                    end
                    if not S.AlarmSounded then
                        S.AlarmSounded = true
                        quest:Play2DSound("SND_BANDIT_ALARM")
                    end
                    me:ReleaseControl()
                end

                quest:SetTimer(speechTimer, 30)
                local line = (guardNum == 1) and "TEXT_AI_GUARD_SEEN_CRIMINAL" or "TEXT_AI_GUARD_SEEN_CRIMINAL_2"
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, line, me, hero, false)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(speechTimer)
            return
        end
    end
end
