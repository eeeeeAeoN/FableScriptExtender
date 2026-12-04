-- MazeJournal.lua
-- Entity script for MazeJournal in Q_EndGame
-- Ported from NScript::CQ_EndGameScript::CMazeJournal

function Init(quest, me)
    if EndGameState.SeenAbbey then
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    end
end

function Main(quest, me)
    local S = EndGameState
    local activeQuest = S.GetQuestName(quest)

    if not S.SeenAbbey then
        quest:RemoveThing(me, false, false)
        return
    end

    if not S.SeenMotherDisappear then
        quest:Pause(2.0)
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_025_MOTHER_IN_STRUGGLE_10", "", true, true)

        local marker = quest:GetThingWithScriptName("MK_HCM_HERO1")
        if marker and not marker:IsNull() then
            while true do
                local hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(marker, hero, 5.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:RunCutsceneWithSetup("CS_GATEWAY_MOTHER", { HERO = hero }, nil, false, true, false)
        end
        S.SeenMotherDisappear = true
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GATEWAY_TO_HOOK_COAST_OBJECTIVE_04", "HeroGuildComplexInside", "HeroGuildComplexInside")
    end

    while quest:NewScriptFrame(me) do
        if me:MsgIsUsedByHero() then
            quest:EntitySetAsDrawable(me, false)
            quest:GiveHeroObject("OBJECT_MAZE_JOURNAL", -1, false)

            local hero = quest:GetHero()
            while hero and not hero:IsNull() and not quest:IsObjectInThingsPossession("OBJECT_MAZE_JOURNAL", hero) do
                if not quest:NewScriptFrame(me) then return end
                hero = quest:GetHero()
            end

            quest:DisplayGameInfo("TEXT_OBJECT_BOOKS_MAZE_JOURNAL")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then return end
            end

            quest:SetQuestAsCompleted(activeQuest, true, false, false)
            local mainMap = quest:GetThingWithScriptName("MainGuildMap")
            if mainMap and not mainMap:IsNull() then
                quest:SetThingAsUsable(mainMap, true)
            end
            quest:SetHeroGuideToShowQuestCardsWhenSpokenTo(true)
            quest:DeactivateQuestLater(activeQuest, 0)
            quest:AddLogbookStoryEntry(260)
        end
    end
end
