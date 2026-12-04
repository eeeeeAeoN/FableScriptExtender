-- HobbeToothContest.lua
-- Main quest script for Q_HobbeToothContest
-- Port of NScript::CQ_HobbeToothContestScript

Quest = nil

local QUEST_NAME = "Q_HobbeToothContest"

-- Constants from main.def
local HT_CONTEST_NAKED_BOAST_COST        = 200
local HT_CONTEST_NAKED_BOAST_REWARD      = 400
local HT_CONTEST_NO_DAMAGE_BOAST_COST    = 100
local HT_CONTEST_NO_DAMAGE_BOAST_REWARD  = 600
local HT_CONTEST_NO_WEAPONS_BOAST_COST   = 100
local HT_CONTEST_NO_WEAPONS_BOAST_REWARD = 800
local HOB_KILL_MORE_HOBBES_BOAST_COST    = 150
local HOB_KILL_MORE_HOBBES_BOAST_REWARD  = 500

local HOB_TOTAL_TIME                     = 210
local HOB_BOAST_HOBBE_MANY               = 10
local HOB_RENOWN_AWARD_SUCCESS           = 25
local HOB_RENOWN_AWARD_DRAW              = -5
local HOB_RENOWN_AWARD_LOST              = -25

local HERO_ABILITY_HEAL_LIFE_SPELL       = 14
local GROUP_SELECT_NONE                  = 0

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:AddQuestRegion(QUEST_NAME, "OrchardFarm")

    Quest:SetStateInt("NumberOfHobbesInTotal", 0)
    Quest:SetStateInt("NumberOfHobbeTeethCollectedByHero", 0)
    Quest:SetStateInt("NumberOfHobbeTeethCollectedByWhisper", 0)
    Quest:SetStateInt("NumberOfHobbeTeethNeeded", 8)

    Quest:SetStateBool("CS_IntroDone", false)
    Quest:SetStateBool("CS_OutroBegin", false)
    Quest:SetStateBool("DrinkingHobbesNotHit", true)
    Quest:SetStateBool("MissionSucceeded", false)
    Quest:SetStateBool("MissionFailed", false)
    Quest:SetStateBool("WhisperOrFarmerHit", false)
    Quest:SetStateBool("QuestStartScreenShown", false)

    local commentTimerID = Quest:RegisterTimer()
    Quest:SetTimer(commentTimerID, 0)
    Quest:SetStateInt("WhisperCommentTimerID", commentTimerID)

    Quest:SetMasterGameState("HobbeContestKillMoreHobbes", false)

    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED", 1, HT_CONTEST_NAKED_BOAST_COST, HT_CONTEST_NAKED_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE", 3, HT_CONTEST_NO_DAMAGE_BOAST_COST, HT_CONTEST_NO_DAMAGE_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NOWEAPONS", 6, HT_CONTEST_NO_WEAPONS_BOAST_COST, HT_CONTEST_NO_WEAPONS_BOAST_REWARD, false, "", 0)
    Quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_KILLMOREHOBBES", 28, HOB_KILL_MORE_HOBBES_BOAST_COST, HOB_KILL_MORE_HOBBES_BOAST_REWARD, false, "", 0)
end

function OnPersist(questObject, context)
    Quest = questObject
    local val = Quest:GetStateBool("QuestStartScreenShown") or false
    val = Quest:PersistTransferBool(context, "QuestStartScreenShown", val)
    Quest:SetStateBool("QuestStartScreenShown", val)
end

function DisplayTimer(quest)
    local hobbeTimerID = quest:RegisterTimer()
    quest:SetTimer(hobbeTimerID, HOB_TOTAL_TIME)

    quest:DisplayQuestInfo(true)
    local timerUIID = quest:AddQuestInfoTimer(hobbeTimerID, "HUD_CLOCK_ICON", 1.0)
    local heroScoreUIID = quest:AddQuestInfoCounter("HUD_HERO_ICON", 0, 1.0)
    local whisperScoreUIID = quest:AddQuestInfoCounter("HUD_WHISPER_ICON", 0, 1.0)

    local whisperCheatTimerID = quest:RegisterTimer()
    quest:SetTimer(whisperCheatTimerID, 10)
    local inRegion = true

    local function cleanup()
        quest:DeregisterTimer(whisperCheatTimerID)
        quest:DeregisterTimer(hobbeTimerID)
    end

    while (quest:GetTimer(hobbeTimerID) or 0) > 0 do
        if not quest:NewScriptFrame() then
            cleanup()
            return
        end

        local heroScore = quest:GetStateInt("NumberOfHobbeTeethCollectedByHero") or 0
        local whisperScore = quest:GetStateInt("NumberOfHobbeTeethCollectedByWhisper") or 0
        quest:UpdateQuestInfoCounter(heroScoreUIID, heroScore, -1)
        quest:UpdateQuestInfoCounter(whisperScoreUIID, whisperScore, -1)

        if not quest:IsLevelLoaded("OrchardFarmEast") then
            if inRegion then
                quest:SetTimer(whisperCheatTimerID, 5)
                inRegion = false
            end
            if (quest:GetTimer(whisperCheatTimerID) or 0) <= 0 then
                quest:SetStateInt("NumberOfHobbeTeethCollectedByWhisper", whisperScore + 1)
                quest:SetTimer(whisperCheatTimerID, 5)
            end
        else
            if not inRegion then
                inRegion = true
            end
        end
    end

    while not quest:IsLevelLoaded("OrchardFarmEast") do
        if not quest:NewScriptFrame() then
            cleanup()
            return
        end
    end

    quest:RemoveQuestInfoElement(timerUIID)
    quest:RemoveQuestInfoElement(whisperScoreUIID)
    quest:RemoveQuestInfoElement(heroScoreUIID)
    quest:DisplayQuestInfo(false)

    cleanup()
end

function WatchForTermination(quest)
    while not quest:GetStateBool("MissionFailed") and not quest:GetStateBool("MissionSucceeded") do
        if not quest:NewScriptFrame() then return end
    end

    local activeName = quest:GetActiveQuestName()
    if quest:GetStateBool("MissionSucceeded") then
        quest:SetQuestAsCompleted(activeName, true, true, false)
    else
        quest:SetQuestAsFailed(activeName, true, "TEXT_QST_035_QUEST_FAILED", true)
    end

    quest:DeactivateQuestLater(activeName, 0)
    quest:DisplayQuestInfo(false)
end

function CheckToSeeIfWhisperHit(quest)
    local whisper = quest:GetThingWithScriptName("Q_HobbeToothWhisper")
    while not whisper or whisper:IsNull() do
        if not quest:NewScriptFrame() then return end
        whisper = quest:GetThingWithScriptName("Q_HobbeToothWhisper")
    end

    while whisper and not whisper:IsNull() and whisper:IsAlive() and not quest:GetStateBool("CS_OutroBegin") do
        quest:ModifyThingHealth(whisper, 1.0, false)

        local hitByHero = whisper:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (whisper:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not whisper:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            quest:EntitySetInFaction(whisper, "FACTION_HERO")
            local hero = quest:GetHero()
            local convID = quest:AddNewConversation(whisper, false, false)
            quest:AddPersonToConversation(convID, hero)
            quest:AddLineToConversation(convID, "TEXT_QST_035_WHISPER_HIT_ME_10", whisper, hero, false)
            if not quest:Pause(3.0) then return end
        end

        if not quest:NewScriptFrame() then return end
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main() starting.")

    Quest:AddEntityBinding("Q_HobbeToothHobbe",   "HobbeToothContest/Entities/Q_HobbeToothHobbe")
    Quest:AddEntityBinding("Q_HobbeToothWhisper", "HobbeToothContest/Entities/Q_HobbeToothWhisper")
    Quest:AddEntityBinding("OrchardFarmFarmer",   "HobbeToothContest/Entities/OrchardFarmFarmer")
    Quest:AddEntityBinding("DrinkingHobbe",       "HobbeToothContest/Entities/DrinkingHobbe")
    Quest:AddEntityBinding("DrinkersReactMarker", "HobbeToothContest/Entities/DrinkersReactMarker")
    Quest:AddEntityBinding("SpawnNewHobbe",       "HobbeToothContest/Entities/SpawnNewHobbe")
    Quest:AddEntityBinding("HobbeBarrel",         "HobbeToothContest/Entities/HobbeBarrel")
    Quest:FinalizeEntityBindings()

    Quest:SetQuestCardObjective(Quest:GetActiveQuestName(), "TEXT_QUEST_HOBBE_CONTEST_OBJECTIVE_01", "", "Greatwood")

    while not Quest:IsLevelLoaded("OrchardFarmEast") do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:CreateThread("WatchForTermination")
    Quest:CreateThread("CheckToSeeIfWhisperHit")

    local whisperStart = Quest:GetThingWithScriptName("WhisperStart")
    local startPos = whisperStart and not whisperStart:IsNull() and whisperStart:GetPos() or Quest:GetHero():GetPos()
    local localWhisper = Quest:CreateCreature("CREATURE_RIVAL_HERO_WHISPER_HOBBE_TEETH_CONTEST", startPos, "Q_HobbeToothWhisper")

    local farmer = Quest:GetThingWithScriptName("OrchardFarmFarmer")
    local mkHeroStart = Quest:GetThingWithScriptName("MK_HTC_HEROSTART")

    while true do
        local hero = Quest:GetHero()
        local nearStart = hero and mkHeroStart and not mkHeroStart:IsNull()
            and Quest:IsDistanceBetweenThingsUnder(mkHeroStart, hero, 8.0)
        if nearStart or Quest:GetStateBool("WhisperOrFarmerHit") then
            break
        end
        if not Quest:NewScriptFrame() then return end
    end

    Quest:SetQuestCardObjective(Quest:GetActiveQuestName(), "TEXT_QUEST_HOBBE_CONTEST_OBJECTIVE_02", "", "Greatwood")

    if Quest:GetStateBool("WhisperOrFarmerHit") and farmer and not farmer:IsNull() and farmer:IsAlive() then
        while not farmer:AcquireControl(4) do
            if not Quest:NewScriptFrame() or not farmer:IsAlive() then break end
        end
        Quest:StartMovieSequence()
        Quest:PauseAllNonScriptedEntities(true)
        if (Quest:GetHealth(farmer) or 0.0) > 0.0 then
            local hero = Quest:GetHero()
            if hero then
                farmer:Speak(hero, "TEXT_QST_035_FARMER_ON_HIT", GROUP_SELECT_NONE, false, true, false)
            end
        end
        Quest:PauseAllNonScriptedEntities(false)
        Quest:EndMovieSequence()
        farmer:ReleaseControl()
    end

    local hero = Quest:GetHero()
    local introActors = {
        HERO    = hero,
        WHISPER = localWhisper,
        FARMER  = farmer,
    }
    if Quest:StartCutscene(introActors, {}, true) then
        Quest:RunCutscene("CS_HOBBESTOOTH_INTRO", true, false)
        Quest:FixMovieSequenceCamera(false)
        Quest:EndCutscene()
    end

    if not Quest:GetStateBool("QuestStartScreenShown") then
        Quest:KickOffQuestStartScreen(Quest:GetActiveQuestName(), true, false)
        Quest:SetStateBool("QuestStartScreenShown", true)
    end

    Quest:SetStateBool("CS_IntroDone", true)
    if not Quest:Pause(3.0) then return end

    DisplayTimer(Quest)

    Quest:SetStateBool("CS_OutroBegin", true)
    -- Yield two frames so OrchardFarmFarmer and Q_HobbeToothWhisper exit and release control cleanly
    if not Quest:NewScriptFrame() then return end
    if not Quest:NewScriptFrame() then return end

    Quest:FadeScreenOut(0.5, 0.5)
    if not Quest:Pause(1.0) then return end

    local allHobbes = Quest:GetAllThingsWithScriptName("Q_HobbeToothHobbe")
    for _, hobbe in ipairs(allHobbes) do
        if hobbe and not hobbe:IsNull() and hobbe:IsAlive() then
            Quest:RemoveThing(hobbe, false, true)
        end
    end

    local heroScore = Quest:GetStateInt("NumberOfHobbeTeethCollectedByHero") or 0
    local whisperScore = Quest:GetStateInt("NumberOfHobbeTeethCollectedByWhisper") or 0

    if (whisperScore + HOB_BOAST_HOBBE_MANY) < heroScore then
        Quest:SetMasterGameState("HobbeContestKillMoreHobbes", true)
    end

    local outroMacro
    local wonContest = false
    local renownAward = HOB_RENOWN_AWARD_LOST
    if heroScore > whisperScore then
        outroMacro = "CS_HOBBESTEETH_OUTRO_WON"
        wonContest = true
        renownAward = HOB_RENOWN_AWARD_SUCCESS
    elseif heroScore == whisperScore then
        outroMacro = "CS_HOBBESTEETH_OUTRO_DRAW"
        renownAward = HOB_RENOWN_AWARD_DRAW
    else
        outroMacro = "CS_HOBBESTEETH_OUTRO_LOST"
        renownAward = HOB_RENOWN_AWARD_LOST
    end

    hero = Quest:GetHero()
    local outroActors = {
        HERO    = hero,
        FARMER  = farmer,
        WHISPER = localWhisper,
    }
    if Quest:StartCutscene(outroActors, {}, true) then
        Quest:RunCutscene(outroMacro, true, false)
        Quest:FixMovieSequenceCamera(false)
        Quest:EndCutscene()
    end

    if localWhisper and not localWhisper:IsNull() then
        Quest:RemoveThing(localWhisper, false, true)
    end

    if wonContest then
        Quest:SetStateBool("MissionSucceeded", true)
    else
        Quest:SetStateBool("MissionFailed", true)
    end

    Quest:GiveHeroRenownPoints(renownAward)
end
