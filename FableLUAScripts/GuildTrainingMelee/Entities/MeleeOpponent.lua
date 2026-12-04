-- MeleeOpponent.lua
-- Entity script for Whisper in GuildTrainingMelee
-- Functional parity port of NScript::CQ_GuildTrainingMeleeScript::CMeleeOpponent::Main (lines 605-1811)

local GUI_MIN_HEALTH = 6.0 -- From main.def: GUI_MinHealth
local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Main(quest, me)
    quest:Log("MeleeOpponent: Main() started.")

    -- Acquire control before waiting on TalkedToWhisper (matches C++ CMeleeOpponent::Main)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end
    quest:EntitySetAsKillable(me, false, true)

    -- Wait until Main quest script has finished intro cutscene (lines 832-839)
    while not quest:GetStateBool("TalkedToWhisper") do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- Run to M_MeleeOpponentStand (lines 840-876)
    me:ClearAllActions()
    local standMarker = quest:GetThingWithScriptName("M_MeleeOpponentStand")
    if standMarker then
        quest:Log("MeleeOpponent: Starting run to M_MeleeOpponentStand.")
        me:MoveToPosition_NonBlocking(standMarker:GetPos(), 3.0, 1)
    end

    local retryFrames = 0
    while (me:IsPerformingScriptTask() or (standMarker and not quest:IsDistanceBetweenThingsUnder(me, standMarker, 3.5))) and not quest:GetStateBool("WhisperStopWalking") do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
        if standMarker and not me:IsPerformingScriptTask() and not quest:IsDistanceBetweenThingsUnder(me, standMarker, 3.5) then
            retryFrames = retryFrames + 1
            if retryFrames >= 15 then
                retryFrames = 0
                me:MoveToPosition_NonBlocking(standMarker:GetPos(), 3.0, 1)
            end
        else
            retryFrames = 0
        end
    end

    me:ClearCommands_NonBlocking()
    me:ReleaseControl()
    quest:SetStateBool("WhisperArrived", true)
    quest:EntitySetAsKillable(me, false, true)

    -- Cache hero outside of loops (Rule 3)
    local hero = quest:GetHero()

    -- State 1: Standby, waiting for test to start
    while quest:GetStateInt("TutorialState") == 1 do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame(me) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
            end
            if quest:GetHealth(me) > 0 then
                me:Speak(hero, "TEXT_QST_028_WHISPER_MEET", 0, false, true, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
        elseif me:MsgIsHitByHero() then
            quest:SetStateBool("EarlyHitWhisper", true)
        end

        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- Main Repeatable Training Loop
    local repeatMelee = true

    while repeatMelee do
        local insultTimer = quest:RegisterTimer()

        -- =========================================================================
        -- State 3: Attack Practice with OBJECT_IRON_LONGSWORD
        -- =========================================================================
        while quest:GetStateInt("TutorialState") ~= 3 do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        quest:SetStateBool("MeleeOpponentReset", false)
        quest:EntitySetCombatType(me, "HERO_WHISPER_TUTORIAL_ATTACK_STYLE_DONT_ATTACK")
        quest:GiveThingBestEnemyTarget(me, hero)
        quest:EntitySetInFaction(me, "FACTION_BANDITS")
        me:SetFriendsWithEverythingFlag(false)
        quest:SetTimer(insultTimer, 15)

        local badHit = 0

        while quest:GetStateInt("TutorialState") == 3 do
            if quest:GetStateInt("GenericTutorialCounter") >= 7 then
                break
            end

            -- Check if hit by Hero wielding Iron Longsword
            if me:MsgIsHitByHeroWithWeapon("OBJECT_IRON_LONGSWORD") then
                quest:SetStateInt("GenericTutorialCounter", quest:GetStateInt("GenericTutorialCounter") + 1)
                if quest:GetTimer(insultTimer) <= 8 then
                    local convo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convo, hero)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_MELEE_HIT_INSULT", me, hero, false)
                    quest:SetTimer(insultTimer, 15)
                end
            elseif me:MsgIsHitByHero() then
                -- Hit without Iron Longsword
                quest:ModifyThingHealth(me, 1000.0, false)
                if badHit == 0 then
                    if quest:IsXbox() then
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_SWORD_WIELD_HELP")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(insultTimer)
                                return
                            end
                        end
                    else
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_SWORD_WIELD_HELP_PC")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(insultTimer)
                                return
                            end
                        end
                    end
                end
                badHit = (badHit + 1) % 5
            end

            -- Reminder taunt when timer expires
            if quest:GetTimer(insultTimer) <= 0 then
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_MELEE_WAIT_INSULT", me, hero, false)
                quest:SetTimer(insultTimer, 15)
            end

            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        -- =========================================================================
        -- State 4: Block Practice
        -- =========================================================================
        while quest:GetStateInt("TutorialState") ~= 4 do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        quest:EntitySetCombatType(me, "HERO_WHISPER_TUTORIAL_VS_BLOCK_ATTACK_STYLE")
        quest:GiveThingBestEnemyTarget(me, hero)
        quest:EntitySetInFaction(me, "FACTION_BANDITS")
        me:SetFriendsWithEverythingFlag(false)
        quest:SetTimer(insultTimer, 15)
        badHit = 0

        while quest:GetStateInt("TutorialState") == 4 do
            if quest:GetStateInt("GenericTutorialCounter") >= 5 then
                break
            end

            -- Check if Hero successfully blocked Whisper's attack
            if quest:IsPlayerCreatureBlocking() and hero:MsgIsHitBy("MeleeOpponent") then
                quest:SetStateInt("GenericTutorialCounter", quest:GetStateInt("GenericTutorialCounter") + 1)
                if quest:GetTimer(insultTimer) <= 8 then
                    local convo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convo, hero)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_BLOCK_HIT_INSULT", me, hero, false)
                    quest:SetTimer(insultTimer, 15)
                end
            elseif hero:MsgIsHitBy("MeleeOpponent") then
                -- Hero took damage without blocking
                if badHit ~= 0 then
                    if math.random(1, 2) == 1 and quest:GetTimer(insultTimer) <= 8 then
                        local convo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convo, hero)
                        quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_BATTLE_HIT_INSULT", me, hero, false)
                        quest:SetTimer(insultTimer, 15)
                    end
                else
                    -- Guildmaster reprimands hero and on-screen help displays
                    local guildMaster = quest:GetThingWithScriptName("TheRealGuildmaster")
                    if guildMaster then
                        local convo = quest:AddNewConversation(guildMaster, false, false)
                        quest:AddPersonToConversation(convo, hero)
                        quest:AddLineToConversation(convo, "TEXT_QST_028_MAZE_BLOCK", guildMaster, hero, false)
                    end
                    if quest:IsXbox() then
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_BLOCK_HELP")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(insultTimer)
                                return
                            end
                        end
                    else
                        quest:DisplayGameInfo("TEXT_QST_028_ONSCREENHELP_BLOCK_HELP_PC")
                        while not quest:MsgIsGameInfoClickedPast() do
                            if not quest:NewScriptFrame(me) then
                                quest:DeregisterTimer(insultTimer)
                                return
                            end
                        end
                    end
                    quest:SetTimer(insultTimer, 15)
                end
                badHit = (badHit + 1) % 5
            elseif me:MsgIsHitByHero() then
                -- Hero attacked Whisper instead of blocking
                if quest:GetTimer(insultTimer) <= 8 then
                    local convo = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convo, hero)
                    quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_MELEE_NOT_BLOCK", me, hero, false)
                    quest:SetTimer(insultTimer, 15)
                end
            end

            -- Reminder taunt if hero is idling
            if quest:GetTimer(insultTimer) <= 0 then
                local convo = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(convo, hero)
                quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_BLOCK_WAIT_INSULT", me, hero, false)
                quest:SetTimer(insultTimer, 15)
            end

            -- Safety check: stop targeting hero if hero health drops too low
            if quest:GetHealth(hero) < GUI_MIN_HEALTH then
                quest:ClearThingBestEnemyTarget(me)
            end

            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        -- =========================================================================
        -- State 6: Sparring Match
        -- =========================================================================
        while quest:GetStateInt("TutorialState") ~= 6 do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        quest:EntitySetAsKillable(me, false, true)
        quest:EntitySetCombatType(me, "HERO_WHISPER_TUTORIAL_ATTACK_STYLE")
        quest:SetTimer(insultTimer, 15)

        while quest:GetStateInt("TutorialState") == 6 do
            if me:MsgIsHitByHero() then
                -- Whisper was hit by hero
                if quest:GetTimer(insultTimer) <= 8 then
                    if math.random(1, 2) == 1 then
                        local convo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convo, hero)
                        quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_MELEE_HIT_INSULT", me, hero, false)
                    else
                        local thunder = quest:GetThingWithScriptName("MeleeThunder")
                        if thunder then
                            local convo = quest:AddNewConversation(thunder, false, false)
                            quest:AddPersonToConversation(convo, hero)
                            quest:AddLineToConversation(convo, "TEXT_QST_028_THUNDER_MELEE_DEFEND", thunder, hero, false)
                        end
                    end
                    quest:SetTimer(insultTimer, 15)
                end
            elseif quest:IsPlayerCreatureBlocking() and hero:MsgIsHitBy("MeleeOpponent") then
                -- Hero blocked Whisper
                if quest:GetTimer(insultTimer) <= 8 then
                    if math.random(1, 2) == 1 then
                        local convo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convo, hero)
                        quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_BLOCK_HIT_INSULT", me, hero, false)
                    else
                        local thunder = quest:GetThingWithScriptName("MeleeThunder")
                        if thunder then
                            local convo = quest:AddNewConversation(thunder, false, false)
                            quest:AddPersonToConversation(convo, hero)
                            quest:AddLineToConversation(convo, "TEXT_QST_028_THUNDER_MELEE_ATTACK", thunder, hero, false)
                        end
                    end
                    quest:SetTimer(insultTimer, 15)
                end
            elseif hero:MsgIsHitBy("MeleeOpponent") then
                -- Whisper landed a hit on hero
                if quest:GetTimer(insultTimer) <= 8 then
                    if math.random(1, 2) == 1 then
                        local convo = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convo, hero)
                        quest:AddLineToConversation(convo, "TEXT_QST_028_WHISPER_BATTLE_HIT_INSULT", me, hero, false)
                    else
                        local thunder = quest:GetThingWithScriptName("MeleeThunder")
                        if thunder then
                            local convo = quest:AddNewConversation(thunder, false, false)
                            quest:AddPersonToConversation(convo, hero)
                            quest:AddLineToConversation(convo, "TEXT_QST_028_THUNDER_MELEE_FINISH", thunder, hero, false)
                        end
                    end
                    quest:SetTimer(insultTimer, 15)
                end
            end

            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        -- =========================================================================
        -- State 7: Concluded & Repeat Check
        -- =========================================================================
        while quest:GetStateInt("TutorialState") ~= 7 do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        while not quest:GetStateBool("MeleeRepeatKnown") do
            if not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(insultTimer)
                return
            end
        end

        if not quest:GetStateBool("MeleeRepeating") then
            repeatMelee = false
        end

        quest:SetStateBool("MeleeOpponentReset", true)
        quest:DeregisterTimer(insultTimer)
    end

    quest:Log("MeleeOpponent: Main() finished.")
end
