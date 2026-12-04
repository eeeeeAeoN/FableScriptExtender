-- RockTrollTrigger.lua
-- Entity script for RockTrollTrigger in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CRockTrollTrigger

local TE_EARTH_TROLL_TRIGGER_DISTANCE = 7.0

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    local hero = quest:GetHero()
    while not (hero and quest:IsDistanceBetweenThingsUnder(me, hero, TE_EARTH_TROLL_TRIGGER_DISTANCE)) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
        hero = quest:GetHero()
    end

    if not quest:GetStateBool("ShownEarthTroll") then
        if quest:StartCutscene({ HERO = hero }, {}, false) then
            quest:RunCutscene("CS_DARKWOOD_TRADER_TROLL", true, false)
            quest:SetStateBool("ShownEarthTroll", true)
            quest:EndCutscene()
        else
            quest:SetStateBool("ShownEarthTroll", true)
        end
    end

    quest:RemoveThing(me, false, true)
end
