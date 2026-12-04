-- NOVI_Villager.lua
-- Entity script for NOVI_Villager (Oakvale villagers during intro)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_Villager (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001

local VillagerSpeechFemaleBad = {
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_40",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_50",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_FEMALE_60",
}

local VillagerSpeechMaleBad = {
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_40",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_50",
    "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS_MALE_60",
}

local VillagerSpeechFemaleBoth = {
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_FEMALE_40",
}

local VillagerSpeechMaleBoth = {
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_BOTH_DEEDS_MALE_40",
}

local VillagerSpeechFemaleGood = {
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_40",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_50",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_FEMALE_60",
}

local VillagerSpeechMaleGood = {
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_40",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_50",
    "TEXT_QST_048_VILLAGER_DONE_GOOD_DEEDS_MALE_60",
}

local VillagerSpeechFemaleNeither = {
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_10",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_20",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_30",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_40",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_FEMALE_50",
}

local VillagerSpeechMaleNeither = {
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_10",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_20",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_30",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_40",
    "TEXT_QST_048_VILLAGER_DONE_NO_DEEDS_MALE_50",
}

local function GetVillagerSpeechIndex(quest, list)
    local lastIdx = quest:GetStateInt("lastVillagerSpeechIdx") or -1
    local num = #list
    if num <= 1 then return list[1] end
    local chosen = math.random(1, num)
    if chosen == lastIdx then
        chosen = (chosen % num) + 1
    end
    quest:SetStateInt("lastVillagerSpeechIdx", chosen)
    return list[chosen]
end

local function AddBadDeed(quest, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    if badDeeds == 1 and goodDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        return
    end

    if not alreadyDone then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
    end
end

local heroDidHitMe = false

function Init(quest, me)
    quest:Log("NOVI_Villager: Init() started.")
    heroDidHitMe = false
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    local hero = quest:GetHero()
    if hero then
        quest:EntitySetThingAsAllyOfThing(me, hero)
    end
end

function Main(quest, me)
    quest:Log("NOVI_Villager: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local hero = quest:GetHero()
    local talkTimer = quest:GetStateInt("TalkIntermittentTimer")
    local isMale = (quest:EntityGetSex(me) == 1)

    while true do
        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            AddBadDeed(quest, BD_VIOLENCE)
            heroDidHitMe = true

            me:AcquireControl()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 then
                local attackKey = isMale and "TEXT_QST_048_VILLAGER_ATTACKED_MALE" or "TEXT_QST_048_VILLAGER_ATTACKED_FEMALE"
                me:Speak(hero, attackKey, 0, false, true, false)
                while me:IsPerformingTask() do
                    if not quest:NewScriptFrame(me) then break end
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()

        elseif me:IsTalkedToByHero() then
            local suffix = isMale and "_MALE" or "_FEMALE"
            me:AcquireControl()
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero)
            end

            local convoID = quest:StartAmbientConversation(me, hero)
            if heroDidHitMe then
                quest:AddLineToConversation(convoID, "TEXT_QST_048_VILLAGER_DONE_BAD_DEEDS" .. suffix, me, hero)
            else
                quest:AddLineToConversation(convoID, "TEXT_QST_048_VILLAGER_SPOKEN_TO" .. suffix, me, hero)
            end

            while quest:IsConversationActive(convoID) do
                if not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
            me:ReleaseControl()

        else
            if talkTimer and quest:GetTimer(talkTimer) <= 0 and math.random(1, 100) == 1 then
                if hero and quest:GetDistanceBetweenThings(me, hero) < 5.0 then
                    quest:SetTimer(talkTimer, 3)
                    local convoID = quest:StartAmbientConversation(me, hero)
                    local badDeeds = quest:GetStateInt("BadDeedsPerformed") or 0
                    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0
                    local list

                    if badDeeds == 0 and goodDeeds > 0 then
                        list = isMale and VillagerSpeechMaleGood or VillagerSpeechFemaleGood
                    elseif badDeeds > 0 and goodDeeds == 0 then
                        list = isMale and VillagerSpeechMaleBad or VillagerSpeechFemaleBad
                    elseif badDeeds > 0 and goodDeeds > 0 then
                        list = isMale and VillagerSpeechMaleBoth or VillagerSpeechFemaleBoth
                    else
                        list = isMale and VillagerSpeechMaleNeither or VillagerSpeechFemaleNeither
                    end

                    local speechTag = GetVillagerSpeechIndex(quest, list)
                    quest:AddLineToConversation(convoID, speechTag, me, hero)
                end
            end
        end

        if not quest:NewScriptFrame(me) then break end
    end
end
