-- BSGateGuard.lua
-- Entity script for BSGateGuard in PersonalScript_GlobalThings

local SCRIPT_AI_PRIORITY_LOW = 1
local ENTITY_MOVE_WALK = 0

local function distanceBetweenPos(a, b)
    if not a or not b or not a.x or not b.x then return math.huge end
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = a.z - b.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame() or not me:IsAlive() then
        return
    end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_LOW) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return
        end
    end

    local homePos = me:GetHomePos()
    if homePos and homePos.x and distanceBetweenPos(me:GetPos(), homePos) > 1.0 then
        while distanceBetweenPos(me:GetPos(), homePos) > 2.0 do
            if not quest:NewScriptFrame() or not me:IsAlive() then
                me:ReleaseControl()
                return
            end
            me:MoveToPosition(homePos, 0.0, ENTITY_MOVE_WALK)
            while me:IsPerformingScriptTask() do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    me:ReleaseControl()
                    return
                end
            end
        end

        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(me, hero, true)
        end
    end

    while quest:NewScriptFrame() and me:IsAlive() do
    end

    me:ReleaseControl()
end
