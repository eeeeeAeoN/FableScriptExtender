-- PermanentBarrier.lua
-- Entity script for PermanentBarrier in Q_EndGameFocalSites
-- Ported from NScript::CQ_EndGameFocalSitesScript::CPermanentBarrier

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    if not me:IsAlive() then return end
    quest:EntitySetAsDrawable(me, false)
    if not quest:NewScriptFrame(me) then return end

    quest:CreateEffectAtPos("HK_MAGIC_BARRIER", me:GetPos(), 0.0, false, false)

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
