-- MapKeeper.lua
-- Entity script for MapKeeper (Archaeologist) in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMapKeeper

local SCRIPT_AI_PRIORITY_MEDIUM  = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local OPINION_REACTION_BACK_AWAY = 19
local OPINION_REACTION_FLEE      = 34

local DoneIntro    = false
local ImprisonedFX = nil

function Init(quest, me)
    DoneIntro    = false
    ImprisonedFX = nil

    quest:EntitySetInFaction(me, "FACTION_MAP_KEEPER")
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsRespondToHit(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    quest:EntitySetWillBeUsingNarrator(me, "ARCHAEOLOGIST")
end

local function OnPredicateFail(quest, me)
    local S = MinionClifftopChaseState
    if me:MsgIsKilledBy("") then
        S.ReasonForFailure = 0
        S.MissionFailed = true
    end
end

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        return
    end
    if not quest:NewScriptFrame(me) then return end

    if not DoneIntro then
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if quest:StartCutscene({ HERO = hero, ARCH = me }, nil, nil, false) then
                quest:RunCutscene("CS_MINIONCHASE_PIER", true, false)
                DoneIntro = true
                if S.MissionTimerID ~= 0 and S.MissionTimer then
                    quest:UpdateQuestInfoTimer(S.MissionTimerID, quest:GetTimer(S.MissionTimer))
                end
                quest:EndCutscene()
            end
        else
            DoneIntro = true
        end
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_MEDIUM) do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then return end
    end

    quest:EntitySetOpinionReactionEnabled(me, OPINION_REACTION_FLEE, false)
    quest:EntitySetOpinionReactionEnabled(me, OPINION_REACTION_BACK_AWAY, false)
    quest:EntitySetCombatEnabled(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:ActivateQuest("Q_MinionClifftopChase_Barriers")

    local activeQuest = S.GetQuestName(quest)
    if not ImprisonedFX or ImprisonedFX:IsNull() or not ImprisonedFX:IsAlive() then
        ImprisonedFX = quest:CreateEffectAtPos("NYMPH_CAGE_IDLE", me:GetPos(), 0.0, false, false)
        if ImprisonedFX and not ImprisonedFX:IsNull() then
            quest:EntityAttachToScript(ImprisonedFX, activeQuest)
        end
    end

    while S.KilledGuardingMinions < 2 do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
        if not ImprisonedFX or ImprisonedFX:IsNull() or not ImprisonedFX:IsAlive() then
            ImprisonedFX = quest:CreateEffectAtPos("NYMPH_CAGE_IDLE", me:GetPos(), 0.0, false, false)
            if ImprisonedFX and not ImprisonedFX:IsNull() then
                quest:EntityAttachToScript(ImprisonedFX, activeQuest)
            end
        end
    end

    while true do
        local hero = quest:GetHero()
        local nearestMinion = (hero and not hero:IsNull()) and quest:GetNearestWithScriptName(hero, "MinionEscort") or nil
        if not nearestMinion or nearestMinion:IsNull() or not nearestMinion:IsAlive() then
            break
        end
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsOver(hero, nearestMinion, 15.0) then
            break
        end
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            break
        end
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    if ImprisonedFX and not ImprisonedFX:IsNull() and ImprisonedFX:IsAlive() then
        quest:RemoveThing(ImprisonedFX, false, true)
    end
    quest:CreateEffectAtPos("NYMPH_CAGE_FADE", me:GetPos(), 0.0, false, false)
    quest:DeactivateQuest("Q_MinionClifftopChase_Barriers", 0)
    quest:SetIsPushableByHero(me, true)
    quest:ModifyThingHealth(me, 20.0, false)
    quest:EntitySetAsKillable(me, false, true)
    S.MapKeeperSaidDialog = true

    me:ReleaseControl()

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:RunCutsceneWithSetup("CS_MINIONCHASE_OUTRO", { HERO = hero, ARCH = me }, nil, false, true, true)
    end

    quest:RemoveThing(me, false, true)
    S.MissionSucceeded = true

    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
end
