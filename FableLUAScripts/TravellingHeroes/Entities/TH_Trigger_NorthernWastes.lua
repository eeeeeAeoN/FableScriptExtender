-- TH_Trigger_NorthernWastes.lua
-- Entity script for TH_Trigger_NorthernWastes in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Trigger_NorthernWastes

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) then
            break
        end
        if not quest:NewScriptFrame() then
            return
        end
    end

    local hero = quest:GetHero()
    quest:RunCutsceneWithSetup("CS_TRAVHERO_SNOWROSE", { HERO = hero }, nil, false, true, true, nil)
    quest:RemoveThing(me, false, true)
end
