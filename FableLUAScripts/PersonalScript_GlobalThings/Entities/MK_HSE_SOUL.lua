-- MK_HSE_SOUL.lua
-- Entity script for MK_HSE_SOUL in PersonalScript_GlobalThings

function Init(quest, me)
end

function Main(quest, me)
    while (quest:GetMasterGameState("DeliveredSoul") or 0) <= 2 do
        if not quest:NewScriptFrame() then return end
    end

    local pos = me:GetPos()
    local angle = me:GetAngleXY() or 0.0
    local effect = nil
    if pos and pos.x then
        effect = quest:CreateEffectAtPos("DG_SOUL_TRAPPED", pos, angle, false, false)
    end

    while quest:NewScriptFrame() do
        if not effect or effect:IsNull() or not effect:IsAlive() then
            pos = me:GetPos()
            angle = me:GetAngleXY() or 0.0
            if pos and pos.x then
                effect = quest:CreateEffectAtPos("DG_SOUL_TRAPPED", pos, angle, false, false)
            end
        end
    end
end
