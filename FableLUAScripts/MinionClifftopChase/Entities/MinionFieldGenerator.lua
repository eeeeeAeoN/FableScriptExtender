-- MinionFieldGenerator.lua
-- Entity script for MinionFieldGenerator in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionFieldGenerator (OnPredicateFail COMDAT-merged)

local SCRIPT_AI_PRIORITY_HIGH    = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local ENTITY_MOVE_RUN            = 1

local DoneIntro = false

function Init(quest, me)
    DoneIntro = false
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        MinionClifftopChaseState.KilledMinionFieldGenerator = true
    end
end

function Main(quest, me)
    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        return
    end
    if not quest:NewScriptFrame(me) then
        if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
        return
    end

    if not DoneIntro then
        quest:RunCutsceneWithSetup("CS_MINIONCHASE_FARM", { MINION = me }, nil, false, true, false)
        quest:HeroReceiveMessageFromGuildMaster("TEXT_QST_045_GUILDMASTER_BARRIER", "", true, true)
        DoneIntro = true
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            return
        end
    end

    local windmill = quest:GetThingWithScriptName("M_SummonerToWindmill")
    if windmill and not windmill:IsNull() then
        local runOffPos = windmill:GetPos()
        while me:GetDistanceBetweenThingAndPos(runOffPos) > 2.0 do
            me:MoveToPosition(runOffPos, 0.0, ENTITY_MOVE_RUN)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() then OnPredicateFail(quest, me) return end
                if not quest:NewScriptFrame(me) then
                    if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
                    me:ReleaseControl()
                    return
                end
            end
            if not me:IsAlive() then OnPredicateFail(quest, me) return end
            if not quest:NewScriptFrame(me) then
                if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
                me:ReleaseControl()
                return
            end
        end
    end

    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGH) do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            return
        end
    end

    local barrier = quest:GetThingWithScriptName("MagicBarrier")
    if barrier and not barrier:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, barrier, false)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then
            if not me:IsAlive() or me:IsDead() then OnPredicateFail(quest, me) end
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
    OnPredicateFail(quest, me)
end
