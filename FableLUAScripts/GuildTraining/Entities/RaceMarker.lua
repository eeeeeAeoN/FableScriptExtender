-- RaceMarker.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CRaceMarker)

function Init(quest, me)
end

function Main(quest, me)
    local hero = quest:GetHero()

    while not quest:IsActiveThreadTerminating() do
        if quest:IsDistanceBetweenThingsUnder(hero, me, 3.0) then
            if quest:IsActiveThreadTerminating() then return end
            quest:SetStateBool("ReachedPlatform", true)
            quest:MiniMapRemoveMarker(me)
        end
        if not quest:NewScriptFrame(me) then return end
    end
end
