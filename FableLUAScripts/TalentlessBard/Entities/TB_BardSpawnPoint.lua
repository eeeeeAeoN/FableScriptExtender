-- TB_BardSpawnPoint.lua
-- Entity script for TB_BardSpawnPoint in V_TalentlessBard
-- Port of NScript::CV_TalentlessBardScript::CTB_BardSpawnPoint

function Init(quest, me)
end

function Main(quest, me)
    local existing = quest:GetThingWithScriptName("TB_Bard")
    if not existing or existing:IsNull() or not quest:IsAlive(existing) then
        local pos = me:GetPos()
        if pos and pos.x then
            quest:CreateCreature("CREATURE_BOWERSTONE_BARD", pos, "TB_Bard")
        end
    end
end
