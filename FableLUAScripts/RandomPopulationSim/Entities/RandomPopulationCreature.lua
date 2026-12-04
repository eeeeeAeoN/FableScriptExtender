-- RandomPopulationCreature entity script (ported from NScript::CV_RandomPopulationSimScript::CRandomPopulationCreature)

local PT_VILLAGERS = 0
local PT_GUARDS    = 1
local PT_BANDITS   = 2

local RANDOM_POP_TRADER_GOLD_MIN = 20
local RANDOM_POP_TRADER_GOLD_VAR = 10

local MyExit = nil
local MyType = PT_VILLAGERS
local AttachedToVillage = false
local HandledDeath = false

local function ClampScale(v)
    if v < 0.0 then return 0.0 end
    if v > 1.0 then return 1.0 end
    return v
end

function Init(quest, me)
    AttachedToVillage = false
    HandledDeath = false
    MyExit = quest:GetFurthestWithScriptName(me, "RandomPopulationExit")

    local name = me:GetName()
    if name == "RandomPopulationVillager" then
        MyType = PT_VILLAGERS
        local region = RandomPopulationSimState.CurrentPopulationRegion
        local scale = RandomPopulationSimState.CurrentPopulationScale[region] or 0.0
        local goldToCarry = RANDOM_POP_TRADER_GOLD_MIN + math.random(0, RANDOM_POP_TRADER_GOLD_VAR - 1)
        quest:EntityGiveGold(me, math.floor((1.0 - scale) * goldToCarry))
    elseif name == "RandomPopulationGuard" then
        MyType = PT_GUARDS
    elseif name == "RandomPopulationBandit" then
        MyType = PT_BANDITS
    else
        MyType = PT_VILLAGERS
    end

    RandomPopulationSimState.CreaturesAlive[MyType] = (RandomPopulationSimState.CreaturesAlive[MyType] or 0) + 1
end

function OnPredicateFail(quest, me)
    if HandledDeath then return end
    HandledDeath = true

    local alive = RandomPopulationSimState.CreaturesAlive[MyType] or 0
    RandomPopulationSimState.CreaturesAlive[MyType] = math.max(0, alive - 1)

    if me:MsgIsKilledBy("") then
        local region = RandomPopulationSimState.CurrentPopulationRegion
        local curScale = RandomPopulationSimState.CurrentPopulationScale[region] or 0.0
        if MyType == PT_BANDITS then
            RandomPopulationSimState.CurrentPopulationScale[region] = ClampScale(curScale - 0.05)
        else
            RandomPopulationSimState.CurrentPopulationScale[region] = ClampScale(curScale + 0.05)
        end
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    if not AttachedToVillage then
        AttachedToVillage = true
        if MyType == PT_BANDITS then
            local village = quest:GetThingWithScriptName("PopulationVillageEvil")
            if village and not village:IsNull() and village:IsAlive() then
                quest:EntityAttachToVillage(me, village)
            end
        elseif MyType <= PT_GUARDS then
            local village = quest:GetThingWithScriptName("PopulationVillageGood")
            if village and not village:IsNull() and village:IsAlive() then
                quest:EntityAttachToVillage(me, village)
            end
        end
    end

    quest:SetThingPersistent(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_LOW) do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            if not me:IsAlive() then OnPredicateFail(quest, me) end
            return
        end
    end

    if MyExit and not MyExit:IsNull() then
        local exitPos = MyExit:GetPos()
        while me:IsAlive() and quest:GetDistanceBetweenThingAndPos(me, exitPos) > 2.0 do
            me:MoveToPosition(exitPos, 0.0)
            while me:IsPerformingScriptTask() do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end
            if not me:IsAlive() or not quest:NewScriptFrame() then
                if not me:IsAlive() then OnPredicateFail(quest, me) end
                return
            end
        end
    end

    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        return
    end

    if MyType ~= PT_BANDITS then
        local region = RandomPopulationSimState.CurrentPopulationRegion
        local curScale = RandomPopulationSimState.CurrentPopulationScale[region] or 0.0
        RandomPopulationSimState.CurrentPopulationScale[region] = ClampScale(curScale - 0.05)
    end

    HandledDeath = true
    local alive = RandomPopulationSimState.CreaturesAlive[MyType] or 0
    RandomPopulationSimState.CreaturesAlive[MyType] = math.max(0, alive - 1)

    quest:RemoveThing(me, false, true)
    while quest:NewScriptFrame() do
    end
end
