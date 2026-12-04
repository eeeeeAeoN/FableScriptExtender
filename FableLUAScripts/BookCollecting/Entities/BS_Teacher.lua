-- BS_Teacher entity script for BookCollecting (ported from NScript::CV_BookCollectingScript::CBS_Teacher)

local BOOKS_MORALITY_REWARD = 0.02
local BOOKS_WANTED = 16
local BOOKS_ACCEPTED = 25
local BOOKS_COMMENT = 35
local BOOKS_IN_GAME = 40
local BAD_BOOKS_FOR_HAT = 6
local GOOD_BOOKS_FOR_HAT = 9

local EGP_BANDIT_CAMP = 700
local EGP_PRISON = 1250
local EGP_JACK_BOSS_FIGHT = 1700
local EGP_THE_ORACLE = 2300
local EGP_DRAGON_FIGHT = 2600

local OPINION_DEED_TYPE_SCRIPT_ACTION_NICE_SMALL = 44

local function AddGossip(quest, category, dialogue, village, faction)
    quest:AddRumourCategory(category)
    quest:AddNewRumourToCategory(category, dialogue)
    quest:AddGossipVillage(category, village)
    quest:AddGossipFactionToCategory(category, faction)
end

local function AdjustHeroReputation(quest, me, deed)
    local hero = quest:GetHero()
    quest:EntityPostOpinionDeedToRecipient(hero, deed, me)

    local count = 0
    while true do
        local kid = quest:GetThingWithScriptName("boy" .. count)
        if not kid or kid:IsNull() or not kid:IsAlive() then
            break
        end
        quest:EntityPostOpinionDeedToRecipient(hero, deed, kid)
        count = count + 1
    end

    count = 0
    while true do
        local kid = quest:GetThingWithScriptName("girl" .. count)
        if not kid or kid:IsNull() or not kid:IsAlive() then
            break
        end
        quest:EntityPostOpinionDeedToRecipient(hero, deed, kid)
        count = count + 1
    end
end

local function GetBookSpecificArgs(quest, book)
    local args = {}
    if book == 15 then
        local pos = quest:GetMasterGameState("PostSavePosition") or 0
        if pos <= EGP_PRISON then
            args["$ARG1"] = "TEXT_CS_B16_BOOK15_90D"
        elseif pos <= EGP_JACK_BOSS_FIGHT then
            args["$ARG1"] = "TEXT_CS_B16_BOOK15_90A"
        elseif pos <= EGP_THE_ORACLE then
            args["$ARG1"] = "TEXT_CS_B16_BOOK15_90B"
        elseif pos <= EGP_DRAGON_FIGHT then
            args["$ARG1"] = "TEXT_CS_B16_BOOK15_90C"
        else
            args["$ARG1"] = "TEXT_CS_B16_BOOK15_90B"
        end
    elseif book == 17 then
        if quest:GetHeroAttractiveness() <= 0.5 then
            args["$ARG1"] = "TEXT_CS_B16_BOOK17_20A"
        else
            args["$ARG1"] = "TEXT_CS_B16_BOOK17_20B"
        end
    elseif book == 19 then
        local pos = quest:GetMasterGameState("PostSavePosition") or 0
        if pos <= EGP_BANDIT_CAMP then
            args["$ARG1"] = "TEXT_CS_B16_BOOK19_80A"
        elseif not quest:GetMasterGameState("BanditCampTwinbladeKilled") then
            args["$ARG1"] = "TEXT_CS_B16_BOOK19_80B"
        else
            args["$ARG1"] = "TEXT_CS_B16_BOOK19_80C"
        end
    elseif book == 21 then
        local sol = quest:GetMasterGameState("TeddySolution") or ""
        args["$ARG1"] = "TEXT_CS_B16_BOOK21_20" .. sol
        args["$ARG2"] = "TEXT_CS_B16_BOOK21_30" .. sol
        if sol == "A" then
            args["$ARG3"] = "TEXT_CS_B16_BOOK21_40A"
        else
            args["$ARG3"] = "TEXT_CS_B16_BOOK21_40B"
        end
    elseif book == 22 then
        if quest:GetHeroScariness() > 0.5 then
            args["$ARG1"] = "TEXT_CS_B16_BOOK22_20B"
        else
            args["$ARG1"] = "TEXT_CS_B16_BOOK22_20A"
        end
    elseif book == 23 then
        local attr = quest:GetHeroAttractiveness()
        if attr < -0.5 then
            args["$ARG1"] = "TEXT_CS_B16_BOOK23_10A"
        elseif attr <= 0.5 then
            args["$ARG1"] = "TEXT_CS_B16_BOOK23_10B"
        else
            args["$ARG1"] = "TEXT_CS_B16_BOOK23_10C"
        end
    end
    return args
end

local function SpeakLine(quest, me, textKey, selectMethod)
    local hero = quest:GetHero()
    if (quest:GetHealth(me) or 0.0) > 0.0 and hero then
        me:Speak(hero, textKey, selectMethod or GROUP_SELECT_RANDOM_NO_REPEAT)
    end
end

local function AskForBook(quest, me, book, refuseLine)
    local given = false
    local question = "TEXT_QST_B16_OFFER_BOOK_" .. book
    local answer = quest:GiveHeroYesNoQuestion(question, "TEXT_OBJECT_HERO_ANSWER_YES", "TEXT_OBJECT_HERO_ANSWER_NO", "", true)

    if answer == 1 then
        quest:SetStateBool("ReadingBook", true)

        local bookDef = quest:GetStateString("BookDef_" .. book)
        quest:TakeObjectFromHero(bookDef)
        quest:SetStateBool("BookDonated_" .. book, true)
        given = true

        local donated = quest:GetStateInt("BooksDonated") + 1
        quest:SetStateInt("BooksDonated", donated)

        if book < BOOKS_WANTED then
            quest:SetStateInt("GoodBooksDonated", quest:GetStateInt("GoodBooksDonated") + 1)
            SpeakLine(quest, me, "TEXT_QST_B16_BOOK_ACCEPTED")
            quest:GiveHeroMorality(BOOKS_MORALITY_REWARD)
            AdjustHeroReputation(quest, me, OPINION_DEED_TYPE_SCRIPT_ACTION_NICE_SMALL)
        else
            SpeakLine(quest, me, "TEXT_QST_B16_BOOK_ACCEPTED_GRUDGINGLY")
        end

        local csargs = GetBookSpecificArgs(quest, book)
        local hero = quest:GetHero()

        quest:PauseAllNonScriptedEntities(false)
        if quest:IsInMovieSequence() then
            quest:EndMovieSequence()
        end
        me:ReleaseControl()

        quest:PlayCutscene("CS_SCHOOLBOOK_" .. book, { Hero = hero, Teacher = me }, {}, csargs, true)

        if not quest:GetStateBool("HatRewarded") then
            local goodDonated = quest:GetStateInt("GoodBooksDonated")
            local totalDonated = quest:GetStateInt("BooksDonated")
            if goodDonated >= GOOD_BOOKS_FOR_HAT then
                quest:PlayCutscene(
                    "CS_SCHOOLBOOK_TEACHER_GIVES_HAT",
                    { Hero = hero, Teacher = me },
                    {},
                    { ["$PRIZE"] = "OBJECT_HERO_HAT_WIZARD_GOOD" },
                    true
                )
                quest:SetStateBool("HatRewarded", true)
            elseif (totalDonated - goodDonated) >= BAD_BOOKS_FOR_HAT then
                quest:PlayCutscene(
                    "CS_SCHOOLBOOK_TEACHER_GIVES_HAT",
                    { Hero = hero, Teacher = me },
                    {},
                    { ["$PRIZE"] = "OBJECT_HERO_HAT_WIZARD_EVIL" },
                    true
                )
                quest:SetStateBool("HatRewarded", true)
            end
        elseif not quest:GetStateBool("KeyRewarded") then
            if quest:GetStateInt("BooksDonated") == BOOKS_ACCEPTED then
                quest:PlayCutscene(
                    "CS_SCHOOLBOOK_TEACHER_GIVES_KEY",
                    { Hero = hero, Teacher = me },
                    {},
                    { ["$PRIZE"] = "OBJECT_SILVER_KEY" },
                    true
                )
                quest:SetStateBool("KeyRewarded", true)
            end
        end

        quest:FadeScreenIn()
        quest:SetStateBool("ReadingBook", false)

        quest:SetStateInt("PendingReactionBook", book)
    else
        if book < BOOKS_WANTED then
            quest:SetStateInt("LastBookRequested", book)
            SpeakLine(quest, me, refuseLine)
        else
            SpeakLine(quest, me, "TEXT_QST_B16_BOOK_REFUSED_NEVER_MIND")
        end
    end

    return given
end

local function LookForBook(quest, me)
    local bookFound = -1
    local newBookFound = false
    local hero = quest:GetHero()
    local lastRequested = quest:GetStateInt("LastBookRequested")

    local i = 0
    while i < BOOKS_IN_GAME do
        if (i == BOOKS_WANTED or i == BOOKS_ACCEPTED or i == BOOKS_COMMENT) and bookFound >= 0 then
            break
        end

        local bookDef = quest:GetStateString("BookDef_" .. i)
        if quest:IsObjectInThingsPossession(bookDef, hero) then
            if i == lastRequested or quest:GetStateBool("BookDonated_" .. i) then
                if bookFound == -1 then
                    bookFound = -2
                end
            else
                if not newBookFound then
                    bookFound = i
                end
                if not quest:GetStateBool("BookOwned_" .. i) then
                    newBookFound = true
                    quest:SetStateBool("BookOwned_" .. i, true)
                end
            end
        end

        i = i + 1
    end

    if bookFound ~= -2 and bookFound < BOOKS_COMMENT then
        if bookFound == -1 then
            SpeakLine(quest, me, "TEXT_QST_B16_BOOK_NONE_FOUND")
        elseif bookFound >= BOOKS_ACCEPTED then
            SpeakLine(quest, me, "TEXT_QST_B16_BOOK_COMMENT_" .. (bookFound - BOOKS_ACCEPTED), GROUP_SELECT_NONE)
        else
            SpeakLine(quest, me, "TEXT_QST_B16_BOOK_REQUEST_" .. bookFound, GROUP_SELECT_NONE)
            AskForBook(quest, me, bookFound, "TEXT_QST_B16_BOOK_REFUSED")
        end
    else
        SpeakLine(quest, me, "TEXT_QST_B16_BOOK_NOT_FOUND")
    end
end

function Init(quest, me)
end

function Main(quest, me)
    quest:SetThingPersistent(me, true)

    local booksDonated = quest:GetStateInt("BooksDonated")
    local gossipState = quest:GetStateInt("GossipState")

    if booksDonated < 4 and gossipState == 0 then
        AddGossip(quest, "Book Collection - Need Books", "TEXT_AI_GOSSIP_BOOK_COLLECTION_NEED", "VILLAGE_BOWERSTONE_SLUMS", "FACTION_VILLAGERS")
        quest:SetStateInt("GossipState", 1)
    elseif booksDonated > 3 and gossipState == 1 then
        quest:RemoveRumourCategory("Book Collection - Need Books")
        quest:SetStateInt("GossipState", 2)
    elseif booksDonated > 9 and gossipState < 3 then
        AddGossip(quest, "Book Collection - Given Books", "TEXT_AI_GOSSIP_BOOK_COLLECTION_GIVEN", "VILLAGE_BOWERSTONE_SLUMS", "FACTION_VILLAGERS")
        quest:SetStateInt("GossipState", 3)
    end

    while quest:GetStateInt("BooksDonated") < BOOKS_ACCEPTED do
        if not quest:NewScriptFrame() then return end

        local tod = quest:GetTimeOfDay()
        local hasInfo = quest:GetStateBool("HasInformation")
        if hasInfo and (tod > 1615 or tod < 845) then
            quest:ClearThingHasInformation(me)
            quest:SetStateBool("HasInformation", false)
        elseif not hasInfo and tod > 845 and tod < 1615 then
            quest:SetThingHasInformation(me, false, false, true)
            quest:SetStateBool("HasInformation", true)
        end

        if quest:GetMasterGameState("HeroDollsScriptUsingTeacher") then
            while quest:GetMasterGameState("HeroDollsScriptUsingTeacher") do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetStateBool("HasInformation", false)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then
                    return
                end
            end
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if not quest:GetStateBool("DoneIntro") then
                if quest:GetMasterGameState("HeroExposedLadyGrey") then
                    SpeakLine(quest, me, "TEXT_QST_B16_INTRO_B", GROUP_SELECT_NONE)
                else
                    SpeakLine(quest, me, "TEXT_QST_B16_INTRO", GROUP_SELECT_NONE)
                end
                local activeQuest = quest:GetActiveQuestName()
                quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_BOOK_COLLECTION", activeQuest, false)
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_BOOK_COLLECTION_OBJECTIVE_01", "", "")
                quest:SetStateBool("DoneIntro", true)
            elseif quest:GetTimeOfDay() < 845 or quest:GetTimeOfDay() > 1615 then
                SpeakLine(quest, me, "TEXT_QST_B16_BOOK_WRONG_TIME")
            elseif quest:GetStateInt("LastBookRequested") >= 0 then
                SpeakLine(quest, me, "TEXT_QST_B16_BOOK_REQUEST_AGAIN")
                local lastBook = quest:GetStateInt("LastBookRequested")
                local lastDef = quest:GetStateString("BookDef_" .. lastBook)
                if quest:IsObjectInThingsPossession(lastDef, quest:GetHero()) then
                    if AskForBook(quest, me, lastBook, "TEXT_QST_B16_BOOK_REFUSE_AGAIN") then
                        quest:SetStateInt("LastBookRequested", -1)
                    else
                        LookForBook(quest, me)
                    end
                else
                    SpeakLine(quest, me, "TEXT_QST_B16_BOOK_LOST", GROUP_SELECT_NONE)
                    LookForBook(quest, me)
                end
            else
                SpeakLine(quest, me, "TEXT_QST_B16_BOOK_LOOK")
                LookForBook(quest, me)
            end

            if quest:IsInMovieSequence() then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
            me:ReleaseControl()
        end
    end

    -- All 25 accepted books donated: complete quest and offer final chat line
    quest:ClearThingHasInformation(me)
    quest:SetQuestAsCompleted(quest:GetActiveQuestName(), false, false, false)

    while quest:NewScriptFrame() do
        if quest:GetMasterGameState("HeroDollsScriptUsingTeacher") then
            while quest:GetMasterGameState("HeroDollsScriptUsingTeacher") do
                if not quest:NewScriptFrame() then return end
            end
        elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then
                    return
                end
            end
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            SpeakLine(quest, me, "TEXT_QST_B16_COMPLETE")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
        end
    end
end
