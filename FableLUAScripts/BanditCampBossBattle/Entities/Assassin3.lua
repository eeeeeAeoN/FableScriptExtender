-- Assassin3 entity script (ported from NScript::CQ_BanditCampBossBattleScript::CAssassin3)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetInFaction(me, "FACTION_HERO")
    quest:SetIsPushableByHero(me, false)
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
    local S = BanditCampBossBattleState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    quest:SetIsPushableByHero(me, false)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local initialAngle = me:GetAngleXY()
    local talkedTo = false

    while not S.AssassinsUnderAttack and not S.AssassinCutsceneTriggered do
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
        if hitByHero then
            S.AssassinsUnderAttack = true
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local tag = talkedTo and "TEXT_QST_009_ASSASSIN3_REPEAT" or "TEXT_QST_009_ASSASSIN3_INTRO"
            talkedTo  = true
            local ok  = SpeakWait(quest, me, tag)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            quest:EntitySetFacingAngle(me, initialAngle, false)
            if not ok then me:ReleaseControl(); return end
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    if S.AssassinCutsceneTriggered or S.AssassinsUnderAttack then
        me:ReleaseControl()
    end
    quest:ClearThingHasInformation(me)
end
