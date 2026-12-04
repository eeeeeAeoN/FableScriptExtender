-- LadyGreysBed.lua
-- Entity script for LadyGreysBed in PersonalScript_GlobalThings

function Init(quest, me)
end

function Main(quest, me)
    while not me:MsgIsUsedByHero() do
        if not quest:NewScriptFrame() then return end
    end

    while not quest:MsgOnHeroSlept() do
        if not quest:NewScriptFrame() then return end
    end

    quest:GiveHeroObject("OBJECT_SILVER_KEY", -1, false)
end
