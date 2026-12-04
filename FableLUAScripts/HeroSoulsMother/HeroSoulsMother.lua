-- HeroSoulsMother.lua
-- Main quest script for Q_HeroSoulsMother
-- Ported from NScript::CQ_HeroSoulsMotherScript

local HS_SCREAMER_COUNT                     = 10.0
local HS_SCREAMERS_AT_ONCE                  = 10
local HS_SCREAMER_INC                       = 0.3
local HS_SECONDS_BEFORE_SUPER_DAMAGE        = 3
local HS_SUPER_SCREAMER_DAMAGE_PER_SECOND   = -7.5
local HS_SECONDS_BEFORE_NEW_SUPER_SCREAMER  = 6

HeroSoulsMotherState = HeroSoulsMotherState or {}

function HeroSoulsMotherState.Reset()
    local S = HeroSoulsMotherState
    S.PlayedMotherCS                      = false
    S.ScreamersAlive                      = 0
    S.BarToFill                           = 0.0
    S.BarID                               = 0
    S.QuestStartScreened                  = false
    S.GotSuperScreamer                    = false
    S.NewSuperScreamerTimer               = nil
    S.HS_SCREAMER_INC                     = HS_SCREAMER_INC
    S.HS_SECONDS_BEFORE_SUPER_DAMAGE      = HS_SECONDS_BEFORE_SUPER_DAMAGE
    S.HS_SUPER_SCREAMER_DAMAGE_PER_SECOND = HS_SUPER_SCREAMER_DAMAGE_PER_SECOND
    S.HS_SECONDS_BEFORE_NEW_SUPER_SCREAMER = HS_SECONDS_BEFORE_NEW_SUPER_SCREAMER
end

function HeroSoulsMotherState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HeroSoulsMother"
end

local function PlayCutscene(quest, cutsceneDef)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero }, nil, false, true, true)
end

function Init(quest)
    HeroSoulsMotherState.Reset()
    local activeQuest = HeroSoulsMotherState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "OakvaleMemorialGarden")
end

function OnPersist(quest, context)
    local S = HeroSoulsMotherState
    S.PlayedMotherCS = quest:PersistTransferBool(context, "PlayedMotherCS", S.PlayedMotherCS)
end

function HSM_CreateScreamers(quest)
    local S = HeroSoulsMotherState
    if S.NewSuperScreamerTimer then
        quest:SetTimer(S.NewSuperScreamerTimer, HS_SECONDS_BEFORE_NEW_SUPER_SCREAMER)
    end

    local graves = quest:GetAllThingsWithScriptName("ScreamerHere") or {}
    S.BarID = quest:AddQuestInfoBar(
        HS_SCREAMER_COUNT,
        0.0,
        { R = 0, G = 255, B = 0, A = 255 },
        { R = 255, G = 0, B = 0, A = 255 },
        "HUD_QUEST_ICON_UNDEAD",
        "",
        1.0
    )
    quest:DisplayQuestInfo(true)
    quest:UpdateQuestInfoBar(S.BarID, S.BarToFill, -1.0, -1.0)

    while S.BarToFill < HS_SCREAMER_COUNT do
        if not quest:NewScriptFrame() then return end

        if S.ScreamersAlive < HS_SCREAMERS_AT_ONCE and #graves > 0 then
            local g = graves[math.random(1, #graves)]
            if g and not g:IsNull() then
                quest:CreateCreature("CREATURE_NW_SCREAMER_01", g:GetPos(), "HS_Screamer", true)
            end
        end

        quest:UpdateQuestInfoBar(S.BarID, S.BarToFill, -1.0, -1.0)
    end

    quest:RemoveQuestInfoElement(S.BarID)
    quest:SetMasterGameState("CollectedSoulFromMother", true)
end

function Main(quest)
    local S = HeroSoulsMotherState
    local activeQuest = S.GetQuestName(quest)

    S.NewSuperScreamerTimer = quest:RegisterTimer()
    quest:SetTimer(S.NewSuperScreamerTimer, 0)

    quest:AddEntityBinding("SummonerToKill", "HeroSoulsMother/Entities/SummonerToKill")
    quest:AddEntityBinding("HS_Screamer",    "HeroSoulsMother/Entities/HS_Screamer")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("OakBay") and not quest:IsRegionLoaded("OakvaleMemorialGarden") do
        if not quest:NewScriptFrame() then return end
    end

    if quest:IsRegionLoaded("OakBay") then
        local hero = quest:GetHero()
        local cid = hero and not hero:IsNull() and quest:AddNewConversation(hero, true, false) or 0
        if hero and not hero:IsNull() then
            quest:AddLineToConversation(cid, "TEXT_QST_B04_JACK_MSG_PRE_MOTHER_10", hero, hero, false)
        end

        local marker = quest:GetThingWithScriptName("MotherJackChatMarker")
        if marker and not marker:IsNull() then
            while true do
                hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(marker, hero, 50.0) then
                    break
                end
                if not quest:NewScriptFrame() then return end
            end
        end

        hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if not quest:IsConversationActive(cid) then
                cid = quest:AddNewConversation(hero, true, false)
            end
            quest:AddLineToConversation(cid, "TEXT_QST_B04_JACK_MSG_PRE_MOTHER_20", hero, hero, false)
        end
    end

    while not quest:IsRegionLoaded("OakvaleMemorialGarden") do
        if not quest:NewScriptFrame() then return end
    end

    if not S.PlayedMotherCS then
        PlayCutscene(quest, "CS_HEROSOULS_SOUL2_MOTHER_START")
        S.PlayedMotherCS = true
    end

    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HERO_SOULS_MOTHER", activeQuest, true)
    quest:KickOffQuestStartScreen(activeQuest, true, false)
    S.QuestStartScreened = true
    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_09", "OakvaleMemorialGarden", "OakBay")
    quest:CreateThread("HSM_CreateScreamers")
    quest:FadeScreenIn()

    while not quest:GetMasterGameState("CollectedSoulFromMother") do
        if not quest:NewScriptFrame() then return end
    end

    quest:Pause(1.8)

    if not quest:GetMasterGameState("KilledBriar") then
        PlayCutscene(quest, "CS_HEROSOULS_SOUL2_MOTHER_SUCCESS")
        quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_360")
        quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_10", "NorthernWastes3", "NorthernWastes3")
        quest:SetQuestAsCompleted(activeQuest, true, true, true)
        quest:FadeScreenIn()
    end

    if S.NewSuperScreamerTimer then
        quest:DeregisterTimer(S.NewSuperScreamerTimer)
        S.NewSuperScreamerTimer = nil
    end
end
