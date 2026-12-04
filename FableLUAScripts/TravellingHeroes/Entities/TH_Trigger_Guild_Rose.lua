-- TH_Trigger_Guild_Rose.lua
-- Entity script for TH_Trigger_Guild_Rose in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Trigger_Guild_Rose

local EGP_WASP_BOSS = 200

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave > EGP_WASP_BOSS then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 20.0) then
            quest:RunCutsceneWithSetup("CS_TRAVHERO_ROSEQUEST", { HERO = hero }, nil, false, true, true, nil)
            quest:RemoveQuestCardFromGuild("DUMMY_QUEST_2")
            quest:RemoveThing(me, false, true)
        end
    end
end
