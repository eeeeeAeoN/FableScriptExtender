-- Q_HobbeToothHobbe.lua
-- Entity script for Q_HobbeToothHobbe in OrchardFarmEast (HobbeToothContest)
-- Port of NScript::CQ_HobbeToothContestScript::CQ_HobbeToothHobbe + HeroKilledHobbe / WhisperKilledHobbe

local function PlayWhisperScoreComment(quest, scoreKeyPrefix, heroScore, whisperScore)
    local timerID = quest:GetStateInt("WhisperCommentTimerID") or -1
    if timerID < 0 or (quest:GetTimer(timerID) or 0) > 0 then
        return
    end
    quest:SetTimer(timerID, 5)

    local whisper = quest:GetThingWithScriptName("Q_HobbeToothWhisper")
    if not whisper or whisper:IsNull() or not whisper:IsAlive() then
        return
    end

    local suffix
    if math.random(0, 2) ~= 0 then
        suffix = (math.random(0, 1) == 0) and "RANDOM1_10" or "RANDOM2_10"
    else
        if heroScore > whisperScore then
            suffix = (math.random(0, 1) == 0) and "AHEAD1_10" or "AHEAD2_10"
        elseif heroScore == whisperScore then
            suffix = (math.random(0, 1) == 0) and "EQUAL1_10" or "EQUAL2_10"
        else
            suffix = (math.random(0, 1) == 0) and "BEHIND1_10" or "BEHIND2_10"
        end
    end

    local hero = quest:GetHero()
    local convID = quest:AddNewConversation(whisper, false, false)
    quest:AddPersonToConversation(convID, hero)
    quest:AddLineToConversation(convID, "TEXT_QST_035_" .. scoreKeyPrefix .. "_" .. suffix, whisper, hero, false)
end

function Init(quest, me)
end

function OnPredicateFail(quest, me)
    if quest:GetStateBool("CS_OutroBegin") then
        return
    end

    local heroScore = quest:GetStateInt("NumberOfHobbeTeethCollectedByHero") or 0
    local whisperScore = quest:GetStateInt("NumberOfHobbeTeethCollectedByWhisper") or 0

    if me:MsgIsKilledBy("Q_HobbeToothWhisper") then
        whisperScore = whisperScore + 1
        quest:SetStateInt("NumberOfHobbeTeethCollectedByWhisper", whisperScore)
        PlayWhisperScoreComment(quest, "WHISPER_ENEMY_SCORE", heroScore, whisperScore)
    else
        heroScore = heroScore + 1
        quest:SetStateInt("NumberOfHobbeTeethCollectedByHero", heroScore)
        PlayWhisperScoreComment(quest, "WHISPER_HERO_SCORE", heroScore, whisperScore)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then
        if not me:IsAlive() or me:IsDead() then
            OnPredicateFail(quest, me)
        end
        return
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then
            if not me:IsAlive() or me:IsDead() then
                OnPredicateFail(quest, me)
            end
            return
        end
    end

    OnPredicateFail(quest, me)
end
