-- GuardOutsideWoods.lua
-- Entity script for GuardOutsideWoods in Q_HeroSoulsGuildmaster
-- Ported from NScript::CQ_HeroSoulsGuildmasterScript::CGuardOutsideWoods (Init COMDAT-merged)

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local NumberOfWarnings = 0

function Init(quest, me)
    NumberOfWarnings = 0
end

local function HitByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function AttackHero(quest, me)
    HeroSoulsGuildmasterState.OutsideWoodGuardsAttack = true
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    quest:MiniMapRemoveMarker(me)
    me:ReleaseControl()
    while me:IsAlive() and quest:NewScriptFrame(me) do
    end
end

function Main(quest, me)
    local S = HeroSoulsGuildmasterState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")

    while me:IsAlive() do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if S.GiveWarningCutscene and quest:IsDistanceBetweenThingsUnder(me, hero, 35.0) then
                S.GiveWarningCutscene = false
                me:ReleaseControl()
                HeroSoulsGuildmasterState.PlayCutscene(quest, "CS_WARNEDBYGUARDS")
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            end

            hero = quest:GetHero()
            if NumberOfWarnings == 0 and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(me, hero, 30.0) then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B04_GUILDWOODSGUARD_CLOSE_10", me, hero, false)
                NumberOfWarnings = 1
                me:PlayAnimation("HALT", false, true, false)
            elseif NumberOfWarnings == 1 and hero and not hero:IsNull()
                   and quest:IsDistanceBetweenThingsUnder(me, hero, 18.0) then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B04_GUILDWOODSGUARD_CLOSER_10", me, hero, false)
                NumberOfWarnings = 2
                me:PlayAnimation("HALT", false, true, false)
            elseif NumberOfWarnings == 2 and hero and not hero:IsNull()
                   and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B04_GUILDWOODSGUARD_TOO_CLOSE_10", me, hero, false)
                AttackHero(quest, me)
                return
            end
        end

        if HitByHero(me) or S.OutsideWoodGuardsAttack then
            AttackHero(quest, me)
            return
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    me:ReleaseControl()
end
