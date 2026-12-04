-- BH_GangGrunt entity script (ported from NScript::CQ_BountyHuntScript::CBH_GangGrunt)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local ENTITY_MOVE_RUN              = 1
local ESSG_WANDER_NEAR             = 4

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

function Main(quest, me)
    local S = BountyHuntState
    local C = BountyHuntConstants

    if not S.BountyHuntIntroComplete then
        quest:RemoveThing(me, false, false)
        return
    end
    if not quest:NewScriptFrame() then return end

    while not S.BanditCutsceneDone do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local runMarker = quest:GetThingWithScriptName(me:GetDataString())
    if runMarker and not runMarker:IsNull() then
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() or not quest:NewScriptFrame() then return end
        end
        me:MoveToPosition(runMarker:GetPos(), 1.0, ENTITY_MOVE_RUN)
        while not quest:IsDistanceBetweenThingsUnder(me, runMarker, 5.0) do
            if not me:IsAlive() or not quest:NewScriptFrame() then me:ReleaseControl(); return end
        end
        me:ReleaseControl()
        quest:SetWanderCentrePoint(me, runMarker:GetPos())
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
    end
    quest:SetWanderMinDistance(me, 0.0)
    quest:SetWanderMaxDistance(me, C.GruntWanderDist)
    quest:SetScriptingStateGroup(me, ESSG_WANDER_NEAR)

    while true do
        hero = quest:GetHero()
        local near = hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 20.0)
        if near or HitByHeroNonHeal(me) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    quest:SetScriptingStateGroup(me, 0)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end
    me:ClearCommands()

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        local tag = "TEXT_QST_017_BANDIT" .. tostring(S.BanditGruntTextCounter)
        local cid = quest:AddNewConversation(me, false, false)
        quest:AddPersonToConversation(cid, hero)
        quest:AddLineToConversation(cid, tag, me, hero, false)
        if S.BanditGruntTextCounter + 1 < 4 then
            S.BanditGruntTextCounter = S.BanditGruntTextCounter + 1
        end
    end

    if not quest:NewScriptFrame() then me:ReleaseControl(); return end
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    me:ReleaseControl()

    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
