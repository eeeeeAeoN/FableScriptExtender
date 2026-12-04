-- EndGameSister.lua
-- Entity script for EndGameSister (Theresa) in Q_EndGameBossBattle
-- Ported from NScript::CQ_EndGameBossBattleScript::CEndGameSister

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    local S = EndGameBossBattleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not S.IntroFinished do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetTargetable(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsKillable(me, false, true)
    quest:SetIsThingEpicSpellable(me, false)
    quest:SetThingAsConscious(me, false, "FALL_UNCONSCIOUS")
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetEvadeAllHits(me, true)

    while not S.FinalDecision do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:EntitySetTargetable(me, true)
    quest:EntitySetAsDamageable(me, true)
    quest:EntitySetEvadeAllHits(me, false)
    quest:ModifyThingHealth(me, 10000.0, false)
    quest:SetIsThingEpicSpellable(me, true)

    quest:FadeScreenOut(1.3, 0.5)
    quest:Pause(0.5)
    quest:SetThingAsConscious(me, true, "")
    me:ClearAllActionsIncludingLoopingAnimations()
    me:ClearAllActions()
    me:ClearCommands()

    local holdMarker = quest:GetThingWithScriptName("MK_JACK1_HOLDJACK")
    if holdMarker and not holdMarker:IsNull() then
        quest:EntityTeleportToThing(me, holdMarker, false)
    end
    quest:EntitySetAsDrawable(me, false)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        if quest:StartCutscene({ Hero = hero }, nil, nil, false) then
            quest:RunCutscene("CS_JACK_DEATH", true, false)

            local sisterStop = quest:GetThingWithScriptName("MK_END1_SISTER_STOP")
            if sisterStop and not sisterStop:IsNull() then
                quest:EntityTeleportToThing(me, sisterStop, false)
            end
            quest:EntitySetAsDrawable(me, true)

            local csAeons = quest:GetThingWithScriptName("CS_AEONS")
            if csAeons and not csAeons:IsNull() and csAeons:IsAlive() then
                quest:RemoveThing(csAeons, false, true)
            end
            quest:GiveHeroWeapon("OBJECT_SWORD_OF_AEONS", false)
            quest:SetWeaponAsHerosActiveWeapon("OBJECT_SWORD_OF_AEONS")

            quest:EndCutscene()
        end
    end

    while not S.FinalDecisionMade do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        if me:MsgIsHitByWithWeapon("SCRIPT_NAME_HERO", "OBJECT_SWORD_OF_AEONS") then
            S.FinalDecisionMade = true
            quest:SetMasterGameState("JackBossBattleResult", 1)

            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                me:ReleaseControl()
                if quest:StartCutscene({ Hero = hero, Sister = me }, nil, nil, false) then
                    quest:RunCutscene("CS_JACK_BOSS_ENDING_EVIL", true, false)
                    S.FinalCutscenePlayed = true
                    quest:EndCutscene()
                else
                    S.FinalCutscenePlayed = true
                end
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            else
                S.FinalCutscenePlayed = true
            end
        elseif S.SisterNeededForCutscene then
            me:ReleaseControl()
            while S.SisterNeededForCutscene do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
    me:ReleaseControl()
end
