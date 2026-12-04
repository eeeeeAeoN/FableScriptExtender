-- KGG_VillagerOutside entity script (ported from NScript::CV_KnotholeGladeGatesScript::CKGG_VillagerOutside)

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGH    = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local Moved    = false
local Attacked = false

function Init(quest, me)
    Moved    = false
    Attacked = false
    quest:EntitySetDeedReactionsEnabled(me, false)
end

function OnInterrupted(quest, me)
    Attacked = true
end

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = KnotholeGladeGatesState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    if Attacked then
        while me:IsAlive() do
            if not quest:NewScriptFrame() then return end
        end
        return
    end

    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end
    quest:SetThingHasInformation(me, false, true, false)

    local isMale = (me:GetDefName() == "CREATURE_KN_VILLAGER_MALE")

    while not S.BalvsKilled do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                local tag = isMale and "TEXT_QST_050_VILLAGER_MALE_INTRO" or "TEXT_QST_050_VILLAGER_FEMALE_INTRO"
                me:Speak(hero, tag, GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        me:ReleaseControl()
                        return
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end

        elseif hero and not hero:IsNull() and S.TheGate and not S.TheGate:IsNull()
               and quest:IsDistanceBetweenThingsUnder(hero, S.TheGate, 30.0)
               and math.random(0, 199) == 0 then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end
            local tag = isMale and "TEXT_QST_050_VILLAGER_MALE_PANIC" or "TEXT_QST_050_VILLAGER_FEMALE_PANIC"
            quest:AddLineToConversation(cid, tag, me, hero, false)
            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end

        elseif not S.GatesOpened and S.TheGate and not S.TheGate:IsNull() then
            quest:EntityForceToLookAtThing(me, S.TheGate)
            quest:EntitySetAttackThingImmediately(me, S.TheGate, false, false)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    me:ReleaseControl()
                    return
                end
            end

            if S.HeroKilledAVillager and hero and not hero:IsNull() then
                me:ReleaseControl()
                if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                local tag = isMale and "TEXT_QST_050_VILLAGER_MALE_PANIC_ABOUT_HERO" or "TEXT_QST_050_VILLAGER_FEMALE_PANIC_ABOUT_HERO"
                quest:AddLineToConversation(cid, tag, me, hero, false)
                me:ReleaseControl()
                if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end
            end
        end
    end

    quest:ClearThingHasInformation(me)
    me:ReleaseControl()
end
