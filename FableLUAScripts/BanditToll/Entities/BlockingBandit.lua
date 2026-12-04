-- BlockingBandit entity script for BanditToll (ported from NScript::CV_BanditTollScript::CBlockingBandit)

local TOLL_BANDIT_CLOSE_TO_EXIT = 2.0
local TOLL_BANDIT_TIME_TO_FADE  = 1.5

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
    quest:EntityAttachToScript(me, quest:GetActiveQuestName())
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    local movedToCamp = false
    local angeredHandled = false
    local escapeMarker = quest:GetThingWithScriptName("M_BanditEscapePoint")

    while me:IsAlive() do
        if quest:GetStateBool("BanditsFlee") then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then return end
            end

            if escapeMarker and not escapeMarker:IsNull() then
                local escPos = escapeMarker:GetPos()
                while me:IsAlive() and quest:GetDistanceBetweenThingAndPos(me, escPos) > (TOLL_BANDIT_CLOSE_TO_EXIT + 2.0) do
                    me:MoveToPosition_NonBlocking(escPos, TOLL_BANDIT_CLOSE_TO_EXIT, ENTITY_MOVE_RUN)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame() then return end
                    end
                    if not quest:NewScriptFrame() then return end
                end
            end

            me:FadeOutAndKillEntity(true, TOLL_BANDIT_TIME_TO_FADE, true)
            return
        end

        local hero = quest:GetHero()
        if not angeredHandled and quest:GetStateBool("BanditsAngered") and me:IsAlive()
           and quest:IsThingAwareOfOtherThingInAnyWay(me, hero) then
            angeredHandled = true
            quest:EntitySetInFaction(me, "FACTION_BANDITS")
            if hero and not hero:IsNull() then
                me:FollowThing_NonBlocking(hero, 1.0, true)
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            me:ReleaseControl()
        end

        if quest:GetStateBool("TollPaid") and not movedToCamp then
            local campCentre = quest:GetThingWithScriptName("M_BanditCampCentrePos")
            if campCentre and not campCentre:IsNull() then
                local campPos = campCentre:GetPos()
                while me:IsAlive() and quest:GetDistanceBetweenThingAndPos(me, campPos) > 4.0 do
                    me:MoveToPosition_NonBlocking(campPos, 2.0, ENTITY_MOVE_WALK)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame() then return end
                    end
                    if not quest:NewScriptFrame() then return end
                end
            end
            me:ReleaseControl()
            movedToCamp = true
        end

        if not quest:NewScriptFrame() then return end
    end
end
