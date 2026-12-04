-- GuildTrainingDeparture.lua
-- Main quest script for GuildTrainingDeparture (Graduation / Departure from Guild)
-- Functional parity port of NScript::CQ_GuildTrainingDepartureScript (Q_GuildTrainingDeparture.c)

local QUEST_NAME = "Q_GuildTrainingDeparture"

local function IsWoodsDepartureActive(quest)
    return quest:IsQuestActive("Q_GuildTrainingWoodsDeparture")
end

function Init(quest)
    quest:Log("GuildTrainingDeparture: Init() started.")

    -- Get hero once outside loops (avoid memory leak)
    local hero = quest:GetHero()
    local startMarker = quest:GetThingWithScriptName("HeroDepartureStartMarker")
    if hero and startMarker then
        quest:EntityTeleportToThing(hero, startMarker, false)
    end

    quest:FadeScreenIn()

    -- Reset non-persistent state variables (Rule 6: only OnPersist variables should persist)
    quest:SetStateBool("Finished", false)
    quest:SetStateInt("MeleeGrade", 0)
    quest:SetStateInt("SkillGrade", 0)
    quest:SetStateInt("WillGrade", 0)

    quest:Log("GuildTrainingDeparture: Init() completed.")
end

function Main(quest)
    quest:Log("GuildTrainingDeparture: Main() started. Binding entities...")

    quest:AddEntityBinding("TheRealGuildmaster", "GuildTrainingDeparture/Entities/TheRealGuildmaster")
    quest:FinalizeEntityBindings()

    -- Wait until Q_GuildTrainingWoodsDeparture is activated
    if not IsWoodsDepartureActive(quest) then
        while not IsWoodsDepartureActive(quest) do
            if not quest:NewScriptFrame() then
                return
            end
        end
    end

    -- Wait until Q_GuildTrainingWoodsDeparture is completed / no longer active
    if IsWoodsDepartureActive(quest) then
        while IsWoodsDepartureActive(quest) do
            if not quest:NewScriptFrame() then
                return
            end
        end
    end

    -- Deactivate this quest once Woods Departure has finished
    local activeQuestName = quest:GetActiveQuestName()
    quest:DeactivateQuestLater(activeQuestName, 0)

    quest:Log("GuildTrainingDeparture: Main() completed.")
end
