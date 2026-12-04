-- V_HauntedHouse quest script (ported from NScript::CV_HauntedHouseScript)

HauntedHouseState = HauntedHouseState or {
    UndeadBar       = 0.0,
    GuiCounter      = 0,
    CellarDoorOpen  = false,
    HeroBeenToChest = false,
    InHouse         = false,
    UndeadAlive     = 0,
    MaxUndead       = 4,
}

local function SetCandlesState(quest, isOn)
    local candles = quest:GetAllThingsWithScriptName("CandleToLight")
    for _, candle in ipairs(candles) do
        if candle and not candle:IsNull() and candle:IsAlive() then
            quest:EntitySetLightAsOn(candle, isOn)
        end
    end
end

function Init(quest)
    local S = HauntedHouseState
    S.UndeadBar       = 0.0
    S.GuiCounter      = 0
    S.CellarDoorOpen  = false
    S.HeroBeenToChest = false
    S.InHouse         = false
    S.UndeadAlive     = 0
    S.MaxUndead       = 4
end

function OnPersist(quest, context)
    local S = HauntedHouseState
    S.CellarDoorOpen  = quest:PersistTransferBool(context, "CellarDoorOpen", S.CellarDoorOpen)
    S.HeroBeenToChest = quest:PersistTransferBool(context, "HeroBeenToChest", S.HeroBeenToChest)
end

function CheckRegionLeaving(quest)
    local S = HauntedHouseState
    while quest:NewScriptFrame() do
        quest:SetCreatureGeneratorsEnabled("HauntedHouse", false)
        while not quest:IsRegionLoaded("HauntedHouse") do
            if not quest:NewScriptFrame() then return end
        end

        local cellarDoor = quest:GetThingWithScriptName("HH_CellarDoor")
        if cellarDoor and not cellarDoor:IsNull() then
            quest:SetThingAsUsable(cellarDoor, false)
        end

        while quest:IsRegionLoaded("HauntedHouse") do
            if not quest:NewScriptFrame() then return end
        end

        quest:RemoveQuestInfoElement(S.GuiCounter)
    end
end

function Main(quest)
    local S = HauntedHouseState
    local doneThisBefore = false
    local fxBarrier = nil
    local forcefield1 = nil
    local forcefield2 = nil

    while not quest:IsQuestCompleted("Q_TraderEscort") do
        if not doneThisBefore and quest:IsRegionLoaded("HauntedHouse") then
            fxBarrier = quest:GetThingWithScriptName("PreBarrierHere")
            if fxBarrier and not fxBarrier:IsNull() then
                local pos = fxBarrier:GetPos()
                forcefield1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_01", pos, 0.0, false, false)
                forcefield2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_02", pos, 0.0, false, false)
            end

            local cellarDoor = quest:GetThingWithScriptName("HH_CellarDoor")
            if cellarDoor and not cellarDoor:IsNull() then
                quest:SetThingAsUsable(cellarDoor, false)
            end

            local lockableDoor = quest:GetThingWithScriptName("DoorToLock")
            if lockableDoor and not lockableDoor:IsNull() then
                quest:EntitySetAsDrawable(lockableDoor, false)
            end

            SetCandlesState(quest, false)
            doneThisBefore = true
        end

        if fxBarrier and not fxBarrier:IsNull() and fxBarrier:IsAlive()
           and (not forcefield1 or forcefield1:IsNull() or not forcefield1:IsAlive())
           and (not forcefield2 or forcefield2:IsNull() or not forcefield2:IsAlive()) then
            local pos = fxBarrier:GetPos()
            forcefield1 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_01", pos, 0.0, false, false)
            forcefield2 = quest:CreateEffectAtPos("NEW_RED_FORCEFIELD_IDLE_SMALL_02", pos, 0.0, false, false)
        end

        if doneThisBefore and not quest:IsRegionLoaded("HauntedHouse") then
            doneThisBefore = false
        end

        if not quest:NewScriptFrame() then return end
    end

    if forcefield1 and not forcefield1:IsNull() and forcefield1:IsAlive()
       and forcefield2 and not forcefield2:IsNull() and forcefield2:IsAlive() then
        quest:RemoveThing(forcefield1, false, true)
        quest:RemoveThing(forcefield2, false, true)
    end

    quest:AddEntityBinding("M_UndeadHere",      "HauntedHouse/Entities/M_UndeadHere")
    quest:AddEntityBinding("HHUndead",          "HauntedHouse/Entities/HHUndead")
    quest:AddEntityBinding("M_QuestControl",    "HauntedHouse/Entities/M_QuestControl")
    quest:AddEntityBinding("M_HeroInsideHouse", "HauntedHouse/Entities/M_HeroInsideHouse")
    quest:FinalizeEntityBindings()

    quest:CreateThread("CheckRegionLeaving")

    while not S.InHouse do
        if quest:IsRegionLoaded("HauntedHouse") then
            SetCandlesState(quest, false)
            while quest:IsRegionLoaded("HauntedHouse") and not S.InHouse do
                if not quest:NewScriptFrame() then return end
            end
        else
            if not quest:NewScriptFrame() then return end
        end
    end

    SetCandlesState(quest, true)

    while not S.CellarDoorOpen do
        if not quest:NewScriptFrame() then return end
    end

    SetCandlesState(quest, false)
end
