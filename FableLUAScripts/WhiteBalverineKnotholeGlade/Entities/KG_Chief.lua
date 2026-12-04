-- KG_Chief entity script (ported from NScript::CQ_WhiteBalverineKnotholeGladeScript::CKG_Chief)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local STATE_DIALOGUE = {
    [2] = "TEXT_QST_074_CHIEF_BALVERINE_IN_FIRST_ATTACK",
    [3] = "TEXT_QST_074_CHIEF_BALVERINE_AFTER_FIRST_ATTACK",
    [4] = "TEXT_QST_074_CHIEF_BALVERINE_IN_SECOND_ATTACK",
    [6] = "TEXT_QST_074_CHIEF_BALVERINE_IN_THIRD_ATTACK",
}

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = WhiteBalverineKnotholeGladeState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsToAddToStatChangesWhenHit(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsKillable(me, false, true)
    quest:SetThingHasInformation(me, false, false, false)

    while me:IsAlive() do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local tag = STATE_DIALOGUE[S.BalverineState]
            if not tag and S.BalverineState == 7 and not quest:IsQuestActive("Q_WhiteBalverineWW") then
                tag = "TEXT_QST_074_CHIEF_BALVERINE_AFTER_THIRD_ATTACK"
            end

            local ok = true
            if tag then
                ok = SpeakWait(quest, me, tag)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
            if not ok then return end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero and S.BalverineState ~= 7 then
            if not quest:NewScriptFrame() then return end
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, "TEXT_QST_074_CHIEF_BEEN_ATTACKED")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if not ok or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
            me:SetFriendsWithEverythingFlag(true)
            me:ReleaseControl()
        end

        if not quest:NewScriptFrame() then return end
    end
end
