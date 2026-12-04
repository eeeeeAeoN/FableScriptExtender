-- MagicBarrier.lua
-- Entity script for MagicBarrier in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMagicBarrier (Init COMDAT-merged with CEndGameBarrier::Init)

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    local ff1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_01", me:GetPos(), 0.0, false, false)
    local ff2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_02", me:GetPos(), 0.0, false, false)

    if ff1 and not ff1:IsNull() and ff1:IsAlive() and ff2 and not ff2:IsNull() and ff2:IsAlive() then
        quest:EntitySetFacingAngle(ff1, ff1:GetAngleXY() + 90.0, true)
        quest:EntitySetFacingAngle(ff2, ff2:GetAngleXY() + 90.0, true)
    end

    while not S.KilledMinionFieldGenerator do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        local dead1 = not ff1 or ff1:IsNull() or not ff1:IsAlive()
        local dead2 = not ff2 or ff2:IsNull() or not ff2:IsAlive()
        if dead1 and dead2 then
            ff1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01", me:GetPos(), 0.0, false, false)
            ff2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02", me:GetPos(), 0.0, false, false)
        end
    end

    if ff1 and not ff1:IsNull() and ff1:IsAlive() then
        quest:RemoveThing(ff1, false, true)
    end
    if ff2 and not ff2:IsNull() and ff2:IsAlive() then
        quest:RemoveThing(ff2, false, true)
    end

    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01_OFF", me:GetPos(), 0.0, false, false)
    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02_OFF", me:GetPos(), 0.0, false, false)
    quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_045_GUILDMASTER_UNLOCKED_BARRIER", "", true, true)
    quest:RemoveThing(me, false, true)
end
