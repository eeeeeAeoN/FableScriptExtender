-- CampHostageDoor entity script (ported from NScript::CQ_BanditCampBossBattleScript::CCampHostageDoor)

function Main(quest, me)
    local S = BanditCampBossBattleState
    local C = BanditCampBossBattleConstants
    if not quest:NewScriptFrame() then return end

    local hostageGuard = quest:GetThingWithScriptName("CampHostageGuard")

    while true do
        if not S.HostagesRescued and me:MsgIsUsedByHero() then
            local hero = quest:GetHero()
            if hero and not hero:IsNull()
               and quest:IsObjectInThingsPossession("OBJECT_BANDIT_CAMP_HOSTAGE_KEY", hero) then
                local guardTooClose = hostageGuard and not hostageGuard:IsNull()
                    and hostageGuard:IsAlive()
                    and quest:IsDistanceBetweenThingsUnder(hero, hostageGuard, 5.0)
                if guardTooClose then
                    S.PlayGuardTooCloseCutscene = true
                    while S.PlayGuardTooCloseCutscene do
                        if not quest:NewScriptFrame() then return end
                    end
                else
                    quest:GiveHeroExperience(C.EXPERIENCE_GRANT_LARGE)
                    S.HostagesRescued = true
                    quest:TakeObjectFromHero("OBJECT_BANDIT_CAMP_HOSTAGE_KEY")
                    return
                end
            else
                quest:DisplayGameInfo("TEXT_QST_009_NEED_KEY")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame() then return end
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end
end
