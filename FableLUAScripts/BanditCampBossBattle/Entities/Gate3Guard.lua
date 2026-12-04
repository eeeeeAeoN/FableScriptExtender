-- Gate3Guard entity script (ported from NScript::CQ_BanditCampBossBattleScript::CGate3Guard)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

function Init(quest, me)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetInFaction(me, "FACTION_TWINBLADE_CAMP_BANDITS")
    quest:SetIsPushableByHero(me, false)
end

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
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
    if not Acquire(quest, me) then return end

    local moanTimer  = quest:RegisterTimer()
    quest:SetTimer(moanTimer, 0)
    local spokenToMe = false
    local talkedTo   = false

    quest:SetQuestCardObjective("Q_BanditCamp", "TEXT_QUEST_BANDIT_CAMP_OBJECTIVE_06", "", "BanditCampMain")

    while me:IsAlive() do
        local hero = quest:GetHero()
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            me:ReleaseControl()
            quest:ClearThingHasInformation(me)
            quest:DeregisterTimer(moanTimer)
            while me:IsAlive() do
                if not quest:NewScriptFrame() then return end
            end
            return
        end

        if not S.Gate3Open then
            if quest:GetTimer(moanTimer) <= 0 and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(hero, me, 8.0) then
                local tag
                if not talkedTo then
                    tag = "TEXT_QST_009_BANDIT3_COMMENT_FIRST"
                    talkedTo = true
                else
                    tag = "TEXT_QST_009_BANDIT3_COMMENT_SECOND"
                end
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, tag, me, hero, false)
                quest:SetTimer(moanTimer, 10)
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                me:ReleaseControl()
                if not Acquire(quest, me) then break end
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local tag
                if not spokenToMe then
                    tag = "TEXT_QST_009_BANDIT3_COMMENT_FIRST_CHAT"
                    spokenToMe = true
                else
                    tag = "TEXT_QST_009_BANDIT3_COMMENT_SECOND_CHAT"
                end
                local ok = SpeakWait(quest, me, tag)
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then break end
            end
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(moanTimer)
    me:ReleaseControl()
end
