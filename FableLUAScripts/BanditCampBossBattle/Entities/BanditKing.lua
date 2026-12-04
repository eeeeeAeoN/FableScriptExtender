-- BanditKing entity script (ported from NScript::CQ_BanditCampBossBattleScript::CBanditKing)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local healthBarIndex = -1
local deathHandled   = false

function OnPredicateFail(quest, me)
    if deathHandled then return end
    local S = BanditCampBossBattleState
    if me and not me:IsNull() and (me:MsgIsKilledBy("") or me:IsDead()) then
        deathHandled = true
        S.TwinBladeKilled = true
        quest:SetMasterGameState("BanditCampTwinbladeKilled", true)
    end
    quest:DisplayQuestInfo(false)
    if healthBarIndex >= 0 then
        quest:RemoveQuestInfoElement(healthBarIndex)
        healthBarIndex = -1
    end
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

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local BEGGING_KEYS = {
    [0] = "TEXT_QST_009_TWINBLADE_BEGGING_10",
    [1] = "TEXT_QST_009_TWINBLADE_BEGGING_20",
    [2] = "TEXT_QST_009_TWINBLADE_BEGGING_30",
    [3] = "TEXT_QST_009_TWINBLADE_BEGGING_40",
    [4] = "TEXT_QST_009_TWINBLADE_BEGGING_50",
}

function Main(quest, me)
    local S = BanditCampBossBattleState
    healthBarIndex = -1
    deathHandled   = false
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    quest:SetThingPersistent(me, false)

    quest:SetQuestCardObjective("Q_BanditCamp", "TEXT_QUEST_BANDIT_CAMP_OBJECTIVE_07", "", "BanditCampMain")
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    quest:EntitySetAbleToBeEngagedInCombat(me, false)

    local initialHealth = math.floor(quest:GetHealth(me))
    local quarterMoan   = false
    local halfMoan      = false
    local kingDieTimer  = quest:RegisterTimer()
    quest:SetTimer(kingDieTimer, 0)

    while not S.ItsAllOver do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(kingDieTimer)
            return
        end
        if not me:IsAlive() then
            OnPredicateFail(quest, me)
            quest:DeregisterTimer(kingDieTimer)
            return
        end

        S.KingHealth = math.floor(quest:GetHealth(me))
        local hero = quest:GetHero()

        if S.KingHealth < math.floor((3 * initialHealth) / 4) and not quarterMoan
           and quest:GetTimer(kingDieTimer) <= 0 and hero and not hero:IsNull() then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_009_TWINBLADE_TAUNT_10", me, hero, false)
            quarterMoan = true
            quest:SetTimer(kingDieTimer, 8)
        end

        if S.KingHealth < math.floor(initialHealth / 2) and not halfMoan
           and quest:GetTimer(kingDieTimer) <= 0 and hero and not hero:IsNull() then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_009_TWINBLADE_TAUNT_20", me, hero, false)
            halfMoan = true
            quest:SetTimer(kingDieTimer, 8)
        end
    end

    if not Acquire(quest, me) then
        if not me:IsAlive() then OnPredicateFail(quest, me) end
        quest:DeregisterTimer(kingDieTimer)
        return
    end

    local pleadTimer = quest:RegisterTimer()
    quest:SetTimer(pleadTimer, 0)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetFacingAngleTowardsThing(me, hero, false)
        quest:EntitySetFacingAngleTowardsThing(hero, me, false)
    end

    me:PlayLoopingAnimation("DEFEATED_POSE", -1, false, false)

    local pleadLevel = 0
    local attacked   = false

    while me:IsAlive() and not attacked do
        if quest:GetTimer(pleadTimer) <= 0 then
            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local tag = BEGGING_KEYS[pleadLevel]
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, tag, me, hero, false)
            end
            if pleadLevel < 4 then
                pleadLevel = pleadLevel + 1
            else
                pleadLevel = 3
            end
            quest:SetTimer(pleadTimer, 10)
        end

        if HitByHeroNonHeal(me) then
            attacked = true
            break
        end

        if not quest:NewScriptFrame() then
            me:ReleaseControl()
            quest:DeregisterTimer(pleadTimer)
            quest:DeregisterTimer(kingDieTimer)
            return
        end
    end

    if not me:IsAlive() then
        OnPredicateFail(quest, me)
        me:ReleaseControl()
        quest:DeregisterTimer(pleadTimer)
        quest:DeregisterTimer(kingDieTimer)
        return
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    me:ClearAllActionsIncludingLoopingAnimations()
    local ok = SpeakWait(quest, me, "TEXT_QST_009_TWINBLADE_OVER")

    if not ok then
        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if not me:IsAlive() then OnPredicateFail(quest, me) end
        me:ReleaseControl()
        quest:DeregisterTimer(pleadTimer)
        quest:DeregisterTimer(kingDieTimer)
        return
    end

    S.TwinBladeAttacked = true
    S.AngryBanditNeeded = 4
    me:ReleaseControl()

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetAbleToBeEngagedInCombat(me, true)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    quest:DisplayQuestInfo(true)
    healthBarIndex = quest:AddQuestInfoBar(
        initialHealth,
        0.0,
        { R = 255, G = 0, B = 0, A = 255 },
        { R = 255, G = 0, B = 0, A = 255 },
        "HUD_QUEST_ICON_TWINBLADE",
        "",
        1.0
    )

    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
        if healthBarIndex >= 0 then
            quest:UpdateQuestInfoBar(healthBarIndex, quest:GetHealth(me), -1.0, -1.0)
        end
    end

    if not me:IsAlive() then
        OnPredicateFail(quest, me)
    end

    quest:DeregisterTimer(pleadTimer)
    quest:DeregisterTimer(kingDieTimer)
end
