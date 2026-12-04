-- HeroSoulsGuildmaster.lua
-- Main quest script for Q_HeroSoulsGuildmaster
-- Ported from NScript::CQ_HeroSoulsGuildmasterScript

local HS_GM_SHORT_DISTANCE = 20.0
local HS_GM_LONG_DISTANCE  = 32.0
local HS_GM_GUARD_DISTANCE = 22.0
local HS_GOOD_SOUL_TAKEN   = -0.09

HeroSoulsGuildmasterState = HeroSoulsGuildmasterState or {}

function HeroSoulsGuildmasterState.Reset()
    local S = HeroSoulsGuildmasterState
    S.PlayedBriarCS           = false
    S.PlayedGuildMasterCS     = false
    S.PlayedGuildCS           = false
    S.OutsideWoodGuardsAttack = false
    S.GiveWarningCutscene     = true
    S.GuardInWoodsCount       = 0
    S.DistanceReached         = 0
    S.HS_GM_SHORT_DISTANCE    = HS_GM_SHORT_DISTANCE
    S.HS_GM_LONG_DISTANCE     = HS_GM_LONG_DISTANCE
    S.HS_GM_GUARD_DISTANCE    = HS_GM_GUARD_DISTANCE
end

function HeroSoulsGuildmasterState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_HeroSoulsGuildmaster"
end

function HeroSoulsGuildmasterState.PlayCutscene(quest, cutsceneDef)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero }, nil, false, true, true)
end

function Init(quest)
    HeroSoulsGuildmasterState.Reset()
    local activeQuest = HeroSoulsGuildmasterState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "GuildWoods")
end

function OnPersist(quest, context)
    local S = HeroSoulsGuildmasterState
    S.PlayedGuildMasterCS = quest:PersistTransferBool(context, "PlayedGuildMasterCS", S.PlayedGuildMasterCS)
    S.PlayedBriarCS       = quest:PersistTransferBool(context, "PlayedBriarCS",       S.PlayedBriarCS)
    S.PlayedGuildCS       = quest:PersistTransferBool(context, "PlayedGuildCS",       S.PlayedGuildCS)
    S.GiveWarningCutscene = quest:PersistTransferBool(context, "GiveWarningCutscene", S.GiveWarningCutscene)
end

function Main(quest)
    local S = HeroSoulsGuildmasterState
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("Guildmaster_HS",        "HeroSoulsGuildmaster/Entities/Guildmaster_HS")
    quest:AddEntityBinding("GuardOutsideWoods",     "HeroSoulsGuildmaster/Entities/GuardOutsideWoods")
    quest:AddEntityBinding("MuteGuardOutsideWoods", "HeroSoulsGuildmaster/Entities/MuteGuardOutsideWoods")
    quest:AddEntityBinding("GuardInWoods",          "HeroSoulsGuildmaster/Entities/GuardInWoods")
    quest:AddEntityBinding("WaitingGuardInWoods",   "HeroSoulsGuildmaster/Entities/WaitingGuardInWoods")
    quest:AddEntityBinding("HSG_DistanceChecker",   "HeroSoulsGuildmaster/Entities/HSG_DistanceChecker")
    quest:AddEntityBinding("SoulInfoAcolyte",       "HeroSoulsGuildmaster/Entities/SoulInfoAcolyte")
    quest:FinalizeEntityBindings()

    if not quest:GetMasterGameState("KilledBriar") then
        quest:AutoSaveQuestStart()
    end

    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_11", "HeroGuildComplexInside", "HeroGuildComplexInside")

    if not S.PlayedGuildCS then
        while not quest:IsRegionLoaded("HeroGuildComplexInside") do
            if not quest:NewScriptFrame() then return end
        end
        HeroSoulsGuildmasterState.PlayCutscene(quest, "CS_HEROSOULS_SOUL3_GUILD_ARRIVAL")
        S.PlayedGuildCS = true
        quest:Pause(0.5)
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_B04_JACK_GUILD_TAUNT_10", "", true, true)
    end

    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_12", "GraveyardCircle", "Graveyard")
    quest:ActivateQuest("Q_HeroSoulsNostro")

    local delayTimer = quest:RegisterTimer()
    quest:SetTimer(delayTimer, 200)
    local saidTaunt20 = false

    while not quest:IsRegionLoaded("GuildWoods") do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(delayTimer)
            return
        end
        if not saidTaunt20
           and (not quest:IsRegionLoaded("HeroGuildComplexInside") or quest:GetTimer(delayTimer) == 0) then
            quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_B04_JACK_GUILD_TAUNT_20", "", true, true)
            saidTaunt20 = true
        end
    end

    if not S.PlayedGuildMasterCS then
        HeroSoulsGuildmasterState.PlayCutscene(quest, "CS_HEROSOULS_SOUL3_GM_START")
        S.PlayedGuildMasterCS = true
    end

    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HERO_SOULS_GUILDMASTER", activeQuest, true)
    quest:KickOffQuestStartScreen(activeQuest, true, false)
    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_14", "GuildWoods", "HeroGuildComplexInside")
    quest:FadeScreenIn()

    local saidJackTaunt = false
    while true do
        local g1 = quest:GetAllThingsWithScriptName("GuardInWoods") or {}
        local g2 = quest:GetAllThingsWithScriptName("WaitingGuardInWoods") or {}
        local aliveGuards = 0
        for _, g in ipairs(g1) do
            if g and not g:IsNull() and g:IsAlive() then aliveGuards = aliveGuards + 1 end
        end
        for _, g in ipairs(g2) do
            if g and not g:IsNull() and g:IsAlive() then aliveGuards = aliveGuards + 1 end
        end
        S.GuardInWoodsCount = aliveGuards
        if aliveGuards == 0 then
            break
        end
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(delayTimer)
            return
        end
        if not saidJackTaunt and S.GuardInWoodsCount == 3 then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local cid = quest:AddNewConversation(hero, false, false)
                quest:AddLineToConversation(cid, "TEXT_QST_B04_JACK_MSG_GUILDMASTER_TAUNT", hero, hero, false)
                while quest:IsConversationActive(cid) do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(delayTimer)
                        return
                    end
                end
            end
            saidJackTaunt = true
        end
    end

    local gm = quest:GetThingWithScriptName("Guildmaster_HS")
    local gmKilled = false
    local hero = quest:GetHero()
    if hero and not hero:IsNull() and quest:StartCutscene({ HERO = hero }, { GMKILLED = false }, true) then
        quest:RunCutscene("CS_HEROSOULS_SOUL3_GM_CHOICE", true, false)
        gmKilled = quest:GetCutsceneFlag("GMKILLED")
        quest:EndCutscene()
    end

    if gmKilled then
        quest:SetMasterGameState("KilledGM", true)
        quest:AddLogbookStoryEntryString("TEXT_QST_LOG_STORY_PLATINUM_375")
        quest:SetQuestAsCompleted(activeQuest, true, true, true)
        if gm and not gm:IsNull() and gm:IsAlive() then
            quest:SetThingAsKilled(gm, true)
        end
        quest:GiveHeroMorality(HS_GOOD_SOUL_TAKEN)
        if gm and not gm:IsNull() and gm:IsAlive() then
            quest:RemoveThing(gm, false, true)
        end
        quest:FadeScreenIn()
    else
        quest:SetQuestAsFailed(activeQuest, false, "", true)
        hero = quest:GetHero()
        local graveyardHsp = quest:GetThingWithScriptName("GraveYardHSP")
        if hero and not hero:IsNull() and graveyardHsp and not graveyardHsp:IsNull() then
            quest:EntityTeleportToThing(hero, graveyardHsp, false)
        end
        quest:RemoveQuestCardFromHero(activeQuest)
        quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_12A", "GraveyardCircle", "Graveyard")

        while not quest:IsRegionLoaded("Graveyard") do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(delayTimer)
                return
            end
        end
        quest:DeactivateQuestLater(activeQuest, 0)
        quest:FadeScreenIn()
    end

    quest:DeregisterTimer(delayTimer)
end
