-- BH_GangGruntSpawn entity script (ported from NScript::CQ_BountyHuntScript::CBH_GangGruntSpawn)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest, me)
    local S = BountyHuntState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    local waitTimer = quest:RegisterTimer()
    quest:SetTimer(waitTimer, 0)

    local data = me:GetDataString()
    if data and data ~= "" and data ~= "NULL" then
        local secs = tonumber(data)
        if secs then
            quest:SetTimer(waitTimer, secs)
        end
    end

    while true do
        local hero = quest:GetHero()
        local seen = hero and not hero:IsNull() and quest:CanThingBe_Seen_ByOtherThing(hero, me)
        if HitByHeroNonHeal(me) or seen or quest:GetTimer(waitTimer) == 0 then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame() then
            quest:DeregisterTimer(waitTimer)
            return
        end
    end

    quest:DeregisterTimer(waitTimer)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while not S.QuestSucceeded and not S.QuestFailed do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local exitMkr = quest:GetNearestWithDefName(me, "REGION_EXIT_POINT")
    if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
        if me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) then
            me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
            while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) and not quest:MsgOnRegionLoaded() do
                if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
            end
            me:ReleaseControl()
        end
        me:FadeOutAndKillEntity(true, 1.0, true)
    end
end
