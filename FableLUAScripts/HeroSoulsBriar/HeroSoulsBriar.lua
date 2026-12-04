-- HeroSoulsBriar.lua
-- Main quest script for Q_HeroSoulsBriar
-- Ported from NScript::CQ_HeroSoulsBriarScript

local HS_GOOD_SOUL_TAKEN = -0.09

HeroSoulsBriarState = HeroSoulsBriarState or {}

function HeroSoulsBriarState.Reset()
    local S = HeroSoulsBriarState
    S.PlayedBriarCS           = false
    S.BriarRose               = nil
    S.KickOffQuestStartScreen = false
    S.ImposterTauntTime       = 0
    S.ImposterHereTime        = 0
    S.ImposterTauntTimer      = nil
    S.ImposterHereTimer       = nil
end

function HeroSoulsBriarState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HeroSoulsBriar"
end

function HeroSoulsBriarState.PlayCutscene(quest, cutsceneDef, args)
    local S = HeroSoulsBriarState
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local actors = { HERO = hero }
    if S.BriarRose and not S.BriarRose:IsNull() and S.BriarRose:IsAlive() then
        actors.ROSE = S.BriarRose
    end
    quest:RunCutsceneWithSetup(cutsceneDef, actors, nil, false, true, true, args)
end

local function SpeakJackLine(quest, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(hero, false, false)
    quest:AddLineToConversation(cid, tag, hero, hero, false)
end

function Init(quest)
    HeroSoulsBriarState.Reset()
    local activeQuest = HeroSoulsBriarState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "NorthernWastes3")
end

function OnPersist(quest, context)
    local S = HeroSoulsBriarState
    S.PlayedBriarCS = quest:PersistTransferBool(context, "PlayedBriarCS", S.PlayedBriarCS)
end

function Main(quest)
    local S = HeroSoulsBriarState
    local activeQuest = S.GetQuestName(quest)

    S.ImposterTauntTimer = quest:RegisterTimer()
    quest:SetTimer(S.ImposterTauntTimer, 0)
    S.ImposterHereTimer = quest:RegisterTimer()
    quest:SetTimer(S.ImposterHereTimer, 0)

    quest:AddEntityBinding("BriarRose",           "HeroSoulsBriar/Entities/BriarRose")
    quest:AddEntityBinding("BRIAR_ROSE_IMPOSTER", "HeroSoulsBriar/Entities/BRIAR_ROSE_IMPOSTER")
    quest:AddEntityBinding("HSB_MagicBarrier",    "HeroSoulsBriar/Entities/HSB_MagicBarrier")
    quest:FinalizeEntityBindings()

    if not S.PlayedBriarCS then
        while not S.PlayedBriarCS do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_07", "OakvaleMemorialGarden", "OakBay")
        quest:ActivateQuest("Q_HeroSoulsMother")
        quest:AutoSaveQuestStart()
        quest:FadeScreenIn()
    end

    while quest:IsRegionLoaded("NorthernWastes3") and not S.KickOffQuestStartScreen do
        if not quest:NewScriptFrame() then return end
    end

    if not S.KickOffQuestStartScreen then
        quest:Pause(1.0)
        SpeakJackLine(quest, "TEXT_QST_B04_JACK_MSG_SECOND_SOUL")
        quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_07", "OakvaleMemorialGarden", "OakBay")
    end

    while not S.KickOffQuestStartScreen do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetTeleportingAsActive(false)
    local briarBoss = quest:GetThingWithScriptName("BriarRose")

    while briarBoss and not briarBoss:IsNull() and briarBoss:IsAlive()
          and quest:EntityGetBossPhase(briarBoss) ~= 1
          and quest:GetHealth(briarBoss) >= 50.0 do
        if not quest:NewScriptFrame() then return end
    end

    quest:Pause(4.0)
    SpeakJackLine(quest, "TEXT_QST_B04_JACK_MSG_BRIAR_TAUNT_10")

    while briarBoss and not briarBoss:IsNull() and briarBoss:IsAlive()
          and quest:EntityGetBossPhase(briarBoss) ~= 2
          and quest:GetHealth(briarBoss) >= 50.0 do
        if not quest:NewScriptFrame() then return end
    end

    SpeakJackLine(quest, "TEXT_QST_B04_JACK_MSG_BRIAR_TAUNT_20")

    while not quest:GetMasterGameState("KilledBriar") do
        if briarBoss and not briarBoss:IsNull() and (briarBoss:IsDead() or not briarBoss:IsAlive()) then
            quest:SetMasterGameState("KilledBriar", true)
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    quest:SetTeleportingAsActive(true)
    HeroSoulsBriarState.PlayCutscene(quest, "CS_HEROSOULS_SOUL3_INTRO_JACK")
    quest:DeactivateQuest("Q_HeroSoulsBriarMagicBarrier", 0)
    quest:SetMasterGameState("DeliveredSoul", (quest:GetMasterGameState("DeliveredSoul") or 0) + 1)
    quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_365")
    quest:GiveHeroMorality(HS_GOOD_SOUL_TAKEN)
    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_11", "HeroGuildComplexInside", "HeroGuildComplexInside")
    quest:SetQuestAsCompleted(activeQuest, true, true, true)
    quest:FadeScreenIn()

    if S.ImposterTauntTimer then
        quest:DeregisterTimer(S.ImposterTauntTimer)
        S.ImposterTauntTimer = nil
    end
    if S.ImposterHereTimer then
        quest:DeregisterTimer(S.ImposterHereTimer)
        S.ImposterHereTimer = nil
    end
end
