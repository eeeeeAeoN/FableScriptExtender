-- ATO_MagicBarrier.lua
-- Entity script for ATO_MagicBarrier in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CATO_MagicBarrier (Init COMDAT-merged)

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    local S = AwakeningTheOracleState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    local pos = me:GetPos()
    local ff1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_01", pos, 0.0, false, false)
    local ff2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_02", pos, 0.0, false, false)

    if ff1 and not ff1:IsNull() and ff1:IsAlive() and ff2 and not ff2:IsNull() and ff2:IsAlive() then
        quest:EntitySetFacingAngle(ff1, ff1:GetAngleXY() + 90.0, true)
        quest:EntitySetFacingAngle(ff2, ff2:GetAngleXY() + 90.0, true)
    end

    local secondBarrier = (S.TabletsCollected >= 3)
    while (secondBarrier and S.FinalSummonersAlive > 0)
          or ((not secondBarrier) and S.TabletsCollected < 3) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        local dead1 = not ff1 or ff1:IsNull() or not ff1:IsAlive()
        local dead2 = not ff2 or ff2:IsNull() or not ff2:IsAlive()
        if dead1 and dead2 then
            pos = me:GetPos()
            ff1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01", pos, 0.0, false, false)
            ff2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02", pos, 0.0, false, false)
        end
    end

    if ff1 and not ff1:IsNull() and ff1:IsAlive() then
        quest:RemoveThing(ff1, false, true)
    end
    if ff2 and not ff2:IsNull() and ff2:IsAlive() then
        quest:RemoveThing(ff2, false, true)
    end

    pos = me:GetPos()
    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01_OFF", pos, 0.0, false, false)
    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02_OFF", pos, 0.0, false, false)
    quest:RemoveThing(me, false, true)
end
