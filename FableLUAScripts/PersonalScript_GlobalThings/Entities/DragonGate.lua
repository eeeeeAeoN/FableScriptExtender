-- DragonGate.lua
-- Entity script for DragonGate in PersonalScript_GlobalThings

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() or not me:IsAlive() then
        return
    end

    quest:SetThingAsUsable(me, false)
end
