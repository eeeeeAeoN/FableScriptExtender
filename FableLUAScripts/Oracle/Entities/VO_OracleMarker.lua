-- VO_OracleMarker entity script (ported from NScript::CV_OracleScript::CVO_OracleMarker)

local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5

local PEOPLE_SUBJECTS = {
    "WHISPER",
    "THERESA",
    "GUILDMASTER",
    "THUNDER",
    "BRIAR",
    "SCYTHE",
    "MAZE",
    "ARCHEOLOGIST",
}

local LEGENDS_SUBJECTS = {
    "DEMON_DOORS",
    "NECROPOLIS",
    "SHIP_DROWNED",
    "SINGING_SWORD",
    "SKORM_AVO",
}

local HISTORY_SUBJECTS = {
    "ARCHON",
    "HOOK_COAST",
    "JACK",
    "NOSTRO",
    "ORACLE",
    "PROPHETS",
    "SNOWSPIRE",
}

local CREATURES_SUBJECTS = {
    "BALVERINES",
    "KRAKENS",
    "SANDGOOSE",
    "SCREAMERS",
    "SUMMONERS",
}

local TimesPlayedYCat           = 0
local TimesPlayedMCat           = 0
local TimesPlayedCCat           = 0
local TimesPlayedACat           = 0
local HaveBeenToldHowToInteract = false

function Init(quest, me)
    TimesPlayedYCat           = 0
    TimesPlayedMCat           = 0
    TimesPlayedCCat           = 0
    TimesPlayedACat           = 0
    HaveBeenToldHowToInteract = false
end

function OnPersist(quest, me, context)
    TimesPlayedACat           = quest:PersistTransferInt(context,  "TimesPlayedACat",           TimesPlayedACat)
    TimesPlayedCCat           = quest:PersistTransferInt(context,  "TimesPlayedCCat",           TimesPlayedCCat)
    TimesPlayedMCat           = quest:PersistTransferInt(context,  "TimesPlayedMCat",           TimesPlayedMCat)
    TimesPlayedYCat           = quest:PersistTransferInt(context,  "TimesPlayedYCat",           TimesPlayedYCat)
    HaveBeenToldHowToInteract = quest:PersistTransferBool(context, "HaveBeenToldHowToInteract", HaveBeenToldHowToInteract)
end

local function SpeakWait(quest, speaker, hero, key, method)
    if speaker and not speaker:IsNull() and quest:GetHealth(speaker) > 0.0 and hero and not hero:IsNull() then
        speaker:Speak(hero, key, method, false, true, false)
        while speaker:IsPerformingScriptTask() do
            if not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    if not HaveBeenToldHowToInteract then
        for _ = 1, 5 do
            if not quest:NewScriptFrame() then return end
        end
        quest:FadeScreenIn()
        quest:DisplayGameInfo("TEXT_QST_B20_ORACLE_TUTORIAL")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
        HaveBeenToldHowToInteract = true
    end

    local oracleY = quest:GetThingWithScriptName("OracleY")
    local hasOracleControl = false
    if oracleY and not oracleY:IsNull() then
        hasOracleControl = oracleY:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST)
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 4.0) then
            while true do
                if not quest:NewScriptFrame() then
                    if hasOracleControl and oracleY and not oracleY:IsNull() then oracleY:ReleaseControl() end
                    return
                end

                local expr = quest:MsgOnExpressionPerformed()
                if expr == "EXPRESSION_Y" or expr == "EXPRESSION_M"
                   or expr == "EXPRESSION_C" or expr == "EXPRESSION_A" then
                    hero = quest:GetHero()
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)

                    if oracleY and not oracleY:IsNull() and hero and not hero:IsNull() then
                        quest:EntitySetFacingAngleTowardsThing(oracleY, hero, false)
                    end

                    quest:FixMovieSequenceCamera(true)
                    local cam = quest:GetThingWithScriptName("Cam_ForSymbols")
                    local camTarget = (oracleY and not oracleY:IsNull()) and oracleY or me
                    if cam and not cam:IsNull() and camTarget and not camTarget:IsNull() then
                        quest:CameraUseCameraPoint(cam, camTarget, -1.0, 0, -1)
                    end

                    local category, subject, isFirst
                    if expr == "EXPRESSION_Y" then
                        category = "PEOPLE"
                        subject  = PEOPLE_SUBJECTS[(TimesPlayedYCat % 8) + 1]
                        if subject == "WHISPER" and quest:GetMasterGameState("WhisperKilledByHero") then
                            subject = PEOPLE_SUBJECTS[2]
                            TimesPlayedYCat = 1
                        end
                        if subject == "THERESA" and quest:GetMasterGameState("JackBossBattleResult") == 1 then
                            subject = PEOPLE_SUBJECTS[3]
                            TimesPlayedYCat = 2
                        end
                        TimesPlayedYCat = TimesPlayedYCat + 1
                        isFirst = (TimesPlayedYCat == 1)
                    elseif expr == "EXPRESSION_M" then
                        category = "LEGENDS"
                        subject  = LEGENDS_SUBJECTS[(TimesPlayedMCat % 5) + 1]
                        TimesPlayedMCat = TimesPlayedMCat + 1
                        isFirst = (TimesPlayedMCat == 1)
                    elseif expr == "EXPRESSION_A" then
                        category = "HISTORY"
                        subject  = HISTORY_SUBJECTS[(TimesPlayedACat % 7) + 1]
                        TimesPlayedACat = TimesPlayedACat + 1
                        isFirst = (TimesPlayedACat == 1)
                    else
                        category = "CREATURES"
                        subject  = CREATURES_SUBJECTS[(TimesPlayedCCat % 5) + 1]
                        TimesPlayedCCat = TimesPlayedCCat + 1
                        isFirst = (TimesPlayedCCat == 1)
                    end

                    local ok = true
                    if isFirst then
                        ok = SpeakWait(quest, oracleY, hero, "TEXT_QST_B20_" .. category .. "_INTRO", GROUP_SELECT_NONE)
                    end
                    if ok then
                        ok = SpeakWait(quest, oracleY, hero, "TEXT_QST_B20_TELL_YOU", GROUP_SELECT_RANDOM_NO_REPEAT)
                    end
                    if ok then
                        ok = SpeakWait(quest, oracleY, hero, "TEXT_QST_B20_" .. category .. "_" .. subject .. "_TITLE", GROUP_SELECT_NONE)
                    end
                    if ok then
                        ok = SpeakWait(quest, oracleY, hero, "TEXT_QST_B20_" .. category .. "_" .. subject, GROUP_SELECT_NONE)
                    end

                    quest:FixMovieSequenceCamera(false)
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    if not ok then
                        if hasOracleControl and oracleY and not oracleY:IsNull() then oracleY:ReleaseControl() end
                        return
                    end
                end

                hero = quest:GetHero()
                if not hero or hero:IsNull() or not quest:IsDistanceBetweenThingsUnder(me, hero, 4.0) then
                    break
                end
            end
        end

        if not quest:NewScriptFrame() then
            if hasOracleControl and oracleY and not oracleY:IsNull() then oracleY:ReleaseControl() end
            return
        end
    end
end
