-- ArenaHeroGate.lua
-- Entity script for ArenaHeroGate in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CArenaHeroGate

function Main(quest, me)
    local S = HeroSoulsArenaState
    quest:OpenDoor(me)

    while not S.PlayedArenaCS do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:CloseDoor(me)

    while not quest:GetMasterGameState("CollectedSoulFromArena") do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:OpenDoor(me)
end
