-- MK_GHC_HERO3.lua
-- Entity script for MK_GHC_HERO3 in Q_EndGame
-- Ported from NScript::CQ_EndGameScript::CMK_GHC_HERO3 (Init COMDAT-merged with CEndGameFocalSite::Main)

function Init(quest, me)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function Main(quest, me)
    local S = EndGameState
    local activeQuest = S.GetQuestName(quest)

    quest:FadeScreenIn()
    if not S.MotherSpoken then
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_025_MOTHER_FIND_ABBEY_10", "", true, true)
        S.MotherSpoken = true
    end

    if not S.SeenAbbey then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GATEWAY_TO_HOOK_COAST_OBJECTIVE_02", "HookCoast", "HookCoast")

        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
                break
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:RunCutsceneWithSetup("CS_GATEWAY_ABBEY", { HERO = hero }, nil, false, true, false)
        end
        quest:AddLogbookStoryEntry(250)
        S.SeenAbbey = true
        quest:SetMasterGameState("SeenAbbeyMotherAtGuild", true)
        quest:MiniMapRemoveMarker(me)
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GATEWAY_TO_HOOK_COAST_OBJECTIVE_03", "HeroGuildComplexInside", "HeroGuildComplexInside")
    end
end
