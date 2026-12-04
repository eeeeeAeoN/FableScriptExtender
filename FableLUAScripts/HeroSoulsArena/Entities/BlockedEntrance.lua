-- BlockedEntrance.lua
-- Entity script for BlockedEntrance in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CBlockedEntrance

function Main(quest, me)
    quest:EntitySetAsLocked(me, true)
    while quest:NewScriptFrame(me) do
        if me:MsgIsUsedByHero() then
            quest:DisplayGameInfo("TEXT_QST_B04_BLOCKED_ARENA_DOOR_10")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame(me) then return end
            end
        end
    end
end
