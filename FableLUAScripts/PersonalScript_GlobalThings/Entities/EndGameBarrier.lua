-- EndGameBarrier.lua
-- Entity script for EndGameBarrier in PersonalScript_GlobalThings

local function spawnEffects(quest, me)
    local pos = me:GetPos()
    local angle = me:GetAngleXY() or 0.0
    if not pos or not pos.x then return nil, nil end
    local ff1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01", pos, angle, false, false)
    local ff2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02", pos, angle, false, false)
    return ff1, ff2
end

local function onPredicateFail(quest, me, ff1, ff2)
    if ff1 and not ff1:IsNull() and ff1:IsAlive() and ff2 and not ff2:IsNull() and ff2:IsAlive() then
        quest:RemoveThing(ff1, false, true)
        quest:RemoveThing(ff2, false, true)
        local pos = me:GetPos()
        local angle = me:GetAngleXY() or 0.0
        if pos and pos.x then
            quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_01_OFF", pos, angle, false, false)
            quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_02_OFF", pos, angle, false, false)
        end
    end
end

function Init(quest, me)
    quest:EntitySetAsDrawable(me, false)
end

function Main(quest, me)
    if not quest:NewScriptFrame() or not me:IsAlive() then
        return
    end

    local ff1, ff2 = spawnEffects(quest, me)

    while quest:NewScriptFrame() do
        if not me:IsAlive() then
            onPredicateFail(quest, me, ff1, ff2)
            return
        end

        local ff1Dead = (not ff1 or ff1:IsNull() or ff1:IsDead())
        local ff2Dead = (not ff2 or ff2:IsNull() or ff2:IsDead())
        if ff1Dead and ff2Dead then
            ff1, ff2 = spawnEffects(quest, me)
        end
    end

    onPredicateFail(quest, me, ff1, ff2)
end
