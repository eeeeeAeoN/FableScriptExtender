-- HSB_MagicBarrier.lua
-- Entity script for HSB_MagicBarrier in Q_HeroSoulsBriar
-- Ported from NScript::CQ_HeroSoulsBriarScript::CHSB_MagicBarrier (Init COMDAT-merged)

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

local function CreateBarrierPair(quest, me, fx1Name, fx2Name, targetMarker)
    local pos   = me:GetPos()
    local angle = me:GetAngleXY()
    local ff1 = quest:CreateEffectAtPos(fx1Name, pos, angle, false, false)
    local ff2 = quest:CreateEffectAtPos(fx2Name, pos, angle, false, false)
    if targetMarker and not targetMarker:IsNull() then
        if ff1 and not ff1:IsNull() and ff1:IsAlive() then
            quest:EntitySetFacingAngleTowardsThing(ff1, targetMarker, true)
        end
        if ff2 and not ff2:IsNull() and ff2:IsAlive() then
            quest:EntitySetFacingAngleTowardsThing(ff2, targetMarker, true)
        end
    end
    return ff1, ff2
end

function Main(quest, me)
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    local center = quest:GetThingWithScriptName("HS_MiddleOfShrine")
    local ff1, ff2 = CreateBarrierPair(quest, me, "BRIAR_ROSE_FORCEFIELD_IDLE_01", "BRIAR_ROSE_FORCEFIELD_IDLE_02", center)

    while not quest:GetMasterGameState("KilledBriar") do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        local dead1 = not ff1 or ff1:IsNull() or not ff1:IsAlive()
        local dead2 = not ff2 or ff2:IsNull() or not ff2:IsAlive()
        if dead1 and dead2 then
            ff1, ff2 = CreateBarrierPair(quest, me, "BRIAR_ROSE_FORCEFIELD_IDLE_01", "BRIAR_ROSE_FORCEFIELD_IDLE_02", center)
        end
    end

    if ff1 and not ff1:IsNull() and ff1:IsAlive() then quest:RemoveThing(ff1, false, true) end
    if ff2 and not ff2:IsNull() and ff2:IsAlive() then quest:RemoveThing(ff2, false, true) end

    CreateBarrierPair(quest, me, "BRIAR_ROSE_FORCEFIELD_IDLE_01_OFF", "BRIAR_ROSE_FORCEFIELD_IDLE_02_OFF", center)
    quest:RemoveThing(me, false, true)
end
