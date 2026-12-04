-- MagicBarrierGraveyard.lua
-- Entity script for MagicBarrierGraveyard in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMagicBarrierGraveyard (Init COMDAT-merged with CEndGameBarrier::Init)

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    local angle = me:GetAngleXY()
    local pos   = me:GetPos()
    local ff1   = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_01", pos, angle, false, false)
    local ff2   = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_02", pos, angle, false, false)

    while me:IsAlive() do
        local dead1 = not ff1 or ff1:IsNull() or not ff1:IsAlive()
        local dead2 = not ff2 or ff2:IsNull() or not ff2:IsAlive()
        if dead1 and dead2 then
            pos   = me:GetPos()
            angle = me:GetAngleXY()
            ff1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01", pos, angle, false, false)
            ff2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02", pos, angle, false, false)
        end
        if not quest:NewScriptFrame(me) then return end
    end
end
