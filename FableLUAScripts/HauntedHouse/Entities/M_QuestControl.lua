-- M_QuestControl entity script (ported from NScript::CV_HauntedHouseScript::CM_QuestControl)

local HH_UPPER_BAR_LIMIT        = 320.0
local HH_BAR_DECREMENT_AMOUNT   = 1.0
local HH_BAR_DECREMENT_INTERVAL = 1
local HH_CLEARED_HH_RENOWN      = 200

function Main(quest, me)
    local S = HauntedHouseState
    while not S.InHouse do
        if not quest:NewScriptFrame() then return end
    end

    local decrementTimer = quest:RegisterTimer()
    quest:SetTimer(decrementTimer, 1)
    quest:DisplayQuestInfo(true)

    S.GuiCounter = quest:AddQuestInfoBar(
        HH_UPPER_BAR_LIMIT,
        0.0,
        { R = 0, G = 255, B = 0, A = 255 },
        { R = 255, G = 0, B = 0, A = 255 },
        "HUD_QUEST_ICON_UNDEAD",
        "",
        1.0
    )

    while S.UndeadBar < HH_UPPER_BAR_LIMIT do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(decrementTimer)
            return
        end
        if quest:GetTimer(decrementTimer) == 0 then
            if S.UndeadBar >= HH_BAR_DECREMENT_AMOUNT then
                S.UndeadBar = S.UndeadBar - HH_BAR_DECREMENT_AMOUNT
            else
                S.UndeadBar = 0.0
            end
            quest:SetTimer(decrementTimer, HH_BAR_DECREMENT_INTERVAL)
        end
        quest:UpdateQuestInfoBar(S.GuiCounter, S.UndeadBar, -1.0, -1.0)
    end

    quest:RemoveQuestInfoElement(S.GuiCounter)

    if not S.CellarDoorOpen then
        S.CellarDoorOpen = true
        quest:PlayCutscene("CS_HAUNTED_CELLAROPENS", {}, {}, {}, true)

        local diggingSpot = quest:GetThingWithScriptName("HH_DiggingSpot")
        if diggingSpot and not diggingSpot:IsNull() then
            quest:AddItemToContainer(diggingSpot, "OBJECT_TATTOO_CARD_BACK_02")
        end
    end

    quest:GiveHeroRenownPoints(HH_CLEARED_HH_RENOWN)
    quest:SetCreatureGeneratorsEnabled("HauntedHouse", true)

    local nymphs = quest:GetAllThingsWithScriptName("M_NymphHere")
    for _, spot in ipairs(nymphs) do
        if spot and not spot:IsNull() then
            quest:CreateCreature("CREATURE_LAKE_NYMPH_01", spot:GetPos(), "")
            quest:Pause(1.0)
        end
    end

    local activeQuest = quest:GetActiveQuestName()
    quest:SetQuestAsCompleted(activeQuest, false, true, false)
    quest:DeactivateQuestLater(activeQuest, 0)
    quest:DeregisterTimer(decrementTimer)
end
