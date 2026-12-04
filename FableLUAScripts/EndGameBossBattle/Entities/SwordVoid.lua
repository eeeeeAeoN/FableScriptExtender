-- SwordVoid.lua
-- Entity script for SwordVoid in Q_EndGameBossBattle
-- Ported from NScript::CQ_EndGameBossBattleScript::CSwordVoid

function Main(quest, me)
    local S = EndGameBossBattleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not S.FinalDecision do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    local swordTimer = quest:RegisterTimer()
    quest:SetTimer(swordTimer, 2)

    while not S.FinalDecisionMade do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(swordTimer)
            return
        end

        while not S.FinalDecisionMade do
            local hero = quest:GetHero()
            if hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(me, hero, 3.0)
               and quest:GetTimer(swordTimer) <= 0 then
                break
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(swordTimer)
                return
            end
        end

        if not S.FinalDecisionMade then
            quest:SetTimer(swordTimer, 10)
            local ans = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_039_SWORD_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )

            if ans == 1 then
                S.FinalDecisionMade = true
                quest:SetMasterGameState("JackBossBattleResult", 2)

                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    if quest:StartCutscene({ Hero = hero }, nil, nil, false) then
                        quest:RunCutscene("CS_JACK_BOSS_ENDING_GOOD", true, false)
                        S.FinalCutscenePlayed = true
                        quest:EndCutscene()
                    else
                        S.FinalCutscenePlayed = true
                    end
                else
                    S.FinalCutscenePlayed = true
                end
            end
        end
    end

    quest:DeregisterTimer(swordTimer)
    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
end
