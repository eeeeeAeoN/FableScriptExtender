-- TH_Thunder.lua
-- Entity script for TH_Thunder in V_TravellingHeroes
-- Port of NScript::CV_TravellingHeroesScript::CTH_Thunder

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local EGP_ARENA                    = 900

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

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    quest:SetThingPersistent(me, true)
    local postSave = quest:GetMasterGameState("PostSavePosition") or 0
    if postSave > EGP_ARENA or quest:GetStateBool("ThunderSceneDone") then
        quest:RemoveThing(me, false, true)
        return
    end
    if quest:GetStateBool("ThunderSceneStarted") then
        quest:SetStateBool("ThunderSceneStarted", false)
    end

    quest:SetThingHasInformation(me, false, false, true)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySheatheWeapons(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            return
        end
    end

    if not quest:NewScriptFrame() then
        me:ReleaseControl()
        return
    end

    local trigger = quest:GetThingWithScriptName("TH_Trigger_Bowerstone")
    if trigger and not trigger:IsNull() then
        quest:EntityTeleportToThing(me, trigger, false)
    end
    quest:AddCreatureScriptedMode(me, "UNARMED")

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 25.0) then
            break
        end
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:EntitySetFacingAngle(me, 0.5, true)
    quest:CreateThread("ThunderChatter")

    local lineArg = "TEXT_CS_B14_THUNDERTAUNT_10"

    while not quest:GetStateBool("ThunderSceneStarted") do
        if not quest:NewScriptFrame() or not quest:IsAlive(me) then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:SetStateBool("ThunderSceneStarted", true)
            lineArg = "TEXT_CS_B14_THUNDERTAUNT_10"
        elseif isHitAggressivelyByHero(me) then
            quest:SetStateBool("ThunderSceneStarted", true)
            lineArg = "TEXT_CS_B14_THUNDERTAUNT_10B"
        end
    end

    local hero = quest:GetHero()
    local girl = quest:GetThingWithScriptName("TH_ThunderGirl")
    local boy  = quest:GetThingWithScriptName("TH_ThunderBoy")
    local actors = {
        HERO  = hero,
        RIVAL = me,
        GIRL  = girl,
        BOY   = boy,
    }
    local csargs = {
        ["$LINE1"] = lineArg,
    }
    quest:RunCutsceneWithSetup("CS_TRAVHERO_THUNDERTAUNT", actors, nil, false, true, true, csargs)

    quest:SetStateBool("ThunderSceneDone", true)
    me:ReleaseControl()
    quest:RemoveThing(me, false, true)
end
