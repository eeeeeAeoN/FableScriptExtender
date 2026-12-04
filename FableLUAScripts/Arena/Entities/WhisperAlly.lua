-- WhisperAlly.lua
-- Entity script for WhisperAlly in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CWhisperAlly

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local GROUP_SELECT_RANDOM        = 1
local ENTITY_MOVE_RUN            = 1

local TARGETING_TALKABLE   = 2
local TARGETING_SHOOTABLE  = 8
local TARGETING_MELEE      = 16
local TARGETING_ZTARGETING = 32

local TARGETING_ALLY    = TARGETING_MELEE + TARGETING_SHOOTABLE + TARGETING_TALKABLE
local TARGETING_HOSTILE = TARGETING_ALLY + TARGETING_ZTARGETING

local ARENA_KILL_WHISPER_MORALITY = -0.08

local function SpeakWait(quest, me, hero, key, selectMethod)
    me:Speak(hero, key, selectMethod or GROUP_SELECT_NONE, false, true, false)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end
    return true
end

local function Speak2DConv(quest, speaker, target, key)
    if not speaker or speaker:IsNull() or not speaker:IsAlive() then return end
    if not target or target:IsNull() then return end
    local cid = quest:AddNewConversation(speaker, true, false)
    quest:AddPersonToConversation(cid, target)
    quest:AddLineToConversation(cid, key, speaker, target, false)
end

local function PickFightTarget(quest, me, arenaRound)
    local primaryName   = (arenaRound == 7) and "SUMMONED_CREATURE" or "ArenaEnemy"
    local secondaryName = (arenaRound == 7) and "ArenaEnemy" or "SUMMONED_CREATURE"

    local target = quest:GetNearestWithScriptName(me, primaryName)
    if target and not target:IsNull() and target:IsAlive() then
        return target
    end
    target = quest:GetNearestWithScriptName(me, secondaryName)
    if target and not target:IsNull() and target:IsAlive() then
        return target
    end
    return nil
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    while S.WhisperNeededForCutscene do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetTargetingType(me, TARGETING_ALLY)

    local convTimer = quest:RegisterTimer()
    quest:SetTimer(convTimer, 0)

    -- Ally loop (Rounds 0..7, until ArenaState == 8)
    while S.ArenaState ~= 8 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(convTimer)
            return
        end

        while S.WhisperNeededForCutscene and S.ArenaState ~= 8 do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(convTimer)
                return
            end
        end
        if S.ArenaState == 8 then break end

        local hero = quest:GetHero()

        if S.TotalRemainingCreatures() == 0 then
            -- Between waves: follow Hero under script control
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(convTimer)
                    return
                end
            end

            while S.TotalRemainingCreatures() == 0 and S.ArenaState ~= 8 do
                if S.WhisperNeededForCutscene then
                    me:ReleaseControl()
                    while S.WhisperNeededForCutscene and S.ArenaState ~= 8 do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(convTimer)
                            return
                        end
                    end
                    if S.ArenaState == 8 then break end
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            quest:DeregisterTimer(convTimer)
                            return
                        end
                    end
                end

                hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    if quest:IsDistanceBetweenThingsOver(me, hero, 5.0) and not me:IsPerformingScriptTask() then
                        me:MoveToPosition(hero:GetPos(), 3.0, ENTITY_MOVE_RUN, false, true)
                    end

                    if me:IsTalkedToByHero() then
                        quest:StartMovieSequence("")
                        quest:PauseAllNonScriptedEntities(true)
                        SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FIGHT_CHAT", GROUP_SELECT_RANDOM)
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                    end

                    if S.HitByHero(me) then
                        quest:ModifyThingHealth(me, 10000.0, false)
                        quest:EntitySetThingAsAllyOfThing(me, hero)
                        quest:EntitySetThingAsAllyOfThing(hero, me)
                    end
                end

                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    quest:DeregisterTimer(convTimer)
                    return
                end
            end

            me:ReleaseControl()
        else
            -- Wave active: fight Arena enemies under AI
            local initialEnemy = PickFightTarget(quest, me, S.ArenaRound)
            if initialEnemy then
                quest:GiveThingBestEnemyTarget(me, initialEnemy)
            end
            me:ReleaseControl()
            quest:SetTimer(convTimer, 10)

            while S.TotalRemainingCreatures() > 0 and S.ArenaState ~= 8 do
                hero = quest:GetHero()
                if hero and not hero:IsNull() and S.HitByHero(me) then
                    quest:ModifyThingHealth(me, 10000.0, false)
                    quest:EntitySetThingAsAllyOfThing(me, hero)
                    quest:EntitySetThingAsAllyOfThing(hero, me)
                end

                local target = PickFightTarget(quest, me, S.ArenaRound)
                if target then
                    quest:GiveThingBestEnemyTarget(me, target)
                    if quest:GetTimer(convTimer) <= 0 and hero and not hero:IsNull() then
                        if quest:GetHealth(target) < 10.0 then
                            Speak2DConv(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FIGHT_WINNING")
                            quest:SetTimer(convTimer, 10)
                        elseif me:MsgIsHitBy("") and not S.HitByHero(me) then
                            Speak2DConv(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FIGHT_BEEN_HIT")
                            quest:SetTimer(convTimer, 10)
                        elseif me:MsgHitEnemyWithMeleeWeapon() then
                            Speak2DConv(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FIGHT_HIT")
                            quest:SetTimer(convTimer, 10)
                        end
                    end
                end

                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(convTimer)
                    return
                end
            end
        end
    end

    -- Final Duel (ArenaState == 8)
    while not S.FinalBattleCS do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(convTimer)
            return
        end
    end

    local hero = quest:GetHero()
    me:ReleaseControl()
    quest:ClearThingHasInformation(me)
    quest:EntitySetInFaction(me, "FACTION_MONSTER")
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
        quest:EntityUnsetThingAsAllyOfThing(me, hero)
        quest:EntityUnsetThingAsAllyOfThing(hero, me)
    end
    quest:EntitySetTargetingType(me, TARGETING_HOSTILE)
    quest:ModifyThingHealth(me, 10000.0, false)

    local healthBarID = quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, "HUD_WHISPER_ICON", 1.0)
    quest:DisplayQuestInfo(true)

    local initialHealth = quest:GetHealth(me)
    local quarterHealth = initialHealth * 0.25
    local halfHealth    = initialHealth * 0.50
    local threeQuarter  = initialHealth * 0.75

    local saidThreeQuarter = false
    local saidHalf         = false

    while quest:GetHealth(me) > quarterHealth do
        hero = quest:GetHero()
        local curHP = quest:GetHealth(me)
        local t = quest:GetTimer(convTimer)

        if not saidThreeQuarter and curHP < threeQuarter and t <= 5 and hero and not hero:IsNull() then
            Speak2DConv(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_QUARTER")
            quest:SetTimer(convTimer, 13)
            saidThreeQuarter = true
        elseif not saidHalf and curHP < halfHealth and t <= 5 and hero and not hero:IsNull() then
            Speak2DConv(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_HALF")
            quest:SetTimer(convTimer, 13)
            saidHalf = true
        elseif t <= 5 and hero and not hero:IsNull() then
            if S.HitByHero(me) then
                Speak2DConv(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FIGHT_BEEN_HIT")
                quest:SetTimer(convTimer, 15)
            elseif me:MsgHitEnemyWithMeleeWeapon() then
                Speak2DConv(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FIGHT_HIT")
                quest:SetTimer(convTimer, 15)
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:RemoveQuestInfoElement(healthBarID)
            quest:DisplayQuestInfo(false)
            quest:DeregisterTimer(convTimer)
            return
        end
    end

    -- Yield & Choice
    quest:StopOverrideMusic(false)
    local curHP = quest:GetHealth(me)
    if curHP < quarterHealth then
        quest:ModifyThingHealth(me, quarterHealth - curHP, false)
    end
    quest:EntitySetInFaction(me, "FACTION_HERO")
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
    quest:EntitySetAsDamageable(me, false)
    quest:RemoveQuestInfoElement(healthBarID)
    quest:DisplayQuestInfo(false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(convTimer)
            return
        end
    end
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                quest:DeregisterTimer(convTimer)
                return
            end
        end
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_ARENA_WHISPER_BEFORESTRIKE", { Hero = hero, Whisper = me }, nil, nil, true)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hero and not hero:IsNull() then hero:ReleaseControl() end

    quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_ARENA_OBJECTIVE_04_ROUND_10", "Arena", "KnotholeGlade")
    local mainExit = quest:GetThingWithScriptName("ArenaMainExit")
    if mainExit and not mainExit:IsNull() and mainExit:IsAlive() then
        quest:SetThingAsUsable(mainExit, true)
    end
    local heroGate = quest:GetThingWithScriptName("ArenaHeroGate")
    if heroGate and not heroGate:IsNull() and heroGate:IsAlive() then
        quest:OpenDoor(heroGate)
    end

    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        quest:EntitySetFacingAngleTowardsThing(hero, me, false)
    end

    -- Plead Loop
    local pleadLines = {
        [0] = "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_FIRST_PLEAD",
        [1] = "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_SECOND_PLEAD",
        [2] = "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_THIRD_PLEAD",
        [3] = "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_FOURTH_PLEAD",
        [4] = "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_FIFTH_PLEAD",
    }
    local pleadIdx = 0
    quest:SetTimer(convTimer, 0)

    while not S.HitByHero(me) do
        hero = quest:GetHero()
        if quest:GetTimer(convTimer) <= 0 and hero and not hero:IsNull() then
            Speak2DConv(quest, me, hero, pleadLines[pleadIdx])
            if pleadIdx >= 4 then
                pleadIdx = 3
            else
                pleadIdx = pleadIdx + 1
            end
            quest:SetTimer(convTimer, 10)
        end

        if not quest:IsLevelLoaded("Arena") then
            -- Hero walked out ArenaMainExit (spared Whisper)
            me:ReleaseControl()
            quest:DeregisterTimer(convTimer)
            return
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            quest:DeregisterTimer(convTimer)
            return
        end
    end

    -- Hero chose to strike Whisper
    hero = quest:GetHero()
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if hero and not hero:IsNull() then
        SpeakWait(quest, me, hero, "TEXT_QST_005_V2_ARENA_WHISPER_FINALBATTLE_FINAL_LINE")
    end

    me:ReleaseControl()
    quest:EntitySetAsDamageable(me, true)
    quest:EntitySetInFaction(me, "FACTION_MONSTER")
    if hero and not hero:IsNull() then
        quest:EntityUnsetThingAsAllyOfThing(me, hero)
        quest:EntityUnsetThingAsAllyOfThing(hero, me)
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    quest:DisplayQuestInfo(true)
    local manualBarID = quest:AddQuestInfoBar(
        quest:GetHealth(me),
        initialHealth,
        { R = 255, G = 0, B = 0, A = 255 },
        { R = 255, G = 0, B = 0, A = 255 },
        "HUD_WHISPER_ICON",
        "",
        1.0
    )

    while quest:GetHealth(me) > 1.0 do
        quest:UpdateQuestInfoBar(manualBarID, quest:GetHealth(me), initialHealth, 1.0)
        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
    end

    quest:RemoveQuestInfoElement(manualBarID)
    quest:DisplayQuestInfo(false)

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame(me) then break end
        end
    end
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
    end

    local crowd4 = quest:GetThingWithScriptName("P_CROWD4")
    if crowd4 and not crowd4:IsNull() and crowd4:IsAlive() then
        quest:EntityTeleportToThing(me, crowd4)
    end
    quest:EntitySetAsDrawable(me, false)

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    quest:PlayCutscene("CS_ARENA_WHISPER_KILLED", { Hero = hero }, nil, nil, true)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if hero and not hero:IsNull() then hero:ReleaseControl() end
    me:ReleaseControl()

    quest:GiveHeroGold(10000)
    quest:GiveHeroMorality(ARENA_KILL_WHISPER_MORALITY)

    local cellEntrance2 = quest:GetThingWithScriptName("ArenaCellEntrance2")
    if cellEntrance2 and not cellEntrance2:IsNull() and cellEntrance2:IsAlive() and hero and not hero:IsNull() then
        quest:EntityTeleportToThing(hero, cellEntrance2)
    end

    quest:SetMasterGameState("WhisperKilledByHero", true)
    quest:RemoveThing(me, false, true)
    quest:DeregisterTimer(convTimer)
end
