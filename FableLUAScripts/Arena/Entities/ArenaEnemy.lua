-- ArenaEnemy.lua
-- Entity script for ArenaEnemy in Q_Arena
-- Ported from NScript::CQ_ArenaScript::CArenaEnemy

local BIG_ICON_MAP = {
    CREATURE_EARTH_TROLL_START_STANDING = "HUD_QUEST_ICON_EARTH_TROLL",
    CREATURE_ROCK_TROLL_START_STANDING  = "HUD_QUEST_ICON_ROCK_TROLL",
    CREATURE_SCORPION_KING              = "HUD_QUEST_ICON_SCORPION_KING",
}

local myCreatureType = -1
local myRound        = -1
local myWave         = -1
local bigCreature    = false
local healthBarID    = -1
local terminatedDone = false

function Init(quest, me)
    myCreatureType = -1
    myRound        = -1
    myWave         = -1
    bigCreature    = false
    healthBarID    = -1
    terminatedDone = false
end

function OnTerminated(quest, me)
    if terminatedDone then return end
    terminatedDone = true

    local S = ArenaState
    if myCreatureType >= 0 then
        S.TotalCreatures[myCreatureType] = math.max(0, (S.TotalCreatures[myCreatureType] or 1) - 1)
    end

    if me:MsgIsKilledByHero() then
        local roundDef = S.ArenaRounds[myRound]
        local waveDef  = roundDef and roundDef.Waves[myWave]
        local cDef     = waveDef and waveDef.Creatures[myCreatureType]
        if cDef then
            S.NewCrowdPoints = S.NewCrowdPoints + cDef.DeathScore
        end
    end

    if bigCreature and healthBarID >= 0 then
        quest:RemoveQuestInfoElement(healthBarID)
        healthBarID = -1
    end
end

function Main(quest, me)
    local S = ArenaState
    if not me:IsAlive() then return end

    myRound = S.ArenaRound
    myWave  = S.ArenaRoundWave
    local defName  = me:GetDefName()
    local roundDef = S.ArenaRounds[myRound]
    local waveDef  = roundDef and roundDef.Waves[myWave]
    if waveDef then
        for i = 0, waveDef.NumWaveCreatures - 1 do
            if waveDef.Creatures[i] and waveDef.Creatures[i].CreatureType == defName then
                myCreatureType = i
                break
            end
        end
    end
    if myCreatureType < 0 then
        myCreatureType = 0
    end

    quest:EntitySetInFaction(me, "FACTION_MONSTERS")

    local bigIcon = BIG_ICON_MAP[defName]
    if bigIcon then
        healthBarID = quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, bigIcon, 1.0)
        bigCreature = true
    end

    while me:IsAlive() and not me:IsUnconscious() do
        local hero = quest:GetHero()

        if me:MsgIsHitByHeroWithFlourish() then
            if S.GlobalCrowdTimer >= 0 and quest:GetTimer(S.GlobalCrowdTimer) <= 0 and hero and not hero:IsNull() then
                local sp = quest:GetNearestWithScriptName(hero, "ArenaSpawn")
                if sp and not sp:IsNull() and sp:IsAlive() then
                    local lvl = math.max(0, math.min(3, S.NewCrowdBaseLevel))
                    quest:PlayCriteriaSoundOnThing(sp, S.CrowdLoopTags[lvl][3])
                end
                quest:SetTimer(S.GlobalCrowdTimer, 10)
            end
            S.NewCrowdPoints = S.NewCrowdPoints + 5
        elseif me:MsgIsHitByHeroWithDecapitate() then
            if S.GlobalCrowdTimer >= 0 and quest:GetTimer(S.GlobalCrowdTimer) <= 8 and hero and not hero:IsNull() then
                local sp = quest:GetNearestWithScriptName(hero, "ArenaSpawn")
                if sp and not sp:IsNull() and sp:IsAlive() then
                    local lvl = math.max(0, math.min(3, S.NewCrowdBaseLevel))
                    quest:PlayCriteriaSoundOnThing(sp, S.CrowdLoopTags[lvl][3])
                end
                quest:SetTimer(S.GlobalCrowdTimer, 10)
            end
            S.NewCrowdPoints = S.NewCrowdPoints + 7
        end

        if S.HitByHero(me) then
            S.NewCrowdPoints = S.NewCrowdPoints + 1
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end
        elseif me:MsgIsHitBy("WhisperAlly") or me:MsgIsHitByAnySpecialAbilityFrom("WhisperAlly") then
            local whisper = quest:GetThingWithScriptName("WhisperAlly")
            if whisper and not whisper:IsNull() and whisper:IsAlive() then
                quest:GiveThingBestEnemyTarget(me, whisper)
            end
        end

        if not quest:NewScriptFrame(me) then
            OnTerminated(quest, me)
            return
        end
    end

    OnTerminated(quest, me)
end
