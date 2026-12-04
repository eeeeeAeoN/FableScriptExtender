-- TC_BanditFollower entity script (ported from NScript::CQ_TraderConflictEvilScript::CTC_BanditFollower)

local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") then
        quest:SetMasterGameState("TCEKeepBanditFollowerAlive", false)
    end
end

local function HitByHeroNonHeal(me)
    return me:MsgIsHitBy("SCRIPT_NAME_HERO")
        or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
            and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))
end

local function PlayConvLine(quest, me, tag)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    local cid = quest:AddNewConversation(me, false, false)
    quest:AddPersonToConversation(cid, hero)
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

function Main(quest, me)
    local S = TraderConflictEvilState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then OnPredicateFail(quest, me); return end

    local hitWarning      = false
    local setAgainstHero  = false

    quest:EntityAttachToScript(me, S.GetQuestName(quest))
    quest:EntitySetInFaction(me, "FACTION_BANDITS_FRIENDLY")
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
    quest:EntitySetAsMirroringHeroEnemyRelationsWhileFollowing(me, false)

    while not S.QuestStartScreened do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end
    end

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 1.0, true)
    end
    quest:AddQuestInfoBarHealth(me, { R = 255, G = 0, B = 0, A = 255 }, "HUD_QUEST_ICON_BANDIT", 1.0)

    while not S.MissionSucceeded do
        if not me:IsAlive() then OnPredicateFail(quest, me); return end
        if not quest:NewScriptFrame() then return end

        if not setAgainstHero and me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() then OnPredicateFail(quest, me); return end
                if not quest:NewScriptFrame() then return end
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            hero = quest:GetHero()
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                me:Speak(hero, "TEXT_QST_B12_OPENING_BANDIT_ON_SPEAK_TO", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame() then break end
                end
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
            if not me:IsAlive() then OnPredicateFail(quest, me); return end
        end

        if not setAgainstHero and HitByHeroNonHeal(me) then
            if hitWarning then
                if not S.HeroAttackedBandit then
                    local bandit = quest:GetNearestWithScriptName(me, "TC_BanditFighter")
                    if bandit and not bandit:IsNull() and quest:IsDistanceBetweenThingsUnder(me, bandit, 15.0) then
                        S.HeroAttackedBandit = true
                    end
                    quest:EntityStopFollowing(me)
                    hero = quest:GetHero()
                    if hero and not hero:IsNull() then
                        quest:GiveThingBestEnemyTarget(me, hero)
                        quest:EntityUnsetThingAsAllyOfThing(me, hero)
                        quest:EntityUnsetThingAsAllyOfThing(hero, me)
                    end
                    setAgainstHero = true
                end
            else
                PlayConvLine(quest, me, "TEXT_QST_B12_BANDIT_FOLLOWER_ON_HIT_10")
                hitWarning = true
            end
        end

        hero = quest:GetHero()
        if not setAgainstHero and S.HeroAttackedBandit and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            PlayConvLine(quest, me, "TEXT_QST_B12_BANDIT_FOLLOWER_SEEKING_REVENGE_10")
            quest:EntityStopFollowing(me)
            quest:GiveThingBestEnemyTarget(me, hero)
            quest:EntityUnsetThingAsAllyOfThing(me, hero)
            quest:EntityUnsetThingAsAllyOfThing(hero, me)
            setAgainstHero = true
        end
    end

    if me:IsAlive() then
        quest:RemoveThing(me, false, true)
    else
        OnPredicateFail(quest, me)
    end
end
