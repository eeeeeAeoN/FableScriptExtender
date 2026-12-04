-- EM_SuspiciousVillager entity script (ported from NScript::CV_ExposeMayorScript::CEM_SuspiciousVillager)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local DoneIntro  = false
local DoneOutro  = false

function Init(quest, me)
    DoneIntro = false
    DoneOutro = false
    quest:SetThingHasInformation(me, true, true, false)
    quest:EntitySetTargetingValidTargetWithoutLOS(me, true)
end

function OnPersist(quest, me, context)
    DoneIntro = quest:PersistTransferBool(context, "DoneIntro", DoneIntro)
end

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S     = ExposeMayorState
    local Stage = ExposeMayorStage
    local Path  = ExposeMayorPath

    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end
    S.ActorSuspicious = me

    local talkTimer = quest:RegisterTimer()

    while S.StageNumber ~= Stage.STAGE_PATH_COMPLETE do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            quest:DeregisterTimer(talkTimer)
            me:ReleaseControl()
            return
        end

        local hero = quest:GetHero()

        -- Ambient callout
        if quest:GetTimer(talkTimer) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            quest:SetTimer(talkTimer, 7)
            local tag = DoneIntro and "TEXT_QST_B18_PRISONER_TRAPPED" or "TEXT_QST_B18_PRISONER_ATTENTION"
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, tag, me, hero, false)
        end

        -- Stage 5 handling
        if S.StageNumber == Stage.STAGE_FIVE then
            if S.Path == Path.PATH_EXPOSED then
                while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        quest:DeregisterTimer(talkTimer)
                        me:ReleaseControl()
                        return
                    end
                end
                if DoneOutro then
                    hero = quest:GetHero()
                    if hero and not hero:IsNull() then
                        local cid = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, "TEXT_QST_B18_PRISONER_OUTRO", me, hero, false)
                    end
                else
                    S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONEROUTRO", true, "NULL")
                    DoneOutro = true
                end
            elseif S.Path == Path.PATH_BARGAINED then
                quest:DeregisterTimer(talkTimer)
                me:ReleaseControl()
                quest:RemoveThing(me, true, true)
                return
            end
        end

        -- Hit by Hero
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERATTACKED", true, "NULL")
        end

        -- Talked to by Hero
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ReleaseControl()
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
                quest:DeregisterTimer(talkTimer)
                return
            end
            S.ActorSuspicious = me

            if S.StageNumber == Stage.STAGE_NONE then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if quest:GetMasterGameState("HeroMarriedLadyGrey") then
                    S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERINTRO_MARRIED", false, "NULL")
                else
                    if DoneIntro then
                        S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERASKAGAIN", false, "NULL")
                    else
                        S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERINTRO", false, "NULL")
                        DoneIntro = true
                    end

                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B18_PRISONER_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERACCEPT", false, "NULL")
                        S.StageNumber = Stage.STAGE_TWO
                    else
                        S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERREFUSE", false, "NULL")
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

            elseif quest:GetMasterGameState("HeroMarriedLadyGrey") then
                S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONER_MARRIED", true, "NULL")

            elseif S.StageNumber == Stage.STAGE_TWO then
                S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERRHODRI", true, "NULL")

            elseif S.StageNumber == Stage.STAGE_THREE then
                if S.PrisonerTalkedAboutLamp then
                    S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERFLASHING_SHORT", true, "NULL")
                else
                    S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERFLASHING", true, "NULL")
                    S.PrisonerTalkedAboutLamp = true
                end

            elseif S.StageNumber == Stage.STAGE_FOUR then
                S.PlayCutscene(quest, "CS_MAYOREXPOSE_PRISONERGHOST", true, "NULL")
            end
        end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(talkTimer)
    me:ReleaseControl()
end
