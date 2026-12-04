-- BodyGuard entity script (ported from NScript::CV_BodyGuardScript::CBodyGuard)

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0
local AI_STATE_ATTACKING           = 1
local AI_STATE_FOLLOWING           = 2
local HM_COMMENT_SINGLE            = 2

local HEALTH_BAR_ICONS = {
    [0] = "HUD_QUEST_ICON_BODYGUARD_BAD_01",
    [1] = "HUD_QUEST_ICON_BODYGUARD_BAD_02",
    [2] = "HUD_QUEST_ICON_BODYGUARD_GOOD_01",
    [3] = "HUD_QUEST_ICON_BODYGUARD_GOOD_02",
}

local MyHealthBarID = -1
local BrainState = 1
local CurrentHealthState = 0
local PreviousHealthState = 0
local FreakedOut = false
local HenchManType = 2
local AngerTimer = -1
local AttackedBySummonersTimer = -1
local HandledDeath = false

local function IsHitByHeroNonHeal(entity)
    if entity:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if entity:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not entity:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function IsHitBySummonersNonHeal(entity)
    if entity:MsgIsHitBy("SummonerAttacker") then
        return true
    end
    if entity:MsgIsHitByAnySpecialAbilityFrom("SummonerAttacker")
       and not entity:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function SetHenchmanAsHired(quest, me, hired)
    if hired then
        BrainState = 2
        quest:ClearThingBestEnemyTarget(me)
        local hero = quest:GetHero()
        quest:SetEntityAsRegionFollowing(hero, me, true)
        quest:EntityFollowThing(me, hero, 1.0, true)
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetInFaction(me, "FACTION_HERO")
        table.insert(BodyGuardState.HenchmanList, me)
        BodyGuardState.TotalWages = BodyGuardState.TotalWages + BodyGuardState.GetHenchmanWage(HenchManType)
        quest:DisplayQuestInfo(true)

        local icon = HEALTH_BAR_ICONS[HenchManType]
        if icon then
            MyHealthBarID = quest:AddQuestInfoBarHealth(me, { R = 0, G = 255, B = 0, A = 255 }, icon, 1.0)
        end
    else
        quest:EntitySetAsAllowedToFollowHero(me, false)
        if MyHealthBarID ~= -1 then
            quest:RemoveQuestInfoElement(MyHealthBarID)
            MyHealthBarID = -1
        end
        BrainState = 1
        quest:ClearThingBestEnemyTarget(me)
        local hero = quest:GetHero()
        quest:SetEntityAsRegionFollowing(hero, me, false)
        quest:EntityStopFollowing(me)
        quest:EntitySetInFaction(me, "FACTION_BODYGUARD")
        BodyGuardState.RemoveHenchmanFromList(me)
        BodyGuardState.TotalWages = math.max(0, BodyGuardState.TotalWages - BodyGuardState.GetHenchmanWage(HenchManType))

        local homeMap = me:GetHomeMapName()
        if homeMap ~= "" and not quest:IsLevelLoaded(homeMap) then
            quest:EntitySetAsDamageable(me, false)
            quest:EntitySetTargetable(me, false)
            me:SetIsPushableByHero(false)
            quest:SetIsThingForcePushable(me, false)

            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end

            local pos = me:GetPos()
            quest:CreateEffectAtPos("HENCHMAN_WARP", { x = pos.x, y = pos.y, z = pos.z + 1.0 }, 0.0, false, false)
            BodyGuardState.HenchmanGlobalStatus[HenchManType] = 1
            quest:SetTimer(BodyGuardState.HenchmanDeadRespawnTimer[HenchManType], 0)
            quest:FadeOutAndKillEntity(me, true, 3.0, true)
        end
    end
end

function Init(quest, me)
    MyHealthBarID = -1
    BrainState = 1
    CurrentHealthState = 0
    PreviousHealthState = 0
    FreakedOut = false
    HandledDeath = false

    quest:EntitySheatheWeapons(me, false)
    quest:EntitySetInFaction(me, "FACTION_BODYGUARD")
    quest:SetEntityAsFollowingHeroThroughTeleporters(me, true)
    quest:SetThingHasInformation(me, false, true, false)
    quest:SetThingPersistent(me, true)
    quest:EntitySetAsAllowedToFollowHero(me, false)
    quest:EntitySetThingAsWantingMoney(me, 0)
    quest:EntitySetAsRespondingToFollowAndWaitExpressions(me, false)
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, 10.0)
    quest:SetWanderCentrePoint(me, me:GetHomePos())

    AngerTimer = quest:RegisterTimer()
    quest:SetTimer(AngerTimer, 0)
    AttackedBySummonersTimer = quest:RegisterTimer()
    quest:SetTimer(AttackedBySummonersTimer, 0)
end

function OnPersist(quest, me, context)
    BrainState = quest:PersistTransferInt(context, "BrainState", BrainState)
end

function OnPredicateFail(quest, me)
    if HandledDeath then return end
    HandledDeath = true

    BodyGuardState.RemoveHenchmanFromList(me)
    if MyHealthBarID ~= -1 then
        quest:RemoveQuestInfoElement(MyHealthBarID)
        MyHealthBarID = -1
    end
    if BrainState == 2 then
        BodyGuardState.TotalWages = math.max(0, BodyGuardState.TotalWages - BodyGuardState.GetHenchmanWage(HenchManType))
    end
    BrainState = 1

    if me:MsgIsKilledBy("") or quest:GetMasterGameState("HenchmanSacrificedBodge") then
        BodyGuardState.HenchmanGlobalStatus[HenchManType] = 1
        quest:SetTimer(BodyGuardState.HenchmanDeadRespawnTimer[HenchManType], 240)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        return
    end

    local dataStr = me:GetDataString()
    HenchManType = BodyGuardState.GetHenchmanTypeFromString(dataStr)

    if BrainState == 2 then
        SetHenchmanAsHired(quest, me, true)
        quest:EntityTeleportToHeroPosition(me)
    end

    local currentAIState = 0
    local previousAIState = 0
    local freakOutTimer = quest:RegisterTimer()
    local hireMeTimer = quest:RegisterTimer()

    local function cleanupTimers()
        quest:DeregisterTimer(hireMeTimer)
        quest:DeregisterTimer(freakOutTimer)
        if AngerTimer ~= -1 then quest:DeregisterTimer(AngerTimer); AngerTimer = -1 end
        if AttackedBySummonersTimer ~= -1 then quest:DeregisterTimer(AttackedBySummonersTimer); AttackedBySummonersTimer = -1 end
    end

    while me:IsAlive() do
        while BrainState == 1 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                cleanupTimers()
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                return
            end

            if IsHitByHeroNonHeal(me) then
                local hero = quest:GetHero()
                quest:EntityUnsetThingAsAllyOfThing(me, hero)
                quest:GiveThingBestEnemyTarget(me, hero)
                quest:ClearThingHasInformation(me)
                quest:MiniMapAddMarker(me, "HUD_ORB_RED_SMALL")

                local tempAngerTimer = quest:RegisterTimer()
                quest:SetTimer(tempAngerTimer, 20)
                while quest:GetTimer(tempAngerTimer) > 0 do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        quest:DeregisterTimer(tempAngerTimer)
                        cleanupTimers()
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                    if IsHitByHeroNonHeal(me) then
                        quest:SetTimer(tempAngerTimer, 20)
                    end
                end
                quest:DeregisterTimer(tempAngerTimer)

                quest:MiniMapRemoveMarker(me)
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:ClearThingBestEnemyTarget(me)
                quest:SetThingHasInformation(me, false, true, false)
            end

            if quest:GetTimer(hireMeTimer) == 0 then
                local targeted = quest:GetHeroTargetedThing()
                if targeted and not targeted:IsNull() and targeted:GetDataString() == dataStr
                   and targeted:GetName() == me:GetName() then
                    quest:SetTimer(hireMeTimer, 10)
                    local hero = quest:GetHero()
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(
                        cid,
                        "TEXT_QST_016_BODYGUARD" .. dataStr .. "_GET_EMPLOYER_ATTENTION",
                        me,
                        hero,
                        false
                    )
                end
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanupTimers()
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local hero = quest:GetHero()
                local prefix = "TEXT_QST_016_BODYGUARD" .. dataStr .. "_"

                if quest:GetHeroGold() < 30 then
                    if quest:GetHealth(me) > 0.0 then
                        me:Speak(hero, prefix .. "TOO_EXPENSIVE", GROUP_SELECT_NONE, false, true, false)
                    end
                    quest:DisplayGameInfo("TEXT_QST_016_NEED_THIS_MUCH")
                    while not quest:MsgIsGameInfoClickedPast() do
                        if not quest:NewScriptFrame() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            cleanupTimers()
                            return
                        end
                    end
                else
                    BodyGuardState.PruneDeadHenchmen()
                    if #BodyGuardState.HenchmanList >= 2 then
                        if quest:GetHealth(me) > 0.0 then
                            me:Speak(hero, prefix .. "TOO_MANY", GROUP_SELECT_NONE, false, true, false)
                        end
                    else
                        if quest:GetHealth(me) > 0.0 then
                            me:Speak(hero, prefix .. "INTRO", GROUP_SELECT_NONE, false, true, false)
                        end

                        local ans = quest:GiveHeroYesNoQuestion(
                            prefix .. "QUESTION_HIRE",
                            prefix .. "QUESTION_YES",
                            prefix .. "QUESTION_NO",
                            ""
                        )
                        if ans == 1 then
                            if quest:GetHealth(me) > 0.0 then
                                me:Speak(hero, prefix .. "HIRED", GROUP_SELECT_NONE, false, true, false)
                            end
                            SetHenchmanAsHired(quest, me, true)
                        else
                            if quest:GetHealth(me) > 0.0 then
                                me:Speak(hero, prefix .. "NOT_HIRED", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                end

                me:ReleaseControl()
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end

        while BrainState == 2 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                cleanupTimers()
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                return
            end

            if quest:GetMasterGameState("HenchmanOverrideState") == 2 then
                SetHenchmanAsHired(quest, me, false)
                while me:IsAlive() and quest:NewScriptFrame() do
                end
                cleanupTimers()
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                return
            end

            if quest:GetMasterGameState("BodyGuardsMustStandAndWait") then
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanupTimers()
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end
                while quest:GetMasterGameState("BodyGuardsMustStandAndWait") do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        me:ReleaseControl()
                        cleanupTimers()
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end
                me:ReleaseControl()
            end

            if IsHitByHeroNonHeal(me) then
                local anger = quest:GetTimer(AngerTimer)
                if anger < 20 then
                    if BodyGuardState.MakeHenchmanComment(quest, "WARNING_LOW", 1, HM_COMMENT_SINGLE, me) then
                        quest:SetTimer(AngerTimer, quest:GetTimer(AngerTimer) + 30)
                    end
                elseif anger < 45 then
                    if BodyGuardState.MakeHenchmanComment(quest, "WARNING_MEDIUM", 1, HM_COMMENT_SINGLE, me) then
                        quest:SetTimer(AngerTimer, quest:GetTimer(AngerTimer) + 30)
                    end
                elseif anger < 70 then
                    if BodyGuardState.MakeHenchmanComment(quest, "WARNING_HIGH", 1, HM_COMMENT_SINGLE, me) then
                        SetHenchmanAsHired(quest, me, false)
                        quest:SetTimer(AngerTimer, quest:GetTimer(AngerTimer) + 30)
                    end
                end
            end

            local hp = quest:GetHealth(me)
            if hp < BodyGuardState.HealthCriticalThreshold then
                CurrentHealthState = 2
            elseif hp < BodyGuardState.HealthLowThreshold then
                CurrentHealthState = 1
            else
                CurrentHealthState = 0
            end

            if CurrentHealthState ~= PreviousHealthState then
                local phrase = ""
                if CurrentHealthState < PreviousHealthState then
                    phrase = "HEALED"
                elseif CurrentHealthState == 0 then
                    phrase = "HEALTH_FINE"
                elseif CurrentHealthState == 1 then
                    phrase = "HEALTH_LOW"
                elseif CurrentHealthState == 2 then
                    phrase = "HEALTH_VERY_LOW"
                end
                if phrase ~= "" and BodyGuardState.MakeHenchmanComment(quest, phrase, 1, HM_COMMENT_SINGLE, me) then
                    PreviousHealthState = CurrentHealthState
                end
            end

            if FreakedOut and quest:GetTimer(freakOutTimer) == 0 then
                FreakedOut = false
                if currentAIState ~= AI_STATE_ATTACKING then
                    quest:EntitySheatheWeapons(me, true)
                    BodyGuardState.MakeHenchmanComment(quest, "NOT_FREAKED", 1, HM_COMMENT_SINGLE, me)
                end
            end

            if me:GetCurrentStateGroupType() == AI_STATE_FOLLOWING then
                local hero = quest:GetHero()
                if quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
                    local freakedTimer = quest:GetTimer(BodyGuardState.HenchmanFreakedOutThePlayerTimer)
                    local wielding = quest:IsEntityWieldingWeapon(me)
                    if freakedTimer > 0 or BodyGuardState.HeroWieldingWeapon or wielding then
                        if not FreakedOut then
                            if BodyGuardState.HeroWieldingWeapon and not wielding then
                                local pauseDur = math.min(quest:GetDistanceBetweenThings(me, hero) * 0.5, 3.0)
                                quest:Pause(pauseDur)
                                quest:EntityUnsheatheWeapons(me, true)
                                BodyGuardState.MakeHenchmanComment(quest, "UNSHEATHE", 1, HM_COMMENT_SINGLE, me)
                            elseif not BodyGuardState.HeroWieldingWeapon and wielding then
                                local pauseDur = math.min(quest:GetDistanceBetweenThings(me, hero) * 0.5, 3.0)
                                quest:Pause(pauseDur)
                                quest:EntitySheatheWeapons(me, true)
                            end
                        end
                    else
                        quest:EntityUnsheatheWeapons(me, true)
                        BodyGuardState.MakeHenchmanComment(quest, "FREAKED", 1, HM_COMMENT_SINGLE, me)
                        quest:SetTimer(BodyGuardState.HenchmanFreakedOutThePlayerTimer, 180)
                        quest:SetTimer(freakOutTimer, 6)
                        FreakedOut = true
                    end
                end
            end

            if BodyGuardState.HeroCannotAffordHelp then
                local hero = quest:GetHero()
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(
                    cid,
                    "TEXT_QST_016_BODYGUARD" .. dataStr .. "_MADE_REDUNDANT",
                    me,
                    hero,
                    false
                )
                while quest:IsConversationActive(cid) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanupTimers()
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end
                SetHenchmanAsHired(quest, me, false)
                break
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        cleanupTimers()
                        if not me:IsAlive() then OnPredicateFail(quest, me) end
                        return
                    end
                end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local hero = quest:GetHero()
                local prefix = "TEXT_QST_016_BODYGUARD" .. dataStr .. "_"
                local ans = quest:GiveHeroYesNoQuestion(
                    prefix .. "QUESTION_FIRE",
                    prefix .. "QUESTION_YES",
                    prefix .. "QUESTION_NO",
                    ""
                )
                if ans == 1 then
                    if quest:GetHealth(me) > 0.0 then
                        me:Speak(hero, prefix .. "FIRED", GROUP_SELECT_NONE, false, true, false)
                    end
                    BrainState = 3
                else
                    if quest:GetHealth(me) > 0.0 then
                        me:Speak(hero, prefix .. "NOT_FIRED", GROUP_SELECT_NONE, false, true, false)
                    end
                end

                me:ReleaseControl()
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
                BodyGuardState.MakeHenchmanComment(quest, "HEALED", 1, HM_COMMENT_SINGLE, me)
            end

            if quest:GetTimer(AttackedBySummonersTimer) == 0 and IsHitBySummonersNonHeal(me) then
                if BodyGuardState.MakeHenchmanComment(quest, "SUMMONERS", 1, HM_COMMENT_SINGLE, me) then
                    quest:SetTimer(AttackedBySummonersTimer, 30)
                end
            end

            currentAIState = me:GetCurrentStateGroupType()
            if previousAIState ~= currentAIState then
                if currentAIState == AI_STATE_FOLLOWING then
                    BodyGuardState.MakeHenchmanComment(quest, "FOLLOWING", 1, HM_COMMENT_SINGLE, me)
                elseif currentAIState == AI_STATE_ATTACKING then
                    BodyGuardState.MakeHenchmanComment(quest, "ATTACKING", 1, HM_COMMENT_SINGLE, me)
                end
            end
            previousAIState = currentAIState
        end

        if BrainState == 3 then
            SetHenchmanAsHired(quest, me, false)
        end

        if not quest:NewScriptFrame() then
            cleanupTimers()
            return
        end
    end

    cleanupTimers()
    OnPredicateFail(quest, me)
end
