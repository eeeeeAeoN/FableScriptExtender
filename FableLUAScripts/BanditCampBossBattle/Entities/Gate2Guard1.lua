-- Gate2Guard1 entity script (ported from NScript::CQ_BanditCampBossBattleScript::CGate2Guard1)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local AIState = 0

function Init(quest, me)
    AIState = 0
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetInFaction(me, "FACTION_TWINBLADE_CAMP_BANDITS")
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

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = BanditCampBossBattleState
    local C = BanditCampBossBattleConstants
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end
    if not Acquire(quest, me) then return end

    quest:EntitySetAsKillable(me, false, true)
    local moanTimer = quest:RegisterTimer()
    quest:SetTimer(moanTimer, 0)
    local talkedTo  = false
    local hitNumber = 0

    while me:IsAlive() do
        local hero = quest:GetHero()
        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if not S.Gate2Open then
            if hitByHero then
                if hitNumber == 0 then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    local ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT2_HIT_FIRST")
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:SetFriendsWithEverythingFlag(true)
                    hitNumber = 1
                    if not ok then break end
                elseif hitNumber == 1 then
                    quest:StartMovieSequence()
                    quest:PauseAllNonScriptedEntities(true)
                    local ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT2_HIT_SECOND")
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:SetFriendsWithEverythingFlag(true)
                    if not ok then break end
                end
            end

            if quest:GetTimer(moanTimer) <= 0 and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(hero, me, 8.0) then
                local tag
                if not talkedTo then
                    tag = "TEXT_QST_009_BANDIT2_COMMENT_FIRST"
                    talkedTo = true
                else
                    tag = "TEXT_QST_009_BANDIT2_COMMENT_SECOND"
                end
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, tag, me, hero, false)
                quest:SetTimer(moanTimer, 10)
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                S.SpokenToSecondGuard = true
                me:ReleaseControl()
                if not Acquire(quest, me) then break end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local ok = true
                if not hero or hero:IsNull()
                   or not quest:IsObjectInThingsPossession("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", hero) then
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT2_GATE_BLOCKED")
                else
                    quest:GiveHeroExperience(C.EXPERIENCE_GRANT_MEDIUM)
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT2_GIVEN_CAMP_PASS")
                    if ok then
                        S.Gate2Open        = true
                        S.PendingGateDelay = 2.0
                        S.PendingGateDoor  = "Gate2Outer"
                        quest:CreateThread("OpenGate")
                        local cid = quest:AddNewConversation(me, false, false)
                        quest:AddPersonToConversation(cid, hero)
                        quest:AddLineToConversation(cid, "TEXT_QST_009_BANDIT2_PASS", me, hero, false)
                        quest:ClearThingHasInformation(me)
                    end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then break end
                me:ReleaseControl()
                if not Acquire(quest, me) then break end
            end
        else
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT2_ASIDE")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then break end
            end

            if hitByHero then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                SpeakWait(quest, me, "TEXT_QST_009_BANDIT2_ATTACKED_NEW")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()

                me:SetFriendsWithEverythingFlag(false)
                quest:EntitySetAsKillable(me, true, true)
                if hero and not hero:IsNull() then
                    quest:GiveThingBestEnemyTarget(me, hero)
                end
                quest:ClearThingHasInformation(me)
                me:ReleaseControl()
                quest:DeregisterTimer(moanTimer)
                while me:IsAlive() do
                    if not quest:NewScriptFrame() then return end
                end
                return
            end
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(moanTimer)
    me:ReleaseControl()
end
