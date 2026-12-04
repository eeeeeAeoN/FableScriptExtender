-- EM_Sheriff entity script (ported from NScript::CV_ExposeMayorScript::CEM_Sheriff)

local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

local IntroDone                  = false
local StageTwoSpoken             = false
local StageFourSpoken            = false
local CommentedOnHeroMarriedStatus = false

function Init(quest, me)
    IntroDone                    = false
    StageTwoSpoken               = false
    StageFourSpoken              = false
    CommentedOnHeroMarriedStatus = false

    quest:SetThingHasInformation(me, true, false, false)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsDamageable(me, false)
end

function OnPersist(quest, me, context)
    IntroDone = quest:PersistTransferBool(context, "IntroDone", IntroDone)
end

local function SpeakWait(quest, me, key, method)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, method, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function HandleOnHit(quest, me)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    local ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_ON_HIT", GROUP_SELECT_NONE)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return ok
end

function Main(quest, me)
    local S     = ExposeMayorState
    local Stage = ExposeMayorStage
    local Path  = ExposeMayorPath

    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    S.ActorSheriff = me

    if not IntroDone then
        S.PlayCutscene(quest, "CS_MAYOREXPOSE_INTRO", true, "NULL")
        IntroDone = true
    end

    while S.StageNumber ~= Stage.STAGE_PATH_COMPLETE do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ok = true
            local becomeMayor = false
            if not CommentedOnHeroMarriedStatus and quest:GetMasterGameState("HeroMarriedLadyGrey") then
                CommentedOnHeroMarriedStatus = true
                ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_MARRIED_COMMENT", GROUP_SELECT_NONE)
            end

            if ok then
                if S.StageNumber == Stage.STAGE_NONE then
                    ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE0", GROUP_SELECT_RANDOM_NO_REPEAT)
                elseif S.StageNumber == Stage.STAGE_TWO then
                    if not StageTwoSpoken then
                        ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE2", GROUP_SELECT_NONE)
                        StageTwoSpoken = true
                    else
                        ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE2_REPEAT", GROUP_SELECT_RANDOM_NO_REPEAT)
                    end
                elseif S.StageNumber == Stage.STAGE_THREE then
                    ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE2_REPEAT", GROUP_SELECT_RANDOM_NO_REPEAT)
                elseif S.StageNumber == Stage.STAGE_FOUR then
                    if not StageFourSpoken then
                        ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE4", GROUP_SELECT_NONE)
                        StageFourSpoken = true
                    else
                        ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE2_REPEAT", GROUP_SELECT_RANDOM_NO_REPEAT)
                    end
                elseif S.StageNumber == Stage.STAGE_FIVE then
                    if S.Path == Path.PATH_EXPOSED then
                        ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE5A", GROUP_SELECT_NONE)
                        if ok then
                            local ans = quest:GiveHeroYesNoQuestion(
                                "TEXT_QST_B18_BECOME_MAYOR_QUESTION",
                                "TEXT_OBJECT_HERO_ANSWER_YES",
                                "TEXT_OBJECT_HERO_ANSWER_NO",
                                ""
                            )
                            if ans == 1 then
                                quest:SetThingPersistent(me, true)
                                becomeMayor = true
                            else
                                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_EXPOSE_MAYOR_OBJECTIVE_06", "", "")
                                ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_NOT_MAYOR", GROUP_SELECT_NONE)
                            end
                        end
                    elseif S.Path == Path.PATH_BARGAINED then
                        ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE5B", GROUP_SELECT_NONE)
                    end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if becomeMayor then
                S.SaidYesToBecomeMayor = true
                S.StageNumber = Stage.STAGE_PATH_COMPLETE
            end
            if not ok then me:ReleaseControl(); return end
        end

        if IsHitByHeroNonHeal(me) then
            if not HandleOnHit(quest, me) then me:ReleaseControl(); return end
        end
    end

    -- Post-completion loop
    while me:IsAlive() do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = true
            local becomeMayor = false
            if S.Path == Path.PATH_EXPOSED then
                ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE5A", GROUP_SELECT_NONE)
            elseif S.Path == Path.PATH_BARGAINED then
                ok = SpeakWait(quest, me, "TEXT_QST_B18_SHERIFF_STAGE5B", GROUP_SELECT_NONE)
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then break end
        end

        if IsHitByHeroNonHeal(me) then
            if not HandleOnHit(quest, me) then break end
        end

        if not quest:NewScriptFrame() then break end
    end

    me:ReleaseControl()
end
