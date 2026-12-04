-- Magicman entity script (ported from NScript::CV_BordelloScript::CMagicman)

local GROUP_SELECT_NONE            = 0
local ENTITY_MOVE_WALK             = 0
local HERO_ABILITY_HEAL_LIFE_SPELL = 0xE

local DoneToutIntro   = false
local MentionedPimpHat = false

function Init(quest, me)
    quest:SetThingHasInformation(me, true, false, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    DoneToutIntro = false
    MentionedPimpHat = false
end

function OnPersist(quest, me, context)
    DoneToutIntro = quest:PersistTransferBool(context, "DoneToutIntro", DoneToutIntro)
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function BeginOwnerScene(quest, me)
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
    quest:CameraUseCameraPoint("CAM_B_OWNER", me, -1.0, 0, -1)
    return true
end

local function EndOwnerScene(quest)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

local function SpeakIfAlive(quest, me, target, key)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(target, key, GROUP_SELECT_NONE, false, true, false)
    end
end

function Main(quest, me)
    local S = BordelloState
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    S.ActorBoss = me

    if S.PlayerOwned then
        me:ReleaseControl()
        quest:RemoveThing(me, false, true)
        return
    end

    local turnAndFaceTimer = quest:RegisterTimer()
    local talkOutLoudTimer = quest:RegisterTimer()
    quest:SetTimer(talkOutLoudTimer, 40)

    local nextLine    = 1
    local outLoudLine = 1
    local homePos     = me:GetHomePos()

    local function TickSharedBehavior()
        if S.PlayerOwned then
            return "REMOVE"
        end

        if quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.0 and not me:IsPerformingScriptTask() then
            me:MoveToPosition_NonBlocking(homePos, 1.0, ENTITY_MOVE_WALK, false, true)
        end

        local targeted = quest:GetHeroTargetedThing()
        local isTargetingMe = (targeted and not targeted:IsNull() and targeted == me)
        if not S.BeerSetToDPad and isTargetingMe then
            S.BeerSetToDPad = true
            quest:SetPreferredQuickAccessItem("OBJECT_BEER_TANKARD", 2, 1000000)
            quest:CreateThread("WatchForHeroLeavingRegionWithBeer")
        elseif S.BeerSetToDPad and not isTargetingMe then
            S.BeerSetToDPad = false
        end

        local hero = quest:GetHero()
        if quest:GetTimer(turnAndFaceTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 8.0) then
            quest:SetTimer(turnAndFaceTimer, 4)
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        end

        if quest:GetTimer(talkOutLoudTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            local tag = "TEXT_QST_B13_MAGICMAN_TALKING_OUT_LOUD_0" .. outLoudLine
            if not quest:TextEntryExists(tag) then
                outLoudLine = 1
                tag = "TEXT_QST_B13_MAGICMAN_TALKING_OUT_LOUD_01"
            end
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, tag, me, hero, false)
            outLoudLine = outLoudLine + 1
            quest:SetTimer(talkOutLoudTimer, 30)
        end

        if IsHitByHeroNonHeal(me) then
            if BeginOwnerScene(quest, me) then
                local tag = S.IsHeroDressedAsLady(quest)
                    and "TEXT_QST_B13_MAGICMAN_ATTACKED_FEMALE"
                    or  "TEXT_QST_B13_MAGICMAN_ATTACKED_MALE"
                SpeakIfAlive(quest, me, hero, tag)
                EndOwnerScene(quest)
            end
        elseif me:MsgIsPresentedWithItem("OBJECT_BEER_TANKARD") then
            if BeginOwnerScene(quest, me) then
                if S.BeersDrunk >= 0 and S.BeersDrunk <= 4 then
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_BEER" .. (S.BeersDrunk + 1) .. S.GetHeroStatusTextTag(quest))
                elseif S.BeersDrunk == 5 then
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_BEER6" .. S.GetHeroStatusTextTag(quest))
                    if S.HeroFoundDeedsLocation then
                        S.PlayCutscene(quest, "CS_BORDELLO_MAGICIANDRUNK_QUICKIE", false)
                    else
                        S.PlayCutscene(quest, "CS_BORDELLO_MAGICIANDRUNK", false)
                        S.HeroFoundDeedsLocation = true
                    end
                    if not S.HeroTricking then
                        S.HeroPartying = true
                    end
                else
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_BEERTOOMUCH")
                    quest:GiveHeroObject("OBJECT_BEER_TANKARD", -1, true)
                end
                S.BeersDrunk = S.BeersDrunk + 1
                EndOwnerScene(quest)
            end
        end

        return "OK"
    end

    while not S.HeroTricking and me:IsAlive() do
        local st = TickSharedBehavior()
        if st == "REMOVE" then
            quest:DeregisterTimer(turnAndFaceTimer)
            quest:DeregisterTimer(talkOutLoudTimer)
            me:ReleaseControl()
            quest:RemoveThing(me, false, true)
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if BeginOwnerScene(quest, me) then
                local hero = quest:GetHero()
                if S.IsHeroDressedAsLady(quest) then
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_PIMPING")
                elseif not DoneToutIntro then
                    DoneToutIntro = true
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_TOUTING")
                elseif not MentionedPimpHat and quest:IsWearingClothingItem("OBJECT_HERO_HAT_PIMP") then
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_PIMP_HAT")
                    MentionedPimpHat = true
                else
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_CHATTER_0" .. nextLine)
                    nextLine = (nextLine % 4) + 1
                end
                EndOwnerScene(quest)
            end
        end

        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(turnAndFaceTimer)
            quest:DeregisterTimer(talkOutLoudTimer)
            me:ReleaseControl()
            return
        end
    end

    while S.HeroTricking and me:IsAlive() do
        local st = TickSharedBehavior()
        if st == "REMOVE" then
            quest:DeregisterTimer(turnAndFaceTimer)
            quest:DeregisterTimer(talkOutLoudTimer)
            me:ReleaseControl()
            quest:RemoveThing(me, false, true)
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if BeginOwnerScene(quest, me) then
                local hero = quest:GetHero()
                if not S.IsHeroDressedAsLady(quest) then
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_TOUTING")
                elseif S.IsHeroWearingBeard(quest) then
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_BEARD_LADY")
                elseif S.IsHeroWearingAnyTash(quest) then
                    SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_BEARD_LADY_MOUSTACHE")
                else
                    SpeakIfAlive(quest, me, me, "TEXT_QST_B13_MAGICMAN_LOVELY_SKIN")
                    if not quest:IsWearingClothingItem("OBJECT_HERO_HAT_WHOREWIG") then
                        SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_BAD_HAIR")
                    else
                        SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_LOVELY_HAIR")
                        local ans = quest:GiveHeroYesNoQuestion(
                            "TEXT_QST_B13_MAGICMAN_PARTY",
                            "TEXT_OBJECT_HERO_ANSWER_YES",
                            "TEXT_OBJECT_HERO_ANSWER_NO",
                            ""
                        )
                        if ans == 1 then
                            SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_HORNY")
                            quest:GiveHeroGold(1000)
                            quest:SetNumberOfTimesHeroHasHadSex(quest:GetNumberOfTimesHeroHasHadSex() + 1)
                            quest:SetCutsceneSkippable(false)
                            if S.HeroFoundDeedsLocation then
                                S.PlayCutscene(quest, "CS_BORDELLO_MAGICIANSEX_QUICKIE", true)
                            else
                                S.PlayCutscene(quest, "CS_BORDELLO_MAGICIANSEX", true)
                                S.HeroFoundDeedsLocation = true
                            end
                            quest:SetCutsceneSkippable(true)
                            S.HeroPartying = true
                            S.HeroFoundDeedsLocation = true
                            quest:SetHeroAsHavingHadGaySex(true)
                        else
                            SpeakIfAlive(quest, me, hero, "TEXT_QST_B13_MAGICMAN_REJECTED")
                        end
                    end
                end
                EndOwnerScene(quest)
            end
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(turnAndFaceTimer)
    quest:DeregisterTimer(talkOutLoudTimer)
    me:ReleaseControl()
end
