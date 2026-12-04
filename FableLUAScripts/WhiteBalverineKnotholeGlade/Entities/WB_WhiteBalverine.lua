-- WB_WhiteBalverine entity script (ported from NScript::CQ_WhiteBalverineKnotholeGladeScript::CWB_WhiteBalverine)

local ENTITY_MOVE_RUN              = 1
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local MUSIC_SET_BOSS               = 0x17

local WBCounter = -1

function Init(quest, me)
    WBCounter = -1
    local hornLoc = quest:GetThingWithScriptName("KG_Gate")
    if hornLoc and not hornLoc:IsNull() then
        quest:PlayCriteriaSoundOnThing(hornLoc, "KNG_HORN")
    end
    quest:OverrideMusic(MUSIC_SET_BOSS, false, false)
end

local function IsHitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function Acquire(quest, thing, priority)
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function CountHits(quest, me, targetHits)
    WBCounter = quest:AddQuestInfoCounter("HUD_QUEST_ICON_WHITE_BALVERINE", targetHits, 1.0)
    quest:DisplayQuestInfo(true)

    local hits = 0
    while hits < targetHits do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            quest:RemoveQuestInfoElement(WBCounter)
            quest:DisplayQuestInfo(false)
            return false
        end
        if IsHitByHeroNonHeal(me) then
            hits = hits + 1
            quest:UpdateQuestInfoCounter(WBCounter, hits, -1)
        end
    end

    quest:RemoveQuestInfoElement(WBCounter)
    quest:DisplayQuestInfo(false)
    return true
end

local function EscapeToPoint(quest, me, markerName)
    local pt = quest:GetThingWithScriptName(markerName)
    if not pt or pt:IsNull() then return true end
    local pos = pt:GetPos()

    while quest:GetDistanceBetweenThingAndPos(me, pos) > 2.5 do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        me:MoveToPosition(pos, 0.5, ENTITY_MOVE_RUN)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end

    me:PlayAnimation("HOWL", false, false, false)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end

    me:PlayAnimation("ST_RUN_JUMP", false, false, false)
    quest:Pause(1.0)
    quest:CreateEffectAtPos("EFFECT_GRASS_CLUMPS", me:GetPos(), 0.0, false, false)
    return true
end

function Main(quest, me)
    local S = WhiteBalverineKnotholeGladeState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAsDamageable(me, false)
    quest:OpinionSourceSetAsExclusive(me, true)
    quest:EntitySetTargetable(me, true)

    while me:IsAlive() do
        if S.BalverineState == 2 then
            quest:SetThingPersistent(me, true)
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end

            if not CountHits(quest, me, 10) then return end

            quest:EntitySetTargetable(me, false)
            quest:EntitySetCombatType(me, "WHITE_BALVERINE_BLOCK_ALWAYS_ATTACK_STYLE")
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

            if not EscapeToPoint(quest, me, "WB_EscapePoint1") then
                me:ReleaseControl()
                return
            end

            me:ReleaseControl()
            quest:RemoveThing(me, false, true)
            S.BalverineState = 3
            return

        elseif S.BalverineState == 4 then
            quest:SetThingPersistent(me, true)
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end

            quest:EntitySetCombatType(me, "WHITE_BALVERINE_ATTACK_STYLE")
            if not CountHits(quest, me, 10) then return end

            quest:EntitySetTargetable(me, false)
            quest:EntitySetCombatType(me, "WHITE_BALVERINE_BLOCK_ALWAYS_ATTACK_STYLE")
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end

            if not EscapeToPoint(quest, me, "WB_EscapePoint2") then
                me:ReleaseControl()
                return
            end

            me:ReleaseControl()
            quest:RemoveThing(me, false, true)
            S.BalverineState = 5
            return

        elseif S.BalverineState == 6 then
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end
            quest:EntitySetCombatType(me, "WHITE_BALVERINE_ATTACK_STYLE")
            me:ReleaseControl()

            quest:SetThingPersistent(me, true)
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end

            if not CountHits(quest, me, 5) then return end

            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return end
            local dest = quest:GetThingWithScriptName("WB_RunPoint2")

            local runOffTimer = quest:RegisterTimer()
            quest:SetTimer(runOffTimer, 5)

            while quest:GetTimer(runOffTimer) > 0 do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    quest:DeregisterTimer(runOffTimer)
                    me:ReleaseControl()
                    return
                end

                if not me:IsPerformingScriptTask() and dest and not dest:IsNull() then
                    me:MoveToThing(dest, 0.0, ENTITY_MOVE_RUN)
                end

                if not quest:IsCameraPosOnScreen(me:GetPos()) or not me:IsPerformingScriptTask() then
                    S.BalverineState = 7
                    me:FadeOutAndKillEntity(true, 3.0, true)
                end
            end

            S.BalverineState = 7
            me:FadeOutAndKillEntity(true, 3.0, true)
            quest:DeregisterTimer(runOffTimer)
            me:ReleaseControl()
            return
        end

        if not quest:NewScriptFrame() then return end
    end
end
