-- BanditSacrifice.lua
-- Entity script for BanditSacrifice in Q_HobbeCave
-- Port of NScript::CQ_HobbeCaveScript::CBanditSacrifice

local SCRIPT_AI_PRIORITY_HIGHEST      = 5
local ENTITY_MOVE_RUN                 = 1
local HERO_ABILITY_HEAL_LIFE_SPELL    = 14

local HC_BANDIT_CALLS_FOR_HELP_DELAY  = 10
local HC_BANDIT_GOLD_DEMAND           = 300
local HC_BANDIT_FADE_OUT              = 1.5
local HC_BANDIT_COMMENT_TIME          = 3
local HC_RESCUE_BANDIT_MORALITY_GAIN  = 0.01
local HC_RESCUE_BANDIT_XP_GAIN        = 100
local HC_SACRIFICE_TO_NYMPH_XP_GAIN   = 200
local HC_SACRIFICE_BANDIT_MORALITY    = -0.03
local HC_LET_BANDIT_GO_PAY_MORALITY   = 0.02
local HC_LET_BANDIT_GO_RENOWN         = 10
local HC_DONT_PAY_BANDIT_MORALITY     = -0.02

local currentAIState               = 0
local previousAIState              = 0
local madeMainChamberHobbesComment = false
local banditHealthID               = 0
local followingCommentsSaid        = 0
local imprisonedFX                 = nil

local function makeBanditComment(quest, commentKey, person)
    local timerId = quest:GetStateInt("BanditCommentTimer")
    if timerId and timerId >= 0 and (quest:GetTimer(timerId) or 0) <= 0 and person and not person:IsNull() then
        quest:SetTimer(timerId, HC_BANDIT_COMMENT_TIME)
        local convoId = quest:AddNewConversation(person, false, false)
        local hero = quest:GetHero()
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, commentKey, person, hero, false)
        return true
    end
    return false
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

local function reactToHeroHit(quest, me)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
        local convoId = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_HIT", me, hero, false)
    end
end

local function acquireControlHighest(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

function Init(quest, me)
    currentAIState               = 0
    previousAIState              = 0
    madeMainChamberHobbesComment = false
    banditHealthID               = 0
    followingCommentsSaid        = 0
    imprisonedFX                 = nil

    quest:EntitySetWillBeUsingNarrator(me, "BANDIT")
    quest:EntitySetThingAsWantingMoney(me, 0)
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or quest:IsDead(me) then
        if banditHealthID > 0 then
            quest:RemoveQuestInfoElement(banditHealthID)
            banditHealthID = 0
        end
    end
end

local function runExitWalkAndFade(quest, me)
    quest:EntityStopFollowing(me)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, me, false)
    end
    local exitMarker = quest:GetThingWithScriptName("BanditExitMarker")
    if exitMarker and not exitMarker:IsNull() then
        local exitPos = exitMarker:GetPos()
        while quest:IsDistanceBetweenThingsOver(me, exitMarker, 2.0) do
            me:MoveToPosition_NonBlocking(exitPos, 0.0, ENTITY_MOVE_RUN)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    return
                end
            end
            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                return
            end
        end
    end
    quest:FadeOutAndKillEntity(me, true, HC_BANDIT_FADE_OUT, true)
    while quest:NewScriptFrame() do
        if not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            return
        end
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    if not quest:IsAlive(me) then OnPredicateFail(quest, me); return end

    if not acquireControlHighest(quest, me) then
        OnPredicateFail(quest, me)
        return
    end

    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsRespondToHit(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetInFaction(me, "FACTION_SCRIPT_NEUTRAL")

    local trappedTimerId = quest:RegisterTimer()
    local hitOnceDuringRescue = false

    while not quest:GetStateBool("KilledSideRoomHobbes") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(trappedTimerId)
            OnPredicateFail(quest, me)
            return
        end

        if (quest:GetTimer(trappedTimerId) or 0) <= 0 then
            local hero = quest:GetHero()
            local convoId = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convoId, hero)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_TRAPPED", me, hero, false)
            quest:SetTimer(trappedTimerId, HC_BANDIT_CALLS_FOR_HELP_DELAY)
        end

        if isHitAggressivelyByHero(me) then
            hitOnceDuringRescue = true
            reactToHeroHit(quest, me)
        end
    end

    quest:SetIsPushableByHero(me, true)
    quest:SetIsThingForcePushable(me, true)
    quest:EntitySetAsRespondToHit(me, true)
    quest:EntitySetAsDamageable(me, true)
    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)

    quest:SetStateBool("InCutscene", true)
    quest:FadeScreenOut(1.5, 0.5)
    if not quest:Pause(1.2) then quest:DeregisterTimer(trappedTimerId); return end

    local banditOutPos = quest:GetThingWithScriptName("BanditOutPos")
    if banditOutPos and not banditOutPos:IsNull() then
        quest:EntityTeleportToThing(me, banditOutPos, false)
    end
    local heroOutPos = quest:GetThingWithScriptName("HeroOutPos")
    local hero = quest:GetHero()
    if heroOutPos and not heroOutPos:IsNull() and hero and not hero:IsNull() then
        quest:EntityTeleportToThing(hero, heroOutPos, false)
    end
    quest:FadeScreenIn()

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    me:ReleaseControl()
    quest:RunCutsceneWithSetup("CS_HOBBE_CAVE_BANDIT", { Bandit = me, Hero = hero }, nil, false, true, false, nil)

    local ans = quest:GiveHeroYesNoQuestion(
        "TEXT_QST_036_BANDIT_LET_OUT_QUESTION",
        "TEXT_OBJECT_HERO_ANSWER_YES",
        "TEXT_OBJECT_HERO_ANSWER_NO",
        ""
    )
    quest:SetStateBool("InCutscene", false)
    quest:GiveHeroMorality(HC_RESCUE_BANDIT_MORALITY_GAIN)
    quest:GiveHeroExperience(HC_RESCUE_BANDIT_XP_GAIN)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if not acquireControlHighest(quest, me) then
        quest:DeregisterTimer(trappedTimerId)
        OnPredicateFail(quest, me)
        return
    end

    if ans ~= 1 and not hitOnceDuringRescue then
        while true do
            while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
                if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                    quest:DeregisterTimer(trappedTimerId)
                    OnPredicateFail(quest, me)
                    return
                end
                if isHitAggressivelyByHero(me) then
                    reactToHeroHit(quest, me)
                end
            end
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local retryAns = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_036_BANDIT_LET_OUT_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if retryAns == 1 then
                break
            end
        end
    end

    quest:DeregisterTimer(trappedTimerId)

    -- Follow hero phase
    me:ReleaseControl()
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 1.0, true)
        quest:SetEntityAsRegionFollowing(hero, me, true)
    end
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:EntitySetDeedReactionsEnabled(me, false)
    quest:DisplayQuestInfo(true)
    banditHealthID = quest:AddQuestInfoBarHealth(me, { r = 255, g = 0, b = 0, a = 255 }, "HUD_QUEST_ICON_BANDIT", 1.0)
    quest:EntitySetInFaction(me, "FACTION_BODYGUARD")
    quest:CreateThread("CheckIfGotTreasure")

    local aiCommentsTimerId = quest:RegisterTimer()

    while not quest:GetStateBool("ReleaseBrat") and not quest:IsRegionLoaded("GreatwoodCaves") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(aiCommentsTimerId)
            OnPredicateFail(quest, me)
            return
        end

        if isHitAggressivelyByHero(me) then
            reactToHeroHit(quest, me)
        end

        if not madeMainChamberHobbesComment and quest:IsRegionLoaded("HobbeCaveMainChamber") then
            madeMainChamberHobbesComment = makeBanditComment(quest, "TEXT_QST_036_BANDIT_ENTERED_MAIN_CHAMBER", me)
        end

        currentAIState = me:GetCurrentStateGroupType()
        if previousAIState ~= currentAIState and (quest:GetTimer(aiCommentsTimerId) or 0) == 0 then
            quest:SetTimer(aiCommentsTimerId, 10)
            if currentAIState == 2 and quest:GetStateInt("GotTreasure") < 2 then
                local idx = followingCommentsSaid
                followingCommentsSaid = followingCommentsSaid + 1
                if idx == 0 then
                    makeBanditComment(quest, "TEXT_QST_036_BANDIT_FOLLOWING_30", me)
                elseif idx == 1 then
                    makeBanditComment(quest, "TEXT_QST_036_BANDIT_FOLLOWING_20", me)
                else
                    makeBanditComment(quest, "TEXT_QST_036_BANDIT_FOLLOWING_10", me)
                end
            elseif currentAIState == 1 then
                makeBanditComment(quest, "TEXT_QST_036_BANDIT_FIGHTING", me)
            end
        end
        previousAIState = currentAIState
    end

    -- If exited loop due to ReleaseBrat (possibly sacrificed to Nymph)
    local rescuedFromNymph = false
    while true do
        local nymph = quest:GetThingWithScriptName("Nymph")
        local nymphDead = not nymph or nymph:IsNull() or nymph:IsDead()
        if nymphDead then
            break
        end

        if not rescuedFromNymph then
            if banditHealthID > 0 then
                quest:RemoveQuestInfoElement(banditHealthID)
                banditHealthID = 0
            end
            rescuedFromNymph = true
            quest:EntityStopFollowing(me)
            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:SetEntityAsRegionFollowing(hero, me, false)
            end
            quest:GiveHeroExperience(HC_SACRIFICE_TO_NYMPH_XP_GAIN)
            quest:GiveHeroMorality(HC_SACRIFICE_BANDIT_MORALITY)

            local convoId = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convoId, hero)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_SACRIFICE_10", me, hero, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_SACRIFICE_20", me, hero, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_SACRIFICE_30", me, hero, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_SACRIFICE_40", me, hero, false)

            if not acquireControlHighest(quest, me) then
                quest:DeregisterTimer(aiCommentsTimerId)
                OnPredicateFail(quest, me)
                return
            end

            quest:SetIsPushableByHero(me, false)
            local sacPos = quest:GetThingWithScriptName("FollowerSacrificePos")
            local tempFx1 = quest:CreateEffectAtPos("HERO_TELEPORT_DISSAPEAR", me:GetPos(), 0.0, false, false)
            if not quest:Pause(0.3) then quest:DeregisterTimer(aiCommentsTimerId); return end
            if tempFx1 and not tempFx1:IsNull() then
                quest:RemoveThing(tempFx1, false, true)
            end
            if sacPos and not sacPos:IsNull() then
                quest:EntityTeleportToThing(me, sacPos, true)
            end
            if not quest:NewScriptFrame() then quest:DeregisterTimer(aiCommentsTimerId); return end

            local tempFx2 = quest:CreateEffectAtPos("HERO_TELEPORT_APPEAR", me:GetPos(), 0.0, false, false)
            if not quest:Pause(0.3) then quest:DeregisterTimer(aiCommentsTimerId); return end
            if tempFx2 and not tempFx2:IsNull() then
                quest:RemoveThing(tempFx2, false, true)
            end

            imprisonedFX = quest:CreateEffectAtPos("NYMPH_CAGE_IDLE", me:GetPos(), 0.0, false, false)
            quest:ActivateQuest("Q_HobbeCaveBarrier")
        end

        if imprisonedFX and not imprisonedFX:IsNull() and quest:IsDead(imprisonedFX) then
            imprisonedFX = quest:CreateEffectAtPos("NYMPH_CAGE_IDLE", me:GetPos(), 0.0, false, false)
        end

        if isHitAggressivelyByHero(me) then
            quest:SetStateInt("BanditHitCount", quest:GetStateInt("BanditHitCount") + 1)
        end

        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(aiCommentsTimerId)
            OnPredicateFail(quest, me)
            return
        end
    end

    me:ReleaseControl()
    quest:SetIsPushableByHero(me, true)
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 1.0, true)
        quest:SetEntityAsRegionFollowing(hero, me, true)
    end
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    quest:DisplayQuestInfo(true)

    if rescuedFromNymph then
        if imprisonedFX and not imprisonedFX:IsNull() then
            quest:RemoveThing(imprisonedFX, false, true)
        end
        quest:DeactivateQuest("Q_HobbeCaveBarrier", 0)
        quest:CreateEffectAtPos("NYMPH_CAGE_FADE", me:GetPos(), 0.0, false, false)
        banditHealthID = quest:AddQuestInfoBarHealth(me, { r = 255, g = 0, b = 0, a = 255 }, "HUD_QUEST_ICON_BANDIT", 1.0)
        local convoId = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_RESCUE_FROM_NYMPH_10", me, hero, false)
    end

    while not quest:IsRegionLoaded("GreatwoodCaves") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            quest:DeregisterTimer(aiCommentsTimerId)
            OnPredicateFail(quest, me)
            return
        end
    end

    if banditHealthID > 0 then
        quest:RemoveQuestInfoElement(banditHealthID)
        banditHealthID = 0
    end

    if not acquireControlHighest(quest, me) then
        quest:DeregisterTimer(aiCommentsTimerId)
        OnPredicateFail(quest, me)
        return
    end

    quest:EntityStopFollowing(me)
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, me, false)
    end
    quest:MiniMapRemoveMarker(me)

    if quest:GetStateInt("GotTreasure") <= 0 then
        quest:GiveHeroRenownPoints(HC_LET_BANDIT_GO_RENOWN)
        local convoId = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_PART_NO_MONEY_10", me, hero, false)
        quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_PART_NO_MONEY_20", me, hero, false)
        runExitWalkAndFade(quest, me)
        quest:DeregisterTimer(aiCommentsTimerId)
        return
    end

    local banditLeavingPos = quest:GetThingWithScriptName("M_BanditOnBanditLeaving")
    if banditLeavingPos and not banditLeavingPos:IsNull() then
        quest:EntityTeleportToThing(me, banditLeavingPos, false)
    end
    local heroLeavingPos = quest:GetThingWithScriptName("M_HeroOnBanditLeaving")
    if heroLeavingPos and not heroLeavingPos:IsNull() and hero and not hero:IsNull() then
        quest:EntityTeleportToThing(hero, heroLeavingPos, false)
    end

    local james = quest:GetThingWithScriptName("James")
    local jamesAlive = james and not james:IsNull() and quest:IsAlive(james)
    if jamesAlive then
        quest:SetStateInt("WaitForJamesReleased", 1)
        while quest:GetStateInt("WaitForJamesReleased") ~= 2 do
            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                quest:DeregisterTimer(aiCommentsTimerId)
                OnPredicateFail(quest, me)
                return
            end
        end
        local jamesLeavingPos = quest:GetThingWithScriptName("M_JamesOnBanditLeaving")
        if jamesLeavingPos and not jamesLeavingPos:IsNull() then
            quest:EntityTeleportToThing(james, jamesLeavingPos, false)
        end
    end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:SheatheHeroWeapons()
    me:ReleaseControl()
    quest:RunCutsceneWithSetup("CS_HOBBE_CAVE_BANDIT_OUTRO", { Bandit = me, Hero = hero }, nil, false, true, false, nil)

    local payAns = quest:GiveHeroYesNoQuestion(
        "TEXT_QST_036_BANDIT_ON_PART_QUESTION",
        "TEXT_OBJECT_HERO_ANSWER_YES",
        "TEXT_OBJECT_HERO_ANSWER_NO",
        ""
    )
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if jamesAlive then
        quest:SetStateInt("WaitForJamesReleased", 3)
    end

    if not acquireControlHighest(quest, me) then
        quest:DeregisterTimer(aiCommentsTimerId)
        OnPredicateFail(quest, me)
        return
    end

    local offeredMoney = (payAns == 1)
    if offeredMoney and quest:GetHeroGold() > HC_BANDIT_GOLD_DEMAND then
        quest:GiveHeroGold(-HC_BANDIT_GOLD_DEMAND)
        quest:GiveHeroMorality(HC_LET_BANDIT_GO_PAY_MORALITY)
        quest:GiveHeroRenownPoints(HC_LET_BANDIT_GO_RENOWN)
        local convoId = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(convoId, hero)
        quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_PART_GIVE_MONEY", me, hero, false)
        runExitWalkAndFade(quest, me)
        quest:DeregisterTimer(aiCommentsTimerId)
        return
    end

    local convoId = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(convoId, hero)
    quest:GiveHeroMorality(HC_DONT_PAY_BANDIT_MORALITY)
    if offeredMoney then
        quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_PART_LOST_MONEY", me, hero, false)
    end
    quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_PART_KEEP_MONEY_10", me, hero, false)
    quest:AddLineToConversation(convoId, "TEXT_QST_036_BANDIT_ON_PART_KEEP_MONEY_20", me, hero, false)

    quest:EntitySetInFaction(me, "FACTION_BANDIT")
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()

    while quest:NewScriptFrame() do
        if not quest:IsAlive(me) then
            OnPredicateFail(quest, me)
            break
        end
    end

    quest:DeregisterTimer(aiCommentsTimerId)
end
