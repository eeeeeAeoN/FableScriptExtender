-- HookCoastTeleporter.lua
-- Entity script for HookCoastTeleporter in Q_EndGame
-- Ported from NScript::CQ_EndGameScript::CHookCoastTeleporter

function Init(quest, me)
    local S = EndGameState
    if S.UndeadBar < S.ENDGAME_BAR_DECREMENT_AMOUNT then
        quest:SetThingPersistent(me, true)
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    end
end

function Main(quest, me)
    local S = EndGameState
    local previouslyKilledEnoughUndead = (S.UndeadBar >= S.ENDGAME_UPPER_BAR_LIMIT)

    if S.UndeadBar < S.ENDGAME_BAR_DECREMENT_AMOUNT then
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_025_MOTHER_INSTRUCTIONS_10", "", true, true)
        quest:Pause(3.0)
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_025_MOTHER_INSTRUCTIONS_20", "", true, true)
        quest:Pause(4.0)
        S.ShowUndeadBar = true
    end

    local decrementTimer = quest:RegisterTimer()
    quest:SetTimer(decrementTimer, 1)

    while S.UndeadBar < S.ENDGAME_UPPER_BAR_LIMIT do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(decrementTimer)
            return
        end
        if quest:GetTimer(decrementTimer) == 0 then
            if S.UndeadBar >= S.ENDGAME_BAR_DECREMENT_AMOUNT then
                S.UndeadBar = S.UndeadBar - S.ENDGAME_BAR_DECREMENT_AMOUNT
            else
                S.UndeadBar = 0.0
            end
            quest:SetTimer(decrementTimer, S.ENDGAME_BAR_DECREMENT_INTERVAL)
        end
        if S.GuiCounter and S.GuiCounter > 0 then
            quest:UpdateQuestInfoBar(S.GuiCounter, S.UndeadBar, -1.0, -1.0)
        end
    end

    quest:RemoveQuestInfoElement(S.GuiCounter)
    quest:MiniMapRemoveMarker(me)

    if not previouslyKilledEnoughUndead then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:RunCutsceneWithSetup("CS_GATEWAY_OPEN", { HERO = hero }, nil, false, true, false)
        end
        quest:FadeScreenOut(0.5, 0.0)
        quest:ActivateQuestWithoutLoadingResources("Q_EndGame_Barriers")
        local teleportPos = quest:GetThingWithScriptName("MG_EndGameTeleport")
        if hero and not hero:IsNull() and teleportPos and not teleportPos:IsNull() then
            quest:EntityTeleportToThing(hero, teleportPos, false)
        end
        quest:AddLogbookStoryEntry(240)
    end

    quest:DeregisterTimer(decrementTimer)

    while quest:NewScriptFrame(me) do
    end
end
