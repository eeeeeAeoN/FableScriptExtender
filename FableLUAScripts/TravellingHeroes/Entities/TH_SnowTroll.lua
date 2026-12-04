-- TH_SnowTroll.lua
-- Entity script for TH_SnowTroll in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_SnowTroll

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local entrance = nil
local exitPt   = nil
local barId    = nil
local cleanedUp = false

function Init(quest, me)
    entrance  = nil
    exitPt    = nil
    barId     = nil
    cleanedUp = false
end

function OnPredicateFail(quest, me)
    if cleanedUp then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        cleanedUp = true
        if barId then
            quest:RemoveQuestInfoElement(barId)
            barId = nil
        end
        quest:DisplayQuestInfo(false)
        quest:SetCreatureGeneratorsEnabled("LostBay", true)
        if entrance and not entrance:IsNull() then
            quest:SetRegionEntranceAsActive(entrance, true)
        end
        if exitPt and not exitPt:IsNull() then
            quest:SetRegionExitAsActive(exitPt, true)
        end
    end
end

local function isHitAggressivelyByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
        and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    entrance = quest:GetNearestWithDefName(me, "REGION_ENTRANCE_POINT")
    exitPt   = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")

    if entrance and not entrance:IsNull() then
        quest:SetRegionEntranceAsActive(entrance, false)
    end
    if exitPt and not exitPt:IsNull() then
        quest:SetRegionExitAsActive(exitPt, false)
    end

    if not quest:GetStateBool("SnowTrollSceneDone") then
        quest:EntitySetAsHiddenOnMiniMap(me, true)

        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not quest:NewScriptFrame() or not quest:IsAlive(me) then
                OnPredicateFail(quest, me)
                return
            end
        end

        me:PlayLoopingAnimation_NonBlocking("SCRIPT_ROCK_PILE", -1, false, true)

        while true do
            if not quest:IsAlive(me) then
                me:ReleaseControl()
                OnPredicateFail(quest, me)
                return
            end

            local hero = quest:GetHero()
            if (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0))
                or isHitAggressivelyByHero(me) then
                break
            end

            if not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
        end

        me:ReleaseControl()
        local hero = quest:GetHero()
        quest:RunCutsceneWithSetup("CS_SNOWTROLL_INTRO", { HERO = hero, RIVAL = me }, nil, false, true, true, nil)

        quest:EntitySetAsHiddenOnMiniMap(me, false)
        quest:SetStateBool("SnowTrollSceneDone", true)
    end

    barId = quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, "HUD_QUEST_ICON_ICE_TROLL", 1.0)
    quest:DisplayQuestInfo(true)

    while me:IsAlive() do
        if not quest:NewScriptFrame() then
            break
        end
    end
    OnPredicateFail(quest, me)
end
