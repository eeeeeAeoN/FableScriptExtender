-- TestGateSwitch.lua
-- Entity script for TestGateSwitch in PersonalScript_GlobalThings

local function applyGates(quest, gates, open)
    for _, gate in ipairs(gates or {}) do
        if gate and not gate:IsNull() then
            if open then
                quest:OpenDoor(gate)
            else
                quest:CloseDoor(gate)
            end
        end
    end
end

function Init(quest, me)
end

function Main(quest, me)
    local gatesOpen = false
    local gates = quest:GetAllThingsWithScriptName("TestGate")

    quest:ShowMessage("YOUR GATE MUST HAVE A SCRIPT NAME OF 'TestGate' - (case sensitive without the quotes)", 10.0)
    applyGates(quest, gates, gatesOpen)

    while quest:NewScriptFrame() do
        if me:MsgIsUsedByHero() then
            gatesOpen = not gatesOpen
            applyGates(quest, gates, gatesOpen)
        end
    end
end
