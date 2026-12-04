-- TH_Trigger_Oakvale.lua
-- Entity script for TH_Trigger_Oakvale in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Trigger_Oakvale

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave >= 901 and postSave <= 2299 then
        if not quest:GetMasterGameState("WhisperKilledByHero") then
            quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER", me:GetPos(), "TH_Whisper")
        end
        quest:RemoveThing(me, false, true)
    end
end
