-- FisticuffsMember entity script (ported from NScript::CV_FisticuffsClubScript::CFisticuffsMember)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local ENTITY_MOVE_WALK              = 0
local ENTITY_MOVE_RUN               = 1

local FC_FIGHTER_DELAY          = 10
local FC_MINIMUM_FIGHTER_HEALTH = 10
local FC_SHOUT_OUT_DISTANCE     = 15.0
local HERO_ABILITY_HEAL_LIFE_SPELL = 0xE

local PerformingCheerOrBoo = false
local FC_Status            = 0
local CheerName            = "TEXT_QST_008_PUNCH_CLUB_1_CHEERER"
local BooName              = "TEXT_QST_008_PUNCH_CLUB_1_BOOER"

function Init(quest, me)
    FC_Status = 0
    PerformingCheerOrBoo = false

    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:EntitySetOpinionReactionsEnabled(me, true)
    quest:EntitySetDeedReactionsEnabled(me, true)
    quest:EntitySetStategroupEnabled(me, "SG_SEEK_ENEMY", true)
    quest:EntitySetStategroupEnabled(me, "SG_SEEK_SCRIPT_TARGET", true)
    quest:EntitySetStategroupEnabled(me, "SG_MELEE_COMBAT_NEARBY2", true)
    quest:EntitySetInFaction(me, "FACTION_NEUTRAL")

    local r = math.random(0, 2)
    if r == 0 then
        CheerName = "TEXT_QST_008_PUNCH_CLUB_1_CHEERER"
        BooName   = "TEXT_QST_008_PUNCH_CLUB_1_BOOER"
    elseif r == 1 then
        CheerName = "TEXT_QST_008_PUNCH_CLUB_2_CHEERER"
        BooName   = "TEXT_QST_008_PUNCH_CLUB_2_BOOER"
    else
        CheerName = "TEXT_QST_008_PUNCH_CLUB_3_CHEERER"
        BooName   = "TEXT_QST_008_PUNCH_CLUB_3_BOOER"
    end
end

function OnPredicateFail(quest, me)
    if me and not me:IsNull() and me:IsAlive() then
        quest:GiveThingBestEnemyTarget(me, quest:GetHero())
    end
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest, me)
    local S = FisticuffsClubState
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
            OnPredicateFail(quest, me)
            return
        end
    end

    local iAmFightLeader = false
    local ringCentrePos  = quest:GetThingWithScriptName("FisticuffsClubRing")
    local homeName       = me:GetDataString()
    if not homeName or homeName == "" then
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            OnPredicateFail(quest, me)
            return
        end
        homeName = me:GetDataString()
    end
    local myHome         = quest:GetThingWithScriptName(homeName)
    local shoutTimer     = quest:RegisterTimer()
    local reachHomeTimer = quest:RegisterTimer()

    local function Reacquire(priority)
        me:ReleaseControl()
        while not me:AcquireControl(priority) do
            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                return false
            end
        end
        return true
    end

    while me:IsAlive() and not S.EverybodyAttack do
        if FC_Status == 0 then
            if myHome and not myHome:IsNull() and quest:IsDistanceBetweenThingsOver(me, myHome, 1.0) then
                if not me:IsPerformingScriptTask() then
                    me:MoveToThing_NonBlocking(myHome, 0.0, ENTITY_MOVE_RUN, true, false, true, false)
                end
                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    local hero = quest:GetHero()
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, S.GetQuestText("PUNCH_CLUB_MEMBER_ON_WAY_TO_FC"), me, hero, false)
                end
            else
                FC_Status = 3
            end

        elseif FC_Status == 1 then
            if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
            if myHome and not myHome:IsNull() then
                me:MoveToThing_NonBlocking(myHome, 0.0, ENTITY_MOVE_RUN, true, false, true, false)
            end
            quest:SetTimer(reachHomeTimer, 60)

            while quest:GetTimer(reachHomeTimer) > 0
                  and myHome and not myHome:IsNull()
                  and quest:IsDistanceBetweenThingsOver(me, myHome, 1.0) do
                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    local hero = quest:GetHero()
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, S.GetQuestText("PUNCH_CLUB_MEMBER_ON_WAY_HOME"), me, hero, false)
                end
                if not me:IsPerformingScriptTask() then
                    myHome = quest:GetRandomThingWithScriptName("FisticuffsUseThis")
                    if myHome and not myHome:IsNull() then
                        me:MoveToThing_NonBlocking(myHome, 0.0, ENTITY_MOVE_RUN, true, false, true, false)
                    end
                end
                if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(shoutTimer)
                    quest:DeregisterTimer(reachHomeTimer)
                    me:ReleaseControl()
                    OnPredicateFail(quest, me)
                    return
                end
            end

            local hero = quest:GetHero()
            if quest:IsCameraPosOnScreen(me:GetPos()) or quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                myHome = quest:GetRandomThingWithScriptName("FisticuffsUseThis")
                if myHome and not myHome:IsNull() then
                    while quest:IsDistanceBetweenThingsOver(me, myHome, 5.0) do
                        if not me:IsPerformingScriptTask() then
                            me:MoveToPosition_NonBlocking(myHome:GetPos(), 3.0, ENTITY_MOVE_RUN, true, false)
                        end
                        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                            quest:DeregisterTimer(shoutTimer)
                            quest:DeregisterTimer(reachHomeTimer)
                            me:ReleaseControl()
                            OnPredicateFail(quest, me)
                            return
                        end
                    end
                end
            end

            quest:DeregisterTimer(shoutTimer)
            quest:DeregisterTimer(reachHomeTimer)
            me:ReleaseControl()
            quest:FadeOutAndKillEntity(me, true, 1.0, true)
            return

        elseif FC_Status == 2 then
            if IsHitByHeroNonHeal(me) then
                local hero = quest:GetHero()
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, S.GetQuestText("FISTICUFFSMEMBER_ON_HIT_10"), me, hero, false)
                S.BeenAttacked()
            end

            if S.HeroPaidEntryFee then
                if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                if myHome and not myHome:IsNull() then
                    quest:EntityTeleportToPosition(me, myHome:GetPos(), 0.0, false, false)
                end
                FC_Status = 3
            elseif quest:GetHealth(me) < FC_MINIMUM_FIGHTER_HEALTH then
                quest:ModifyThingHealth(me, 15.0, false)
                if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                if myHome and not myHome:IsNull() then
                    while quest:IsDistanceBetweenThingsOver(me, myHome, 2.1) do
                        if not me:IsPerformingScriptTask() then
                            me:MoveToPosition_NonBlocking(myHome:GetPos(), 0.1, ENTITY_MOVE_WALK, true, false)
                        end
                        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                            quest:DeregisterTimer(shoutTimer)
                            quest:DeregisterTimer(reachHomeTimer)
                            me:ReleaseControl()
                            OnPredicateFail(quest, me)
                            return
                        end
                    end
                end
                quest:EntitySetOpinionReactionsEnabled(me, true)
                quest:EntitySetDeedReactionsEnabled(me, true)
                FC_Status = 3
            elseif S.FightFinished and (me == S.SFighterOne or me == S.SFighterTwo) then
                local hero = quest:GetHero()
                if quest:IsDistanceBetweenThingsUnder(me, hero, FC_SHOUT_OUT_DISTANCE) then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, S.GetQuestText("FIGHTER_AWAITING_NEXT_FIGHT_10"), me, hero, false)
                end
                iAmFightLeader = true
                S.SFighterOne = me
                S.FighterOneInRing = true
                quest:SetTimer(S.Fighter2Timer, FC_FIGHTER_DELAY)
                S.FighterTwoInRing = false
                S.ChallengeAccepted = false
                if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                FC_Status = 4
            end

        elseif FC_Status == 3 then
            if ringCentrePos and not ringCentrePos:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, ringCentrePos, false)
            end

            if S.HeroBeatTyler or S.PlayerLost then
                FC_Status = 5
            elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if quest:GetHealth(me) > 0.0 then
                    me:Speak(quest:GetHero(), S.GetQuestText("RND_FRIENDLY_GREETING"), GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not Reacquire(SCRIPT_AI_PRIORITY_HIGH) then break end
            elseif IsHitByHeroNonHeal(me) then
                local hero = quest:GetHero()
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, S.GetQuestText("FISTICUFFSMEMBER_ON_HIT_10"), me, hero, false)
                S.BeenAttacked()
                S.BooNumber = S.BooNumber + 4.0
            else
                if myHome and not myHome:IsNull() and quest:IsDistanceBetweenThingsOver(me, myHome, 2.0) then
                    while quest:IsDistanceBetweenThingsOver(me, myHome, 2.0) do
                        if not me:IsPerformingScriptTask() then
                            me:MoveToPosition_NonBlocking(myHome:GetPos(), 0.0, ENTITY_MOVE_WALK, true, false)
                        end
                        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                            quest:DeregisterTimer(shoutTimer)
                            quest:DeregisterTimer(reachHomeTimer)
                            me:ReleaseControl()
                            OnPredicateFail(quest, me)
                            return
                        end
                    end
                end

                if not me:IsPerformingScriptTask() and (not S.FightFinished or S.HeroInFisticuffsClub) then
                    if S.CheerNumber > 1.0 then
                        if math.random(0, 4) == 0 then
                            S.CheerNumber = S.CheerNumber - 0.3
                            local anims = { "SCRIPT_CHEER_1", "SCRIPT_CHEER_2", "SCRIPT_CHEER_3" }
                            me:PlayAnimation_NonBlocking(anims[math.random(1, 3)], false, true, true)
                        elseif quest:GetTimer(shoutTimer) == 0 then
                            me:PlayAnimation_NonBlocking("ST_OPINION_NEUTRAL_SHOUTING_WITH_HANDS_CUPPED", false, true, true)
                            local hero = quest:GetHero()
                            local cid = quest:AddNewConversation(me, false, false)
                            quest:AddPersonToConversation(cid, hero)
                            quest:AddLineToConversation(cid, CheerName, me, hero, false)
                            quest:SetTimer(shoutTimer, math.random(0, 24) + 25)
                        end
                    elseif S.BooNumber > 1.0 then
                        if math.random(0, 4) == 0 then
                            S.BooNumber = S.BooNumber - 0.3
                            local anims = { "SCRIPT_BOO_1", "SCRIPT_BOO_2", "SCRIPT_BOO_3" }
                            me:PlayAnimation_NonBlocking(anims[math.random(1, 3)], false, true, true)
                        elseif quest:GetTimer(shoutTimer) == 0 then
                            me:PlayAnimation_NonBlocking("ST_OPINION_NEUTRAL_SHOUTING_WITH_HANDS_CUPPED", false, true, true)
                            local hero = quest:GetHero()
                            local cid = quest:AddNewConversation(me, false, false)
                            quest:AddPersonToConversation(cid, hero)
                            quest:AddLineToConversation(cid, BooName, me, hero, false)
                            quest:SetTimer(shoutTimer, math.random(0, 24) + 25)
                        end
                    end
                end

                if not S.FighterOneInRing and not S.HeroPaidEntryFee
                   and quest:GetTimer(S.Fighter1Timer) <= 0 and math.random(0, 24) == 0 then
                    quest:EntitySetOpinionReactionsEnabled(me, false)
                    quest:EntitySetDeedReactionsEnabled(me, false)
                    if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                    if S.FighterTwoInRing then
                        local f1Pos = quest:GetThingWithScriptName("FighterOne")
                        if f1Pos and not f1Pos:IsNull() then
                            while quest:IsDistanceBetweenThingsOver(me, f1Pos, 3.0) and not S.HeroPaidEntryFee do
                                if not me:IsPerformingScriptTask() then
                                    me:MoveToPosition_NonBlocking(f1Pos:GetPos(), 0.0, ENTITY_MOVE_WALK, true, false)
                                end
                                if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                    quest:DeregisterTimer(shoutTimer)
                                    quest:DeregisterTimer(reachHomeTimer)
                                    me:ReleaseControl()
                                    OnPredicateFail(quest, me)
                                    return
                                end
                            end
                        end
                        if ringCentrePos and not ringCentrePos:IsNull() then
                            quest:EntitySetFacingAngleTowardsThing(me, ringCentrePos, false)
                        end
                        S.ChallengeAccepted = true
                        S.FightFinished = false
                        me:ReleaseControl()
                        FC_Status = 2
                    else
                        iAmFightLeader = true
                        S.SFighterOne = me
                        S.FighterOneInRing = true
                        quest:SetTimer(S.Fighter2Timer, FC_FIGHTER_DELAY)
                        FC_Status = 4
                    end
                elseif not S.FighterTwoInRing and S.FighterOneInRing
                       and quest:GetTimer(S.Fighter2Timer) <= 0 and math.random(0, 24) == 0 then
                    quest:EntitySetOpinionReactionsEnabled(me, false)
                    quest:EntitySetDeedReactionsEnabled(me, false)
                    if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                    S.FighterTwoInRing = true
                    S.SFighterTwo = me
                    local f2Pos = quest:GetThingWithScriptName("FighterTwo")
                    if f2Pos and not f2Pos:IsNull() then
                        while quest:IsDistanceBetweenThingsOver(me, f2Pos, 3.0) and not S.HeroPaidEntryFee do
                            if not me:IsPerformingScriptTask() then
                                me:MoveToPosition_NonBlocking(f2Pos:GetPos(), 0.0, ENTITY_MOVE_WALK, true, false)
                            end
                            if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                                quest:DeregisterTimer(shoutTimer)
                                quest:DeregisterTimer(reachHomeTimer)
                                me:ReleaseControl()
                                OnPredicateFail(quest, me)
                                return
                            end
                        end
                    end
                    if ringCentrePos and not ringCentrePos:IsNull() then
                        quest:EntitySetFacingAngleTowardsThing(me, ringCentrePos, false)
                    end
                    S.ChallengeAccepted = true
                    S.FightFinished = false
                    me:ReleaseControl()
                    FC_Status = 2
                end
            end

        elseif FC_Status == 4 then
            if S.HeroPaidEntryFee then
                if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                if myHome and not myHome:IsNull() then
                    quest:EntityTeleportToPosition(me, myHome:GetPos(), 0.0, false, false)
                end
                iAmFightLeader = false
                FC_Status = 3
            elseif iAmFightLeader then
                if not Reacquire(SCRIPT_AI_PRIORITY_HIGHEST) then break end
                local f1Pos = quest:GetThingWithScriptName("FighterOne")
                if f1Pos and not f1Pos:IsNull() then
                    while quest:IsDistanceBetweenThingsOver(me, f1Pos, 2.1) do
                        if not me:IsPerformingScriptTask() then
                            me:MoveToPosition_NonBlocking(f1Pos:GetPos(), 0.0, ENTITY_MOVE_WALK, true, false)
                        end
                        if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                            quest:DeregisterTimer(shoutTimer)
                            quest:DeregisterTimer(reachHomeTimer)
                            me:ReleaseControl()
                            OnPredicateFail(quest, me)
                            return
                        end
                    end
                end
                if ringCentrePos and not ringCentrePos:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, ringCentrePos, false)
                end
                while not S.ChallengeAccepted and not S.HeroPaidEntryFee and S.FisticuffsActive do
                    if not me:IsAlive() or S.EverybodyAttack or not quest:NewScriptFrame() then
                        quest:DeregisterTimer(shoutTimer)
                        quest:DeregisterTimer(reachHomeTimer)
                        me:ReleaseControl()
                        OnPredicateFail(quest, me)
                        return
                    end
                end
                if not S.HeroPaidEntryFee and S.FisticuffsActive then
                    S.FightFinished = false
                    me:ReleaseControl()
                    quest:CreateThread("FisticuffsChallenge")
                    FC_Status = 2
                end
            end

        elseif FC_Status == 5 then
            me:SetFriendsWithEverythingFlag(true)
            quest:ClearThingBestEnemyTarget(me)
            local personality = S.HeroBeatTyler
                and "OPINION_PERSONALITY_PUNCHCLUB_MEMBER_WON"
                or  "OPINION_PERSONALITY_PUNCHCLUB_MEMBER_LOST"
            quest:EntitySetPersonalityOverrideByString(me, personality)
            quest:EntitySetStategroupEnabled(me, "SG_MINION_WANDER", true)
            me:ReleaseControl()
            FC_Status = 1
        end

        if not S.FisticuffsActive and not S.HeroInFisticuffsClub and FC_Status ~= 1 then
            FC_Status = 1
            myHome = quest:GetRandomThingWithScriptName("FighterAppearsHere")
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(shoutTimer)
    quest:DeregisterTimer(reachHomeTimer)
    me:ReleaseControl()
    OnPredicateFail(quest, me)
end
