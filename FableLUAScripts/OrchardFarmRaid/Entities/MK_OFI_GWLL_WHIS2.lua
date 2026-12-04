-- MK_OFI_GWLL_WHIS2.lua
-- Trigger marker script in Greatwood Lake for Whisper's combat multiplier intro (Good route)
-- Port of NScript::CQ_OrchardFarmRaidScript::CMK_OFI_GWLL_WHIS2 + DoMultiplierCutscene

local TUTORIAL_CATEGORY_COMBAT_MULTIPLIER = 9

local function DoMultiplierCutscene(me, quest)
    local hero = quest:GetHero()
    local actors = { HERO = hero }

    if quest:StartCutscene(actors, {}, true) then
        local heroTeam = quest:GetStateInt("HeroTeam") or 0
        if quest:IsRegionLoaded("GreatwoodLake") and heroTeam == 0 then
            quest:RunCutscene("CS_ORCHARD_GOOD_WHISPERINTRO_GWLL", true, false)
        else
            local mkGwl = quest:GetThingWithScriptName("MK_OFI_GWL")
            local nearGwl = (mkGwl and not mkGwl:IsNull() and hero) and quest:IsDistanceBetweenThingsUnder(mkGwl, hero, 20.0)
            if nearGwl then
                if heroTeam == 1 then
                    quest:RunCutscene("CS_ORCHARD_EVIL_WHISPERINTRO_GWL", true, false)
                else
                    quest:RunCutscene("CS_ORCHARD_GOOD_WHISPERINTRO_GWL", true, false)
                end
            else
                if heroTeam == 1 then
                    quest:RunCutscene("CS_ORCHARD_EVIL_WHISPERINTRO_LOP", true, false)
                else
                    quest:RunCutscene("CS_ORCHARD_GOOD_WHISPERINTRO_LOP", true, false)
                end
            end
        end

        quest:FixMovieSequenceCamera(false)

        if not quest:GetStateBool("ShownCombatMultiplierTutorial") then
            if quest:DisplayTutorial(TUTORIAL_CATEGORY_COMBAT_MULTIPLIER) then
                while not quest:MsgIsTutorialClickedPast() do
                    if not quest:NewScriptFrame(me) then
                        quest:EndCutscene()
                        return
                    end
                end
            end
            quest:SetStateBool("ShownCombatMultiplierTutorial", true)
        end

        quest:EndCutscene()
    end
end

function Init(quest, me)
end

function Main(quest, me)
    local heroTeam = quest:GetStateInt("HeroTeam") or 0
    if not quest:GetStateBool("HeroMetWhisperBeforeFarm") and heroTeam == 0 then
        quest:SetStateBool("HeroMetWhisperBeforeFarm", true)
        DoMultiplierCutscene(me, quest)
    end
end
