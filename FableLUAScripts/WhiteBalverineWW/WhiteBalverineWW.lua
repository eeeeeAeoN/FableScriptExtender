-- WhiteBalverineWW quest script (ported from NScript::CQ_WhiteBalverineWWScript)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local MUSIC_SET_BOSS               = 0x17

local REGIONS = {
    "KnotholeGlade",
    "Witchwood4",
    "DemonDoor_KnotholeGlade",
}

WhiteBalverineWWState = WhiteBalverineWWState or {
    MissionFailed      = false,
    MissionSucceeded   = false,
    WhiteBalverineAlive = true,
    WhiteBalverine     = nil,
}

function WhiteBalverineWWState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_WhiteBalverineWW"
    end
    return name
end

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Init(quest)
    local S           = WhiteBalverineWWState
    local activeQuest = S.GetQuestName(quest)
    for _, reg in ipairs(REGIONS) do
        quest:AddQuestRegion(activeQuest, reg)
    end

    S.MissionFailed       = false
    S.MissionSucceeded    = false
    S.WhiteBalverineAlive = true
    S.WhiteBalverine      = nil
end

function MonitorBalverine(quest)
    local S  = WhiteBalverineWWState
    local wb = S.WhiteBalverine
    if not wb or wb:IsNull() then return end

    quest:AddQuestInfoBarHealth(wb, { R = 255, G = 255, B = 255, A = 255 }, "HUD_QUEST_ICON_WHITE_BALVERINE", 1.0)
    quest:DisplayQuestInfo(true)

    while not wb:MsgIsKilledBy("") and wb:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestCardObjective(
        "Q_WhiteBalverineKnotholeGlade",
        "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_08",
        "KnotholeGlade",
        "KnotholeGlade"
    )
    S.WhiteBalverineAlive = false
    quest:Pause(0.5)
    quest:StopOverrideMusic(false)
    quest:GiveHeroObject("OBJECT_TROPHY_BALVERINE_FM_HEAD_01", -1, false)
    quest:SetCreatureGeneratorsEnabled("Witchwood4", true)
end

function SpawnBalverines(quest)
    local S  = WhiteBalverineWWState
    local wb = S.WhiteBalverine
    if not wb or wb:IsNull() then return end

    local usedBackupSpawn   = false
    local summonCutscene    = false
    quest:ModifyThingHealth(wb, 250.0, false)

    local healthLoss = math.floor(quest:GetHealth(wb) * 0.25)
    local nextBarrier = math.floor(quest:GetHealth(wb) - healthLoss)

    for roundNumber = 1, 3 do
        while quest:GetHealth(wb) >= nextBarrier do
            if not wb:IsAlive() or not quest:NewScriptFrame() then return end
        end

        local marker = quest:GetThingWithScriptName("MK_WBW_FIRSTSPAWN")
        local hero   = quest:GetHero()
        if marker and not marker:IsNull() and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(marker, hero, 10.0) then
            marker          = quest:GetThingWithScriptName("MK_WBW_FIRSTSPAWNB")
            usedBackupSpawn = true
        end

        local spawnPos = (marker and not marker:IsNull()) and marker:GetPos() or wb:GetPos()
        for _ = 1, roundNumber do
            local newBalv = quest:CreateCreature("CREATURE_BALVERINE_01", spawnPos, "WBWW_SoldierBalverine")
            hero = quest:GetHero()
            if newBalv and not newBalv:IsNull() and hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(newBalv, hero)
            end
            quest:Pause(0.2)
        end

        quest:EntitySetAsDamageable(wb, false)
        local hasWB = Acquire(quest, wb, SCRIPT_AI_PRIORITY_HIGHEST)

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        quest:Pause(0.2)

        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetAttackThingImmediately(wb, hero, false, false)
        end
        quest:Pause(0.2)

        quest:PlaySoundOnThing(wb, "SND_LONGWOLFHOWL_01")
        wb:PlayAnimation("HOWL", false, false, false)
        while wb:IsPerformingScriptTask() do
            if not wb:IsAlive() or not quest:NewScriptFrame() then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if hasWB then wb:ReleaseControl() end
                return
            end
        end

        quest:CameraDefault()
        if not summonCutscene then
            local csBalv = quest:GetRandomThingWithScriptName("WBWW_SoldierBalverine")
            local hasCS  = (csBalv and not csBalv:IsNull()) and Acquire(quest, csBalv, SCRIPT_AI_PRIORITY_HIGHEST) or false
            local actors = {}
            if csBalv and not csBalv:IsNull() then actors.BALV = csBalv end

            local csName = usedBackupSpawn and "CS_WBW_FIRSTSPAWNB" or "CS_WBW_FIRSTSPAWN"
            quest:RunCutsceneWithSetup(csName, actors, nil, false, false, false, nil)
            quest:Pause(0.1)
            quest:CameraDefault()
            if hasCS and csBalv and not csBalv:IsNull() then csBalv:ReleaseControl() end
            summonCutscene = true
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hasWB then wb:ReleaseControl() end
        quest:EntitySetAsDamageable(wb, true)

        nextBarrier = nextBarrier - healthLoss
    end
end

function Main(quest)
    local S = WhiteBalverineWWState

    quest:AddEntityBinding("KG_Chief",              "WhiteBalverineWW/Entities/KG_Chief")
    quest:AddEntityBinding("WBWW_WhiteBalverine",   "WhiteBalverineWW/Entities/WBWW_WhiteBalverine")
    quest:AddEntityBinding("WBWW_SoldierBalverine", "WhiteBalverineWW/Entities/WBWW_SoldierBalverine")
    quest:FinalizeEntityBindings()

    quest:SetCreatureGeneratorsEnabled("Witchwood4", false)

    while not quest:IsLevelLoaded("WitchWood_7") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestCardObjective(
        "Q_WhiteBalverineKnotholeGlade",
        "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_07",
        "Witchwood4",
        "KnotholeGlade"
    )

    local wb = quest:GetThingWithScriptName("WBWW_WhiteBalverine")
    S.WhiteBalverine = wb
    if wb and not wb:IsNull() then
        quest:SetThingPersistent(wb, true)
    end

    quest:CreateThread("MonitorBalverine")
    quest:CreateThread("SpawnBalverines")

    if wb and not wb:IsNull() then
        local hasWB = Acquire(quest, wb, SCRIPT_AI_PRIORITY_HIGHEST)
        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        quest:PlayCutscene("CS_WBW_DRINK", { BALV = wb }, {}, {}, true)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if hasWB then wb:ReleaseControl() end

        hasWB = Acquire(quest, wb, SCRIPT_AI_PRIORITY_HIGHEST)
        while wb:IsAlive() do
            local hero = quest:GetHero()
            local near = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, wb, 8.0)
            local hit  = wb:MsgIsHitBy("SCRIPT_NAME_HERO")
                or (wb:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                    and not wb:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
            if near or hit then break end
            if not quest:NewScriptFrame() then
                if hasWB then wb:ReleaseControl() end
                return
            end
        end
        if hasWB then wb:ReleaseControl() end

        quest:OverrideMusic(MUSIC_SET_BOSS, false, false)
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(wb, hero)
        end
    end

    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionSucceeded then
        quest:SetMasterGameState("WhiteBalverineFinished", true)
    else
        quest:SetQuestAsFailed(activeQuest, true, "", true)
    end
    quest:DeactivateQuestLater(activeQuest, 0)
    quest:DisplayQuestInfo(false)
end
