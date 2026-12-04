-- SecretWhisperingMan entity script (ported from NScript::CV_ParanoidWhispersScript::CSecretWhisperingMan)

local StartPos = nil
local HandledDeath = false

function Init(quest, me)
    quest:SetThingPersistent(me, true)
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    StartPos = me:GetPos()
    HandledDeath = false
end

function OnPredicateFail(quest, me)
    if HandledDeath then return end
    if me:MsgIsKilledBy("") then
        HandledDeath = true
        quest:SetStateInt("ParanoidState", 5)
        quest:SetStateBool("HideDiggingSpot", false)
        quest:SetQuestCardObjective(
            "V_MayorsInvitation",
            "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_05",
            "OakBay",
            ""
        )
    end
end

function Main(quest, me)
    local friend = quest:GetThingWithScriptName("SecretWhisperingFriend")
    if not StartPos then
        StartPos = me:GetPos()
    end

    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    local talkTimer = quest:RegisterTimer()
    quest:SetTimer(talkTimer, 0)

    if quest:IsQuestActive("Q_HeroSoulsMother") then
        quest:RemoveThing(me, false, false)
    end

    while me:IsAlive() do
        if quest:GetStateInt("ParanoidState") == 5 then
            quest:GiveThingBestEnemyTarget(me, quest:GetHero())
            me:ReleaseControl()

            while quest:GetStateInt("ParanoidState") == 5 do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(talkTimer)
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end

            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(talkTimer)
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end
        end

        while quest:GetStateInt("ParanoidState") == 1 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(talkTimer)
                return
            end

            while quest:GetDistanceBetweenThingAndPos(me, StartPos) > 0.5 do
                if quest:GetStateInt("ParanoidState") ~= 1 then
                    break
                end
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(talkTimer)
                    return
                end
                if not me:IsPerformingScriptTask() then
                    me:MoveToPosition(StartPos, 0.0)
                end
            end

            if quest:GetStateInt("ParanoidState") ~= 5 then
                me:ClearCommands()
                local lookAt = quest:GetThingWithScriptName("M_SecretWhisperLookAtPos")
                if lookAt and not lookAt:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, lookAt, false)
                end
                while quest:GetStateInt("ParanoidState") == 1 do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(talkTimer)
                        return
                    end
                end
            end
        end

        while quest:GetStateInt("ParanoidState") == 2 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(talkTimer)
                return
            end

            local hero = quest:GetHero()
            if quest:GetTimer(talkTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 12.0) then
                quest:SetTimer(talkTimer, 5)
                local convoId = quest:AddNewConversation(me, false, false)
                if friend and not friend:IsNull() then
                    quest:AddPersonToConversation(convoId, friend)
                end
                quest:AddLineToConversation(convoId, "TEXT_QST_054_WHISPERING", me, friend, false)
            end

            if quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) then
                if quest:CanThingBe_Seen_ByOtherThing(hero, me) then
                    local convoId = quest:AddNewConversation(me, false, false)
                    if friend and not friend:IsNull() then
                        quest:AddPersonToConversation(convoId, friend)
                    end
                    quest:AddLineToConversation(convoId, "TEXT_QST_054_HERO_SPOTTED", me, friend, false)
                    quest:SetStateInt("ParanoidState", 3)
                elseif quest:CanThingBe_Heard_ByOtherThing(hero, me) then
                    local convoId = quest:AddNewConversation(me, false, false)
                    if friend and not friend:IsNull() then
                        quest:AddPersonToConversation(convoId, friend)
                    end
                    quest:AddLineToConversation(convoId, "TEXT_QST_054_HERO_HEARD", me, friend, false)
                    quest:SetStateInt("ParanoidState", 3)
                else
                    quest:SetStateInt("ParanoidState", 4)
                    quest:SetStateBool("HideDiggingSpot", false)
                    quest:SetQuestCardObjective(
                        "V_MayorsInvitation",
                        "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_05",
                        "OakBay",
                        ""
                    )
                end
            end
        end

        quest:SetTimer(talkTimer, 9)
        while quest:GetStateInt("ParanoidState") == 3 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(talkTimer)
                return
            end

            local hero = quest:GetHero()
            if quest:GetTimer(talkTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
                quest:SetTimer(talkTimer, 9)
                local convoId = quest:AddNewConversation(me, false, false)
                if friend and not friend:IsNull() then
                    quest:AddPersonToConversation(convoId, friend)
                end
                quest:AddLineToConversation(convoId, "TEXT_QST_054_PRETENDING", me, friend, false)
            elseif quest:IsDistanceBetweenThingsOver(me, hero, 10.0) then
                local convoId = quest:AddNewConversation(me, false, false)
                if friend and not friend:IsNull() then
                    quest:AddPersonToConversation(convoId, friend)
                end
                quest:AddLineToConversation(convoId, "TEXT_QST_054_REVERT_TO_WHISPERING", me, friend, false)
                quest:SetStateInt("ParanoidState", 2)
            end
        end

        while quest:GetStateInt("ParanoidState") == 4 do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(talkTimer)
                return
            end

            local convoId = quest:AddNewConversation(me, false, false)
            if friend and not friend:IsNull() then
                quest:AddPersonToConversation(convoId, friend)
            end
            quest:AddLineToConversation(convoId, "TEXT_QST_054_GIVING_CLUES_01", me,     friend, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_054_GIVING_CLUES_02", friend, me,     false)
            quest:AddLineToConversation(convoId, "TEXT_QST_054_GIVING_CLUES_03", me,     friend, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_054_GIVING_CLUES_04", friend, me,     false)
            quest:AddLineToConversation(convoId, "TEXT_QST_054_GIVING_CLUES_05", me,     friend, false)
            quest:AddLineToConversation(convoId, "TEXT_QST_054_GIVING_CLUES_06", friend, me,     false)
            quest:AddLineToConversation(convoId, "TEXT_QST_054_GIVING_CLUES_07", me,     friend, false)

            quest:Pause(2.0)

            while quest:GetStateInt("ParanoidState") == 4 do
                local hero = quest:GetHero()
                if quest:IsDistanceBetweenThingsOver(me, hero, 10.0) then
                    break
                end
                if quest:CanThingBe_Seen_ByOtherThing(hero, me) then
                    break
                end
                if quest:CanThingBe_Heard_ByOtherThing(hero, me) then
                    break
                end
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(talkTimer)
                    return
                end
            end

            if quest:GetStateInt("ParanoidState") ~= 5 then
                quest:SetStateInt("ParanoidState", 2)
            end
            quest:RemoveConversation(convoId, false)
        end

        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end

    quest:DeregisterTimer(talkTimer)
    OnPredicateFail(quest, me)
end
