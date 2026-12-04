-- LadyGrey entity script (ported from NScript::CV_MayorsInvitationScript::CLadyGrey)

local SCRIPT_AI_PRIORITY_HIGH    = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local PredicateFailed = false

function Init(quest, me)
    PredicateFailed = false
    quest:EntitySetAsKillable(me, false, true)
    quest:SetThingPersistent(me, true)
end

function OnPredicateFail(quest, me)
    if PredicateFailed then return end
    PredicateFailed = true
    if me:MsgIsKilledBy("") then
        MayorsInvitationState.MissionFailed = true
    end
end

local function CheckAlive(quest, me)
    if me:MsgIsKilledBy("") then
        OnPredicateFail(quest, me)
        return false
    end
    return me:IsAlive()
end

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function BeginScene(quest, me)
    local hero = quest:GetHero()
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    if hero and not hero:IsNull() then
        if not Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST) then
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            return false, nil
        end
    end

    me:ReleaseControl()
    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then
        if hero and not hero:IsNull() then hero:ReleaseControl() end
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        return false, nil
    end

    return true, hero
end

local function EndScene(quest, me, hero, restoreHighPriority)
    if hero and not hero:IsNull() then hero:ReleaseControl() end
    me:ReleaseControl()
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if restoreHighPriority then
        return Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH)
    end
    return true
end

local function PlaySceneCutscene(quest, me, hero, cutsceneDef, csargs)
    local actors = { LADY = me }
    if hero and not hero:IsNull() then actors.HERO = hero end
    quest:PlayCutscene(cutsceneDef, actors, {}, csargs or {}, true)
end

local function CompleteNecklaceTurnIn(quest, me, hero)
    local S = MayorsInvitationState
    quest:TakeObjectFromHero("OBJECT_LADY_GREY_STOLEN_NECKLACE")
    if quest:GetMasterGameState("KilledThunder") then
        S.HeroHasDefeatedThunder = true
        PlaySceneCutscene(quest, me, hero, "CS_INVITATION_THUNDER_DEAD")
    else
        PlaySceneCutscene(quest, me, hero, "CS_INVITATION_THUNDER_START")
    end
    S.HeroReturnedFromParanoidQuest = true
    S.WhichQuest = 5
    quest:CreateThread("MonitorThunderHeroDuel")
end

function Main(quest, me)
    local S = MayorsInvitationState

    quest:SetThingHasInformation(me, false, true, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_VIGNETTE")

    if not quest:NewScriptFrame() then return end
    if not CheckAlive(quest, me) then return end

    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end

    if quest:GetMasterGameState("StruckDealWithLadyGrey") then
        S.WhichQuest = 5
    end

    if S.WhichQuest == 5 and not S.HeroHasDefeatedThunder and not S.HeroHasLostToThunder then
        quest:CreateThread("MonitorThunderHeroDuel")
    end

    -- Stage 0: Intro beckon
    if S.WhichQuest == 0 then
        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                me:PlayAnimation("ST_RESPONSE_WAVE", false, false, false)
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_044_LADY_GREY_BECKON", me, hero, false)
                break
            end
            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
        end

        while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
            if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                me:ReleaseControl()
                return
            end
        end

        local ok, hero = BeginScene(quest, me)
        if not ok then return end
        PlaySceneCutscene(quest, me, hero, "CS_INVITATION_INTRO")
        if not EndScene(quest, me, hero, true) then return end

        S.WhichQuest = 1
        if not S.QuestCardGiven then
            local activeQuest = S.GetQuestName(quest)
            quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_MAYORS_INVITATION", activeQuest, false)
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_01", "", "")
            S.QuestCardGiven = true
        end
    end

    -- Stage 1: Black Rose
    while S.WhichQuest == 1 do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local ok, hero = BeginScene(quest, me)
            if not ok then return end

            local ans = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_044_QUESTION_GIVE_ROSE",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )

            if ans == 1 and hero and not hero:IsNull()
               and quest:IsObjectInThingsPossession("OBJECT_ROSE_BLACK_01", hero) then
                quest:TakeObjectFromHero("OBJECT_ROSE_BLACK_01")
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ROSEGIVEN")
                S.WhichQuest = 2
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_02", "", "")
            elseif ans == 1 then
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                    ["$LINE"] = "TEXT_QST_044_LADY_GREY_LIED_ABOUT_ROSE",
                })
            else
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                    ["$LINE"] = "TEXT_QST_044_LADY_GREY_NOT_GOT_ROSE",
                })
            end

            if not EndScene(quest, me, hero, true) then return end

        elseif me:MsgIsPresentedWithItem() then
            local itemGiven = g_PresentedItemName
            if itemGiven == "OBJECT_ROSE_BLACK_01" or itemGiven == "OBJECT_CARROT" then
                local ok, hero = BeginScene(quest, me)
                if not ok then return end
                quest:TakeObjectFromHero("OBJECT_ROSE_BLACK_01")
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ROSEGIVEN")
                if not EndScene(quest, me, hero, true) then return end
                S.WhichQuest = 2
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_02", "", "")
            end
        end

        if S.WhichQuest ~= 1 then break end
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    -- Stage 2: Buy a House
    while S.WhichQuest == 2 do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local ok, hero = BeginScene(quest, me)
            if not ok then return end

            if quest:GetNumHousesOwned() < 1 then
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                    ["$LINE"] = "TEXT_QST_044_LADY_GREY_HOUSE_FAIL",
                })
            else
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_HOUSEBOUGHT")
                S.WhichQuest = 3
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_03", "", "")
            end

            if not EndScene(quest, me, hero, true) then return end
        end

        if S.WhichQuest ~= 2 then break end
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    -- Transition into Stage 3: Paranoid Whispers
    if S.WhichQuest == 3 and not S.HeroReturnedFromParanoidQuest then
        quest:CreateThread("MonitorParanoidQuest")
    end

    -- Stage 3: Necklace Gossip / Paranoid Whispers
    while S.WhichQuest == 3 do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local ok, hero = BeginScene(quest, me)
            if not ok then return end

            if hero and not hero:IsNull()
               and quest:IsObjectInThingsPossession("OBJECT_LADY_GREY_STOLEN_NECKLACE", hero) then
                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_044_QUESTION_GIVE_NECKLACE",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans == 1 then
                    CompleteNecklaceTurnIn(quest, me, hero)
                else
                    PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                        ["$LINE"] = "TEXT_QST_044_LADY_GREY_GOSSIP_QUEST_REMINDER",
                    })
                end
            elseif S.HeroLearnedSecret then
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_FEARLESS_START")
                S.WhichQuest = 4
                quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_04", "OakvaleMemorialGarden", "")
            else
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                    ["$LINE"] = "TEXT_QST_044_LADY_GREY_GOSSIP_QUEST_REMINDER",
                })
            end

            if not EndScene(quest, me, hero, true) then return end
        end

        local hero = quest:GetHero()
        if S.WhichQuest == 3 and quest:GetMasterGameState("KilledThunder")
           and hero and not hero:IsNull()
           and quest:IsObjectInThingsPossession("OBJECT_LADY_GREY_STOLEN_NECKLACE", hero) then
            S.WhichQuest = 5
            S.HeroHasDefeatedThunder = true
            break
        end

        if S.WhichQuest ~= 3 then break end
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    -- Stage 4: Retrieve Necklace from Oakvale Memorial Garden
    while S.WhichQuest == 4 do
        if quest:GetMasterGameState("StruckDealWithLadyGrey") then
            S.WhichQuest = 5
            break
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local ok, hero = BeginScene(quest, me)
            if not ok then return end

            if hero and not hero:IsNull()
               and quest:IsObjectInThingsPossession("OBJECT_LADY_GREY_STOLEN_NECKLACE", hero) then
                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_044_QUESTION_GIVE_NECKLACE",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans == 1 then
                    CompleteNecklaceTurnIn(quest, me, hero)
                else
                    PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                        ["$LINE"] = "TEXT_QST_044_LADY_GREY_NECKLACE_REMINDER",
                    })
                end
            else
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                    ["$LINE"] = "TEXT_QST_044_LADY_GREY_NECKLACE_REMINDER",
                })
            end

            if not EndScene(quest, me, hero, true) then return end
        end

        if S.WhichQuest ~= 4 then break end
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    -- Stage 5: Thunder Duel Pending
    me:ReleaseControl()
    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end

    while not S.HeroHasDefeatedThunder and not S.HeroHasLostToThunder do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local ok, hero = BeginScene(quest, me)
            if not ok then return end

            if quest:GetMasterGameState("StruckDealWithLadyGrey") then
                if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                    me:Speak(hero, "TEXT_QST_044_LADY_GREY_THUNDER_TASK_STRUCK_DEAL", 0, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
                            EndScene(quest, me, hero, false)
                            return
                        end
                    end
                end
            else
                PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
                    ["$LINE"] = "TEXT_QST_044_LADY_GREY_THUNDER_TASK_INCOMPLETE_10",
                })
            end

            if not EndScene(quest, me, hero, true) then return end
        end

        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    -- Final Stage: After Thunder Duel Resolved
    quest:EntitySetAsKillable(me, true, true)

    while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
        if not CheckAlive(quest, me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    local ok, hero = BeginScene(quest, me)
    if not ok then return end

    if not S.HeroHasDefeatedThunder then
        PlaySceneCutscene(quest, me, hero, "CS_INVITATION_ONELINER", {
            ["$LINE"] = "TEXT_QST_044_LADY_GREY_REJECTED_BY_HERO_20",
        })
        S.MissionFailed = true
    else
        local ans = quest:GiveHeroYesNoQuestion(
            "TEXT_QST_044_QUESTION_OFFER_MARRIAGE",
            "TEXT_OBJECT_HERO_ANSWER_YES",
            "TEXT_OBJECT_HERO_ANSWER_NO",
            ""
        )
        if ans == 1 then
            PlaySceneCutscene(quest, me, hero, "CS_INVITATION_WEDDINGBELLS")
            S.MissionSucceeded = true
        else
            PlaySceneCutscene(quest, me, hero, "CS_INVITATION_WEDDINGOFF")
            S.MissionFailed = true
        end
    end

    EndScene(quest, me, hero, false)
end
