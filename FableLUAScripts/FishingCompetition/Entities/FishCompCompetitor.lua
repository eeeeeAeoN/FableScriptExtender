-- FishCompCompetitor entity script (ported from NScript::CV_FishingCompetitionScript::CFishCompCompetitor)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = FishingCompetitionState
    local myNumber = me:GetDataString()
    local myID     = tonumber(myNumber) or 1

    quest:EntityAttachToScript(me, S.GetQuestName(quest))
    quest:SetThingPersistent(me, true)

    if S.CompetitorsAttacked then
        quest:RemoveThing(me, false, true)
        return
    end

    while not S.CompetitorsAttacked do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end

        if HitByHeroNonHeal(me) then
            S.CompetitorsAttacked        = true
            S.CompetitorsJustGotAttacked = true
        elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local dialogue = "TEXT_QST_B15_FISHER" .. myNumber
            if S.AttackCounter > 0 then
                dialogue = dialogue .. "_SCARED"
            elseif not S.DoneIntro then
                dialogue = dialogue .. "_INTRO"
            elseif (S.SizeComment[myID] or -1) < S.PrizeNumber then
                S.SizeComment[myID] = S.PrizeNumber
                dialogue = dialogue .. "_FISHCOMMENT_" .. tostring(S.SizeComment[myID])
            else
                dialogue = dialogue .. "_TIP"
            end

            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then return end
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, dialogue)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()

            if not ok then return end
        end
    end

    if me:IsAlive() then
        quest:EntitySetAsScared(me, true)
    end
end
