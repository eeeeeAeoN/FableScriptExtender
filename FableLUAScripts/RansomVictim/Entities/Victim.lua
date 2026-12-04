-- Victim.lua
-- Entity script for Victim (Chief's Son) in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CVictim

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_RUN            = 1

local WaitingForThingsToDie       = false
local ToldHeroOfThingsAttackingHim = true
local GotOutOfCave                = false
local deathHandled                = false

function OnPersist(quest, me, context)
    WaitingForThingsToDie        = quest:PersistTransferBool(context, "WaitingForThingsToDie", WaitingForThingsToDie)
    ToldHeroOfThingsAttackingHim = quest:PersistTransferBool(context, "ToldHeroOfThingsAttackingHim", ToldHeroOfThingsAttackingHim)
    GotOutOfCave                 = quest:PersistTransferBool(context, "GotOutOfCave", GotOutOfCave)
end

function Init(quest, me)
    WaitingForThingsToDie        = false
    ToldHeroOfThingsAttackingHim = true
    GotOutOfCave                 = false
    deathHandled                 = false
    me:SetIsPushableByHero(false)
end

function OnTerminated(quest, me)
    if deathHandled then return end
    if me and not me:IsNull() and (me:MsgIsKilledBy("") or me:IsDead()) then
        deathHandled = true
        RansomVictimState.MissionFailed = true
    end
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    S.seh_Victim = me

    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")

    local checkVictimHitFn = function(q) S.CheckVictimHit(q, me) end
    -- Keep global check handle in RansomVictimState so CheckVictimHit thread runs cleanly
    RansomVictimState._checkVictimTarget = me
    quest:CreateThread("RansomVictim_CheckVictimHit")

    -- Phase 1: Captive in Witchwood Cavern
    while not S.RescuedVictim do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and me:IsTalkedToByHero() then
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            me:Speak(hero, "TEXT_QST_B06_VICTIM_HELP_10", GROUP_SELECT_NONE, false, true, false)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame(me) then break end
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- Phase 2: Freed
    if S.RansommerDied then
        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)
        S.PlayCutscene(quest, "CS_RANSOM_THANKS", "NULL")
        GotOutOfCave = true
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end

    local hero = quest:GetHero()
    me:SetIsPushableByHero(true)
    me:ReleaseControl()
    quest:EntitySetAsAllowedToFollowHero(me, true)
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, me, true)
    end
    quest:DisplayQuestInfo(true)
    quest:EntitySetOpinionReactionsEnabled(me, false)
    quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, "HUD_QUEST_ICON_GRANDSON", 1.0)
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 1.0, true)
    end

    local boyResponseTimer = quest:RegisterTimer()
    quest:SetTimer(boyResponseTimer, 0)
    local nextLine = 10

    while true do
        hero = quest:GetHero()
        if not GotOutOfCave and quest:IsRegionLoaded("Witchwood2") then
            GotOutOfCave = true
        end

        local loadedRegion = quest:MsgOnRegionLoaded()
        if loadedRegion and not WaitingForThingsToDie and not S.ThanksCutsceneStarting and hero and not hero:IsNull() then
            me:ReleaseControl()
            quest:EntitySetAsAllowedToFollowHero(me, true)
            quest:SetEntityAsRegionFollowing(hero, me, true)
            quest:EntityFollowThing(me, hero, 1.0, true)
        end

        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                if quest:IsRegionLoaded("WitchwoodCavern") and not GotOutOfCave then
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            quest:DeregisterTimer(boyResponseTimer)
                            return
                        end
                    end
                    me:Speak(hero, "TEXT_QST_B06_VICTIM_THANKS", GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                    me:ReleaseControl()
                    GotOutOfCave = true
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                elseif WaitingForThingsToDie then
                    local waitKey = S.RansommerDied
                        and "TEXT_QST_B06_VICTIM_WAITING_FOR_WAY_CLEARED_BANDITS_10"
                        or "TEXT_QST_B06_VICTIM_WAITING_FOR_WAY_CLEARED_CREATURES_10"
                    quest:StartMovieSequence("")
                    quest:PauseAllNonScriptedEntities(true)
                    me:Speak(hero, waitKey, GROUP_SELECT_NONE, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not quest:NewScriptFrame(me) then break end
                    end
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                else
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_B06_VICTIM_NAGGING_" .. tostring(math.random(0, 3)), me, hero, false)
                end
            end

            if S.HitByAnyNonHero(me) then
                if WaitingForThingsToDie then
                    me:MoveToThing(hero, 3.0, ENTITY_MOVE_RUN, false, true)
                end
                ToldHeroOfThingsAttackingHim = false
            end

            if S.HitByHero(me) and quest:GetTimer(boyResponseTimer) == 0 then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B06_VICTIM_ON_HERO_HIT", me, hero, false)
                quest:SetTimer(boyResponseTimer, 5)
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end

            if not ToldHeroOfThingsAttackingHim and quest:IsDistanceBetweenThingsUnder(me, hero, 14.0) then
                if quest:GetTimer(boyResponseTimer) == 0 then
                    local key = "TEXT_QST_B06_VICTIM_ON_HIT_" .. tostring(nextLine)
                    if not quest:TextEntryExists(key) then
                        nextLine = 10
                        key = "TEXT_QST_B06_VICTIM_ON_HIT_10"
                    end
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, key, me, hero, false)
                    quest:SetTimer(boyResponseTimer, 5)
                    nextLine = nextLine + 10
                end
                if WaitingForThingsToDie then
                    quest:EntityStopFollowing(me)
                end
                ToldHeroOfThingsAttackingHim = true
            end

            local nearestEnemy = quest:GetNearestWithScriptName(me, S.ActiveEnemyName)
            if not WaitingForThingsToDie
               and nearestEnemy and not nearestEnemy:IsNull() and nearestEnemy:IsAlive()
               and quest:IsDistanceBetweenThingsUnder(me, nearestEnemy, 15.0) then
                WaitingForThingsToDie = true
                quest:EntityStopFollowing(me)
                quest:EntitySetAsAllowedToFollowHero(me, false)
                quest:SetEntityAsRegionFollowing(hero, me, false)
                quest:EntitySetAsScared(me, true)
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        OnTerminated(quest, me)
                        quest:DeregisterTimer(boyResponseTimer)
                        return
                    end
                end
            end

            if S.ThanksCutsceneStarting then
                quest:EntityStopFollowing(me)
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        OnTerminated(quest, me)
                        quest:DeregisterTimer(boyResponseTimer)
                        return
                    end
                end
                while quest:NewScriptFrame(me) do end
                quest:DeregisterTimer(boyResponseTimer)
                me:ReleaseControl()
                return
            end

            if WaitingForThingsToDie then
                local nearest = quest:GetNearestWithScriptName(me, S.ActiveEnemyName)
                if not nearest or nearest:IsNull() or nearest:IsDead() or quest:IsDistanceBetweenThingsOver(me, nearest, 15.0) then
                    WaitingForThingsToDie = false
                    me:ReleaseControl()
                    quest:EntitySetAsAllowedToFollowHero(me, true)
                    quest:SetEntityAsRegionFollowing(hero, me, true)
                    quest:EntitySetOpinionReactionsEnabled(me, false)
                    quest:EntityFollowThing(me, hero, 1.0, true)
                    quest:EntitySetAsScared(me, false)
                end
            end
        end

        if me:IsDead() or not me:IsAlive() then
            OnTerminated(quest, me)
            quest:DeregisterTimer(boyResponseTimer)
            return
        end

        if not quest:NewScriptFrame(me) then
            OnTerminated(quest, me)
            quest:DeregisterTimer(boyResponseTimer)
            return
        end
    end
end
