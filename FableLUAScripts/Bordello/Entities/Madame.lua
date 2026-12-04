-- Madame entity script (ported from NScript::CV_BordelloScript::CMadame)

local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local HERO_ABILITY_HEAL_LIFE_SPELL  = 0xE

local DoneIntro        = false
local MentionedNunnery = false

function Init(quest, me)
    DoneIntro = false
    MentionedNunnery = false
end

function OnPersist(quest, me, context)
    DoneIntro = quest:PersistTransferBool(context, "DoneIntro", DoneIntro)
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function BeginMadamScene(quest, me)
    local hero = quest:GetHero()
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)
    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    quest:Pause(1.0)
    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    if not quest:NewScriptFrame() then
        quest:FixMovieSequenceCamera(false)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        return false
    end
    quest:CameraUseCameraPoint("CAM_B_MADAM", me, -1.0, 0, -1)
    return true
end

local function EndMadamScene(quest)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

local function SpeakIfAlive(quest, me, key, method)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), key, method or GROUP_SELECT_NONE, false, true, false)
    end
end

function Main(quest, me)
    local S = BordelloState
    if not S.BecomeNunnery then
        quest:SetThingHasInformation(me, true, false, false)
    end
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    S.ActorMadam = me

    local turnAndFaceTimer = quest:RegisterTimer()
    quest:SetTimer(turnAndFaceTimer, 2)

    if not DoneIntro then
        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        S.CutsceneArgs["$LADYINTRO"] = S.IsHeroDressedAsLady(quest)
            and "TEXT_CS_B13_INTRO_HEROLADY_10"
            or  "TEXT_CS_B13_INTRO_10"
        S.PlayCutscene(quest, "CS_BORDELLO_INTRO", false)
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        DoneIntro = true
    end

    local nextLine = 1
    while not S.PlayerOwned and me:IsAlive() do
        local hero = quest:GetHero()
        if quest:GetTimer(turnAndFaceTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 8.0) then
            quest:SetTimer(turnAndFaceTimer, 4)
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        end

        if me:MsgIsPresentedWithItem("OBJECT_BEER_TANKARD") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_GIVEN_BEER")
            quest:GiveHeroObject("OBJECT_BEER_TANKARD", -1, true)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

        elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not S.HeroTricking and S.IsHeroDressedAsLady(quest) then
                if BeginMadamScene(quest, me) then
                    SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_WORK_QUESTION")
                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B13_MADAME_WORK_QUESTION_TEXT",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans == 1 then
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_HERO_JOINED")
                        S.HeroTricking = true
                    else
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_HERO_DECLINED")
                    end
                    EndMadamScene(quest)
                end
            elseif quest:IsObjectInThingsPossession("OBJECT_DEEDS_BORDELLO", hero) then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                S.PlayCutscene(quest, "CS_BORDELLO_MAGICIAN_LEAVES", false)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                S.PlayerOwned = true
                local house = quest:GetThingWithScriptName("BordelloHouse")
                if house and not house:IsNull() then
                    quest:SetHouseOwnedByPlayer(house, true, true)
                end
                break
            elseif S.HeroWorksInBrothel(quest) then
                if BeginMadamScene(quest, me) then
                    SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_HERO_EARN_SOME")
                    EndMadamScene(quest)
                end
            else
                if BeginMadamScene(quest, me) then
                    SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_CHIT_CHAT_0" .. nextLine)
                    nextLine = (nextLine % 5) + 1
                    EndMadamScene(quest)
                end
            end

        elseif IsHitByHeroNonHeal(me) then
            if BeginMadamScene(quest, me) then
                SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_ATTACKED" .. S.GetHeroStatusTextTag(quest), GROUP_SELECT_RANDOM_NO_REPEAT)
                EndMadamScene(quest)
            end
        end

        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(turnAndFaceTimer)
            me:ReleaseControl()
            return
        end
    end

    while S.PlayerOwned and me:IsAlive() do
        local hero = quest:GetHero()
        if quest:GetTimer(turnAndFaceTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 8.0) then
            quest:SetTimer(turnAndFaceTimer, 4)
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if BeginMadamScene(quest, me) then
                if S.BecomeNunnery then
                    SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_NUNNERY_THANKYOU")
                elseif S.IsHeroDressedAsLady(quest) then
                    if not S.HeroTricking then
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_WORK_QUESTION")
                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_B13_MADAME_WORK_QUESTION_TEXT",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans == 1 then
                            SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_HERO_JOINED_OWNED")
                            S.HeroTricking = true
                        else
                            SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_HERO_DECLINED")
                        end
                    else
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_HERO_EARN_SOME")
                    end
                else
                    if not MentionedNunnery then
                        MentionedNunnery = true
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_BECOME_NUNNERY")
                    else
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_BECOME_NUNNERY_REPEAT", GROUP_SELECT_RANDOM_NO_REPEAT)
                    end

                    local ans1 = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B13_MADAME_BECOME_NUNNERY_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if ans1 == 1 then
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_BECOME_NUNNERY_SURE")
                        local ans2 = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_B13_MADAME_BECOME_NUNNERY_SURE_QUESTION",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans2 == 1 then
                            SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_BECOME_NUNNERY_THANKS")
                            quest:TakeObjectFromHero("OBJECT_DEEDS_BORDELLO")
                            local house = quest:GetThingWithScriptName("BordelloHouse")
                            if house and not house:IsNull() then
                                quest:SetHouseOwnedByPlayer(house, false, false)
                            end
                            S.BecomeNunnery = true
                            quest:ClearThingHasInformation(me)
                            quest:GiveHeroRenownPoints(100)
                            quest:GiveHeroMorality(0.2)
                        else
                            SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_BECOME_NUNNERY_RECONSIDER")
                        end
                    else
                        SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_BECOME_NUNNERY_DECLINED")
                    end
                end
                EndMadamScene(quest)
            end
        elseif IsHitByHeroNonHeal(me) then
            if BeginMadamScene(quest, me) then
                SpeakIfAlive(quest, me, "TEXT_QST_B13_MADAME_ATTACKED_PIMP", GROUP_SELECT_RANDOM_NO_REPEAT)
                EndMadamScene(quest)
            end
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(turnAndFaceTimer)
    me:ReleaseControl()
end
