-- EM_Rhodri entity script (ported from NScript::CV_ExposeMayorScript::CEM_Rhodri)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

local ExplainedPlight = false

function Init(quest, me)
    ExplainedPlight = false
    quest:SetThingHasInformation(me, false, false, false)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsDamageable(me, false)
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
    local S     = ExposeMayorState
    local Stage = ExposeMayorStage

    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    S.ActorRhodri = me

    local talkTimer     = quest:RegisterTimer()
    local faceHeroTimer = quest:RegisterTimer()

    while S.StageNumber ~= Stage.STAGE_PATH_COMPLETE do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            quest:DeregisterTimer(talkTimer)
            quest:DeregisterTimer(faceHeroTimer)
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()

        if quest:GetTimer(faceHeroTimer) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            quest:SetTimer(faceHeroTimer, 4)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if S.StageNumber == Stage.STAGE_TWO then
                ExplainedPlight = true
                S.PlayCutscene(quest, "CS_MAYOREXPOSE_RHODRI", true, "NULL")
                S.StageNumber = Stage.STAGE_THREE
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_EXPOSE_MAYOR_OBJECTIVE_02", "HauntedHouse", "")
            else
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local tag
                if S.StageNumber == Stage.STAGE_FIVE then
                    tag = "TEXT_QST_B18_RHODRI_LETTER"
                else
                    tag = "TEXT_QST_B18_RHODRI_CHATTER" .. (quest:GetMasterGameState("HeroMarriedLadyGrey") and "_MARRIED" or "")
                end
                local ok = SpeakWait(quest, me, tag)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then
                    quest:DeregisterTimer(talkTimer)
                    quest:DeregisterTimer(faceHeroTimer)
                    me:ReleaseControl()
                    return
                end
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local tag = "TEXT_QST_B18_RHODRI_ATTACKED" .. (quest:GetMasterGameState("HeroMarriedLadyGrey") and "_MARRIED" or "")
            local ok  = SpeakWait(quest, me, tag)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then
                quest:DeregisterTimer(talkTimer)
                quest:DeregisterTimer(faceHeroTimer)
                me:ReleaseControl()
                return
            end
        end

        if not ExplainedPlight and quest:GetTimer(talkTimer) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            quest:SetTimer(talkTimer, 7)
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_B18_RHODRI_ATTENTION", me, hero, false)
        end
    end

    quest:DeregisterTimer(talkTimer)
    quest:DeregisterTimer(faceHeroTimer)
    me:ReleaseControl()
end
