-- Gate1GuardOuter entity script (ported from NScript::CQ_BanditCampScript::CGate1GuardOuter)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14
local EXPERIENCE_GRANT_MEDIUM      = 50

local AIState = 0

function Init(quest, me)
    AIState = 0
    if not BanditCampState.Gate1Open then
        quest:SetThingHasInformation(me, false, true, false)
    end
    quest:EntitySetInFaction(me, "FACTION_TWINBLADE_CAMP_BANDITS")
    quest:SetIsPushableByHero(me, false)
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

    local moanTimer  = quest:RegisterTimer()
    quest:SetTimer(moanTimer, 0)
    local talkedTo   = false
    local failedOnce = false

    while me:IsAlive() do
        local hero = quest:GetHero()

        if S.Gate1Open then
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)
                local ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_ASIDE")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then
                    quest:DeregisterTimer(moanTimer)
                    me:ReleaseControl()
                    return
                end
            end
        else
            if quest:GetTimer(moanTimer) <= 0 and hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                local tag
                if not talkedTo then
                    talkedTo = true
                    tag = "TEXT_QST_009_BANDIT1_CALL_OVER_FIRST"
                else
                    tag = "TEXT_QST_009_BANDIT1_CALL_OVER_SECOND"
                end
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, tag, me, hero, false)
                quest:SetTimer(moanTimer, 10)
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and hero and not hero:IsNull() then
                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                local shirt    = quest:IsWearingClothingItem(hero, "OBJECT_HERO_SHIRT_BANDITCAMP")
                local trousers = quest:IsWearingClothingItem(hero, "OBJECT_HERO_TROUSERS_BANDITCAMP")
                local hat      = quest:IsWearingClothingItem(hero, "OBJECT_HERO_HAT_BANDITCAMP")
                local boots    = quest:IsWearingClothingItem(hero, "OBJECT_HERO_BOOTS_BANDITCAMP")
                local gloves   = quest:IsWearingClothingItem(hero, "OBJECT_HERO_GLOVES_BANDITCAMP")

                local ok = true
                if not shirt and not trousers and not hat and not boots and not gloves then
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_NO_DISGUISE")
                    failedOnce = true
                elseif not shirt then
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_NO_SHIRT")
                    failedOnce = true
                elseif not trousers then
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_NO_TROUSERS")
                    failedOnce = true
                elseif not hat then
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_NO_HAT")
                    failedOnce = true
                elseif not boots then
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_NO_BOOTS")
                    failedOnce = true
                elseif not gloves then
                    ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_NO_GLOVES")
                    failedOnce = true
                else
                    ok = SpeakWait(quest, me, failedOnce and "TEXT_QST_009_BANDIT1_TRIED_AND_IN" or "TEXT_QST_009_BANDIT1_STRAIGHT_IN")
                    if ok then
                        local village = quest:GetNearestWithDefName(hero, "VILLAGE_BANDIT_CAMP_MAIN")
                        if village and not village:IsNull() and quest:IsSleepingTime(village) then
                            ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_BANDITS_SLEEPING")
                        end
                    end
                    if ok then
                        ok = SpeakWait(quest, me, "TEXT_QST_009_BANDIT1_GATE_OPEN")
                    end
                    if ok then
                        local gate1 = quest:GetThingWithScriptName("Gate1")
                        if gate1 and not gate1:IsNull() then
                            quest:OpenDoor(gate1)
                        end
                        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_BANDIT_CAMP_OBJECTIVE_05", "BanditCampBoss", "BanditCampEntrance")
                        S.Gate1Open = true
                        quest:GiveHeroExperience(EXPERIENCE_GRANT_MEDIUM)
                        quest:ClearThingHasInformation(me)
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if not ok then
                    quest:DeregisterTimer(moanTimer)
                    me:ReleaseControl()
                    return
                end
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_009_BANDIT1_ATTACKED_NEW", me, hero, false)
            end
            S.AttackedOuterGateGuards = true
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
        elseif S.AttackedOuterGateGuards then
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            me:ReleaseControl()
            quest:DeregisterTimer(moanTimer)
            while me:IsAlive() do
                if not quest:NewScriptFrame() then return end
            end
            return
        end

        if not quest:NewScriptFrame() then break end
    end

    quest:DeregisterTimer(moanTimer)
    me:ReleaseControl()
end
