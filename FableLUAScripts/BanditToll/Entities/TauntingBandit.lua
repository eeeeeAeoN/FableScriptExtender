-- TauntingBandit entity script for BanditToll (ported from NScript::CV_BanditTollScript::CTauntingBandit)

local TOLL_BANDIT_PAY_DISTANCE            = 5.0
local TOLL_BANDIT_TAUNT_TIMER             = 10
local BANDIT_TOLL_BANDIT_WANDER_DISTANCE  = 25.0
local TOLL_BANDIT_CLOSE_TO_EXIT           = 2.0
local TOLL_BANDIT_TIME_TO_FADE            = 1.5

local function IsPlayerThreateningEntity(quest, entity)
    if not quest:IsPlayerWieldingWeapon() then
        return false
    end
    local targeted = quest:GetHeroTargetedThing()
    return targeted ~= nil and not targeted:IsNull() and targeted == entity
end

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
    local campCentre = quest:GetThingWithScriptName("M_BanditCampCentrePos")
    if campCentre and not campCentre:IsNull() then
        quest:SetWanderCentrePoint(me, campCentre:GetPos())
    end
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, BANDIT_TOLL_BANDIT_WANDER_DISTANCE)
end

function Main(quest, me)
    local escapeMarker = quest:GetThingWithScriptName("M_BanditEscapePoint")
    local warningTimer = quest:RegisterTimer()
    local angerCount = 0
    local angryWithHero = false

    while me:IsAlive() do
        if quest:GetStateBool("BanditsFlee") then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(warningTimer)
                    return
                end
            end

            if escapeMarker and not escapeMarker:IsNull() then
                local escPos = escapeMarker:GetPos()
                while me:IsAlive() and quest:GetDistanceBetweenThingAndPos(me, escPos) > (TOLL_BANDIT_CLOSE_TO_EXIT + 2.0) do
                    me:MoveToPosition_NonBlocking(escPos, TOLL_BANDIT_CLOSE_TO_EXIT, ENTITY_MOVE_RUN)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame() then
                            quest:DeregisterTimer(warningTimer)
                            return
                        end
                    end
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(warningTimer)
                        return
                    end
                end
            end

            me:FadeOutAndKillEntity(true, TOLL_BANDIT_TIME_TO_FADE, true)
            quest:DeregisterTimer(warningTimer)
            return
        end

        if quest:GetStateBool("BanditsAngered") and me:IsAlive() and me:IsAwareOfHero() then
            local hero = quest:GetHero()
            quest:EntitySetInFaction(me, "FACTION_BANDITS")
            if hero and not hero:IsNull() then
                me:FollowThing_NonBlocking(hero, 1.0, true)
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            me:ReleaseControl()
            while not quest:GetStateBool("BanditsFlee") and me:IsAlive() do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(warningTimer)
                    return
                end
            end
        end

        if quest:GetStateBool("TollPaid") and not quest:GetStateBool("BanditsAngered") then
            if quest:GetTimer(warningTimer) == 0 then
                local hero = quest:GetHero()
                if IsPlayerThreateningEntity(quest, me) then
                    if not angryWithHero then
                        angryWithHero = true
                        me:ReleaseControl()
                        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
                            if not quest:NewScriptFrame() then
                                quest:DeregisterTimer(warningTimer)
                                return
                            end
                        end
                    end

                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    quest:SetTimer(warningTimer, TOLL_BANDIT_TAUNT_TIMER)

                    local convoId = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(convoId, hero)
                    if angerCount == 0 then
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_WARNING_10", me, hero, false)
                    elseif angerCount == 1 then
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_WARNING_20", me, hero, false)
                    elseif angerCount == 2 then
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_WARNING_30", me, hero, false)
                    elseif angerCount == 3 then
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_ANGERED_10", me, hero, false)
                        quest:SetStateBool("BanditsAngered", true)
                    end
                    angerCount = angerCount + 1
                else
                    if angryWithHero then
                        local convoId = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_NO_LONGER_THREATENING_10", me, hero, false)
                        angryWithHero = false
                        me:ReleaseControl()
                    end

                    if quest:IsDistanceBetweenThingsUnder(me, hero, TOLL_BANDIT_PAY_DISTANCE) then
                        if math.random(0, 299) == 0 then
                            local convoId = quest:AddNewConversation(me, false, false)
                            quest:AddPersonToConversation(convoId, hero)
                            quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_RANDOM_TAUNT", me, hero, false)
                        end
                    end
                end
            end
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(warningTimer)
end
