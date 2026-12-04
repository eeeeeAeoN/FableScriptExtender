-- KG_Gate.lua
-- Entity script for KG_Gate in PersonalScript_GlobalThings

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() or not me:IsAlive() then
        return
    end

    if quest:IsQuestCompleted("Q_HeroSoulsThunder")
        or quest:IsQuestCompleted("Q_HeroSoulsThunder")
        or quest:IsQuestCompleted("Q_HeroSoulsArena")
        or quest:IsQuestCompleted("Q_HeroSoulsArena") then
        quest:OpenDoor(me)
    end
end
