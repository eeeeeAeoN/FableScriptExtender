-- HKC_Maze.lua
-- Entity script for HKC_Maze in Q_WizardBattle
-- Ported from NScript::CQ_WizardBattleScript::CHKC_Maze (Main COMDAT-merged)

function Main(quest, me)
    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
