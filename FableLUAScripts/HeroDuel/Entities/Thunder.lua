-- Thunder entity script (ported from NScript::CV_HeroDuelScript::CThunder)

local CUTSCENE_BEHAVIOUR_PAUSED  = 1
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local MaxHealth       = 0
local RecoveredHealth = 0

function Init(quest, me)
    MaxHealth       = math.floor(quest:GetHealth(me))
    RecoveredHealth = 0
    HeroDuelState.MyHealth = MaxHealth
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetCutsceneBehaviour(me, CUTSCENE_BEHAVIOUR_PAUSED)
end

function Main(quest, me)
    local S = HeroDuelState

    while not S.DuelStarted do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    -- Phase 1 (Hilltop)
    local threshold1 = math.floor(MaxHealth / 2) + 5
    while S.MyHealth > threshold1 do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    MaxHealth       = threshold1
    RecoveredHealth = math.floor(MaxHealth - quest:GetHealth(me))
    quest:ModifyThingHealth(me, RecoveredHealth)
    S.FirstFleeCutscene(quest)

    -- Phase 2 (Cliff / Path)
    local threshold2 = math.floor(MaxHealth / 2) + 5
    while S.MyHealth > threshold2 do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    MaxHealth       = threshold2
    RecoveredHealth = math.floor(MaxHealth - quest:GetHealth(me))
    quest:ModifyThingHealth(me, RecoveredHealth)

    if not quest:IsLevelLoaded("HeroDualAreaCave") then
        S.SecondFleeCutscene(quest)
    end

    -- Phase 3 (Transition & Cave)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    while not quest:IsLevelLoaded("HeroDualAreaCave") do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
    hero = quest:GetHero()
    quest:EntitySetAsAllowedToFollowHero(me, false)
    if hero and not hero:IsNull() then
        quest:SetEntityAsRegionFollowing(hero, me, false)
    end

    while S.MyHealth > 5 do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    S.DuelLost(quest)
end
