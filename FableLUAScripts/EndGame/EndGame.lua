-- EndGame.lua
-- Main quest script for Q_EndGame
-- Ported from NScript::CQ_EndGameScript

local ENDGAME_UPPER_BAR_LIMIT        = 750.0
local ENDGAME_BAR_DECREMENT_AMOUNT   = 3.0
local ENDGAME_BAR_DECREMENT_INTERVAL = 1
local ENDGAME_STAGE1_FX              = 200.0
local ENDGAME_STAGE2_FX              = 400.0
local ENDGAME_STAGE3_FX              = 600.0

EndGameState = EndGameState or {}

function EndGameState.Reset()
    local S = EndGameState
    S.UndeadBar                    = 0.0
    S.GuiCounter                   = 0
    S.SeenAbbey                    = false
    S.QuestStartScreened           = false
    S.SeenMotherDisappear          = false
    S.MotherSpoken                 = false
    S.ShowUndeadBar                = false
    S.ENDGAME_UPPER_BAR_LIMIT      = ENDGAME_UPPER_BAR_LIMIT
    S.ENDGAME_BAR_DECREMENT_AMOUNT = ENDGAME_BAR_DECREMENT_AMOUNT
    S.ENDGAME_BAR_DECREMENT_INTERVAL = ENDGAME_BAR_DECREMENT_INTERVAL
end

function EndGameState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_EndGame"
end

function Init(quest)
    EndGameState.Reset()
end

function OnPersist(quest, context)
    local S = EndGameState
    S.UndeadBar          = quest:PersistTransferFloat(context, "UndeadBar", S.UndeadBar)
    S.QuestStartScreened = quest:PersistTransferBool(context, "QuestStartScreened", S.QuestStartScreened)
end

function EndGame_CheckRegionLeaving(quest)
    local S = EndGameState
    local activeQuest = S.GetQuestName(quest)

    while true do
        quest:SetCreatureGeneratorsEnabled("Darkwood5", false)

        while not quest:IsRegionLoaded("Darkwood5") do
            if not quest:NewScriptFrame() then return end
        end

        if not S.QuestStartScreened then
            quest:KickOffQuestStartScreen(activeQuest, true, false)
            S.QuestStartScreened = true
        end

        while not S.ShowUndeadBar do
            if not quest:NewScriptFrame() then return end
        end

        if S.UndeadBar < ENDGAME_UPPER_BAR_LIMIT then
            quest:DisplayQuestInfo(true)
            S.GuiCounter = quest:AddQuestInfoBar(
                ENDGAME_UPPER_BAR_LIMIT,
                0.0,
                { R = 0, G = 255, B = 0, A = 255 },
                { R = 255, G = 0, B = 0, A = 255 },
                "HUD_QUEST_ICON_UNDEAD",
                "",
                1.0
            )
        end

        while quest:IsRegionLoaded("Darkwood5") do
            if not quest:NewScriptFrame() then return end
        end

        quest:RemoveQuestInfoElement(S.GuiCounter)
        if not quest:NewScriptFrame() then return end
    end
end

function EndGame_CheckGuildEntering(quest)
    local S = EndGameState
    while not S.QuestStartScreened do
        if not quest:NewScriptFrame() then return end
    end
    while not quest:IsRegionLoaded("HeroGuildComplexInside") do
        if not quest:NewScriptFrame() then return end
    end

    local mainMap = quest:GetThingWithScriptName("MainGuildMap")
    if mainMap and not mainMap:IsNull() then
        quest:SetThingAsUsable(mainMap, false)
    end
    quest:SetHeroGuideToShowQuestCardsWhenSpokenTo(false)
end

local function EnsureGatewayFX(quest, fx, marker)
    if (not fx or fx:IsNull() or not fx:IsAlive()) and marker and not marker:IsNull() then
        return quest:CreateEffectAtPos("GATEWAY_ACTIVE_01", marker:GetPos(), marker:GetAngleXY(), false, false)
    end
    return fx
end

local function ClearFX(quest, fx)
    if fx and not fx:IsNull() and fx:IsAlive() then
        quest:RemoveThing(fx, false, true)
        return nil
    end
    return fx
end

function EndGame_DoTheCoolEffects(quest)
    local S = EndGameState
    while not S.ShowUndeadBar do
        if not quest:NewScriptFrame() then return end
    end

    local particleStage1 = nil
    local particleStage2 = nil
    local particleStage3 = nil
    local particleStage4 = nil
    local centreParticle = nil
    local lastUsedValue  = 0.0

    local p1Here     = quest:GetThingWithScriptName("Particle1")
    local p2Here     = quest:GetThingWithScriptName("Particle2")
    local p3Here     = quest:GetThingWithScriptName("Particle3")
    local p4Here     = quest:GetThingWithScriptName("Particle4")
    local centreHere = quest:GetThingWithScriptName("CentreParticle")

    while quest:NewScriptFrame() do
        if lastUsedValue ~= S.UndeadBar then
            lastUsedValue = S.UndeadBar

            if lastUsedValue >= ENDGAME_UPPER_BAR_LIMIT then
                particleStage1 = EnsureGatewayFX(quest, particleStage1, p1Here)
                particleStage2 = EnsureGatewayFX(quest, particleStage2, p2Here)
                particleStage3 = EnsureGatewayFX(quest, particleStage3, p3Here)
                particleStage4 = EnsureGatewayFX(quest, particleStage4, p4Here)
                if centreParticle and not centreParticle:IsNull() and centreParticle:IsAlive() then
                    quest:Pause(3.0)
                    centreParticle = ClearFX(quest, centreParticle)
                end
                if centreHere and not centreHere:IsNull() then
                    centreParticle = quest:CreateEffectAtPos("TELEPORTER1", centreHere:GetPos(), 0.0, false, false)
                end
                while quest:NewScriptFrame() do
                end
                return
            elseif lastUsedValue > ENDGAME_STAGE3_FX then
                particleStage1 = EnsureGatewayFX(quest, particleStage1, p1Here)
                particleStage2 = EnsureGatewayFX(quest, particleStage2, p2Here)
                particleStage3 = EnsureGatewayFX(quest, particleStage3, p3Here)
                particleStage4 = ClearFX(quest, particleStage4)
                centreParticle = ClearFX(quest, centreParticle)
                if centreHere and not centreHere:IsNull() then
                    centreParticle = quest:CreateEffectAtPos("GATEWAY_ACTIVE_TELEPORTER_03", centreHere:GetPos(), 0.0, false, false)
                end
            elseif lastUsedValue > ENDGAME_STAGE2_FX then
                particleStage1 = EnsureGatewayFX(quest, particleStage1, p1Here)
                particleStage2 = EnsureGatewayFX(quest, particleStage2, p2Here)
                particleStage3 = ClearFX(quest, particleStage3)
                particleStage4 = ClearFX(quest, particleStage4)
                centreParticle = ClearFX(quest, centreParticle)
                if centreHere and not centreHere:IsNull() then
                    centreParticle = quest:CreateEffectAtPos("GATEWAY_ACTIVE_TELEPORTER_02", centreHere:GetPos(), 0.0, false, false)
                end
            elseif lastUsedValue > ENDGAME_STAGE1_FX then
                particleStage1 = EnsureGatewayFX(quest, particleStage1, p1Here)
                particleStage2 = ClearFX(quest, particleStage2)
                particleStage3 = ClearFX(quest, particleStage3)
                particleStage4 = ClearFX(quest, particleStage4)
                centreParticle = ClearFX(quest, centreParticle)
                if centreHere and not centreHere:IsNull() then
                    centreParticle = quest:CreateEffectAtPos("GATEWAY_ACTIVE_TELEPORTER_01", centreHere:GetPos(), 0.0, false, false)
                end
            else
                particleStage1 = ClearFX(quest, particleStage1)
                particleStage2 = ClearFX(quest, particleStage2)
                particleStage3 = ClearFX(quest, particleStage3)
                particleStage4 = ClearFX(quest, particleStage4)
                centreParticle = ClearFX(quest, centreParticle)
            end
        end
    end
end

function Main(quest)
    local S = EndGameState
    local activeQuest = S.GetQuestName(quest)

    quest:AddQuestRegion(activeQuest, "Darkwood5")
    quest:AddQuestRegion(activeQuest, "HeroGuildComplexInside")
    quest:AddQuestRegion(activeQuest, "HookCoast")

    quest:AddEntityBinding("M_UndeadSpawn",       "EndGame/Entities/M_UndeadSpawn")
    quest:AddEntityBinding("GatewayUndead",       "EndGame/Entities/GatewayUndead")
    quest:AddEntityBinding("HookCoastTeleporter", "EndGame/Entities/HookCoastTeleporter")
    quest:AddEntityBinding("MK_GHC_HERO3",        "EndGame/Entities/MK_GHC_HERO3")
    quest:AddEntityBinding("MazeJournal",         "EndGame/Entities/MazeJournal")
    quest:FinalizeEntityBindings()

    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GATEWAY_TO_HOOK_COAST_OBJECTIVE_01", "Darkwood5", "BarrowFields")

    quest:CreateThread("EndGame_CheckRegionLeaving")
    quest:CreateThread("EndGame_CheckGuildEntering")
    quest:CreateThread("EndGame_DoTheCoolEffects", { region = "Darkwood5" })
end
