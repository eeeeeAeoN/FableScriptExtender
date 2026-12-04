-- Spectator.lua
-- Entity script for Spectator villagers in OakBay
-- Port of NScript::CV_ChickenKickingScript::CSpectator

local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local GROUP_SELECT_NONE            = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local CUTSCENE_BEHAVIOUR_NOT_PAUSED = 2

local SpectatorNumber = 3
local SpokeGreeting = false

local function acquireControl(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

function Init(quest, me)
    local spec1 = quest:GetThingWithScriptName("Spectator1")
    if spec1 and not spec1:IsNull() and quest:IsDistanceBetweenThingsUnder(me, spec1, 1.0) then
        if not quest:IsActiveThreadTerminating() then
            SpectatorNumber = 1
        end
        return
    end

    local spec2 = quest:GetThingWithScriptName("Spectator2")
    if spec2 and not spec2:IsNull() and quest:IsDistanceBetweenThingsUnder(me, spec2, 1.0) then
        if not quest:IsActiveThreadTerminating() then
            SpectatorNumber = 2
        end
    elseif not quest:IsActiveThreadTerminating() then
        SpectatorNumber = 3
    end
end

function Main(quest, me)
    quest:SetIsPushableByHero(me, false)
    quest:SetCreatureBrain(me, "BRAIN_PASSIVE_OVERRIDE")

    local pos = me:GetPos()
    quest:SetWanderCentrePoint(me, pos)
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, 10.0)
    quest:SetScriptingStateGroup(me, 4)

    while not quest:GetStateBool("SpectatorsUnderAttack") do
        if not quest:NewScriptFrame(me) then return end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then return end

            quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
            if not acquireControl(quest, me) then return end

            if quest:IsActiveThreadTerminating() then
                me:ReleaseControl()
                return
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if not SpokeGreeting then
                local lineKey = "TEXT_QST_B17_SPECTATOR_" .. tostring(SpectatorNumber) .. "_GREETING"
                if (quest:GetHealth(me) or 0.0) > 0.0 then
                    local hero = quest:GetHero()
                    if hero then
                        me:Speak(hero, lineKey, GROUP_SELECT_NONE, false, true, false)
                    end
                end
                if quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end
                SpokeGreeting = true
            else
                local lineKey = "TEXT_QST_B17_SPECTATOR_" .. tostring(SpectatorNumber) .. "_TIP"
                if (quest:GetHealth(me) or 0.0) > 0.0 then
                    local hero = quest:GetHero()
                    if hero then
                        me:Speak(hero, lineKey, GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    end
                end
                if quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end
            end

            me:ReleaseControl()
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if quest:IsActiveThreadTerminating() then return end
            quest:SetStateBool("SpectatorsUnderAttack", true)
        end
    end

    if quest:IsActiveThreadTerminating() then return end

    quest:EntitySetAsScared(me, true)
    quest:SetIsPushableByHero(me, true)
    quest:SetCreatureBrain(me, "BRAIN_GOOD_VILLAGER_BASE")

    while quest:NewScriptFrame(me) do
    end
end
