-- HTE_FreedomFighter.lua
-- Entity script for HTE_FreedomFighter in Q_HangingTreeEvil
-- Ported from NScript::CQ_HangingTreeEvilScript::CHTE_FreedomFighter

local SCRIPT_AI_PRIORITY_HIGH = 3
local ENTITY_MOVE_RUN         = 1

local HeroHitMe      = 0
local terminatedDone = false

function Init(quest, me)
    HeroHitMe      = 0
    terminatedDone = false
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
        quest:SetEntityAsRegionFollowing(hero, me, true)
        quest:EntitySetAsAllowedToFollowHero(me, true)
    end
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
end

function OnTerminated(quest, me)
    if terminatedDone then return end
    if me:MsgIsKilledBy("") then
        terminatedDone = true
        local S = HangingTreeEvilState
        S.CurrentBandits = S.CurrentBandits - 1
        quest:SetMasterGameState("HangingTreeBanditKilled", true)
        S.BanditKilled = true
    end
end

function Main(quest, me)
    local S = HangingTreeEvilState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not S.IntroCutscenePlayed do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while S.SwitchingRegions do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    S.ShouldFollowHero = false
    for _ = 1, 3 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    while S.HTE_State ~= 6 do
        while S.AllEnemiesDead and S.HTE_State ~= 6 do
            local hero = quest:GetHero()
            local banditDest = quest:GetThingWithScriptName("HTE_BanditExitPoint")

            if not S.BanditYelledRecently then
                local t = (S.MissionTimer >= 0) and quest:GetTimer(S.MissionTimer) or 0
                local line
                if t >= 90 then
                    line = "TEXT_QST_029_BANDIT_CHARGE"
                elseif t >= 30 then
                    line = "TEXT_QST_029_BANDIT_HURRY_MILD"
                else
                    line = "TEXT_QST_029_BANDIT_HURRY_URGENT"
                end
                local cid = quest:AddNewConversation(me, false, false)
                if hero and not hero:IsNull() then
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, line, me, hero, false)
                end
                S.BanditYelledRecently = true
            end

            if S.ShouldFollowHero then
                me:ClearCommands()
                if hero and not hero:IsNull() then
                    quest:SetEntityAsRegionFollowing(hero, me, true)
                    quest:EntitySetAsAllowedToFollowHero(me, true)
                    me:FollowThing(hero, 1.0, true)

                    if not S.BanditYelledRecently then
                        local cid = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, "TEXT_QST_029_BANDITS_FOLLOWING", me, hero, false)
                        S.BanditYelledRecently = true
                    end
                end
                while not S.SwitchingRegions and S.HTE_State ~= 6 do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end
                me:ClearCommands()
            elseif S.HTE_State ~= 6 and banditDest and not banditDest:IsNull() and banditDest:IsAlive() then
                me:ClearCommands()
                me:MoveToPosition(banditDest:GetPos(), 2.0, ENTITY_MOVE_RUN, false, true)

                while not S.SwitchingRegions and S.AllEnemiesDead and not S.ShouldFollowHero and S.HTE_State ~= 6
                      and quest:IsDistanceBetweenThingsOver(me, banditDest, 8.0) do
                    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
                        HeroHitMe = HeroHitMe + 1
                    end
                    if HeroHitMe >= 3 then
                        me:ReleaseControl()
                        hero = quest:GetHero()
                        if hero and not hero:IsNull() then
                            quest:GiveThingBestEnemyTarget(me, hero)
                        end
                        return
                    end
                    if not me:IsPerformingScriptTask() then
                        me:MoveToPosition(banditDest:GetPos(), 2.0, ENTITY_MOVE_RUN, false, true)
                    end
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end

                hero = quest:GetHero()
                if quest:IsDistanceBetweenThingsUnder(me, banditDest, 8.0)
                   or (hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, banditDest, 13.0)) then
                    S.ShouldFollowHero     = true
                    S.BanditYelledRecently = false
                end
            end

            if not me:IsAlive() or not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end

        if S.HTE_State == 6 then break end

        -- Combat when enemies are alive
        me:ClearCommands()
        local enemy = quest:GetNearestWithScriptName(me, "HTE_AssaultGuard")
        if enemy and not enemy:IsNull() and enemy:IsAlive() then
            quest:GiveThingBestEnemyTarget(me, enemy)
            while enemy:IsAlive() and S.HTE_State ~= 6 do
                if quest:IsDistanceBetweenThingsOver(me, enemy, 5.0) then
                    me:FollowThing(enemy, 1.0, true)
                    while enemy:IsAlive() and not quest:IsDistanceBetweenThingsUnder(me, enemy, 5.0) and S.HTE_State ~= 6 do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            me:ReleaseControl()
                            return
                        end
                    end
                    me:ClearCommands()
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    me:ReleaseControl()
                    return
                end
            end
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        me:FollowThing(hero, 1.0, true)
    end
    me:ReleaseControl()
end
