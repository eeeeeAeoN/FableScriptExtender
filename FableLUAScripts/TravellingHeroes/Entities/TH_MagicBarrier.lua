-- TH_MagicBarrier.lua
-- Entity script for TH_MagicBarrier in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_MagicBarrier

function Init(quest, me)
    quest:SetThingPersistent(me, true)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    local fxMarker = quest:GetThingWithScriptName("BarrierFX_Here")
    local pos = (fxMarker and not fxMarker:IsNull()) and fxMarker:GetPos() or me:GetPos()
    local angle = me:GetAngleXY()

    local forceField1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_01", pos, angle)
    local forceField2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_02", pos, angle)
    local troll = quest:GetThingWithScriptName("TH_SnowTroll")

    if forceField1 and not forceField1:IsNull() then
        quest:EntitySetFacingAngle(forceField1, me:GetAngleXY(), true)
    end
    if forceField2 and not forceField2:IsNull() then
        quest:EntitySetFacingAngle(forceField2, me:GetAngleXY(), true)
    end

    while troll and not troll:IsNull() and quest:IsAlive(troll) do
        if not quest:NewScriptFrame() then
            return
        end

        local ff1Alive = forceField1 and not forceField1:IsNull() and quest:IsAlive(forceField1)
        local ff2Alive = forceField2 and not forceField2:IsNull() and quest:IsAlive(forceField2)
        if not ff1Alive and not ff2Alive then
            local curPos = (fxMarker and not fxMarker:IsNull()) and fxMarker:GetPos() or me:GetPos()
            local curAngle = me:GetAngleXY()
            forceField1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01", curPos, curAngle)
            forceField2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02", curPos, curAngle)
            if forceField1 and not forceField1:IsNull() then
                quest:EntitySetFacingAngle(forceField1, me:GetAngleXY(), true)
            end
            if forceField2 and not forceField2:IsNull() then
                quest:EntitySetFacingAngle(forceField2, me:GetAngleXY(), true)
            end
        end
    end

    if forceField1 and not forceField1:IsNull() then
        quest:RemoveThing(forceField1, false, true)
    end
    if forceField2 and not forceField2:IsNull() then
        quest:RemoveThing(forceField2, false, true)
    end

    local offPos = (fxMarker and not fxMarker:IsNull()) and fxMarker:GetPos() or me:GetPos()
    local offAngle = me:GetAngleXY()
    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01_OFF", offPos, offAngle)
    quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02_OFF", offPos, offAngle)

    quest:SetCreatureGeneratorsEnabled("LostBay", true)
    local ent = quest:GetNearestWithDefName(me, "REGION_ENTRANCE_POINT")
    if ent and not ent:IsNull() then
        quest:SetRegionEntranceAsActive(ent, true)
    end
    local ext = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
    if ext and not ext:IsNull() then
        quest:SetRegionExitAsActive(ext, true)
    end

    quest:RemoveThing(me, false, true)
end
