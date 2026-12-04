-- BriarRose.lua
-- Entity script for BriarRose in Q_MinionCamp
-- Ported from NScript::CQ_MinionCampScript::CBriarRose

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local ENTITY_MOVE_WALK           = 0
local ENTITY_MOVE_RUN            = 1

local LS_STOPPED = 0
local LS_WALKING = 1
local LS_RUNNING = 2

local SpeechTimer = nil
local Target = nil
local IsPlayingChantAnim = false

function Init(quest, me)
    local S = MinionCampState
    quest:ModifyThingHealth(me, 10000.0, false)
    quest:SetThingHasInformation(me, true, false, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetTargetable(me, false)
    S.BriarState = S.BR_STATE_NONE
    SpeechTimer = quest:RegisterTimer()
    quest:SetTimer(SpeechTimer, 0)
end

local function CleanupAndFail(quest)
    if SpeechTimer then
        quest:DeregisterTimer(SpeechTimer)
        SpeechTimer = nil
    end
    MinionCampState.MissionFailed = true
end

local function CleanupTimer(quest)
    if SpeechTimer then
        quest:DeregisterTimer(SpeechTimer)
        SpeechTimer = nil
    end
end

local function AcquireControlWait(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then
            CleanupAndFail(quest)
            return false
        end
        if not quest:NewScriptFrame(me) then return false end
    end
    return true
end

local function PlayCutscene(quest, me, cutsceneDef)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    me:ReleaseControl()
    quest:RunCutsceneWithSetup(cutsceneDef, { HERO = hero, ROSE = me }, nil, false, true, true)
    AcquireControlWait(quest, me)
end

local function DoSpeech(quest, me, speech)
    if not SpeechTimer or quest:GetTimer(SpeechTimer) <= 0 then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, speech, me, hero, false)
        end
        if SpeechTimer then
            quest:SetTimer(SpeechTimer, 3)
        end
    end
end

local function DoOnHitSpeech(quest, me)
    local S = MinionCampState
    local speech
    if math.random(0, 3) == 0 then
        local t = S.ChantTimer and quest:GetTimer(S.ChantTimer) or 0
        if t > 48 then
            speech = "TEXT_QST_B08_BRIAR_ONHIT_START"
        elseif t > 24 then
            speech = "TEXT_QST_B08_BRIAR_ONHIT_MIDDLE"
        else
            speech = "TEXT_QST_B08_BRIAR_ONHIT_END"
        end
    else
        speech = "TEXT_QST_B08_BRIAR_ONHIT_DEFAULT"
    end
    DoSpeech(quest, me, speech)
end

local function DoOnSpeakToSpeech(quest, me)
    local S = MinionCampState
    local t = S.ChantTimer and quest:GetTimer(S.ChantTimer) or 0
    local speech
    if t > 48 then
        speech = "TEXT_QST_B08_BRIAR_ONSPEAKTO_START"
    elseif t > 24 then
        speech = "TEXT_QST_B08_BRIAR_ONSPEAKTO_MIDDLE"
    else
        speech = "TEXT_QST_B08_BRIAR_ONSPEAKTO_END"
    end
    DoSpeech(quest, me, speech)
end

local function DistSq(p1, p2)
    local dx = p1.x - p2.x
    local dy = p1.y - p2.y
    local dz = (p1.z or 0) - (p2.z or 0)
    return dx * dx + dy * dy + dz * dz
end

local function UpdateTarget(quest, me)
    local minions = quest:GetAllThingsWithScriptName("MC_MinionGuard") or {}
    if #minions == 0 then
        return false
    end

    if Target and not Target:IsNull() and Target:IsAlive() and not quest:IsThingTurncoated(Target) then
        return true
    end

    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return false end
    local heroPos = hero:GetPos()

    local nearest = nil
    local nearestDist = math.huge
    local nearestNonTurncoated = nil
    local nearestNonTurncoatedDist = math.huge

    for _, m in ipairs(minions) do
        if m and not m:IsNull() and m:IsAlive() then
            local d = DistSq(heroPos, m:GetPos())
            if d < nearestDist then
                nearest = m
                nearestDist = d
            end
            if not quest:IsThingTurncoated(m) and d < nearestNonTurncoatedDist then
                nearestNonTurncoated = m
                nearestNonTurncoatedDist = d
            end
        end
    end

    Target = nearestNonTurncoated or nearest
    if Target and not Target:IsNull() and Target:IsAlive() then
        quest:GiveThingBestEnemyTarget(me, Target)
        return true
    end
    return false
end

function Main(quest, me)
    local S = MinionCampState
    if not me:IsAlive() then
        CleanupAndFail(quest)
        return
    end
    if not quest:NewScriptFrame(me) then
        CleanupTimer(quest)
        return
    end

    if not AcquireControlWait(quest, me) then return end

    if not S.IntroDone then
        local hero = quest:GetHero()
        local lowerMk = quest:GetThingWithScriptName("MK_MCIL_ROSE")
        local upperMk = quest:GetThingWithScriptName("MK_MCIU_ROSE1")
        local useLower = false
        if hero and not hero:IsNull() and lowerMk and not lowerMk:IsNull() and upperMk and not upperMk:IsNull() then
            local hp = hero:GetPos()
            if DistSq(hp, lowerMk:GetPos()) < DistSq(hp, upperMk:GetPos()) then
                useLower = true
            end
        end
        if useLower then
            PlayCutscene(quest, me, "CS_MINIONCAMP_INTRO_LOWER")
        else
            PlayCutscene(quest, me, "CS_MINIONCAMP_INTRO_UPPER")
        end
        me:ReleaseControl()
        S.IntroDone = true
    else
        me:ReleaseControl()
    end

    quest:CreateThread("MinionCamp_CheckBriarHit", { args = { me } })

    while S.CurrentStage <= S.MC_STAGE_INTRO do
        if not me:IsAlive() then CleanupAndFail(quest) return end
        if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end
    end

    quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, "HUD_QUEST_ICON_BRIAR_ROSE", 1.0)
    quest:DisplayQuestInfo(true)

    -- Stage 1: Fight minion guards, then lead Hero to the altar
    if S.CurrentStage == S.MC_STAGE_ONE then
        while UpdateTarget(quest, me) do
            if not me:IsAlive() then CleanupAndFail(quest) return end
            if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end

            if MinionCampState.HitByHero(me) then
                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    local cid = quest:AddNewConversation(me, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_B08_BRIAR_ONHIT_STAGEONE", me, hero, false)
                end
            end
        end

        local myDest = quest:GetThingWithScriptName("MC_Altar")
        S.BriarState = S.BR_STATE_RETURNING
        if not AcquireControlWait(quest, me) then return end

        quest:EntitySheatheWeapons(me, false)
        if myDest and not myDest:IsNull() then
            me:ClearCommands()
            me:MoveToPosition(myDest:GetPos(), 1.0, ENTITY_MOVE_RUN)
            local currentState = LS_RUNNING
            local bLeadLatch = false

            while not quest:IsDistanceBetweenThingsUnder(me, myDest, 2.0) do
                if not me:IsAlive() then CleanupAndFail(quest) return end
                if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end

                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    local distHeroDest = DistSq(hero:GetPos(), myDest:GetPos())
                    local distMeDest   = DistSq(me:GetPos(), myDest:GetPos())
                    local meIsNearer   = distHeroDest > distMeDest

                    if quest:IsDistanceBetweenThingsUnder(me, hero, 9.0) or not meIsNearer then
                        if quest:IsDistanceBetweenThingsUnder(me, hero, 5.0) or not meIsNearer then
                            if currentState ~= LS_RUNNING then
                                me:ClearCommands()
                                me:MoveToPosition(myDest:GetPos(), 1.0, ENTITY_MOVE_RUN)
                                currentState = LS_RUNNING
                            end
                        else
                            if currentState ~= LS_WALKING then
                                me:ClearCommands()
                                me:MoveToPosition(myDest:GetPos(), 1.0, ENTITY_MOVE_WALK)
                                currentState = LS_WALKING
                            end
                        end
                        bLeadLatch = false
                    else
                        me:ClearCommands()
                        me:ClearAllActions()
                        if not bLeadLatch then
                            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                            local cid = quest:AddNewConversation(me, false, false)
                            quest:AddPersonToConversation(cid, hero)
                            quest:AddLineToConversation(cid, "TEXT_QST_B08_BRIAR_FOLLOW", me, hero, false)
                            quest:Pause(1.0)
                            if not me:IsAlive() then CleanupAndFail(quest) return end
                            bLeadLatch = true
                            currentState = LS_STOPPED
                        end
                    end
                end
            end
        end

        S.BriarRoseAtAltar = true
        while S.CurrentStage == S.MC_STAGE_ONE do
            if not me:IsAlive() then CleanupAndFail(quest) return end
            if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end
        end
    end

    -- Stage 2: Chanting & defending Briar Rose at the altar
    if S.CurrentStage == S.MC_STAGE_TWO then
        local shrine = quest:GetThingWithScriptName("MK_MCO_SHRINE")
        while S.CurrentStage == S.MC_STAGE_TWO do
            if not me:IsAlive() then CleanupAndFail(quest) return end
            if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end

            if S.BriarState == S.BR_STATE_RETURNING then
                local altar = quest:GetThingWithScriptName("MC_Altar")
                if altar and not altar:IsNull() then
                    me:MoveToPosition(altar:GetPos(), 0.5, ENTITY_MOVE_RUN)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() then CleanupAndFail(quest) return end
                        if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end
                    end
                end
                if shrine and not shrine:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, shrine, true)
                end
                S.BriarState = S.BR_STATE_CHANTING
            end

            if not S.MinionsSummoned then
                while true do
                    local hero = quest:GetHero()
                    if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 4.0) then
                        break
                    end
                    if not me:IsAlive() then CleanupAndFail(quest) return end
                    if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end
                end

                if quest:GetHealth(me) > 0.0 then
                    PlayCutscene(quest, me, "CS_MINIONCAMP_CHANT_START")
                end

                S.ChantTimerBar = quest:AddQuestInfoBar(
                    72.0,
                    0.0,
                    { R = 0, G = 255, B = 0, A = 255 },
                    { R = 255, G = 0, B = 0, A = 255 },
                    "",
                    "",
                    1.0
                )
                quest:UpdateQuestInfoBar(S.ChantTimerBar, 0.0, -1.0, -1.0)
                quest:CreateThread("MinionCamp_RunChantTimer")

                me:PlayAnimation("ST_CHANTING_INTO", false, false, false)
                me:PlayLoopingAnimation("ST_CHANTING_LOOP", -1, false, false)
                IsPlayingChantAnim = true

                DoSpeech(quest, me, "TEXT_QST_B08_BRIAR_BEGIN_CHANTING_10")
                S.MinionsSummoned = true
            end

            if shrine and not shrine:IsNull() then
                quest:EntityForceToLookAtThing(me, shrine)
            end

            local numHitsInRow = 0
            while S.BriarState == S.BR_STATE_CHANTING do
                if not me:IsAlive() then CleanupAndFail(quest) return end
                if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end

                if S.ChantTimer and quest:GetTimer(S.ChantTimer) <= 0 and not S.ChantTimerPaused then
                    quest:EntitySetAsKillable(me, false, true)
                    quest:EntitySetAsDamageable(me, false)
                    S.PortalSealed = true
                    S.BriarState = S.BR_STATE_FINISHED
                    IsPlayingChantAnim = false
                elseif MinionCampState.HitByHero(me) then
                    DoSpeech(quest, me, "TEXT_QST_B08_BRIAR_ONHEROHIT")
                    local hero = quest:GetHero()
                    if hero and not hero:IsNull() then
                        quest:EntitySetThingAsAllyOfThing(me, hero)
                        quest:EntitySetThingAsAllyOfThing(hero, me)
                    end
                    quest:Pause(1.0)
                    if not me:IsAlive() then CleanupAndFail(quest) return end
                    S.BriarState = S.BR_STATE_RETURNING
                    IsPlayingChantAnim = false
                    quest:CreateThread("MinionCamp_PauseChantTimer")
                elseif me:MsgIsHitBy("") then
                    DoOnHitSpeech(quest, me)
                    numHitsInRow = numHitsInRow + 1
                    if numHitsInRow >= S.NUM_HITS_FORCE_PUSH then
                        quest:EntitySetAsDamageable(me, false)
                        quest:EntitySetAsKillable(me, false, true)
                        while not quest:EntityCastForcePush(me, false) do
                            if not me:IsAlive() then CleanupAndFail(quest) return end
                            if not quest:NewScriptFrame(me) then CleanupTimer(quest) return end
                        end
                        quest:Pause(1.0)
                        if not me:IsAlive() then CleanupAndFail(quest) return end
                        quest:EntitySetAsDamageable(me, true)
                        quest:EntitySetAsKillable(me, true, true)
                        numHitsInRow = 0
                    end
                    S.BriarState = S.BR_STATE_RETURNING
                    IsPlayingChantAnim = false
                    quest:CreateThread("MinionCamp_PauseChantTimer")
                elseif me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    DoOnSpeakToSpeech(quest, me)
                    IsPlayingChantAnim = false
                elseif math.random(0, 399) == 0 then
                    DoSpeech(quest, me, "TEXT_QST_B08_BRIAR_CHANTING")
                    IsPlayingChantAnim = false
                elseif not IsPlayingChantAnim then
                    me:PlayAnimation("ST_CHANTING_INTO", false, false, false)
                    me:PlayLoopingAnimation("ST_CHANTING_LOOP", -1, false, false)
                    IsPlayingChantAnim = true
                end
            end
        end
    end

    -- Outro
    if S.CurrentStage == S.MC_STAGE_OUTRO then
        local minions = quest:GetAllThingsWithScriptName("MC_Minion") or {}
        for _, m in ipairs(minions) do
            if m and not m:IsNull() and m:IsAlive() then
                quest:CreateEffectAtPos("MINION_DREADWING_SHATTER_01", m:GetPos(), 0.0, false, false)
                quest:RemoveThing(m, false, true)
            end
        end

        quest:Pause(1.0)
        if not me:IsAlive() or quest:GetHealth(me) <= 0.0 then
            S.MissionFailed = true
        else
            PlayCutscene(quest, me, "CS_MINIONCAMP_OUTRO")
            S.CurrentStage = S.MC_STAGE_OUTRO_FIN
        end

        while quest:NewScriptFrame(me) do
            if not me:IsAlive() then CleanupAndFail(quest) return end
        end
    end

    CleanupTimer(quest)
end
