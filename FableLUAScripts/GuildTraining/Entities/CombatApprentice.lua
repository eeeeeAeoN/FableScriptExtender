-- =============================================================================
-- Entity: CombatApprentice (CCombatApprentice - Q_GuildTraining.c)
-- Melee Graduation Combat Exam against Whisper.
-- =============================================================================

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN = 1
local HERO_ABILITY_LIGHTNING_SPELL = 11

-- Constants from main.def
local GUI_MinHealth = 6.0
local GUI_MeleeGrades = { 18, 15, 10, 5, 0, -5, -11 }

function Init(quest, me)
    quest:Log("CombatApprentice: Init() started.")
end

function OnPersist(quest, me, context)
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end
    quest:Log("CombatApprentice: Main() started.")

    local hero = quest:GetHero()

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then return end
    end

    quest:SetIsPushableByHero(me, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, true)
    me:SetFriendsWithEverythingFlag(true)

    local chatTimer = quest:RegisterTimer()
    quest:SetTimer(chatTimer, 10)
    local targetMarker = quest:GetThingWithScriptName("CombatApprenticeTargetMarker")

    local hasInformation = false
    local waitingForFight = true

    local function cleanup()
        quest:DeregisterTimer(chatTimer)
    end

    while not quest:IsActiveThreadTerminating() do
        local isDeparture = quest:IsQuestActive("Q_GuildTrainingDeparture")
        local meleeGrade = quest:GetMasterGameState("GlobalMeleeGrade") or 0
        local skillGrade = quest:GetMasterGameState("GlobalSkillGrade") or 0
        local willGrade = quest:GetMasterGameState("GlobalWillGrade") or 0

        if isDeparture then
            if meleeGrade < 4 and skillGrade < 4 and willGrade < 4 then
                if not hasInformation then
                    quest:SetThingHasInformation(me, false, true, false)
                    hasInformation = true
                end
            else
                if hasInformation then
                    quest:ClearThingHasInformation(me)
                    hasInformation = false
                end
            end
        end

        if targetMarker and quest:IsDistanceBetweenThingsOver(me, targetMarker, 4.0) then
            if not me:IsPerformingScriptTask() then
                me:MoveToPosition_NonBlocking(targetMarker:GetPos(), 3.0, ENTITY_MOVE_RUN)
            end
        elseif not me:IsPerformingScriptTask()
            and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0)
            and quest:GetTimer(chatTimer) <= 0 then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            quest:SetTimer(chatTimer, 20)
            local convo = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convo, hero)
            if meleeGrade == 7 then
                quest:AddLineToConversation(convo, "TEXT_QST_028_APPRENTICE_MELEE_APLUS_COMMENT", me, hero, false)
            elseif meleeGrade > 0 then
                quest:AddLineToConversation(convo, "TEXT_QST_028_APPRENTICE_MELEE_NOT_APLUS_COMMENT", me, hero, false)
            else
                quest:AddLineToConversation(convo, "TEXT_QST_028_APPRENTICE_MELEE_APPRENTICE_COMMENT", me, hero, false)
            end
        end

        if waitingForFight and me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if me:IsPerformingScriptTask() then
                me:ClearCommands()
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_APPRENTICE_EARLY", 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            elseif quest:GetMasterGameState("HeroTakingGuildTest") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_OTHER_MELEE_GRADE", 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            else
                local whisper = quest:GetThingWithScriptName("MeleeApprentice")
                if not whisper or not whisper:IsAlive() then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_NO_WHISPER", 0)
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                else
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_DEPARTURE_HELLO", 0)
                    end

                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_028_APPRENTICE_MELEE_DEPARTURE_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )

                    if ans == 1 then
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_START", 0)
                        end
                        local currentGrade = quest:GetMasterGameState("GlobalMeleeGrade") or 0
                        if currentGrade ~= 7 and (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_START_APLUS", 0)
                        end

                        quest:FadeScreenOut(0.5, 0.5)
                        quest:Pause(1.0)

                        local heroMeleeStart = quest:GetThingWithScriptName("HeroMeleeStart")
                        local whisperMeleeStart = quest:GetThingWithScriptName("WhisperMeleeStart")
                        if heroMeleeStart then quest:EntityTeleportToThing(hero, heroMeleeStart) end
                        if whisperMeleeStart then quest:EntityTeleportToThing(whisper, whisperMeleeStart) end

                        quest:EntityUnsheatheMeleeWeapon(hero, false)
                        quest:EntityUnsheatheWeapons(whisper, false)

                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()

                        -- Start Duel
                        quest:FadeScreenIn()
                        quest:SetPlayerCreatureOnlyTarget(whisper)
                        quest:SetMasterGameState("HeroTakingGuildTest", true)
                        quest:SetStateBool("StartedMeleeTesting", true)
                        waitingForFight = false

                        quest:ChangeHeroHealthBy(1000.0, true, false)
                        quest:ModifyThingHealth(whisper, 1000.0, false)
                        quest:EntitySetAsKillable(whisper, false, true)
                        quest:EntitySetCombatType(whisper, "HERO_WHISPER_TUTORIAL_ATTACK_STYLE")
                        quest:EntitySetInFaction(whisper, "FACTION_BANDITS")
                        whisper:SetFriendsWithEverythingFlag(false)
                        quest:GiveThingBestEnemyTarget(whisper, hero)
                        quest:SetStateBool("FightFinished", false)

                        local insultTimer = quest:RegisterTimer()
                        quest:SetTimer(insultTimer, 15)

                        quest:DisplayQuestInfo(true)
                        local hudBar = quest:AddQuestInfoBarHealth(
                            whisper,
                            { R = 255, G = 255, B = 255, A = 255 },
                            "HUD_WHISPER_ICON",
                            1.0
                        )

                        local heroInitialHealth = quest:GetHealth(hero) or 0.0
                        local whisperInitialHealth = quest:GetHealth(whisper) or 0.0

                        local disqualified = false
                        local superDisqualified = false

                        local function abortFightCleanup()
                            quest:ResetPlayerCreatureOnlyTarget()
                            if hudBar and hudBar > 0 then
                                quest:RemoveQuestInfoElement(hudBar)
                            end
                            quest:DisplayQuestInfo(false)
                            if whisper and whisper:IsAlive() then
                                quest:EntitySetInFaction(whisper, "FACTION_HERO")
                                whisper:SetFriendsWithEverythingFlag(true)
                                quest:ClearThingBestEnemyTarget(whisper)
                            end
                            quest:SetStateBool("StartedMeleeTesting", false)
                            quest:SetMasterGameState("HeroTakingGuildTest", false)
                            quest:DeregisterTimer(insultTimer)
                        end

                        while not quest:GetStateBool("FightFinished") do
                            if not quest:NewScriptFrame(me) then
                                abortFightCleanup()
                                cleanup()
                                return
                            end

                            if quest:GetMasterGameState("GuildWarningOccuring") then
                                superDisqualified = true
                                disqualified = true
                                quest:SetStateBool("FightFinished", true)
                                break
                            end

                            if whisper:MsgIsHitByWithProjectileWeapon("SCRIPT_NAME_HERO") then
                                quest:EntitySetInFaction(whisper, "FACTION_HERO")
                                whisper:SetFriendsWithEverythingFlag(true)
                                quest:ClearThingBestEnemyTarget(whisper)
                                quest:StartMovieSequence()
                                quest:PauseAllNonScriptedEntities(true)
                                if (quest:GetHealth(me) or 0) > 0 then
                                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_NO_BOW", 0)
                                end
                                quest:SetStateBool("FightFinished", true)
                                disqualified = true
                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                break
                            end

                            if whisper:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_LIGHTNING_SPELL, "SCRIPT_NAME_HERO") then
                                quest:EntitySetInFaction(whisper, "FACTION_HERO")
                                whisper:SetFriendsWithEverythingFlag(true)
                                quest:ClearThingBestEnemyTarget(whisper)
                                quest:StartMovieSequence()
                                quest:PauseAllNonScriptedEntities(true)
                                if (quest:GetHealth(me) or 0) > 0 then
                                    me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_NO_LIGHTNING", 0)
                                end
                                quest:SetStateBool("FightFinished", true)
                                disqualified = true
                                quest:PauseAllNonScriptedEntities(false)
                                quest:EndMovieSequence()
                                break
                            end

                            if (quest:GetHealth(hero) or 0.0) < GUI_MinHealth
                                or (quest:GetHealth(whisper) or 0.0) < GUI_MinHealth then
                                quest:SetStateBool("FightFinished", true)
                                break
                            end

                            if whisper:MsgIsHitBy("SCRIPT_NAME_HERO") then
                                if quest:GetTimer(insultTimer) <= 8 then
                                    local convo = quest:AddNewConversation(whisper, false, false)
                                    quest:AddPersonToConversation(convo, hero)
                                    quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_MELEE_HIT_INSULT", whisper, hero, false)
                                    quest:SetTimer(insultTimer, 15)
                                end
                            elseif hero:MsgIsHitBy("MeleeApprentice") or hero:MsgIsHitBy("MeleeOpponent") then
                                if quest:GetTimer(insultTimer) <= 0 then
                                    local convo = quest:AddNewConversation(whisper, false, false)
                                    quest:AddPersonToConversation(convo, hero)
                                    if quest:IsPlayerCreatureBlocking() then
                                        quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_BLOCK_HIT_INSULT", whisper, hero, false)
                                    else
                                        quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_BATTLE_HIT_INSULT", whisper, hero, false)
                                    end
                                    quest:SetTimer(insultTimer, 15)
                                end
                            end
                        end

                        quest:ResetPlayerCreatureOnlyTarget()
                        if hudBar and hudBar > 0 then
                            quest:RemoveQuestInfoElement(hudBar)
                        end
                        quest:EntitySetInFaction(whisper, "FACTION_HERO")
                        whisper:SetFriendsWithEverythingFlag(true)
                        quest:ClearThingBestEnemyTarget(whisper)
                        quest:DisplayQuestInfo(false)

                        if disqualified then
                            if superDisqualified then
                                quest:Pause(1.0)
                                quest:FadeScreenOut(0.5, 0.5)
                                quest:SheatheHeroWeapons()
                                quest:EntitySheatheWeapons(whisper, false)
                                quest:Pause(1.0)
                            else
                                quest:FadeScreenOut(0.5, 0.5)
                            end

                            quest:ChangeHeroHealthBy(1000.0, true, false)
                            quest:ModifyThingHealth(whisper, 1000.0, false)

                            local heroStand = quest:GetThingWithScriptName("M_MeleeHeroStand")
                            local whisperStand = quest:GetThingWithScriptName("M_MeleeOpponentStand")
                            if heroStand then quest:EntityTeleportToThing(hero, heroStand) end
                            if whisperStand then quest:EntityTeleportToThing(whisper, whisperStand) end

                            quest:EntitySetInFaction(whisper, "FACTION_HERO")
                            quest:FadeScreenIn()
                            waitingForFight = true
                        else
                            local heroEndingHealth = quest:GetHealth(hero) or 0.0
                            local whisperEndingHealth = quest:GetHealth(whisper) or 0.0
                            local score = (whisperInitialHealth - whisperEndingHealth) - (heroInitialHealth - heroEndingHealth)

                            local gradeIdx = 6
                            for idx = 1, #GUI_MeleeGrades do
                                if score >= GUI_MeleeGrades[idx] then
                                    gradeIdx = idx - 1
                                    break
                                end
                            end
                            local gradeValue = 7 - gradeIdx

                            me:ReleaseControl()
                            if quest:StartCutscene({ ME = me, HERO = hero, WHISPER = whisper }, nil, true) then
                                quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_END", true, false)

                                local curGrade = quest:GetMasterGameState("GlobalMeleeGrade") or 0
                                if gradeIdx == 0 then
                                    if curGrade == 7 then
                                        quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_APLUS", true, false)
                                    else
                                        quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_APLUS_PRIZE", true, false)
                                        quest:ClearThingHasInformation(me)
                                        hasInformation = false
                                    end
                                elseif gradeIdx == 1 then
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_A", true, false)
                                elseif gradeIdx == 2 then
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_B", true, false)
                                elseif gradeIdx == 3 then
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_C", true, false)
                                elseif gradeIdx == 4 then
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_D", true, false)
                                elseif gradeIdx == 5 then
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_E", true, false)
                                else
                                    quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_F", true, false)
                                end

                                if curGrade < gradeValue then
                                    quest:SetMasterGameState("GlobalMeleeGrade", gradeValue)
                                end

                                quest:RunCutscene("CS_GUILD_DEPARTURE_MELEE_TEST_OVER", true, false)
                                quest:EndCutscene()
                            end

                            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                                if not quest:NewScriptFrame(me) then
                                    quest:SetStateBool("StartedMeleeTesting", false)
                                    quest:SetMasterGameState("HeroTakingGuildTest", false)
                                    quest:DeregisterTimer(insultTimer)
                                    cleanup()
                                    return
                                end
                            end

                            waitingForFight = true
                            quest:ChangeHeroHealthBy(1000.0, true, false)
                            quest:ModifyThingHealth(whisper, 1000.0, false)
                            quest:EntitySetInFaction(whisper, "FACTION_HERO")
                        end

                        quest:SetStateBool("StartedMeleeTesting", false)
                        quest:SetMasterGameState("HeroTakingGuildTest", false)
                        quest:DeregisterTimer(insultTimer)
                    else
                        if (quest:GetHealth(me) or 0) > 0 then
                            me:Speak(hero, "TEXT_QST_028_APPRENTICE_MELEE_RETURN", 0)
                        end
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                    end
                end
            end
        end

        if not quest:NewScriptFrame(me) then
            cleanup()
            return
        end
    end

    cleanup()
end
