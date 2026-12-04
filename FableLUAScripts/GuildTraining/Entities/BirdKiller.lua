-- BirdKiller.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CBirdKiller)

local GUI_GoldPerBird = 5
local GUI_BirdGoldBonus = 20
local SCRIPT_AI_PRIORITY_HIGHEST = 5

function Init(quest, me)
end

function OnPersist(quest, me, context)
    local mode = quest:GetStateInt("BirdKiller_BirdMode") or 0
    mode = quest:PersistTransferInt(context, "BirdMode", mode)
    quest:SetStateInt("BirdKiller_BirdMode", mode)

    local birds = quest:GetStateInt("BirdKiller_CurrentBirds") or 0
    birds = quest:PersistTransferInt(context, "CurrentBirds", birds)
    quest:SetStateInt("BirdKiller_CurrentBirds", birds)
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end

    local hero = quest:GetHero()

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetAsKillable(me, false, true)
    me:SetFriendsWithEverythingFlag(true)

    local birdMode = quest:GetStateInt("BirdKiller_BirdMode") or 0
    local currentBirds = quest:GetStateInt("BirdKiller_CurrentBirds") or 0
    local haveChatted = false

    if birdMode < 3 then
        quest:SetThingHasInformation(me, false, true, false)
    else
        quest:ClearThingHasInformation(me)
    end

    if birdMode == 0 then
        local markers = quest:GetAllThingsWithScriptName("BirdMarker")
        if markers then
            for _, marker in ipairs(markers) do
                if marker then
                    local newBird = quest:CreateCreature("CREATURE_BIRD_GUILD_SPARROW", marker:GetPos(), "KillBird")
                    if newBird then
                        quest:SetThingPersistent(newBird, true)
                    end
                end
            end
        end
        quest:SetStateInt("CurrentBirdsKilled", 0)
        birdMode = 2
        quest:SetStateInt("BirdKiller_BirdMode", birdMode)
    end

    local birdTimer = quest:RegisterTimer()
    quest:SetTimer(birdTimer, 15)

    -- Mode 2: Offering sparrow quest
    while birdMode == 2 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(birdTimer)
            return
        end

        if quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(birdTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:AddLineToConversation(conv, "TEXT_QST_028_BIRD_KILLER_HELP", me, hero, false)
            quest:SetTimer(birdTimer, 15)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local ans
            if haveChatted then
                ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_028_BIRD_KILLER_REPEAT_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
            else
                haveChatted = true
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_BIRD_KILLER_GREET", 0)
                end
                ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_028_BIRD_KILLER_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
            end

            if ans == 1 then
                birdMode = 1
                quest:SetStateInt("BirdKiller_BirdMode", birdMode)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                me:ReleaseControl()
                quest:PlayCutscene("CS_GUILD_GULLS_INTRO", { HERO = hero, ME = me }, nil, nil, true)
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame(me) then
                        quest:DeregisterTimer(birdTimer)
                        return
                    end
                end
            else
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_BIRD_KILLER_REFUSE", 0)
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end
        end
    end

    -- Mode 1: Tracking sparrow kills
    while birdMode == 1 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(birdTimer)
            return
        end

        if quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(birdTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            if currentBirds > 0 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_BIRD_KILLER_ANY_MORE", me, hero, false)
            else
                quest:AddLineToConversation(conv, "TEXT_QST_028_BIRD_KILLER_ANY", me, hero, false)
            end
            quest:SetTimer(birdTimer, 15)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local newlyKilled = quest:GetStateInt("CurrentBirdsKilled") or 0
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)

            if newlyKilled == 1 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_BIRD_KILLER_ONE", me, hero, false)
                quest:Pause(1.0)
                quest:GiveHeroGold(GUI_GoldPerBird)
            elseif newlyKilled > 0 then
                quest:AddLineToConversation(conv, "TEXT_QST_028_BIRD_KILLER_MORE", me, hero, false)
                quest:Pause(1.0)
                quest:GiveHeroGold(newlyKilled * GUI_GoldPerBird)
            else
                quest:AddLineToConversation(conv, "TEXT_QST_028_BIRD_KILLER_NONE", me, hero, false)
            end

            if newlyKilled > 0 then
                currentBirds = currentBirds + newlyKilled
                quest:SetStateInt("BirdKiller_CurrentBirds", currentBirds)
                quest:SetStateInt("CurrentBirdsKilled", 0)
            end

            if currentBirds >= 7 then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0) > 0 then
                    me:Speak(hero, "TEXT_QST_028_BIRD_KILLER_DONE", 0)
                end
                quest:GiveHeroGold(GUI_BirdGoldBonus)
                birdMode = 3
                quest:SetStateInt("BirdKiller_BirdMode", birdMode)
                quest:ClearThingHasInformation(me)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            else
                local notDoneConv = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(notDoneConv, hero)
                quest:AddLineToConversation(notDoneConv, "TEXT_QST_028_BIRD_KILLER_NOT_DONE", me, hero, false)
            end
        end
    end

    -- Mode 3: Completed
    while birdMode == 3 do
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(birdTimer)
            return
        end

        if quest:IsDistanceBetweenThingsUnder(hero, me, 5.5) and quest:GetTimer(birdTimer) <= 0 then
            local conv = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(conv, hero)
            quest:AddLineToConversation(conv, "TEXT_QST_028_BIRD_KILLER_FINISHED", me, hero, false)
            quest:SetTimer(birdTimer, 15)
        end
    end

    quest:DeregisterTimer(birdTimer)
end
