-- BanditLeader entity script for BanditToll (ported from NScript::CV_BanditTollScript::CBanditLeader)

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
    quest:SetStateBool("LeaderSpawned", true)
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        quest:SetStateBool("LeaderDead", true)
    end
end

local function StepFrame(quest, me)
    local ok = quest:NewScriptFrame(me)
    if not ok or not me:IsAlive() then
        if not me:IsAlive() or me:IsDead() then
            OnPredicateFail(quest, me)
        end
        return false
    end
    return true
end

function Main(quest, me)
    local talkTimer = quest:RegisterTimer()
    quest:SetTimer(talkTimer, 0)
    local talkedToHero = 0

    while me:IsAlive() do
        local hero = quest:GetHero()
        if quest:GetStateBool("BanditsAngered") and quest:IsThingAwareOfOtherThingInAnyWay(me, hero) then
            break
        end

        if quest:GetTimer(talkTimer) == 0 and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not StepFrame(quest, me) then
                    quest:DeregisterTimer(talkTimer)
                    return
                end
            end

            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            while me:IsPerformingScriptTask() do
                if not StepFrame(quest, me) then
                    quest:DeregisterTimer(talkTimer)
                    return
                end
            end

            local convoId = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(convoId, hero)

            if talkedToHero == 0 then
                quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_LEADER_GO_AWAY", me, hero, false)
                quest:SetTimer(talkTimer, 15)
            elseif talkedToHero == 1 then
                quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_LEADER_GO_AWAY_AGAIN", me, hero, false)
                quest:SetTimer(talkTimer, 12)
            elseif talkedToHero == 2 then
                quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_LEADER_GO_AWAY_AGAIN_AGAIN", me, hero, false)
                quest:SetTimer(talkTimer, 10)
            else
                quest:AddLineToConversation(convoId, "TEXT_QST_011_BANDIT_LEADER_GO_AWAY_SHORT", me, hero, false)
                quest:SetTimer(talkTimer, 8)
            end

            if talkedToHero == 0 or math.random(0, 4) == 0 then
                me:PlayAnimation_NonBlocking("ST_OPINION_DISAPPROVAL_BOOING", false, true, true)
                while me:IsPerformingScriptTask() do
                    if not StepFrame(quest, me) then
                        quest:DeregisterTimer(talkTimer)
                        return
                    end
                end
                quest:SetTimer(talkTimer, 8)
            end

            me:ReleaseControl()
            talkedToHero = talkedToHero + 1
        end

        if not StepFrame(quest, me) then
            quest:DeregisterTimer(talkTimer)
            return
        end
    end

    quest:DeregisterTimer(talkTimer)

    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        return
    end

    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not StepFrame(quest, me) then return end
    end

    local hero = quest:GetHero()
    quest:EntitySetInFaction(me, "FACTION_BANDITS")
    if hero and not hero:IsNull() then
        me:FollowThing_NonBlocking(hero, 1.0, true)
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()

    while me:IsAlive() do
        if not StepFrame(quest, me) then return end
    end

    OnPredicateFail(quest, me)
end
