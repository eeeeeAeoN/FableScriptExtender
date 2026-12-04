-- TraderToRescue entity script (ported from NScript::CQ_TraderConflictGoodScript::CTraderToRescue)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1

local barIndex = 0
local reachedTeleporter = false

function Init(quest, me)
    barIndex = 0
    reachedTeleporter = false
    quest:SetIsPushableByHero(me, false)
    quest:SetThingHasInformation(me, false, false, false)
    quest:EntitySetAsScared(me, true)
    quest:EntitySetInFaction(me, "FACTION_NEUTRAL")
    quest:EntitySetAsAllowedToFollowHero(me, true)
end

function OnPredicateFail(quest, me)
    local S = TraderConflictGoodState
    if not reachedTeleporter and not S.OutroStart and (me:MsgIsKilledBy("") or me:IsDead()) then
        quest:SetQuestAsFailed(S.GetQuestName(quest), true, "TEXT_QST_B11_QUEST_FAILED_TRADERS_DIED", true)
    end
end

local function PlayConvLine(quest, me, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function HitBySourceNonHeal(me, source)
    return me:MsgIsHitBy(source)
        or (me:MsgIsHitByAnySpecialAbilityFrom(source)
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function IsPlayerThreatening(quest, me)
    local tgt = quest:GetHeroTargetedThing()
    if not tgt or tgt:IsNull() or not tgt:IsEqualTo(me) then
        return false
    end
    return quest:IsPlayerHoldingLockTargetButton() or quest:IsHeroInProjectileWeaponMode()
end

function Main(quest, me)
    local S = TraderConflictGoodState
    barIndex = 0
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    while not S.IntroDone do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end
    end

    if not Acquire(quest, me) then
        if not me:IsAlive() then OnPredicateFail(quest, me) end
        return
    end

    local threatenDelay = quest:RegisterTimer()
    local facingDelay   = quest:RegisterTimer()
    quest:SetTimer(threatenDelay, 0)
    quest:SetTimer(facingDelay, 0)

    local function Cleanup()
        quest:DeregisterTimer(threatenDelay)
        quest:DeregisterTimer(facingDelay)
    end

    local keeper   = quest:GetNearestWithScriptName(me, "TC_BanditHostageKeeper")
    local traderId = me:GetDataString()
    local mentionedKeeperDead = false

    S.EscapedTraders   = S.EscapedTraders   or {}
    S.RescuedTraders   = S.RescuedTraders   or {}
    S.ActiveTraderUIDs = S.ActiveTraderUIDs or {}
    local myUid = me.GetUniqueID and me:GetUniqueID() or 0
    if S.EscapedTraders[traderId]
       or (S.RescuedTraders[traderId] and not quest:IsEntityFollowingHero(me)) then
        me:ReleaseControl()
        quest:RemoveThing(me, false, true)
        Cleanup()
        return
    end

    if not S.RescuedTraders[traderId] then
        -- Pre-rescue loop
        while true do
            local expr = me:MsgExpressionPerformedTo()
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO")
               or (traderId == "TRADERB" and S.OpenedCage)
               or expr == "EXPRESSION_FOLLOW" then
                break
            end

            local hero = quest:GetHero()
            local keeperDead = keeper and not keeper:IsNull() and not keeper:IsAlive()
            if quest:GetTimer(facingDelay) == 0 or (not mentionedKeeperDead and keeperDead) then
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    if not mentionedKeeperDead and keeperDead then
                        PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_KEEPERISDEAD")
                        mentionedKeeperDead = true
                    elseif math.random(0, 4) == 0 then
                        PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_OVERHERE")
                    end
                    quest:SetTimer(facingDelay, 10)
                    quest:SetTimer(threatenDelay, quest:GetTimer(threatenDelay) + 5)
                end
            end

            if quest:GetTimer(threatenDelay) == 0 then
                local tgt = quest:GetHeroTargetedThing()
                if tgt and not tgt:IsNull() and tgt:IsEqualTo(me) and quest:IsPlayerHoldingLockTargetButton() then
                    if IsPlayerThreatening(quest, me) and math.random(0, 2) == 0 then
                        PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_THREATENWEAPON")
                    else
                        PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_THREATEN")
                    end
                    quest:SetTimer(threatenDelay, 20)
                    quest:SetTimer(facingDelay, quest:GetTimer(facingDelay) + 5)
                end
            end

            if HitBySourceNonHeal(me, "SCRIPT_NAME_HERO") then
                PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_ONHIT")
                quest:SetTimer(threatenDelay, 10)
            end

            if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); Cleanup(); return end
            if not quest:NewScriptFrame() then me:ReleaseControl(); Cleanup(); return end
        end

        -- Rescue intro
        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        local ok = SpeakWait(quest, me, "TEXT_QST_B11_" .. traderId .. "_INTRO")
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if not ok then OnPredicateFail(quest, me); me:ReleaseControl(); Cleanup(); return end

        quest:DeactivateQuest("Q_TraderConflictGood_Extras", 0)
        quest:ActivateQuest("Q_TraderConflictGood_Extras")

        local hero = quest:GetHero()
        quest:SetIsPushableByHero(me, true)
        if hero and not hero:IsNull() then
            quest:EntityFollowThing(me, hero, 3.0, true)
            quest:SetEntityAsRegionFollowing(hero, me, true)
        end
        quest:EntitySetOpinionReactionsEnabled(me, 34, false)
        quest:EntitySetDeedReactionsEnabled(me, false)
        quest:EntitySetCombatEnabled(me, false)
        quest:EntitySetInFaction(me, "FACTION_TRADERS")

        quest:DisplayQuestInfo(true)
        local icon = (traderId == "TRADERA") and "HUD_QUEST_ICON_TRADER" or "HUD_QUEST_ICON_TRADER_HAT_02"
        barIndex = quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, icon, 1.0)

        me:ReleaseControl()

        while not quest:IsEntityFollowingHero(me) do
            if not me:IsAlive() then OnPredicateFail(quest, me); Cleanup(); return end
            if not quest:NewScriptFrame() then Cleanup(); return end
        end

        S.RescuedTraders[traderId] = true
        if myUid ~= 0 then
            S.ActiveTraderUIDs[traderId] = myUid
        end
        S.TradersFollowing = S.TradersFollowing + 1
    else
        local hero = quest:GetHero()
        quest:SetIsPushableByHero(me, true)
        if hero and not hero:IsNull() then
            quest:EntityFollowThing(me, hero, 3.0, true)
            quest:SetEntityAsRegionFollowing(hero, me, true)
        end
        quest:EntitySetOpinionReactionsEnabled(me, 34, false)
        quest:EntitySetDeedReactionsEnabled(me, false)
        quest:EntitySetCombatEnabled(me, false)
        quest:EntitySetInFaction(me, "FACTION_TRADERS")

        quest:DisplayQuestInfo(true)
        local icon = (traderId == "TRADERA") and "HUD_QUEST_ICON_TRADER" or "HUD_QUEST_ICON_TRADER_HAT_02"
        barIndex = quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, icon, 1.0)

        me:ReleaseControl()
    end

    local dialogueLine = 10
    local screamTimer  = quest:RegisterTimer()
    quest:SetTimer(screamTimer, 0)
    local screamNum    = 1

    local function FullCleanup()
        quest:DeregisterTimer(screamTimer)
        Cleanup()
    end

    local function HandleTalk()
        local base = "TEXT_QST_B11_" .. traderId .. "_ONTALK_"
        local tag  = base .. tostring(dialogueLine)
        if not quest:TextEntryExists(tag) then
            dialogueLine = 10
            tag = base .. "10"
        end
        dialogueLine = dialogueLine + 10

        me:ReleaseControl()
        if not Acquire(quest, me) then return false end
        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        local spokeOk = SpeakWait(quest, me, tag)
        me:ReleaseControl()
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        return spokeOk
    end

    -- Escort outer loop
    while me:IsAlive() do
        while not quest:IsRegionLoaded("BanditCampEntrance") do
            if not me:IsAlive() then OnPredicateFail(quest, me); FullCleanup(); return end
            if not quest:NewScriptFrame() then
                if not me:IsAlive() or me:IsDead() or me:MsgIsKilledBy("") then OnPredicateFail(quest, me) end
                FullCleanup()
                return
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if not HandleTalk() then OnPredicateFail(quest, me); FullCleanup(); return end
            end

            if quest:GetTimer(threatenDelay) == 0
               and IsPlayerThreatening(quest, me) and quest:IsPlayerHoldingLockTargetButton() then
                PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_THREATEN")
                quest:SetTimer(threatenDelay, 20)
            end

            if HitBySourceNonHeal(me, "") then
                local hitByHero = HitBySourceNonHeal(me, "SCRIPT_NAME_HERO")
                if quest:GetHealth(me) > 5.0 and quest:GetTimer(screamTimer) == 0 and not hitByHero then
                    if traderId == "TRADERA" then
                        quest:PlaySoundOnThing(me, "SND_MM_TRADER_A_SCREAM_0" .. tostring(screamNum))
                        screamNum = (screamNum % 3) + 1
                    elseif traderId == "TRADERB" then
                        quest:PlaySoundOnThing(me, "SND_MM_TRADER_B_SCREAM_0" .. tostring(screamNum))
                        screamNum = (screamNum % 3) + 1
                    else
                        quest:PlaySoundOnThing(me, "SND_MM_TRADER_C_SCREAM_0" .. tostring(screamNum))
                        screamNum = (screamNum % 4) + 1
                    end
                    quest:SetTimer(screamTimer, 4)
                elseif quest:GetHealth(me) > 5.0 and hitByHero then
                    PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_ONHIT")
                end
            end

            if me:MsgExpressionPerformedTo() == "EXPRESSION_WAIT" then
                S.TradersFollowing = S.TradersFollowing - 1
            end
        end

        local teleporterPos = quest:GetThingWithScriptName("TeleporterMarker")
        while quest:IsRegionLoaded("BanditCampEntrance") do
            if not me:IsAlive() then OnPredicateFail(quest, me); FullCleanup(); return end
            if not quest:NewScriptFrame() then
                if not me:IsAlive() or me:IsDead() or me:MsgIsKilledBy("") then OnPredicateFail(quest, me) end
                FullCleanup()
                return
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if not HandleTalk() then OnPredicateFail(quest, me); FullCleanup(); return end
            end

            if quest:GetTimer(threatenDelay) == 0
               and IsPlayerThreatening(quest, me) and quest:IsPlayerHoldingLockTargetButton() then
                PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_THREATEN")
                quest:SetTimer(threatenDelay, 20)
            end

            if HitBySourceNonHeal(me, "SCRIPT_NAME_HERO") then
                PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_ONHIT")
            end

            if me:MsgExpressionPerformedTo() == "EXPRESSION_WAIT" then
                S.TradersFollowing = S.TradersFollowing - 1
            end

            if teleporterPos and not teleporterPos:IsNull()
               and quest:IsDistanceBetweenThingsUnder(me, teleporterPos, 20.0) then
                reachedTeleporter = true
                S.EscapedTraders[traderId] = true
                S.TradersReachedTeleporter = S.TradersReachedTeleporter + 1
                quest:EntityStopFollowing(me)
                hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    quest:SetEntityAsRegionFollowing(hero, me, false)
                end
                quest:EntitySetAsScared(me, false)

                if S.TradersReachedTeleporter >= 3 then
                    S.OutroStart       = true
                    S.MissionSucceeded = true
                    if barIndex and barIndex > 0 then quest:RemoveQuestInfoElement(barIndex); barIndex = 0 end
                    me:ClearCommands()
                    me:ReleaseControl()
                    while not S.OutroDone do
                        if not quest:NewScriptFrame() then FullCleanup(); return end
                    end
                    quest:RemoveThing(me, false, true)
                    FullCleanup()
                    return
                else
                    me:ReleaseControl()
                    if not Acquire(quest, me) then OnPredicateFail(quest, me); FullCleanup(); return end
                    PlayConvLine(quest, me, "TEXT_QST_B11_" .. traderId .. "_FREED_10")

                    while quest:IsDistanceBetweenThingsOver(me, teleporterPos, 2.0) and not S.OutroStart do
                        if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); FullCleanup(); return end
                        if not quest:NewScriptFrame() then me:ReleaseControl(); FullCleanup(); return end
                        if not me:IsPerformingScriptTask() then
                            me:MoveToThing(teleporterPos, 1.0, ENTITY_MOVE_RUN)
                        end
                    end

                    if S.OutroStart then
                        if barIndex and barIndex > 0 then quest:RemoveQuestInfoElement(barIndex); barIndex = 0 end
                        me:ClearCommands()
                        me:ReleaseControl()
                        while not S.OutroDone do
                            if not quest:NewScriptFrame() then FullCleanup(); return end
                        end
                        quest:RemoveThing(me, false, true)
                        FullCleanup()
                        return
                    else
                        me:ReleaseControl()
                        quest:RemoveQuestInfoElement(barIndex)
                        me:FadeOutAndKillEntity(true, 1.0, true)
                        FullCleanup()
                        return
                    end
                end
            end
        end
    end

    OnPredicateFail(quest, me)
    FullCleanup()
end
