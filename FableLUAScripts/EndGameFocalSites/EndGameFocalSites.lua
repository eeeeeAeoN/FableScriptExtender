-- EndGameFocalSites.lua
-- Main quest script for Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript

local MUSIC_SET_BOSS             = 23
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local REGION_DIALOGUE_NAMES = {
    [1] = "TEXT_QST_001_GUILDMASTER_WITCHWOOD_SITE",
    [2] = "TEXT_QST_001_GUILDMASTER_GREATWOOD_SITE",
    [3] = "TEXT_QST_001_GUILDMASTER_HOBBE_CAVE_SITE",
    [4] = "TEXT_QST_001_GUILDMASTER_GIBBET_HILL_SITE",
}

EndGameFocalSitesState = EndGameFocalSitesState or {}

function EndGameFocalSitesState.Reset()
    local S = EndGameFocalSitesState
    S.CurrentFocalSiteRegion = 1
    S.MissionFailed          = false
    S.JackLeaves             = false
    S.EndCutScenePlayed      = false
    S.QuestStartScreenShown  = false
    S.JackReached            = false
    S.TeleportPosition       = nil
end

function EndGameFocalSitesState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_EndGameFocalSites"
end

function EndGameFocalSitesState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Init(quest)
    EndGameFocalSitesState.Reset()
    quest:SetCreatureGeneratorsEnabled("", false)
end

function OnPersist(quest, context)
    local S = EndGameFocalSitesState
    S.QuestStartScreenShown = quest:PersistTransferBool(context, "QuestStartScreenShown", S.QuestStartScreenShown)
end

function EndGameFocalSites_FadeCreatureUp(quest, obj)
    if not obj or obj:IsNull() then return end
    local alpha = 0.0
    while alpha <= 1.0 do
        if not obj:IsAlive() then return end
        quest:EntitySetAlpha(obj, alpha, true)
        quest:Pause(0.05)
        alpha = alpha + 0.1
    end
end

local function ComputeSpawnPosNearHero(quest)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return nil end
    local hp = hero:GetPos()
    local angle = quest:GetGameAngleXY() + (math.random(-30, 29) / 100.0)
    return {
        x = hp.x - 15.0 * math.sin(angle),
        y = hp.y + 15.0 * math.cos(angle),
        z = hp.z,
    }
end

local function PickMinionFamily(regionIdx)
    if regionIdx == 1 then
        local r = math.random(0, 3)
        if r == 0 then return "END_BATTLE_UNDEAD_LIEUTENANT_SWORD_FAMILY"
        elseif r == 1 then return "END_BATTLE_MINION_FAMILY"
        elseif r == 2 then return "END_BATTLE_UNDEAD_SWORD_FAMILY"
        else return "END_BATTLE_UNDEAD_AXE_FAMILY"
        end
    elseif regionIdx == 2 then
        local r = math.random(0, 3)
        if r == 0 then return "END_BATTLE_SCREAMER_FAMILY"
        elseif r == 1 then return "END_BATTLE_MINION_FAMILY"
        elseif r == 2 then return "END_BATTLE_UNDEAD_LIEUTENANT_AXE_FAMILY"
        else return "END_BATTLE_UNDEAD_AXE_FAMILY"
        end
    elseif regionIdx == 3 then
        local r = math.random(0, 2)
        if r == 0 then return "END_BATTLE_SCREAMER_FAMILY"
        elseif r == 1 then return "END_BATTLE_MINION_FAMILY"
        else return "END_BATTLE_UNDEAD_LIEUTENANT_AXE_FAMILY"
        end
    else
        return "END_BATTLE_MINION_FAMILY"
    end
end

function Main(quest)
    local S = EndGameFocalSitesState
    S.Reset()
    local activeQuest = S.GetQuestName(quest)

    if not quest:IsQuestActive("V_GuildMaster") and not quest:IsQuestActive("V_GuildMaster") then
        quest:ActivateQuest("V_GuildMaster")
    end

    while not quest:IsRegionLoaded("HeroGuildComplexInside") do
        if not quest:NewScriptFrame() then return end
    end

    local hero = quest:GetHero()
    local village = (hero and not hero:IsNull()) and quest:GetNearestWithDefName(hero, "VILLAGE_GUILD_COMPLEX_INSIDE") or nil
    if village and not village:IsNull() then
        quest:EnableVillagerDefTypes(village, false, "CREATURE_GUILD_APPRENTICE_MALE")
        quest:EnableVillagerDefTypes(village, false, "CREATURE_GUILD_APPRENTICE_FEMALE")
        quest:EnableGuards(village, false)
    end

    local guildDoors = quest:GetThingWithScriptName("GuildDoors")
    if guildDoors and not guildDoors:IsNull() then
        quest:SetThingAsUsable(guildDoors, false)
    end
    quest:TransitionToTheme("ENVIRONMENT_EOW_04", 5.0)

    while not quest:IsRegionLoaded("Witchwood1") do
        if not quest:NewScriptFrame() then return end
    end

    quest:OverrideMusic(MUSIC_SET_BOSS, false, false)

    quest:AddEntityBinding("EndGameFocalSite",    "EndGameFocalSites/Entities/EndGameFocalSite")
    quest:AddEntityBinding("EndGameJackOfBlades", "EndGameFocalSites/Entities/EndGameJackOfBlades")
    quest:AddEntityBinding("EndGameScythe",       "EndGameFocalSites/Entities/EndGameScythe")
    quest:AddEntityBinding("EndGameScarletRobe",  "EndGameFocalSites/Entities/EndGameScarletRobe")
    quest:AddEntityBinding("EndGameThunder",      "EndGameFocalSites/Entities/EndGameThunder")
    quest:AddEntityBinding("PermanentBarrier",    "EndGameFocalSites/Entities/PermanentBarrier")
    quest:AddEntityBinding("BattleMinion",        "EndGameFocalSites/Entities/BattleMinion")
    quest:AddEntityBinding("BattleGuard",         "EndGameFocalSites/Entities/BattleGuard")
    quest:FinalizeEntityBindings()

    local battleGen = quest:GetThingWithScriptName("BattleGenerator")
    if battleGen and not battleGen:IsNull() then
        quest:CreatureGeneratorSetAlwaysCreateCreaturesOnTrigger(battleGen, true)
    end

    S.CurrentFocalSiteRegion = 1
    S.MissionFailed = false

    while S.CurrentFocalSiteRegion <= 4 do
        if not quest:NewScriptFrame() then return end

        if S.CurrentFocalSiteRegion == 2 then
            while not quest:IsRegionLoaded("OrchardFarm") do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ACTIVATE_FOCAL_SITES_OBJECTIVE_02", "GreatwoodLake", "Greatwood")
            quest:FadeScreenIn()
        elseif S.CurrentFocalSiteRegion == 3 then
            while not quest:IsRegionLoaded("HobbeCaveEntranceTunnel") do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetEnvironmentThemeWeightAllChannels("ENVIRONMENT_EOW_04", 0.2)
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ACTIVATE_FOCAL_SITES_OBJECTIVE_03", "HobbeCaveNymphFocal", "Greatwood")
            quest:FadeScreenIn()
        elseif S.CurrentFocalSiteRegion == 4 then
            while not quest:IsRegionLoaded("BowerstoneJail") do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetEnvironmentThemeWeightAllChannels("ENVIRONMENT_EOW_04", 1.0)
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_ACTIVATE_FOCAL_SITES_OBJECTIVE_04", "GibbetWoods", "BowerstoneSlums")
            quest:FadeScreenIn()
        end

        if S.CurrentFocalSiteRegion ~= 1 then
            local msg = REGION_DIALOGUE_NAMES[S.CurrentFocalSiteRegion]
            if msg then
                quest:HeroReceiveMessageFromGuildMaster(msg, "", true, true)
            end
        end

        S.JackLeaves        = false
        S.EndCutScenePlayed = false
        S.JackReached       = false

        while not S.EndCutScenePlayed do
            if not quest:NewScriptFrame() then return end
            quest:Pause(0.3)
            if S.EndCutScenePlayed then break end

            battleGen = quest:GetThingWithScriptName("BattleGenerator")
            if battleGen and not battleGen:IsNull() then
                local minionTest = quest:GetAllThingsWithScriptName("BattleMinion") or {}
                local guardTest  = quest:GetAllThingsWithScriptName("BattleGuard") or {}

                if #guardTest < 3 then
                    local pos = ComputeSpawnPosNearHero(quest)
                    if pos then
                        quest:EntityTeleportToPosition(battleGen, pos, 0.0, false, false)
                    end
                    if math.random(0, 1) ~= 0 then
                        quest:CreatureGeneratorSetFamily(battleGen, "END_BATTLE_GUARD_FAMILY")
                    else
                        quest:CreatureGeneratorSetFamily(battleGen, "END_BATTLE_APPRENTICE_FAMILY")
                    end
                    quest:CreatureGeneratorSetGeneratedCreatureScriptName(battleGen, "BattleGuard")
                    quest:CreatureGeneratorTrigger(battleGen)
                end

                if #minionTest < 3 then
                    local pos = ComputeSpawnPosNearHero(quest)
                    if pos then
                        quest:EntityTeleportToPosition(battleGen, pos, 0.0, false, false)
                    end
                    quest:CreatureGeneratorSetFamily(battleGen, PickMinionFamily(S.CurrentFocalSiteRegion))
                    quest:CreatureGeneratorSetGeneratedCreatureScriptName(battleGen, "BattleMinion")
                    quest:CreatureGeneratorTrigger(battleGen)
                end
            end
        end

        local jack = quest:GetThingWithScriptName("EndGameJackOfBlades")
        if jack and not jack:IsNull() and jack:IsAlive() then
            quest:RemoveThing(jack, false, true)
        end

        S.CurrentFocalSiteRegion = S.CurrentFocalSiteRegion + 1
    end

    while not quest:IsRegionLoaded("HeroGuildComplexInside") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetCreatureGeneratorsEnabled("", true)
    quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_001_GUILDMASTER_FINISHED_SITES", "", true, true)

    if S.MissionFailed then
        quest:SetQuestAsFailed(activeQuest, true, "", true)
    else
        quest:SetQuestAsCompleted(activeQuest, true, false, false)
    end

    quest:DeactivateQuestLater(activeQuest, 0)
    quest:ResetToDefaultTheme(5.0)
    quest:StopOverrideMusic(false)
    quest:SetGuardsIgnoreCrimes(false)
end
