-- MinionEscort.lua
-- Entity script for MinionEscort in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionEscort

local SpecialMinion = false
local CountDecremented = false

local function DecrementCount(S)
    if SpecialMinion and not CountDecremented then
        CountDecremented = true
        S.MinionCount = math.max(0, S.MinionCount - 1)
    end
end

function Init(quest, me)
    local S = MinionClifftopChaseState
    CountDecremented = false
    if quest:IsRegionLoaded("PrisonPath") then
        S.MinionCount = S.MinionCount + 1
        SpecialMinion = true
    else
        SpecialMinion = false
    end
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        DecrementCount(MinionClifftopChaseState)
    end
end

function OnPersist(quest, me, context)
    SpecialMinion = quest:PersistTransferBool(context, "SpecialMinion", SpecialMinion)
end

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then
        DecrementCount(S)
        return
    end
    if not quest:NewScriptFrame(me) then
        DecrementCount(S)
        return
    end

    quest:EntityAttachToScript(me, S.GetQuestName(quest))

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then
            DecrementCount(S)
            return
        end
    end

    DecrementCount(S)
end
