-- VO_Woman entity script (ported from NScript::CV_OracleScript::CVO_Woman)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local SaidIntro = false

function Init(quest, me)
    SaidIntro = false
end

local function SpeakWait(quest, me, hero, key)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, false, false)

    while me:IsAlive() do
        local hero = quest:GetHero()

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local tag = SaidIntro and "TEXT_QST_B20_WOMAN_REMINDER" or "TEXT_QST_B20_WOMAN_ON_TALK"
            local ok  = SpeakWait(quest, me, hero, tag)
            SaidIntro = true
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then break end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, hero, "TEXT_QST_B20_WOMAN_ON_HIT")
            if ok and hero and not hero:IsNull() then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then break end
        end

        if not quest:NewScriptFrame() then break end
    end

    me:ReleaseControl()
end
