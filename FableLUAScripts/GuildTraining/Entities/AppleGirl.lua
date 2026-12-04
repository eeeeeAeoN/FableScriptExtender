-- AppleGirl.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CAppleGirl)

local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
end

function OnPersist(quest, me, context)
    local mode = quest:GetStateInt("AppleGirl_AppleMode") or 0
    mode = quest:PersistTransferInt(context, "AppleMode", mode)
    quest:SetStateInt("AppleGirl_AppleMode", mode)

    local apples = quest:GetStateInt("AppleGirl_CurrentApples") or 0
    apples = quest:PersistTransferInt(context, "CurrentApples", apples)
    quest:SetStateInt("AppleGirl_CurrentApples", apples)
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end

    local hero = quest:GetHero()

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then return end
    end

    me:SetFriendsWithEverythingFlag(true)
    quest:EntitySetAsKillable(me, false, true)

    local village = quest:GetNearestWithDefName(me, "VILLAGE_GUILD_COMPLEX_INSIDE")
    if village then
        quest:EntityAttachToVillage(me, village)
    end

    local appleMode = quest:GetStateInt("AppleGirl_AppleMode") or 0
    local currentApples = quest:GetStateInt("AppleGirl_CurrentApples") or 0
    local childAppleMode = false
    local haveChatted = false

    quest:SetStateInt("AppleGirl_AppleMode", appleMode)
    quest:SetStateInt("AppleGirl_CurrentApples", currentApples)

    local ambientTimer = quest:RegisterTimer()
    quest:SetTimer(ambientTimer, 15)
    if appleMode < 2 then
        quest:SetThingHasInformation(me, false, true, false)
    else
        quest:ClearThingHasInformation(me)
    end

    -- Mode 0: Waiting for hero to agree to find apples
    while appleMode == 0 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(ambientTimer)
            return
        end

        if quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(ambientTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:AddLineToConversation(conv, "TEXT_QST_028_APPLEGIRL_HELP", me, hero, false)
            quest:SetTimer(ambientTimer, 15)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ans
            if haveChatted then
                ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_028_APPLEGIRL_QUESTION_AGAIN",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
            else
                haveChatted = true
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPLEGIRL_CHAT", 0)
                end
                ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_028_APPLEGIRL_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
            end

            if ans == 1 then
                appleMode = 1
                quest:SetStateInt("AppleGirl_AppleMode", appleMode)
                if quest:IsQuestActive("Q_GuildTrainingPreMelee") then
                    childAppleMode = true
                end
            else
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_APPLEGIRL_IMPLORE", 0)
                end
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    -- Mode 1: Collecting 4 apples
    while appleMode == 1 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(ambientTimer)
            return
        end

        if childAppleMode and not quest:IsQuestActive("Q_GuildTrainingPreMelee") then
            quest:DeregisterTimer(ambientTimer)
            quest:RemoveThing(me, false, true)
            return
        end

        if quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(ambientTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            if currentApples > 0 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPLEGIRL_MORE_APPLES", me, hero, false)
            else
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPLEGIRL_ANY_APPLES", me, hero, false)
            end
            quest:SetTimer(ambientTimer, 15)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local applesGiven = 0
            while quest:IsObjectInHeroPossession("OBJECT_APPLE_RED_01") and (applesGiven + currentApples) < 4 do
                applesGiven = applesGiven + 1
                quest:TakeObjectFromHero("OBJECT_APPLE_RED_01")
                if quest:IsActiveThreadTerminating() then
                    quest:DeregisterTimer(ambientTimer)
                    return
                end
            end

            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            if applesGiven == 1 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPLEGIRL_ONE_MORE_APPLE", me, hero, false)
            elseif applesGiven > 0 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPLEGIRL_MANY_MORE_APPLES", me, hero, false)
            else
                quest:AddLineToConversation(conv, "TEXT_QST_028_APPLEGIRL_NO_MORE_APPLES", me, hero, false)
            end
            quest:Pause(1.0)

            currentApples = currentApples + applesGiven
            quest:SetStateInt("AppleGirl_CurrentApples", currentApples)

            if applesGiven > 0 then
                if currentApples == 1 or currentApples == 2 or currentApples == 3 then
                    local statusConv = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(statusConv, hero)
                    if currentApples == 1 then
                        quest:AddLineToConversation(statusConv, "TEXT_QST_028_APPLEGIRL_THREE_NEEDED", me, hero, false)
                    elseif currentApples == 2 then
                        quest:AddLineToConversation(statusConv, "TEXT_QST_028_APPLEGIRL_TWO_NEEDED", me, hero, false)
                    else
                        quest:AddLineToConversation(statusConv, "TEXT_QST_028_APPLEGIRL_ONE_NEEDED", me, hero, false)
                    end
                    quest:Pause(1.0)
                elseif currentApples >= 4 then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    if (quest:GetHealth(me) or 0) > 0 then
                        me:Speak(hero, "TEXT_QST_028_APPLEGIRL_THANKS", 0)
                    end
                    quest:GiveHeroObject("OBJECT_PIE_BLUEBERRY_01", -1, false)
                    appleMode = 2
                    quest:SetStateInt("AppleGirl_AppleMode", appleMode)
                    quest:ClearThingHasInformation(me)
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                end
            end
        end
    end

    -- Mode 2: Completed
    while appleMode == 2 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(ambientTimer)
            return
        end

        if childAppleMode and not quest:IsQuestActive("Q_GuildTrainingPreMelee") then
            quest:DeregisterTimer(ambientTimer)
            quest:RemoveThing(me, false, true)
            return
        end

        if quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(ambientTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:AddLineToConversation(conv, "TEXT_QST_028_APPLEGIRL_THANKS_AGAIN", me, hero, false)
            quest:SetTimer(ambientTimer, 15)
        end
    end

    quest:DeregisterTimer(ambientTimer)
end
