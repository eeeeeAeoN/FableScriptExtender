-- OF_MainGates.lua
-- Entity script for OF_MainGates in PersonalScript_GlobalThings

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() or not me:IsAlive() then
        return
    end

    if not (quest:IsQuestActive("Q_OrchardFarmRaid") or quest:IsQuestActive("Q_OrchardFarmRaid")) then
        quest:OpenDoor(me)
    end
end
