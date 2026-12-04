-- CrateTeamMember.lua
-- Entity script for GuardTeamMember and BanditTeamMember
-- Port of NScript::CQ_OrchardFarmRaidScript::CCrateTeamMember

local ENTITY_MOVE_RUN = 1

local TeamID          = 0
local EnemyTeamID     = 1
local MemberState     = 0
local CurrentAIState  = 2
local PreviousAIState = 2
local PredicateFailed = false

local function SetMemberState(quest, newState)
    local oldKey = "Team" .. TeamID .. "_State_" .. MemberState
    local newKey = "Team" .. TeamID .. "_State_" .. newState
    quest:SetStateInt(oldKey, (quest:GetStateInt(oldKey) or 0) - 1)
    MemberState = newState
    quest:SetStateInt(newKey, (quest:GetStateInt(newKey) or 0) + 1)
end

local function MakeTeamMemberComment(quest, commentToMake, speaker)
    if not speaker or speaker:IsNull() then
        return false
    end

    local commentTimerID = quest:GetStateInt("CommentTimerID") or -1
    if commentTimerID < 0 or (quest:GetTimer(commentTimerID) or 0) > 0 then
        return false
    end

    local hero = quest:GetHero()
    if not hero then
        return false
    end

    local convID = quest:AddNewConversation(speaker, false, false)
    quest:AddPersonToConversation(convID, hero)
    local lineKey = (quest:GetStateString("TextSystemScriptCode") or "") .. speaker:GetDataString() .. "_" .. commentToMake
    quest:AddLineToConversation(convID, lineKey, speaker, hero, false)
    quest:SetTimer(commentTimerID, 5)
    return true
end

local function GetCarrier(quest, teamID)
    local uid = quest:GetStateString("Team" .. teamID .. "_CarrierUID") or ""
    if uid == "" then
        return nil
    end
    return quest:GetThingWithUID(uid)
end

local function IsCarrierDead(quest, teamID)
    local carrier = GetCarrier(quest, teamID)
    return not carrier or carrier:IsNull() or carrier:IsDead()
end

local function IsCarrierAlive(quest, teamID)
    local carrier = GetCarrier(quest, teamID)
    return carrier and not carrier:IsNull() and carrier:IsAlive()
end

local function IsThingCarryingCrate(quest, thing)
    if not thing or thing:IsNull() then
        return false
    end
    local thingName = thing:GetName()
    local crates = quest:GetAllThingsWithScriptName("Artefact")
    for _, crate in ipairs(crates) do
        if crate and not crate:IsNull() and crate:IsAlive() and crate:IsBeingCarriedBy(thingName) then
            return true
        end
    end
    return false
end

local function GetNearestCrateToMe(me, quest)
    local minDist = 10000000.0
    local bestCrate = nil
    local crates = quest:GetAllThingsWithScriptName("Artefact")
    for _, crate in ipairs(crates) do
        if crate and not crate:IsNull() and crate:IsAlive() then
            local dist = quest:GetDistanceBetweenThings(me, crate)
            if dist < minDist then
                minDist = dist
                bestCrate = crate
            end
        end
    end
    return bestCrate
end

local function GoOnPatrol(me, quest, heroTeam)
    if MemberState ~= 0 then
        return
    end

    local hero = quest:GetHero()
    if hero then
        if TeamID == heroTeam then
            quest:EntityFollowThing(me, hero, 3.0, true)
        else
            quest:EntityFollowThing(me, hero, 1.0, true)
            quest:EntitySetAsMirroringHeroEnemyRelationsWhileFollowing(me, false)
        end
    end

    SetMemberState(quest, 1)
end

function OnPredicateFail(quest, me)
    if PredicateFailed then
        return
    end
    PredicateFailed = true

    local memberKey = "Team" .. TeamID .. "_MemberCount"
    local stateKey = "Team" .. TeamID .. "_State_" .. MemberState
    quest:SetStateInt(memberKey, (quest:GetStateInt(memberKey) or 0) - 1)
    quest:SetStateInt(stateKey, (quest:GetStateInt(stateKey) or 0) - 1)

    if me:MsgIsKilledBy("") or me:IsDead() then
        if TeamID == 1 then
            quest:SetMasterGameState("OrchardFarmBanditKilled", true)
        else
            quest:SetMasterGameState("OrchardFarmGuardKilled", true)
        end
    end
end

function Init(quest, me)
    if me:GetName() == "BanditTeamMember" then
        TeamID = 1
        EnemyTeamID = 0
    else
        TeamID = 0
        EnemyTeamID = 1
    end

    local heroTeam = quest:GetStateInt("HeroTeam") or 0
    local hero = quest:GetHero()

    if TeamID == 1 then
        if heroTeam == 1 then
            quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
            end
        else
            quest:EntitySetInFaction(me, "FACTION_BANDITS")
            quest:MiniMapAddMarker(me, "HUD_ORB_RED_SMALL")
            quest:SetIsThingTurncoatable(me, false)
            quest:EntitySetAsDisplayingEmoteIcon(me, false)
        end
        me:SetDataString("BANDIT")
    else
        if TeamID == heroTeam then
            quest:EntitySetInFaction(me, "FACTION_VILLAGERS")
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
            end
        else
            quest:EntitySetInFaction(me, "FACTION_GUARDS_ENEMY")
            quest:MiniMapAddMarker(me, "HUD_ORB_RED_SMALL")
            quest:EntitySetAsDisplayingEmoteIcon(me, false)
        end
        me:SetDataString("GUARD")
    end

    local memberKey = "Team" .. TeamID .. "_MemberCount"
    quest:SetStateInt(memberKey, (quest:GetStateInt(memberKey) or 0) + 1)

    CurrentAIState  = 2
    PreviousAIState = 2
    MemberState     = 0
    PredicateFailed = false

    local state0Key = "Team" .. TeamID .. "_State_0"
    quest:SetStateInt(state0Key, (quest:GetStateInt(state0Key) or 0) + 1)
end

local function StepFrame(quest, me)
    local ok = quest:NewScriptFrame(me)
    if not ok or not me:IsAlive() then
        if not me:IsAlive() then
            OnPredicateFail(quest, me)
        end
        return false
    end
    return true
end

function Main(quest, me)
    if not StepFrame(quest, me) then return end

    while not quest:GetStateBool("DoneIntroduction") do
        if quest:GetStateBool("HeroAtWrongEntrance") then
            quest:RemoveThing(me, false, false)
            local memberKey = "Team" .. TeamID .. "_MemberCount"
            local count = quest:GetStateInt(memberKey) or 0
            if count > 0 then
                quest:SetStateInt(memberKey, count - 1)
            end
            local stateKey = "Team" .. TeamID .. "_State_" .. MemberState
            quest:SetStateInt(stateKey, (quest:GetStateInt(stateKey) or 0) - 1)
            return
        end
        if not StepFrame(quest, me) then return end
    end

    local heroTeam = quest:GetStateInt("HeroTeam") or 0
    local crateDropPos = quest:GetThingWithScriptName(TeamID == 1 and "BanditTeamCrateDrop" or "GuardTeamCrateDrop")

    if TeamID == 1 and heroTeam == 1 then
        while quest:IsInCutscene() do
            if not StepFrame(quest, me) then return end
        end
        MakeTeamMemberComment(quest, "FETCHING_03", me)
    end

    local fetching = false

    while not quest:GetStateBool("WhisperSpawned") do
        if not StepFrame(quest, me) then return end

        GoOnPatrol(me, quest, heroTeam)

        CurrentAIState = me:GetCurrentStateGroupType()
        if CurrentAIState ~= PreviousAIState then
            if CurrentAIState == 2 then
                if MemberState == 3 then
                    MakeTeamMemberComment(quest, "DEFENDING", me)
                else
                    MakeTeamMemberComment(quest, "FOLLOWING", me)
                end
            elseif CurrentAIState == 1 then
                MakeTeamMemberComment(quest, "ATTACKING", me)
            end
        end
        PreviousAIState = CurrentAIState

        if MemberState == 1 then
            local state2Count = quest:GetStateInt("Team" .. TeamID .. "_State_2") or 0
            if IsCarrierDead(quest, TeamID) and state2Count == 0 then
                local nearestCrate = GetNearestCrateToMe(me, quest)
                local canTargetCrate = false
                if nearestCrate and not nearestCrate:IsNull() and nearestCrate:IsAlive() then
                    if not nearestCrate:IsBeingCarriedBy("") then
                        canTargetCrate = true
                    end
                end

                if canTargetCrate then
                    local closeEnough = quest:IsDistanceBetweenThingsUnder(me, nearestCrate, 10.0)
                    if heroTeam == 0 and TeamID == 1 then
                        closeEnough = true
                    end

                    local dropFarEnough = crateDropPos and not crateDropPos:IsNull() and quest:IsDistanceBetweenThingsOver(nearestCrate, crateDropPos, 5.0)
                    if dropFarEnough and closeEnough then
                        if TeamID == 1 then
                            quest:EntityStopFollowing(me)
                            quest:SetCombatNearbyBreakOffRange(me, 4.0)
                            quest:SetStealStealableItems(me, true)
                            quest:SetRecoverStealableItems(me, false)
                        else
                            quest:SetCombatNearbyBreakOffRange(me, 4.0)
                            quest:SetStealStealableItems(me, false)
                            quest:SetRecoverStealableItems(me, true)
                        end
                        SetMemberState(quest, 2)
                        fetching = true
                        MakeTeamMemberComment(quest, "FETCHING", me)
                    elseif fetching then
                        fetching = false
                        quest:ResetCombatNearbyBreakOffRange(me)
                        quest:SetStealStealableItems(me, false)
                        quest:SetRecoverStealableItems(me, false)
                        SetMemberState(quest, 0)
                    end
                end
            end

            if MemberState == 1 and IsCarrierAlive(quest, TeamID) then
                local carrier = GetCarrier(quest, TeamID)
                if carrier and not carrier:IsEqualTo(me) then
                    SetMemberState(quest, 3)
                    quest:EntityStopFollowing(me)
                    if not StepFrame(quest, me) then return end
                    quest:EntityFollowThing(me, carrier, 1.0, true)
                    MakeTeamMemberComment(quest, "DEFENDING", me)
                end
            end
        end

        if MemberState == 3 then
            local carrier = GetCarrier(quest, TeamID)
            if not carrier or carrier:IsNull() or carrier:IsDead() or not IsThingCarryingCrate(quest, carrier) then
                quest:EntityStopFollowing(me)
                SetMemberState(quest, 0)
            end
        end

        if MemberState == 1 and IsCarrierAlive(quest, EnemyTeamID) then
            local enemyCarrier = GetCarrier(quest, EnemyTeamID)
            SetMemberState(quest, 4)
            quest:EntityStopFollowing(me)
            quest:EntityFollowThing(me, enemyCarrier, 1.0, true)
            MakeTeamMemberComment(quest, "FETCHING", me)
        end

        if MemberState == 4 then
            local enemyCarrier = GetCarrier(quest, EnemyTeamID)
            if not enemyCarrier or enemyCarrier:IsNull() or enemyCarrier:IsDead() or not IsThingCarryingCrate(quest, enemyCarrier) then
                SetMemberState(quest, 0)
            end
        end

        if MemberState == 2 and IsThingCarryingCrate(quest, me) then
            SetMemberState(quest, 5)
            quest:SetStateString("Team" .. TeamID .. "_CarrierUID", me:GetUniqueID())
            MakeTeamMemberComment(quest, "REQUEST_PROTECTION", me)
            quest:SetCombatNearbyBreakOffRange(me, 0.0)
        end

        if MemberState == 5 and not IsThingCarryingCrate(quest, me) then
            quest:SetStateString("Team" .. TeamID .. "_CarrierUID", "")
            SetMemberState(quest, 0)
            quest:SetCombatNearbyBreakOffRange(me, 4.0)
        end
    end

    -- Whisper has spawned: stop fighting/following and run to nearest exit marker
    quest:EntityStopFollowing(me)
    local exitMarker = quest:GetNearestWithScriptName(me, "TeamExitMarker")
    if me:AcquireControl(4) then
        while me:IsAlive() do
            if not me:IsPerformingScriptTask() and exitMarker and not exitMarker:IsNull() then
                me:MoveToPosition(exitMarker:GetPos(), 0.5, ENTITY_MOVE_RUN)
            end
            if exitMarker and not exitMarker:IsNull() and quest:IsDistanceBetweenThingsUnder(me, exitMarker, 2.0) then
                break
            end
            if not StepFrame(quest, me) then return end
        end

        quest:FadeOutAndKillEntity(me, true, 3.0, true)
        while StepFrame(quest, me) do end
    elseif not me:IsAlive() then
        OnPredicateFail(quest, me)
    end
end
