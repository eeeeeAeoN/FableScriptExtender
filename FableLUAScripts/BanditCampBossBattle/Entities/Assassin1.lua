-- Assassin1 entity script (ported from NScript::CQ_BanditCampBossBattleScript::CAssassin1)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:SetIsPushableByHero(me, false)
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
    local S = BanditCampBossBattleState
    local C = BanditCampBossBattleConstants
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    quest:SetIsPushableByHero(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local initialAngle = me:GetAngleXY()
    local talkedTo = false

    while not S.AssassinsUnderAttack and not S.AssassinCutsceneTriggered do
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
        if hitByHero then
            S.AssassinsUnderAttack = true
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ok = true
            if S.Gate3Open then
                ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_NOT_NEEDED")
            elseif not talkedTo then
                ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_INTRO")
                if ok then
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_009_ASSASSIN1_INTRO_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        if quest:GetHeroGold() >= C.BAC_AssassinGoldAmount then
                            ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_INTRO_QUESTION_YES")
                            S.AssassinCutsceneTriggered = true
                            quest:GiveHeroGold(-C.BAC_AssassinGoldAmount)
                            quest:GiveHeroExperience(C.EXPERIENCE_GRANT_SMALL)
                        else
                            ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_INTRO_QUESTION_POOR")
                        end
                    else
                        ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_INTRO_QUESTION_NO")
                    end
                    S.TalkedToAssassin = true
                    talkedTo           = true
                end
            else
                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_009_ASSASSIN1_REPEAT_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans == 1 then
                    if quest:GetHeroGold() >= C.BAC_AssassinGoldAmount then
                        ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_INTRO_QUESTION_YES")
                        S.AssassinCutsceneTriggered = true
                        quest:GiveHeroGold(-C.BAC_AssassinGoldAmount)
                        quest:GiveHeroExperience(C.EXPERIENCE_GRANT_SMALL)
                    else
                        ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_REPEAT_QUESTION_POOR")
                    end
                else
                    ok = SpeakWait(quest, me, "TEXT_QST_009_ASSASSIN1_REPEAT_QUESTION_NO")
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            quest:EntitySetFacingAngle(me, initialAngle, false)
            if not ok then me:ReleaseControl(); return end
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    if S.AssassinCutsceneTriggered or S.AssassinsUnderAttack then
        quest:ClearThingHasInformation(me)
        me:ReleaseControl()
        while me:IsAlive() do
            if not quest:NewScriptFrame() then return end
        end
        return
    end

    me:ReleaseControl()
end
