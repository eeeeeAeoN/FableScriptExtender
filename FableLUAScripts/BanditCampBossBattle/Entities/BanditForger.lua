-- BanditForger entity script (ported from NScript::CQ_BanditCampBossBattleScript::CBanditForger)

local GROUP_SELECT_NONE            = 0
local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local GivenPass = false

function Init(quest, me)
    GivenPass = false
    quest:SetThingHasInformation(me, false, false, false)
    quest:EntitySetInFaction(me, "FACTION_TWINBLADE_CAMP_BANDITS")
    quest:SetIsPushableByHero(me, false)
end

function OnPersist(quest, me, context)
    GivenPass = quest:PersistTransferBool(context, "GivenPass", GivenPass)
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

local function IsHostileCheck(quest, me, hero)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO")
       or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
           and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO")) then
        return true
    end
    if hero and not hero:IsNull() and quest:AreEntitiesEnemies(me, hero) then
        return true
    end
    return false
end

local function SellPass(quest, me, C)
    local ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_SUCCESS")
    if not ok then return false end
    quest:GiveHeroObject("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", -1, false)
    quest:GiveHeroGold(-C.BAC_ForgerGoldAmount)
    quest:EntityGiveGold(me, C.BAC_ForgerGoldAmount)
    quest:RemoveItemFromContainer(me, "OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS")
    quest:GiveHeroExperience(C.EXPERIENCE_GRANT_SMALL)
    quest:ClearThingHasInformation(me)
    return true
end

function Main(quest, me)
    local S = BanditCampBossBattleState
    local C = BanditCampBossBattleConstants
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end
    if not Acquire(quest, me) then return end

    if not GivenPass then
        quest:GiveThingHeroRewardItem(me, "OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", "")
        GivenPass = true
    end

    local forgeTimer    = quest:RegisterTimer()
    quest:SetTimer(forgeTimer, 0)
    local stillOffering = true
    local notHostile    = true
    local wavedSecond   = false

    local function Cleanup()
        quest:DeregisterTimer(forgeTimer)
    end

    -- Phase 1: wave hero over and give initial sales pitch
    while stillOffering and notHostile and me:IsAlive() do
        local talked = false
        while not talked do
            local hero = quest:GetHero()
            if IsHostileCheck(quest, me, hero) then
                notHostile = false
                break
            end

            local heroHasPass = hero and not hero:IsNull()
                and quest:IsObjectInThingsPossession("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", hero)
            if quest:GetTimer(forgeTimer) <= 0 and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(hero, me, 10.0)
               and not S.Gate2Open and not heroHasPass then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
                me:PlayAnimation("ST_WAVE_SPECIAL_02", false, false, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame() then Cleanup(); return end
                end
                local tag = wavedSecond and "TEXT_QST_009_FORGER_ASIDE_SECOND"
                                        or "TEXT_QST_009_FORGER_ASIDE_FIRST"
                wavedSecond = not wavedSecond
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, tag, me, hero, false)
                quest:SetTimer(forgeTimer, 10)
            end

            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                talked = true
                break
            end

            if not me:IsAlive() or not quest:NewScriptFrame() then Cleanup(); return end
        end

        if not notHostile or not me:IsAlive() then break end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)

        local hero = quest:GetHero()
        local heroHasPass = hero and not hero:IsNull()
            and quest:IsObjectInThingsPossession("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", hero)
        local ok = true
        local moveToPhase2 = false

        if S.Gate2Open then
            ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_EARLY_NOT_NEED")
        elseif heroHasPass then
            ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_EARLY_GOT_PASS")
        else
            ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_CHAT")
            if ok then
                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_009_FORGER_CHAT_QUESTION",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                if ans == 1 then
                    if quest:GetHeroGold() >= C.BAC_ForgerGoldAmount then
                        ok = SellPass(quest, me, C)
                        stillOffering = false
                    else
                        ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_FAILED")
                        moveToPhase2 = true
                    end
                else
                    ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_TURNED_DOWN")
                    moveToPhase2 = true
                end
            end
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if not ok then Cleanup(); return end

        if moveToPhase2 then break end
    end

    -- Phase 2: repeat question if initially turned down or couldn't afford
    while stillOffering and notHostile and me:IsAlive() do
        local talked = false
        while not talked do
            local hero = quest:GetHero()
            if IsHostileCheck(quest, me, hero) then
                notHostile = false
                break
            end
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                talked = true
                break
            end
            if not me:IsAlive() or not quest:NewScriptFrame() then Cleanup(); return end
        end

        if not notHostile or not me:IsAlive() then break end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)

        local hero = quest:GetHero()
        local heroHasPass = hero and not hero:IsNull()
            and quest:IsObjectInThingsPossession("OBJECT_RESIDENTIAL_BANDIT_CAMP_PASS", hero)
        local ok = true

        if S.Gate2Open or heroHasPass then
            ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_LATE_NOT_NEED")
        else
            local ans = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_009_FORGER_SECOND_QUESTION",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )
            if ans == 1 then
                if quest:GetHeroGold() >= C.BAC_ForgerGoldAmount then
                    ok = SellPass(quest, me, C)
                    stillOffering = false
                else
                    ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_SECOND_FAIL")
                end
            else
                ok = SpeakWait(quest, me, "TEXT_QST_009_FORGER_TURNED_DOWN")
            end
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if not ok then Cleanup(); return end
    end

    if not notHostile and me:IsAlive() then
        quest:ClearThingHasInformation(me)
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:GiveThingBestEnemyTarget(me, hero)
        end
    end

    me:ReleaseControl()
    while me:IsAlive() do
        if not quest:NewScriptFrame() then break end
    end
    Cleanup()
end
