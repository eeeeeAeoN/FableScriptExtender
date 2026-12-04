-- KG_Chief entity script (ported from NScript::CQ_WhiteBalverineWWScript::CKG_Chief)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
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
    local S = WhiteBalverineWWState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsToAddToStatChangesWhenHit(me, false)
    me:SetFriendsWithEverythingFlag(true)

    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end
    quest:EntityAttachToScript(me, S.GetQuestName(quest))

    while not S.MissionSucceeded do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if S.WhiteBalverineAlive then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local ok = SpeakWait(quest, me, "TEXT_QST_074_CHIEF_BALVERINE_GONE_FIRST")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then me:ReleaseControl(); return end
            else
                local hero    = quest:GetHero()
                local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)
                local actors  = { CHIEF = me }
                if hero and not hero:IsNull() then actors.HERO = hero end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                quest:FixMovieSequenceCamera(true)
                quest:PlayCutscene("CS_WBK_CHIEF4", actors, {}, {}, true)
                quest:FixMovieSequenceCamera(false)
                S.MissionSucceeded = true
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if not quest:NewScriptFrame() then me:ReleaseControl(); return end
            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, "TEXT_QST_074_CHIEF_BEEN_ATTACKED")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok or not quest:NewScriptFrame() then me:ReleaseControl(); return end
            me:SetFriendsWithEverythingFlag(true)
        end
    end

    quest:ClearThingHasInformation(me)
    me:ReleaseControl()
end
