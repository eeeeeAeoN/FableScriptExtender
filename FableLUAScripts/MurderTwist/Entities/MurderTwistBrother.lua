-- MurderTwistBrother entity script (ported from NScript::CV_MurderTwistScript::CMurderTwistBrother)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
    local S = MurderTwistState
    if S.MurderTwistEvent ~= 3 then
        quest:RemoveThing(me, false, false)
    end
    quest:EntitySetAsKillable(me, false, true)
    table.insert(S.MagicRuneRumbleList, me)
end

function OnPredicateFail(quest, me)
    MurderTwistState.RemoveFromRumbleList(me)
end

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function SpeakLines(quest, me, lines)
    local hero = quest:GetHero()
    for _, line in ipairs(lines) do
        if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
            me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame() then return false end
            end
        end
    end
    return true
end

function Main(quest, me)
    local S = MurderTwistState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end
    end

    local brainState = 0

    while brainState == 0 do
        if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); return end
        if not quest:NewScriptFrame() then me:ReleaseControl(); return end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakLines(quest, me, {
                "I had heard you might be coming for the gem.",
                "Haha... you'll never find it...",
            })
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end

        if HitByHeroNonHeal(me) then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakLines(quest, me, {
                "HEY! That Gem belongs to me... I don't know who you are, or who you're working for but that Gem was given to me as an inheritance.",
                "If it's a fight you want, it's a fight ye'll get, but you'll not find the Gem!",
            })
            if ok then brainState = 1 end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end
    end

    while brainState == 1 do
        if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); return end
        if not quest:NewScriptFrame() then me:ReleaseControl(); return end

        if quest:GetHealth(me) == 1.0 then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakLines(quest, me, {
                "Argghh... okay... I'll tell you where I put it. I gave it to a friend to look after as I knew you were coming. He is in Greatwood...",
                "You win hero... there is no need to kill me.",
            })
            if ok then
                S.MurderTwistEvent = 4
                brainState         = 2
                quest:ModifyThingHealth(me, 10.0, false)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then me:ReleaseControl(); return end
        end
    end

    while brainState == 2 do
        if not me:IsAlive() then OnPredicateFail(quest, me); me:ReleaseControl(); return end
        if not quest:NewScriptFrame() then me:ReleaseControl(); return end
        if quest:GetHealth(me) == 1.0 then
            brainState = 3
        end
    end

    me:ReleaseControl()
    quest:RemoveThing(me, true, true)
    OnPredicateFail(quest, me)
end
