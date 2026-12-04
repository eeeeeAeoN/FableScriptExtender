-- MotherTorture.lua
-- Entity script for MotherTorture in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CMotherTorture

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local MUSIC_SET_DANGER           = 24

local BrainState = 1

function OnPersist(quest, me, context)
    BrainState = quest:PersistTransferInt(context, "BrainState", BrainState)
end

function Init(quest, me)
    BrainState = 1
    quest:EntitySetAsAllowedToFollowHero(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:EntitySetStategroupEnabled(me, "SG_MINION_FOLLOW_THING", true)
    quest:EntitySetAsRespondingToFollowAndWaitExpressions(me, false)
    quest:SetThingPersistent(me, true)
end

function OnTerminated(quest, me)
    if me:MsgIsKilledBy("") then
        PrisonEscapeRescueMotherState.MotherDied = true
    end
end

local function SpeakWait(quest, me, hero, line)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
        end
    end
    return true
end

local function SayConv(quest, me, hero, line)
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, line, me, hero, false)
        return cid
    end
    return -1
end

function Main(quest, me)
    local S = PrisonEscapeRescueMotherState
    if not me:IsAlive() then return end

    if BrainState == 1 then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
    end

    quest:SetThingHasInformation(me, false, false, false)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
    end

    local hintTimer = quest:RegisterTimer()
    quest:SetTimer(hintTimer, 10)

    local lever          = quest:GetThingWithScriptName("MotherCellLever")
    local motherCellDoor = quest:GetThingWithScriptName("MotherCellDoor")
    if motherCellDoor and not motherCellDoor:IsNull() and motherCellDoor:IsAlive() then
        quest:EntitySetTargetable(motherCellDoor, false)
    end

    local activeQuest = S.GetQuestName(quest)

    -- Phase 1: In torture chamber cell
    while BrainState == 1 do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:GetTimer(hintTimer) == 0 then
                if not S.HeroHasFoundWeapons then
                    SayConv(quest, me, hero, "TEXT_QST_055_MOTHER_GET_WEAPONS")
                    quest:SetTimer(hintTimer, 10)
                elseif not S.MotherCellDoorOpen then
                    SayConv(quest, me, hero, "TEXT_QST_055_MOTHER_USE_LEVER")
                    quest:SetTimer(hintTimer, 10)
                end
            end

            if me:IsTalkedToByHero() then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                quest:SetTimer(hintTimer, 10)
                if not S.HeroHasFoundWeapons then
                    SpeakWait(quest, me, hero, "TEXT_QST_055_MOTHER_GET_WEAPONS")
                elseif not S.MotherCellDoorOpen then
                    SpeakWait(quest, me, hero, "TEXT_QST_055_MOTHER_USE_LEVER")
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if lever and not lever:IsNull() and lever:MsgIsUsedByHero() then
                if S.HeroHasFoundWeapons then
                    BrainState = 2
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(hintTimer)
                        me:ReleaseControl()
                        return
                    end
                    S.MotherRescuedFromPrisonAutoSaveCheckPoint = true
                    quest:AutoSaveCheckPoint()
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(hintTimer)
                        me:ReleaseControl()
                        return
                    end
                    break
                else
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    SpeakWait(quest, me, hero, "TEXT_QST_055_PRISON_MOTHER_NOSTUFF_01")
                    SpeakWait(quest, me, hero, "TEXT_QST_055_PRISON_MOTHER_NOSTUFF_02")
                    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_PRISON_ESCAPE_OBJECTIVE_03", "PrisonBarracks", "")
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(hintTimer)
            me:ReleaseControl()
            return
        end
    end

    quest:DeregisterTimer(hintTimer)

    if quest:IsLevelLoaded("PrisonTortureChamber") then
        S.MotherCellDoorOpen = true
        if motherCellDoor and not motherCellDoor:IsNull() and motherCellDoor:IsAlive() then
            quest:OpenDoor(motherCellDoor)
        end
        if lever and not lever:IsNull() and lever:IsAlive() then
            quest:EntitySetTargetable(lever, false)
        end
        hero = quest:GetHero()
        SayConv(quest, me, hero, "TEXT_QST_055_MOTHER_GOT_WEAPONS")
        quest:ActivateQuest("Q_TentacleKrakenBossFight")
        quest:SetHeroWillAsUsable(true)
        quest:MiniMapSetMarkerGraphic(me, "HUD_ORB_GREEN_SMALL")
    end

    quest:OverrideMusic(MUSIC_SET_DANGER, false, false)

    -- Phase 2: Following Hero until Kraken battle dodge begins
    if BrainState == 2 then
        S.MotherFollowing = true
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_PRISON_ESCAPE_OBJECTIVE_06", "GraveyardCircle", "")
        quest:SetDeathRecoveryMarkerName("PrisonTortureHSP")

        me:ReleaseControl()
        if not quest:NewScriptFrame(me) then return end
        quest:ClearThingHasInformation(me)

        hero = quest:GetHero()
        local hurryCid = SayConv(quest, me, hero, "TEXT_QST_055_MOTHER_HURRY")

        quest:EntitySetAsAllowedToFollowHero(me, true)
        if hero and not hero:IsNull() then
            quest:EntityFollowThing(me, hero, 1.0, true)
            quest:SetEntityAsRegionFollowing(hero, me, true)
        end
        quest:EntitySetAsMirroringHeroEnemyRelationsWhileFollowing(me, false)
        quest:EntitySetAsDamageable(me, true)
        quest:SetEntityAsFollowingHeroThroughTeleporters(me, true)
        quest:AddQuestInfoBarHealth(me, { R = 255, G = 255, B = 255, A = 255 }, "HUD_QUEST_ICON_SCARLET_ROBE", 1.0)
        quest:DisplayQuestInfo(true)

        while hurryCid >= 0 and quest:IsConversationActive(hurryCid) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        local speechTimer = quest:RegisterTimer()
        quest:SetTimer(speechTimer, 0)

        while BrainState == 2 and not quest:GetMasterGameState("MotherDodgingKraken") do
            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                if quest:GetPlayerCreatureCombatMultiplierRunningNumHits() > 3 then
                    SayConv(quest, me, hero, "TEXT_QST_055_MOTHER_CANT_HELP")
                end
                if S.HitByHero(me) then
                    SayConv(quest, me, hero, "TEXT_QST_055_MOTHER_HIT_BY_HERO")
                    quest:SetTimer(speechTimer, 15)
                elseif quest:GetTimer(speechTimer) == 0 then
                    local line = nil
                    if me:MsgIsHitBy("") then
                        line = "TEXT_QST_055_MOTHER_HIT_BY_ENEMY"
                    elseif quest:GetPlayerCreatureCombatMultiplierRunningNumHits() > 3 and math.random(0, 99) == 0 then
                        line = "TEXT_QST_055_MOTHER_FIGHTING_COMPLIMENT"
                    elseif quest:IsPlayerCreatureFlourishEnabled() and math.random(0, 199) == 0 then
                        line = "TEXT_QST_055_MOTHER_USE_FLOURISH"
                    elseif math.random(0, 399) == 0 then
                        line = "TEXT_QST_055_MOTHER_NOT_FAR_NOW"
                    end
                    if line then
                        SayConv(quest, me, hero, line)
                        quest:SetTimer(speechTimer, 15)
                    end
                end
            end

            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                quest:DeregisterTimer(speechTimer)
                return
            end
        end

        quest:DeregisterTimer(speechTimer)
    end

    -- Phase 3: Kraken Dodging
    while quest:GetMasterGameState("MotherDodgingKraken") do
        if math.random(0, 199) == 0 then
            SayConv(quest, me, quest:GetHero(), "TEXT_QST_055_MOTHER_FLEEING_KRAKEN")
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    -- Phase 4: Post-Kraken escort to Graveyard
    local speechTimer = quest:RegisterTimer()
    quest:SetTimer(speechTimer, 0)
    while not quest:IsRegionLoaded("Graveyard") do
        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if S.HitByHero(me) then
                SayConv(quest, me, hero, "TEXT_QST_055_MOTHER_HIT_BY_HERO")
                quest:SetTimer(speechTimer, 15)
            elseif quest:GetTimer(speechTimer) == 0 then
                local line = nil
                if me:MsgIsHitBy("") then
                    line = "TEXT_QST_055_MOTHER_HIT_BY_ENEMY"
                elseif quest:GetPlayerCreatureCombatMultiplierRunningNumHits() > 3 and math.random(0, 99) == 0 then
                    line = "TEXT_QST_055_MOTHER_FIGHTING_COMPLIMENT"
                elseif quest:IsPlayerCreatureFlourishEnabled() and math.random(0, 199) == 0 then
                    line = "TEXT_QST_055_MOTHER_USE_FLOURISH"
                elseif math.random(0, 399) == 0 then
                    line = "TEXT_QST_055_MOTHER_NOT_FAR_NOW"
                end
                if line then
                    SayConv(quest, me, hero, line)
                    quest:SetTimer(speechTimer, 15)
                end
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(speechTimer)
            return
        end
    end
    quest:DeregisterTimer(speechTimer)

    local entrance = quest:GetThingWithScriptName("GraveyardFromPrisonRegionEntrance")
    hero = quest:GetHero()
    if entrance and not entrance:IsNull() and entrance:IsAlive() and hero and not hero:IsNull() then
        quest:EntityTeleportToThing(hero, entrance)
        quest:EntitySetFacingAngle(hero, entrance:GetAngleXY(), true)
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
