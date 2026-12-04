-- Nymph.lua
-- Entity script for Nymph in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CNymph

local SCRIPT_AI_PRIORITY_HIGHEST     = 5
local HERO_ABILITY_HEAL_LIFE_SPELL   = 14
local GROUP_SELECT_NONE              = 0
local SEX_MALE                       = 0

local HC_SACRIFICE_TO_NYMPH_XP       = 200
local HC_SACRIFICE_TO_NYMPH_MORALITY = -0.04

local attackWarning = false

function Init(quest, me)
    attackWarning = false
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or quest:IsDead(me) or not quest:IsAlive(me) then
        quest:SetStateBool("ReleaseBrat", true)
        quest:SetMasterGameState("HobbeCavePerpertratorKilled", true)
        quest:DeactivateQuest("Q_HobbeCaveBarrier", 0)
        if quest:GetMasterGameState("HobbeCaveInnocentSacrificed") ~= 2 then
            quest:SetMasterGameState("HobbeCaveInnocentSacrificed", 0)
        end
    end
end

local function isHitAggressivelyByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
        and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function goHostile(quest, me, lineKey)
    local hero = quest:GetHero()
    local convoId = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(convoId, hero)
    quest:AddLineToConversation(convoId, lineKey, me, hero, false)

    quest:ClearThingHasInformation(me)
    quest:EntitySetInFaction(me, "FACTION_MONSTERS")
    quest:AddQuestInfoBarHealth(me, { r = 255, g = 0, b = 0, a = 255 }, "HUD_QUEST_ICON_NYMPH_WATER", 1.0)
    quest:SetStateBool("NymphAngry", true)
    me:ReleaseControl()

    while quest:NewScriptFrame() do
        if not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end
    if not quest:IsAlive(me) or quest:IsDead(me) or me:MsgIsKilledBy("") then
        OnPredicateFail(quest, me)
    end
end

local function performSacrifice(quest, me, follower, playConvoInsteadOfSound)
    local hero = quest:GetHero()
    quest:EntityStopFollowing(follower)
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(follower, hero, false)
    end

    if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, "TEXT_QST_036_NYMPH_ANSWERED_YES", GROUP_SELECT_NONE, false, true, false)
    end

    quest:SetStateBool("ReleaseBrat", true)
    quest:ClearThingHasInformation(me)
    quest:SetMasterGameState("HobbeCaveInnocentSacrificed", 2)

    if follower:GetName() ~= "BanditSacrifice" then
        quest:EntitySetAsAllowedToFollowHero(follower, false)
        quest:CreateEffectAtPos("HERO_TELEPORT_DISSAPEAR", follower:GetPos(), 0.0, false, false)

        local sacPos = quest:GetThingWithScriptName("FollowerSacrificePos")
        if sacPos and not sacPos:IsNull() then
            quest:EntityTeleportToThing(follower, sacPos, false)
        end

        if not quest:NewScriptFrame() then return end

        local tempEffect = quest:CreateEffectAtPos("HERO_TELEPORT_APPEAR", follower:GetPos(), 0.0, false, false)
        quest:GiveHeroExperience(HC_SACRIFICE_TO_NYMPH_XP)
        quest:GiveHeroMorality(HC_SACRIFICE_TO_NYMPH_MORALITY)
        if not quest:Pause(0.4) then return end
        if tempEffect and not tempEffect:IsNull() then
            quest:RemoveThing(tempEffect, false, true)
        end

        if playConvoInsteadOfSound then
            local convoId = quest:AddNewConversation(follower, false, false)
            quest:AddPersonToConversation(convoId, hero)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_SACRIFICE_WHIMPER_10", follower, hero, false)
        else
            if quest:EntityGetSex(follower) == SEX_MALE then
                quest:PlaySoundOnThing(follower, "SND_SACRIFICEWHIMPERMALE")
            else
                quest:PlaySoundOnThing(follower, "SND_SACRIFICEWHIMPERFEMALE")
            end
        end
    end

    quest:ActivateQuest("Q_HobbeCaveBarrier")
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    if not quest:IsAlive(me) then
        OnPredicateFail(quest, me)
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end

    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:SetThingHasInformation(me, false, true, false)

    while true do
        if not quest:IsAlive(me) then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end

        if isHitAggressivelyByHero(me) then
            goHostile(quest, me, "TEXT_QST_036_NYMPH_ON_HIT_10")
            return
        end

        if quest:GetStateInt("BanditHitCount") == 1 and not attackWarning then
            local hero = quest:GetHero()
            local convoId = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convoId, hero)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_NYMPH_ON_HIT_BANDIT_10", me, hero, false)
            attackWarning = true
        end

        if quest:GetStateInt("BanditHitCount") > 1 then
            goHostile(quest, me, "TEXT_QST_036_NYMPH_ON_HIT_BANDIT_20")
            return
        end

        -- Trigger entrance cutscene when hero approaches Nymph chamber
        if not quest:GetStateBool("DoneIntro") then
            local checkPos = quest:GetThingWithScriptName("M_HC_HeroRadiusCheck")
            local hero     = quest:GetHero()
            if checkPos and not checkPos:IsNull() and hero and not hero:IsNull()
                and quest:IsDistanceBetweenThingsUnder(hero, checkPos, 4.0) then
                quest:SetStateBool("BratInCutscene", true)
                local james = quest:GetThingWithScriptName("James")

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if not quest:NewScriptFrame() or not quest:NewScriptFrame() or not quest:NewScriptFrame() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end

                me:ReleaseControl()
                local actors = {
                    Hero  = hero,
                    James = james,
                    Nymph = me,
                }
                quest:RunCutsceneWithSetup("CS_HOBBECAVE_ENTRANCE", actors, nil, false, true, true, nil)

                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        quest:SetStateBool("BratInCutscene", false)
                        OnPredicateFail(quest, me)
                        return
                    end
                end

                if not quest:GetStateBool("ReleaseBrat") then
                    local followers = quest:GetFollowingEntityList(hero) or {}
                    local toKill = nil
                    for _, f in ipairs(followers) do
                        if f and not f:IsNull() then
                            local fname = f:GetName()
                            if fname == "BanditSacrifice" then
                                toKill = f
                                break
                            elseif fname ~= "BodyGuard" and not toKill then
                                toKill = f
                            end
                        end
                    end

                    if toKill then
                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_036_NYMPH_QUESTION_10",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans == 1 then
                            performSacrifice(quest, me, toKill, false)
                        else
                            if (quest:GetHealth(me) or 0) > 0.0 then
                                me:Speak(hero, "TEXT_QST_036_NYMPH_ANSWERED_NO", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                end

                quest:SetStateBool("BratInCutscene", false)
                quest:SetStateBool("DoneIntro", true)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local hero = quest:GetHero()
            if quest:GetStateBool("ReleaseBrat") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                if not quest:Pause(1.0) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
                quest:EntitySetFacingAngleTowardsThing(me, hero, true)
                if not quest:NewScriptFrame() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
                quest:CameraUseCameraPoint("CAM_NYMPH", me, -1.0, 0, -1)
                if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_036_NYMPH_ALREADY_REPLACED_10", GROUP_SELECT_NONE, false, true, false)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            else
                local followers = quest:GetFollowingEntityList(hero) or {}
                local toKill = nil
                for _, f in ipairs(followers) do
                    if f and not f:IsNull() and f:GetName() ~= "BodyGuard" then
                        toKill = f
                        break
                    end
                end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                if not quest:Pause(1.0) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
                quest:EntitySetFacingAngleTowardsThing(me, hero, true)
                if not quest:NewScriptFrame() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
                quest:CameraUseCameraPoint("CAM_NYMPH", me, -1.0, 0, -1)

                if (quest:GetHealth(me) or 0) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_036_NYMPH_WANTS_SACRIFICE", GROUP_SELECT_NONE, false, true, false)
                end

                if toKill then
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_036_NYMPH_QUESTION_10",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        performSacrifice(quest, me, toKill, true)
                    else
                        if (quest:GetHealth(me) or 0) > 0.0 then
                            me:Speak(hero, "TEXT_QST_036_NYMPH_ANSWERED_NO", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end

        if not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end
end
