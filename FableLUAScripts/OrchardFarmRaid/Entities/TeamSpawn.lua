-- TeamSpawn.lua
-- Entity script for GuardTeamSpawn and BanditTeamSpawn
-- Port of NScript::CQ_OrchardFarmRaidScript::CTeamSpawn

local QUEST_NAME = "Q_OrchardFarmRaid"

-- Constants from main.def / CScriptDef
local GUARD_REINFORCEMENTS_YOUR_TEAM  = 90
local GUARD_REINFORCEMENTS_ENEMY_TEAM = 75
local BANDIT_REINFORCEMENT_DELAY      = 10
local FR_TEAM_KILLED                  = 3

local TeamID            = 0
local TeamMemberName    = "GuardTeamMember"
local TeamMemberDefName = "CREATURE_ORCHARD_FARM_GUARD"
local TeamMemberLimit   = 3
local TeamRespawnTime   = GUARD_REINFORCEMENTS_ENEMY_TEAM
local BanditsLeftID     = 0
local HasBanditsLeftUI  = false
local OtherSpawnPoint   = nil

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

function Init(quest, me)
    OtherSpawnPoint = quest:GetRandomThingWithScriptName("EitherTeamSpawn")

    if me:GetName() == "BanditTeamSpawn" then
        TeamID = 1
        TeamMemberName = "BanditTeamMember"
        TeamMemberDefName = "CREATURE_BANDIT_GRUNT"
    else
        TeamID = 0
        TeamMemberName = "GuardTeamMember"
        TeamMemberDefName = "CREATURE_ORCHARD_FARM_GUARD"
    end

    local heroTeam = quest:GetStateInt("HeroTeam") or 0
    if TeamID == heroTeam then
        TeamMemberLimit = 2
        TeamRespawnTime = GUARD_REINFORCEMENTS_YOUR_TEAM
    else
        TeamMemberLimit = 3
        TeamRespawnTime = GUARD_REINFORCEMENTS_ENEMY_TEAM
    end

    BanditsLeftID = 0
    HasBanditsLeftUI = false
end

function Main(quest, me)
    while not quest:GetStateBool("DoneIntroduction") do
        if not quest:NewScriptFrame(me) then return end
    end

    local heroTeam = quest:GetStateInt("HeroTeam") or 0
    local memberKey = "Team" .. TeamID .. "_MemberCount"

    local reinTimerID = quest:RegisterTimer()
    quest:SetTimer(reinTimerID, TeamRespawnTime)

    if TeamID == 1 and heroTeam == 1 then
        quest:DisplayQuestInfo(true)
        BanditsLeftID = quest:AddQuestInfoCounterList("HUD_QUEST_ICON_BANDIT", 3 * TeamMemberLimit, 1.0)
        HasBanditsLeftUI = true
        quest:UpdateQuestInfoCounterList(BanditsLeftID, 3 * TeamMemberLimit, -1)
    end

    while not quest:GetStateBool("WhisperSpawned") do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(reinTimerID)
            return
        end

        if TeamID ~= 0 then
            -- Bandit team wave spawning
            local memberCount = quest:GetStateInt(memberKey) or 0
            local waves = quest:GetStateInt("BanditWavesSpawned") or 0

            if TeamID == heroTeam and HasBanditsLeftUI then
                quest:UpdateQuestInfoCounterList(BanditsLeftID, memberCount + TeamMemberLimit * (2 - waves), -1)
            end

            if memberCount == 0 then
                if not quest:Pause(BANDIT_REINFORCEMENT_DELAY) then
                    quest:DeregisterTimer(reinTimerID)
                    return
                end

                waves = (quest:GetStateInt("BanditWavesSpawned") or 0) + 1
                quest:SetStateInt("BanditWavesSpawned", waves)

                if TeamID ~= heroTeam then
                    local hero = quest:GetHero()
                    local guard = quest:GetNearestWithScriptName(hero, "GuardTeamMember")
                    if guard and not guard:IsNull() and guard:IsAlive() and quest:IsDistanceBetweenThingsUnder(guard, hero, 15.0) then
                        MakeTeamMemberComment(quest, "NEXT_WAVE", guard)
                    end
                end

                if waves == 3 then
                    if TeamID == heroTeam then
                        quest:SetStateInt("MissionFailed", FR_TEAM_KILLED)
                    end
                    quest:DeregisterTimer(reinTimerID)
                    return
                end

                local curCount = quest:GetStateInt(memberKey) or 0
                local toSpawn = TeamMemberLimit - curCount
                for i = 0, toSpawn - 1 do
                    local defName = TeamMemberDefName
                    if i == 1 and heroTeam == 0 then
                        defName = "CREATURE_BANDIT_ARCHER_LEVEL1"
                    end
                    local member = quest:CreateCreature(defName, me:GetPos(), TeamMemberName)
                    if member and not member:IsNull() then
                        quest:EntityAttachToScript(member, QUEST_NAME)
                    end
                    if not quest:Pause(2.0) then
                        quest:DeregisterTimer(reinTimerID)
                        return
                    end
                end
            end
        else
            -- Guard team timed reinforcements
            local memberCount = quest:GetStateInt(memberKey) or 0
            if (quest:GetTimer(reinTimerID) or 0) <= 0 and memberCount < TeamMemberLimit then
                quest:SetTimer(reinTimerID, TeamRespawnTime)
                local membersAlive = memberCount
                local hero = quest:GetHero()
                local spawnAway = (not quest:IsDistanceBetweenThingsOver(hero, me, 15.0)) or quest:IsCameraPosOnScreen(me:GetPos())

                for _ = 1, (TeamMemberLimit - membersAlive) do
                    local spawnThing = (spawnAway and OtherSpawnPoint and not OtherSpawnPoint:IsNull()) and OtherSpawnPoint or me
                    local member = quest:CreateCreature(TeamMemberDefName, spawnThing:GetPos(), TeamMemberName)
                    if member and not member:IsNull() then
                        quest:EntityAttachToScript(member, QUEST_NAME)
                    end
                    if not quest:Pause(2.0) then
                        quest:DeregisterTimer(reinTimerID)
                        return
                    end
                    if spawnAway then
                        OtherSpawnPoint = quest:GetRandomThingWithScriptName("EitherTeamSpawn")
                    end
                end
            end
        end
    end

    if HasBanditsLeftUI then
        quest:RemoveQuestInfoElement(BanditsLeftID)
    end
    quest:DeregisterTimer(reinTimerID)
end
