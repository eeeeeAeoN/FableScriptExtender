-- ChickenMaster.lua
-- Entity script for ChickenMaster in OakBay
-- Port of NScript::CV_ChickenKickingScript::CChickenMaster

local HERO_ABILITY_HEAL_LIFE_SPELL  = 14
local GROUP_SELECT_NONE             = 0
local SCRIPT_AI_PRIORITY_HIGHEST    = 5

local CHK_LOW_PRIZE  = 50
local CHK_MID_PRIZE  = 150
local CHK_HIGH_PRIZE = 250

local HeroHasPlayed   = false
local HaveTalked      = false
local GhostChat       = false
local KickingChickens = false

function Init(quest, me)
    KickingChickens = false
end

function OnPersist(quest, me, context)
    HeroHasPlayed = quest:PersistTransferBool(context, "HeroHasPlayed", HeroHasPlayed)
    HaveTalked    = quest:PersistTransferBool(context, "HaveTalked",    HaveTalked)
    GhostChat     = quest:PersistTransferBool(context, "GhostChat",     GhostChat)
end

local function acquireControl(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) or not quest:IsAlive(me) then
            return false
        end
    end
    return true
end

local function isHitByHero(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function playCutscene(quest, me, cutsceneName, chicken, csargs)
    if quest:IsActiveThreadTerminating() then
        return false
    end

    me:ReleaseControl()

    local actors = { ORGANISER = me }
    local hero = quest:GetHero()
    if hero then
        actors.HERO = hero
    end
    if chicken and not chicken:IsNull() then
        actors.CHICKEN = chicken
    end

    quest:RunCutsceneWithSetup(cutsceneName, actors, nil, false, true, true, csargs)

    if quest:IsActiveThreadTerminating() or not quest:IsAlive(me) then
        return false
    end

    return acquireControl(quest, me)
end

local function speakMovie(quest, me, textKey)
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if (quest:GetHealth(me) or 0.0) > 0.0 then
        local hero = quest:GetHero()
        if hero then
            me:Speak(hero, textKey, GROUP_SELECT_NONE, false, true, false)
        end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return not quest:IsActiveThreadTerminating()
end

local function spawnSpectator(quest, markerName, defName)
    local marker = quest:GetThingWithScriptName(markerName)
    if marker and not marker:IsNull() then
        quest:CreateCreature(defName, marker:GetPos(), "Spectator")
    end
end

local function ensureSpectatorsCreated(quest)
    if quest:GetStateBool("KnowGhostHasGone") and not quest:GetStateBool("SpectatorsCreated") then
        if quest:IsActiveThreadTerminating() then return false end
        spawnSpectator(quest, "Spectator1", "CREATURE_OAKVALE_VILLAGER_MALE_UNEMPLOYED")
        spawnSpectator(quest, "Spectator2", "CREATURE_OAKVALE_VILLAGER_FEMALE_UNEMPLOYED")
        spawnSpectator(quest, "Spectator3", "CREATURE_OAKVALE_VILLAGER_MALE_UNEMPLOYED")
        quest:SetStateBool("SpectatorsCreated", true)
    end
    return true
end

local function waitAsideConversation(quest, me, chickenTimer, lineKey, beenHit)
    local hero = quest:GetHero()
    if not hero then return beenHit, true end

    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    local convoId = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(convoId, hero)
    quest:AddLineToConversation(convoId, lineKey, me, hero, false)

    quest:SetTimer(chickenTimer, 8)
    while quest:GetTimer(chickenTimer) > 0 do
        if beenHit or quest:GetStateBool("TalkedTo") then
            break
        end
        if not quest:NewScriptFrame(me) then
            return beenHit, false
        end
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if quest:IsActiveThreadTerminating() then return beenHit, false end
            quest:SetStateBool("TalkedTo", true)
        end
        if isHitByHero(me) then
            if quest:IsActiveThreadTerminating() then return beenHit, false end
            beenHit = true
        end
    end

    if quest:IsActiveThreadTerminating() then
        return beenHit, false
    end
    quest:SetTimer(chickenTimer, 15)
    return beenHit, true
end

local function runRound(quest, me)
    local chickensKickedID = quest:AddQuestInfoCounter("HUD_ICON_CHICKEN_BROWN", 5, 1.0)
    local totalScore = 0
    local highScoreID = quest:AddQuestInfoCounter("HUD_ICON_MULTI_ARROW", 0, 1.0)
    local scoreID = quest:AddQuestInfoCounter("HUD_ICON_ARROW", 0, 1.0)
    local currentHigh = quest:GetMasterGameState("MaxChickenKickingScore") or 0
    quest:UpdateQuestInfoCounter(highScoreID, currentHigh, -1)

    quest:DisplayQuestInfo(true)
    if not quest:Pause(1.0) then return false end

    local heroStart = quest:GetThingWithScriptName("CK_HeroStart")
    local hero = quest:GetHero()
    if hero and heroStart and not heroStart:IsNull() then
        quest:EntityTeleportToThing(hero, heroStart, false)
    end
    if hero then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end

    local totalKicked = 0
    while totalKicked < 5 do
        if not quest:NewScriptFrame(me) then return false end

        local chickenStart = quest:GetThingWithScriptName("CK_ChickenStart")
        local spawnPos = (chickenStart and not chickenStart:IsNull()) and chickenStart:GetPos() or me:GetPos()
        local chicken = quest:CreateCreature("CREATURE_KICKING_CHICKEN_01", spawnPos, "KickedChicken")
        if chicken and not chicken:IsNull() then
            quest:SetPlayerCreatureOnlyTarget(chicken)
            quest:SetIsPushableByHero(chicken, false)
        end

        quest:UpdateQuestInfoCounter(scoreID, totalScore, -1)
        quest:UpdateQuestInfoCounter(chickensKickedID, totalKicked, -1)
        quest:FadeScreenIn()

        if not quest:GetStateBool("InfoDisplayed") then
            if quest:IsActiveThreadTerminating() then return false end
            local tutKeys = {
                "TEXT_QST_B17_TUTORIAL_10",
                "TEXT_QST_B17_TUTORIAL_20",
                "TEXT_QST_B17_TUTORIAL_30",
            }
            for _, tutKey in ipairs(tutKeys) do
                quest:DisplayGameInfo(tutKey)
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) then return false end
                end
                if quest:IsActiveThreadTerminating() then return false end
            end
            quest:SetStateBool("InfoDisplayed", true)
        end

        quest:SetStateBool("ChickenLanded", false)
        while not quest:GetStateBool("ChickenLanded") do
            if not quest:NewScriptFrame(me) then return false end
        end
        if quest:IsActiveThreadTerminating() then return false end

        local cutsceneName = "CS_CHICKING_LANDED"
        local csargs = {}
        local distanceBand = quest:GetStateInt("DistanceBand") or 0

        if distanceBand == 4 then
            csargs["$LINE"] = "TEXT_QST_B17_MASTER_TOO_FAR_NEW"
            cutsceneName = "CS_CHICKING_MISSED"
        elseif distanceBand ~= 0 then
            if distanceBand == -1 then
                cutsceneName = "CS_CHICKING_FOWL"
            else
                local finalSector = quest:GetStateInt("FinalSector") or 0
                if finalSector == 1 then
                    if distanceBand == 3 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_FAR_LEFT_NEW"
                        totalScore = totalScore + 100
                    elseif distanceBand == 2 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_CENTRE_LEFT_NEW"
                        totalScore = totalScore + 50
                    elseif distanceBand == 1 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_FRONT_LEFT_NEW"
                        totalScore = totalScore + 25
                    end
                elseif finalSector == 2 then
                    if distanceBand == 3 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_FAR_CENTRE_NEW"
                        totalScore = totalScore + 10
                    elseif distanceBand == 2 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_CENTRE_CENTRE_NEW"
                        totalScore = totalScore + 25
                    elseif distanceBand == 1 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_NEAR_CENTRE_NEW"
                        totalScore = totalScore + 10
                    end
                elseif finalSector == 3 then
                    if distanceBand == 3 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_FAR_RIGHT_NEW"
                        totalScore = totalScore + 100
                    elseif distanceBand == 2 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_CENTRE_RIGHT_NEW"
                        totalScore = totalScore + 50
                    elseif distanceBand == 1 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_NEAR_RIGHT_NEW"
                        totalScore = totalScore + 25
                    end
                else
                    if finalSector ~= 0 then
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_NOWHERE"
                    else
                        csargs["$LINE"] = "TEXT_QST_B17_MASTER_OFF_COURSE"
                    end
                    cutsceneName = "CS_CHICKING_MISSED"
                end
            end
        else
            csargs["$LINE"] = "TEXT_QST_B17_MASTER_TOO_WEAK_NEW"
        end

        if not playCutscene(quest, me, cutsceneName, chicken, csargs) then
            return false
        end

        local kickedChicken = quest:GetThingWithScriptName("KickedChicken")
        if kickedChicken and not kickedChicken:IsNull() then
            quest:RemoveThing(kickedChicken, false, true)
        elseif chicken and not chicken:IsNull() then
            quest:RemoveThing(chicken, false, true)
        end
        quest:ResetPlayerCreatureOnlyTarget()
        totalKicked = totalKicked + 1
    end

    if quest:IsActiveThreadTerminating() then return false end

    quest:RemoveQuestInfoElement(scoreID)
    quest:RemoveQuestInfoElement(highScoreID)
    quest:RemoveQuestInfoElement(chickensKickedID)
    quest:ReturnAllConfiscatedItemsToHero()
    quest:SetHeroWillAsUsable(true)
    quest:SetTeleportingAsActive(true)

    quest:SetHackGameInfoFormattedString("TEXT_QST_B17_SCORE", { tostring(totalScore) })

    local endCutscene = "CS_CHICKING_END"
    local endArgs = {}
    local fScore = totalScore * 1.0
    local maxScore = quest:GetMasterGameState("MaxChickenKickingScore") or 0
    local prizesWon = quest:GetStateInt("PrizesWon") or 0

    if fScore >= CHK_HIGH_PRIZE then
        endArgs["$ANIM"] = "CHICK_KICK_HIGH"
        endArgs["$LOOP"] = "CHICK_KICK_HIGH_LOOP"
        if (prizesWon & 4) == 0 then
            quest:SetMasterGameState("MaxChickenKickingScore", totalScore)
            maxScore = totalScore
            quest:SetStateInt("PrizesWon", prizesWon | 4)
            endCutscene = "CS_CHICKING_TOPPRIZE"
        else
            if totalScore > maxScore then
                quest:SetMasterGameState("MaxChickenKickingScore", totalScore)
                maxScore = totalScore
                endArgs["$LINE"] = "TEXT_QST_B17_MASTER_TOP_PRIZE_AGAIN_HIGH"
            else
                endArgs["$LINE"] = "TEXT_QST_B17_MASTER_TOP_PRIZE_AGAIN"
            end
            endArgs["$PRIZE"] = "200"
        end
    elseif fScore >= CHK_MID_PRIZE then
        endArgs["$ANIM"] = "CHICK_KICK_HIGH"
        endArgs["$LOOP"] = "CHICK_KICK_HIGH_LOOP"
        if (prizesWon & 2) ~= 0 then
            if totalScore > maxScore then
                quest:SetMasterGameState("MaxChickenKickingScore", totalScore)
                maxScore = totalScore
                endArgs["$LINE"] = "TEXT_QST_B17_MASTER_MIDDLE_PRIZE_AGAIN_HIGH"
            else
                endArgs["$LINE"] = "TEXT_QST_B17_MASTER_MIDDLE_PRIZE_AGAIN"
            end
        else
            endArgs["$LINE"] = "TEXT_QST_B17_MASTER_MIDDLE_PRIZE_FIRST"
            quest:SetStateInt("PrizesWon", prizesWon | 2)
            endCutscene = "CS_CHICKING_MIDPRIZE"
        end
        endArgs["$PRIZE"] = "100"
    elseif fScore >= CHK_LOW_PRIZE then
        endArgs["$ANIM"] = "CHICK_KICK_MID"
        endArgs["$LOOP"] = "CHICK_KICK_MID_LOOP"
        if (prizesWon & 1) ~= 0 then
            if totalScore > maxScore then
                quest:SetMasterGameState("MaxChickenKickingScore", totalScore)
                maxScore = totalScore
                endArgs["$LINE"] = "TEXT_QST_B17_MASTER_LOW_PRIZE_AGAIN_HIGH"
            else
                endArgs["$LINE"] = "TEXT_QST_B17_MASTER_LOW_PRIZE_AGAIN"
            end
        else
            endArgs["$LINE"] = "TEXT_QST_B17_MASTER_LOW_PRIZE_FIRST"
            quest:SetStateInt("PrizesWon", prizesWon | 1)
            endCutscene = "CS_CHICKING_LOWPRIZE"
        end
        endArgs["$PRIZE"] = "50"
    else
        endArgs["$ANIM"] = "CHICK_KICK_LOW"
        endArgs["$LOOP"] = "CHICK_KICK_LOW_LOOP"
        if totalScore > maxScore then
            quest:SetMasterGameState("MaxChickenKickingScore", totalScore)
            maxScore = totalScore
            endArgs["$LINE"] = "TEXT_QST_B17_MASTER_NO_PRIZE_AGAIN_HIGH"
        else
            endArgs["$LINE"] = "TEXT_QST_B17_MASTER_NO_PRIZE_AGAIN"
        end
    end

    if totalScore == maxScore then
        if quest:IsActiveThreadTerminating() then
            quest:ClearHackGameInfoString()
            return false
        end
        quest:UpdateOnlineScore_ChickenKick(fScore)
    end

    local ok = playCutscene(quest, me, endCutscene, nil, endArgs)
    quest:ClearHackGameInfoString()
    return ok
end

local function runMain(quest, me, chickenTimer, controlTimer)
    if not acquireControl(quest, me) then return end

    quest:EntitySetAppearanceMorphSeed(me, 4)
    quest:SetThingHasInformation(me, false, false, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsKillable(me, false, true)

    local startPos = me:GetPos()
    quest:SetTimer(chickenTimer, 0)
    quest:SetTimer(controlTimer, 0)

    local beenHit = false

    if quest:GetStateBool("KnowGhostHasGone") then
        if quest:IsActiveThreadTerminating() then return end
        local mkOrg = quest:GetThingWithScriptName("MK_CK_ORG")
        if mkOrg and not mkOrg:IsNull() then
            quest:EntityTeleportToThing(me, mkOrg, false)
        end
    end

    -- Phase 1: Waiting for GhostFisherman to disappear
    while not quest:GetStateBool("KnowGhostHasGone") do
        if not quest:NewScriptFrame(me) then return end

        local hero = quest:GetHero()
        if hero
            and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5)
            and quest:GetDistanceBetweenThingAndPos(me, startPos) <= 6.0
            and quest:GetTimer(chickenTimer) <= 0
        then
            if quest:IsActiveThreadTerminating() then return end
            local lineKey = GhostChat
                and "TEXT_QST_B17_MASTER_EARLY_ASIDE_FIRST_POSTCHAT"
                or  "TEXT_QST_B17_MASTER_EARLY_ASIDE_FIRST_PRECHAT_10"
            local ok
            beenHit, ok = waitAsideConversation(quest, me, chickenTimer, lineKey, beenHit)
            if not ok then return end
        end

        if isHitByHero(me) or beenHit then
            if quest:IsActiveThreadTerminating() then return end
            beenHit = false
            if not playCutscene(quest, me, "CS_CHICKING_HITGUYTOP", nil, nil) then return end
            quest:SetStateBool("RanOff", true)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or quest:GetStateBool("TalkedTo") then
            if quest:IsActiveThreadTerminating() then return end
            quest:SetStateBool("TalkedTo", false)

            local activeQuest = quest:GetActiveQuestName()
            quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_CHICKEN_KICKING", activeQuest, false)
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_CHICKEN_KICKING_OBJECTIVE_01", "", "")

            local ghost = quest:GetThingWithScriptName("GhostFisherman")
            local ghostGone = (not ghost) or ghost:IsNull()

            if GhostChat then
                if ghostGone then
                    if not playCutscene(quest, me, "CS_CHICKING_INITIALWALK2", nil, nil) then return end
                    quest:SetStateBool("KnowGhostHasGone", true)
                    quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_CHICKEN_KICKING_OBJECTIVE_02", "", "")
                else
                    if not speakMovie(quest, me, "TEXT_QST_B17_MASTER_RETURN_MEETING") then return end
                end
            else
                GhostChat = true
                if ghostGone then
                    if not playCutscene(quest, me, "CS_CHICKING_INITIALWALK1", nil, nil) then return end
                    quest:SetStateBool("KnowGhostHasGone", true)
                    quest:SetQuestCardObjective(quest:GetActiveQuestName(), "TEXT_QUEST_CHICKEN_KICKING_OBJECTIVE_02", "", "")
                else
                    if not speakMovie(quest, me, "TEXT_QST_B17_MASTER_INITIAL_MEETING") then return end
                end
            end
        end
    end

    if not quest:NewScriptFrame(me) then return end
    local targetPosition = quest:GetThingWithScriptName("MK_CK_ORG")

    -- Phase 2: Running the Chicken Kicking Competition
    while not quest:IsActiveThreadTerminating() do
        local hero = quest:GetHero()
        if hero
            and targetPosition and not targetPosition:IsNull()
            and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5)
            and quest:IsDistanceBetweenThingsUnder(targetPosition, me, 6.0)
            and quest:GetTimer(chickenTimer) <= 0
        then
            if quest:IsActiveThreadTerminating() then return end
            local ok
            beenHit, ok = waitAsideConversation(quest, me, chickenTimer, "TEXT_QST_B17_MASTER_GAME_ASIDE", beenHit)
            if not ok then return end
        end

        if isHitByHero(me) or beenHit or quest:GetStateBool("SpectatorsUnderAttack") then
            if quest:IsActiveThreadTerminating() then return end
            quest:SetStateBool("SpectatorsUnderAttack", false)
            beenHit = false
            if not playCutscene(quest, me, "CS_CHICKING_HITGUYBOTTOM", nil, nil) then return end
            quest:SetStateBool("RanOff", true)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or quest:GetStateBool("TalkedTo") then
            if quest:IsActiveThreadTerminating() then return end
            quest:SetStateBool("TalkedTo", false)
            KickingChickens = false

            if HaveTalked then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if (quest:GetHealth(me) or 0.0) > 0.0 then
                    local currentHero = quest:GetHero()
                    if currentHero then
                        me:Speak(currentHero, "TEXT_QST_B17_MASTER_GREETING_RETURN", GROUP_SELECT_NONE, false, true, false)
                    end
                end

                if quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end

                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_B17_GREETING_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )

                if quest:IsActiveThreadTerminating() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    return
                end

                if ans == 1 then
                    if quest:GetHeroGold() >= 50 then
                        local startLine = HeroHasPlayed
                            and "TEXT_QST_B17_MASTER_START_KICKING_RETURN"
                            or  "TEXT_QST_B17_MASTER_START_KICKING"
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            local currentHero = quest:GetHero()
                            if currentHero then
                                me:Speak(currentHero, startLine, GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                        if quest:IsActiveThreadTerminating() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            return
                        end
                        HeroHasPlayed = true
                        quest:FadeScreenOut(0.5, 0.5)
                        if not ensureSpectatorsCreated(quest) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            return
                        end
                        quest:ConfiscateAllHeroWeapons()
                        quest:SetHeroWillAsUsable(false)
                        quest:SetTeleportingAsActive(false)
                        quest:GiveHeroGold(-50)
                        KickingChickens = true
                    else
                        if (quest:GetHealth(me) or 0.0) > 0.0 then
                            local currentHero = quest:GetHero()
                            if currentHero then
                                me:Speak(currentHero, "TEXT_QST_B17_MASTER_NO_MONEY", GROUP_SELECT_NONE, false, true, false)
                            end
                        end
                    end
                else
                    if (quest:GetHealth(me) or 0.0) > 0.0 then
                        local currentHero = quest:GetHero()
                        if currentHero then
                            me:Speak(currentHero, "TEXT_QST_B17_MASTER_DONT_KICK", GROUP_SELECT_NONE, false, true, false)
                        end
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if quest:IsActiveThreadTerminating() then return end
            else
                HaveTalked = true
                if me:IsPerformingTask() and targetPosition and not targetPosition:IsNull()
                    and quest:IsDistanceBetweenThingsOver(targetPosition, me, 6.0)
                then
                    me:ClearCommands()
                    if not speakMovie(quest, me, "TEXT_QST_B17_MASTER_QUICK_WALK") then return end
                    quest:FadeScreenOut(0.5, 0.5)
                    quest:EntityTeleportToThing(me, targetPosition, false)
                    if not ensureSpectatorsCreated(quest) then return end
                else
                    quest:FadeScreenOut(0.5, 0.5)
                    if not ensureSpectatorsCreated(quest) then return end
                    if targetPosition and not targetPosition:IsNull() then
                        quest:EntityTeleportToThing(me, targetPosition, false)
                    end
                end

                if quest:StartCutscene({ HERO = quest:GetHero(), ORGANISER = me }, {}, true) then
                    quest:RunCutscene("CS_CHICKING_INTRO", true, false)
                    quest:FadeScreenIn()

                    local ans = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_B17_GREETING_QUESTION",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )

                    if ans == 1 then
                        if quest:GetHeroGold() >= 50 then
                            quest:RunCutscene("CS_CHICKING_START", true, false)
                            HeroHasPlayed = true
                            quest:ConfiscateAllHeroWeapons()
                            quest:SetHeroWillAsUsable(false)
                            quest:SetTeleportingAsActive(false)
                            quest:GiveHeroGold(-50)
                            KickingChickens = true
                        else
                            quest:RunCutscene("CS_CHICKING_NOCASH", true, false)
                        end
                    else
                        quest:RunCutscene("CS_CHICKING_NOKICK", true, false)
                    end

                    quest:EndCutscene()
                end
                if not acquireControl(quest, me) then return end
            end

            if KickingChickens then
                if not runRound(quest, me) then return end
            end
        end

        if not quest:NewScriptFrame(me) then return end
    end
end

function Main(quest, me)
    local chickenTimer = quest:RegisterTimer()
    local controlTimer = quest:RegisterTimer()
    runMain(quest, me, chickenTimer, controlTimer)
    me:ReleaseControl()
    quest:DeregisterTimer(controlTimer)
    quest:DeregisterTimer(chickenTimer)
end
