-- GuardToHelpDefend.lua
-- Entity script for GuardToHelpDefend in Q_BreakSiege
-- Ported from NScript::CQ_BreakSiegeScript::CGuardToHelpDefend

local SCRIPT_AI_PRIORITY_HIGH    = 4
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local TimesSpokenTo = 0

function Init(quest, me)
    TimesSpokenTo = 0
    local khg = quest:GetThingWithScriptName("VILLAGE_KNOTHOLEGLADE")
    if khg and not khg:IsNull() then
        quest:EntityAttachToVillage(me, khg)
    end
    quest:EntitySetAsMirroringHeroEnemyRelationsWhileFollowing(me, false)
end

local TALK_SUFFIXES = {
    [0] = "_TALK_ONCE",
    [1] = "_TALK_TWICE",
    [2] = "_TALK_THRICE",
    [3] = "_TALK_WILL_FOLLOW",
}

function Main(quest, me)
    local S = BreakSiegeState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
    end

    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetAsAllowedToFollowHero(me, true)

    local prisoner = quest:GetThingWithScriptName("ImprisonedBanditLeader")
    if prisoner and not prisoner:IsNull() and prisoner:IsAlive() then
        quest:EntitySetThingAsAllyOfThing(me, prisoner)
        quest:EntitySetThingAsAllyOfThing(prisoner, me)
    end

    local prefix = "TEXT_QST_018_" .. me:GetDataString()

    while not S.BanditSiegeStart do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                local suffix = TALK_SUFFIXES[math.min(TimesSpokenTo, 3)]
                TimesSpokenTo = TimesSpokenTo + 1
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, prefix .. suffix, me, hero, false)
            elseif S.HitByHero(me) then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, prefix .. "_ON_HIT", me, hero, false)
            else
                local expr = me:MsgExpressionPerformedTo()
                if expr == "EXPRESSION_FOLLOW" then
                    me:ReleaseControl()
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
                    end
                    quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                    me:PlayAnimation("SALUTE_STAND_TO_ATTENTION_INTO", false, false, true)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            return
                        end
                    end
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, prefix .. "_FOLLOW", me, hero, false)
                    quest:SetMasterGameState("BreakSiegeNoAssistance", false)
                    me:ReleaseControl()
                elseif expr == "EXPRESSION_WAIT" then
                    me:ReleaseControl()
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
                        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then return end
                    end
                end
            end
        end

        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:ClearThingHasInformation(me)

    while not S.EndCutsceneDone do
        if not me:IsAlive() or me:IsUnconscious() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    quest:EntitySetAsAllowedToFollowHero(me, false)
    quest:EntityStopFollowing(me)
    me:ReleaseControl()

    while me:IsAlive() and not me:IsUnconscious() and quest:NewScriptFrame(me) do end
end
