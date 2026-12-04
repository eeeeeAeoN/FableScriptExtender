-- FH_BriarRose.lua
-- Entity script for FH_BriarRose in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CFH_BriarRose (Init COMDAT-merged with CMurderTwistLeader::Init)

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
    quest:EntitySetAsKillable(me, false, true)
end

function Main(quest, me)
    local S = FireHeartState
    S.BriarRose = me
    if S.HasScytheCutscenePlayed then
        quest:RemoveThing(me, false, true)
        return
    end
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
end
