-- Gate1GuardInner entity script (ported from NScript::CQ_BanditCampScript::CGate1GuardInner)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_TWINBLADE_CAMP_BANDITS")
    BanditCampState.AttackedOuterGateGuards = false
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = BanditCampState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    while me:IsAlive() do
        if S.Gate1Open then
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1B_ASIDE")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then me:ReleaseControl(); return end
            end

            local hero = quest:GetHero()
            if S.AttackedOuterGateGuards then
                if hero and not hero:IsNull() then
                    quest:GiveThingBestEnemyTarget(me, hero)
                end
                me:ReleaseControl()
                while me:IsAlive() do
                    if not quest:NewScriptFrame() then return end
                end
                return
            end

            local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
                or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                    and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

            if hitByHero then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                SpeakWait(quest, me, "TEXT_QST_009_BANDIT1B_ATTACKED_NEW")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                S.AttackedOuterGateGuards = true
                if hero and not hero:IsNull() then
                    quest:GiveThingBestEnemyTarget(me, hero)
                end
                me:ReleaseControl()
                while me:IsAlive() do
                    if not quest:NewScriptFrame() then return end
                end
                return
            end
        end

        if not quest:NewScriptFrame() then break end
    end

    me:ReleaseControl()
end
