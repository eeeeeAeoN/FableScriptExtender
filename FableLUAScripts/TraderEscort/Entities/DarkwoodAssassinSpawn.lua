-- DarkwoodAssassinSpawn.lua
-- Entity script for DarkwoodAssassinSpawn trigger markers in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CDarkwoodAssassinSpawn

local TE_ASSASSIN_SPAWN_DISTANCE = 30.0
local TE_ASSASSIN_NAME = "CREATURE_BANDIT_GRUNT_LEVEL1_A"

local ASSASSIN_SCREAM_SOUNDS = {
    "SND_MAN_06_NONSPEECH_BATTLECRY_01",
    "SND_MAN_06_NONSPEECH_BATTLECRY_02",
    "SND_MAN_06_NONSPEECH_BATTLECRY_03",
    "SND_MAN_06_NONSPEECH_BATTLECRY_04",
}

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    local offScreenTimer = quest:RegisterTimer()
    quest:SetTimer(offScreenTimer, 2)
    local screamSound = ASSASSIN_SCREAM_SOUNDS[math.random(1, #ASSASSIN_SCREAM_SOUNDS)]

    local function cleanupTimer()
        quest:DeregisterTimer(offScreenTimer)
    end

    while true do
        local hero = quest:GetHero()
        if not hero
            or not quest:IsDistanceBetweenThingsUnder(me, hero, TE_ASSASSIN_SPAWN_DISTANCE)
            or quest:IsCameraPosOnScreen(me:GetPos())
        then
            quest:SetTimer(offScreenTimer, 2)
        end

        if (quest:GetTimer(offScreenTimer) or 0) <= 0 then
            break
        end

        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            cleanupTimer()
            return
        end
    end

    local assassin = quest:CreateCreature(TE_ASSASSIN_NAME, me:GetPos(), "DarkwoodAssassin")
    if not assassin or assassin:IsNull() then
        cleanupTimer()
        return
    end

    quest:SetThingPersistent(assassin, true)
    quest:EntityAttachToScript(assassin, quest:GetActiveQuestName())

    local hero = quest:GetHero()
    if math.random(0, 4) == 0 then
        if hero then
            quest:GiveThingBestEnemyTarget(assassin, hero)
        end
    else
        local nearestTrader = quest:GetNearestWithScriptName(assassin, "DarkwoodTrader")
        if nearestTrader and not nearestTrader:IsNull() then
            quest:GiveThingBestEnemyTarget(assassin, nearestTrader)
        elseif hero then
            quest:GiveThingBestEnemyTarget(assassin, hero)
        end
    end

    local thresholds = { 18.0, 12.0, 8.0 }
    for _, dist in ipairs(thresholds) do
        hero = quest:GetHero()
        if hero and quest:IsDistanceBetweenThingsOver(assassin, hero, dist) then
            while assassin:IsAlive() and not quest:IsDistanceBetweenThingsUnder(assassin, hero, dist) do
                if not quest:NewScriptFrame(me) or not me:IsAlive() then
                    cleanupTimer()
                    return
                end
                hero = quest:GetHero()
                if not hero then break end
            end
            if assassin:IsAlive() then
                quest:PlaySoundOnThing(assassin, screamSound)
            end
        end
    end

    cleanupTimer()
    quest:RemoveThing(me, false, true)
end
