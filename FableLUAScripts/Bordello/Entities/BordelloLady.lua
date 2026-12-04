-- BordelloLady entity script (ported from NScript::CV_BordelloScript::CBordelloLady)

local GROUP_SELECT_NONE            = 0
local ENTITY_MOVE_WALK             = 0
local HERO_ABILITY_HEAL_LIFE_SPELL = 0xE

local WalkingDownstairs = false
local PartiedAlready    = false
local HaveTalked        = false
local NoLongerWorking   = false
local Name              = ""
local GoldRequired      = 0

local GOLD_PRICES = {
    POLLY    = 50,
    AMELIA   = 100,
    LUCREZIA = 200,
    SOPHIA   = 1000,
    HEDWIG   = 2000,
}

local function GetLHTSTag(ending)
    return "TEXT_QST_B13_" .. Name .. "_" .. ending
end

function Init(quest, me)
    WalkingDownstairs = false
    PartiedAlready = false
    HaveTalked = false
    NoLongerWorking = false
    Name = me:GetDataString()
    GoldRequired = GOLD_PRICES[Name] or 0

    if not BordelloState.BecomeNunnery then
        quest:SetThingHasInformation(me, true, false, false)
    end
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetOpinionReactionMask(me, "OPINION_REACTION_MASK_DONT_SCREAM")
end

function OnPersist(quest, me, context)
    PartiedAlready = quest:PersistTransferBool(context, "PartiedAlready", PartiedAlready)
    HaveTalked     = quest:PersistTransferBool(context, "HaveTalked",     HaveTalked)
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function SpeakIfAlive(quest, me, key)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), key, GROUP_SELECT_NONE, false, true, false)
    end
end

function Main(quest, me)
    local S = BordelloState
    quest:SetCreatureBrain(me, "BRAIN_PASSIVE_OVERRIDE")
    quest:SetWanderCentrePoint(me, me:GetHomePos())
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, 16.0)
    quest:SetScriptingStateGroup(me, 4)

    while me:IsAlive() do
        local village = S.BordelloVillage
        local crimeKnown = (village and not village:IsNull()) and quest:IsReportedOrUnreportedCrimeKnown(village) or false

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and not crimeKnown then
            S.ActorWhore = nil
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end
            end
            me:ClearCommands()

            if S.BecomeNunnery then
                SpeakIfAlive(quest, me, GetLHTSTag("HAPPY"))
            elseif S.HeroWorksInBrothel(quest) and not S.PlayerOwned then
                SpeakIfAlive(quest, me, GetLHTSTag("MAGICIAN_HINT"))
            elseif S.PlayerOwned then
                SpeakIfAlive(quest, me, GetLHTSTag("PARTY_FREE"))
                local ans = quest:GiveHeroYesNoQuestion(
                    GetLHTSTag("PARTY_FREE_QUESTION"),
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans == 1 then
                    SpeakIfAlive(quest, me, GetLHTSTag("PARTY_FREE_FOLLOW_ME"))
                    S.ActorWhore = me
                    S.CutsceneArgs["$SEXTALK"] = "TEXT_CS_B13_SEX_" .. Name .. "_BOSS"
                    S.CutsceneArgs["$ENDLINE"] = GetLHTSTag("PARTY_FREE_FINISHING_UP")
                    quest:SetCutsceneSkippable(false)
                    local cs = (Name == "HEDWIG")
                        and "CS_BORDELLO_PAYINGFORSEX_QUICKIE_HEDWIG"
                        or  "CS_BORDELLO_PAYINGFORSEX_QUICKIE"
                    S.PlayCutscene(quest, cs, true)
                    quest:SetCutsceneSkippable(true)
                    PartiedAlready = true
                    S.HeroPartying = true
                    quest:SetNumberOfTimesHeroHasHadSex(quest:GetNumberOfTimesHeroHasHadSex() + 1)
                    quest:SetHeroAsHavingHadSex(true)
                    WalkingDownstairs = true
                else
                    SpeakIfAlive(quest, me, GetLHTSTag("PARTY_FREE_DECLINED"))
                end
            else
                if not HaveTalked then
                    SpeakIfAlive(quest, me, GetLHTSTag("PARTY_PAID_INTRODUCTION"))
                    HaveTalked = true
                elseif PartiedAlready then
                    SpeakIfAlive(quest, me, GetLHTSTag("PARTY_AGAIN"))
                else
                    SpeakIfAlive(quest, me, GetLHTSTag("PARTY_PAID_REMINDER"))
                end

                local ans = quest:GiveHeroYesNoQuestion(
                    GetLHTSTag("PARTY_PAID_QUESTION"),
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans == 1 then
                    if quest:GetHeroGold() < GoldRequired then
                        SpeakIfAlive(quest, me, GetLHTSTag("PARTY_PAID_TOO_EXPENSIVE"))
                    else
                        SpeakIfAlive(quest, me, GetLHTSTag("PARTY_PAID_FOLLOW_ME"))
                        quest:GiveHeroGold(-GoldRequired)
                        S.ActorWhore = me
                        S.CutsceneArgs["$SEXTALK"] = "TEXT_CS_B13_SEX_" .. Name
                        S.CutsceneArgs["$ENDLINE"] = GetLHTSTag("PARTY_PAID_PLEASED")
                        quest:SetCutsceneSkippable(false)
                        if S.HadSex then
                            local cs = (Name == "HEDWIG")
                                and "CS_BORDELLO_PAYINGFORSEX_QUICKIE_HEDWIG"
                                or  "CS_BORDELLO_PAYINGFORSEX_QUICKIE"
                            S.PlayCutscene(quest, cs, true)
                        else
                            local cs = (Name == "HEDWIG")
                                and "CS_BORDELLO_PAYINGFORSEX_HEDWIG"
                                or  "CS_BORDELLO_PAYINGFORSEX"
                            S.PlayCutscene(quest, cs, true)
                            S.HadSex = true
                        end
                        quest:SetCutsceneSkippable(true)
                        PartiedAlready = true
                        S.HeroPartying = true
                        quest:SetNumberOfTimesHeroHasHadSex(quest:GetNumberOfTimesHeroHasHadSex() + 1)
                        quest:SetHeroAsHavingHadSex(true)
                        WalkingDownstairs = true
                    end
                else
                    SpeakIfAlive(quest, me, GetLHTSTag("PARTY_PAID_DECLINED"))
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            if WalkingDownstairs then
                local homePos = me:GetHomePos()
                while quest:GetDistanceBetweenThingAndPos(me, homePos) > 2.0 do
                    me:MoveToPosition_NonBlocking(homePos, 1.0, ENTITY_MOVE_WALK, false, true)
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        me:ReleaseControl()
                        return
                    end
                end
                WalkingDownstairs = false
            end
            me:ReleaseControl()
        end

        if not NoLongerWorking and S.BecomeNunnery then
            NoLongerWorking = true
            quest:ClearThingHasInformation(me)
            quest:EntitySetPersonalityOverrideByString(me, "OPINION_PERSONALITY_EX_PROSTITUTE")
        end

        if IsHitByHeroNonHeal(me) then
            S.ActorWhore = nil
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then return end
            end
            me:ClearCommands()
            me:PlayAnimation_NonBlocking("ST_OPINION_FEAR_IDLE_COWERING", false, true, true)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    me:ReleaseControl()
                    return
                end
            end
            me:ReleaseControl()
        end

        if not quest:NewScriptFrame() then break end
    end
end
