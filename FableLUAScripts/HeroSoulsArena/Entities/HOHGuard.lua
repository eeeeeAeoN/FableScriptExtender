-- HOHGuard.lua
-- Entity script for HOHGuard in Q_HeroSoulsArena
-- Ported from NScript::CQ_HeroSoulsArenaScript::CHOHGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local function HitByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function SpeakLine(quest, me, hero, tag)
    local cid = quest:AddNewConversation(me, false, false)
    if hero and not hero:IsNull() then
        quest:AddPersonToConversation(cid, hero)
    end
    quest:AddLineToConversation(cid, tag, me, hero, false)
end

function Main(quest, me)
    local S = HeroSoulsArenaState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    local summonerA = quest:GetThingWithScriptName("Summoner1")
    local summonerB = quest:GetThingWithScriptName("Summoner2")
    local fred      = quest:GetNearestWithScriptName(me, "HOHGuard")

    while (summonerA and not summonerA:IsNull() and summonerA:IsAlive())
       or (summonerB and not summonerB:IsNull() and summonerB:IsAlive()) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

        local hero = quest:GetHero()
        if S.GuardChatTimer and quest:GetTimer(S.GuardChatTimer) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 30.0) then
            if quest:IsDistanceBetweenThingsOver(me, hero, 15.0) then
                if fred and not fred:IsNull() and fred:IsAlive() then
                    SpeakLine(quest, me, hero, "TEXT_QST_B04_FIGHTINGGUARD_COMMENT_10")
                end
            elseif S.PlayerHitSummoner1 or S.PlayerHitSummoner2 then
                SpeakLine(quest, me, hero, "TEXT_QST_B04_FIGHTINGGUARD_ATTACKEDENEMY_10")
            else
                SpeakLine(quest, me, hero, "TEXT_QST_B04_FIGHTINGGUARD_NOTHELPED_10")
            end
            quest:SetTimer(S.GuardChatTimer, 30)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            SpeakLine(quest, me, hero, "TEXT_QST_B04_FIGHTINGGUARD_ONTALKED_10")
        end

        if HitByHero(me) then
            SpeakLine(quest, me, hero, "TEXT_QST_B04_FIGHTINGGUARD_ONHIT_10")
            S.PlayerAttacksGuard = true
        end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end

        local hero = quest:GetHero()
        if S.GuardChatTimer and quest:GetTimer(S.GuardChatTimer) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            local tag = (S.PlayerHitSummoner1 or S.PlayerHitSummoner2)
                and "TEXT_QST_B04_FIGHTINGGUARD_ENEMYDEADPLAYERHELPED_COMMENT_10"
                or  "TEXT_QST_B04_FIGHTINGGUARD_ENEMYDEADPLAYERNOHELP_COMMENT_10"
            SpeakLine(quest, me, hero, tag)
            quest:SetTimer(S.GuardChatTimer, 30)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            hero = quest:GetHero()
            if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
                local tag = (S.PlayerHitSummoner1 or S.PlayerHitSummoner2)
                    and "TEXT_QST_B04_FIGHTINGGUARD_ENEMYDEADPLAYERHELPED_ONTALKED_10"
                    or  "TEXT_QST_B04_FIGHTINGGUARD_ENEMYDEADPLAYERNOHELP_ONTALKED_10"
                me:Speak(hero, tag, GROUP_SELECT_NONE, false, true, false)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        return
                    end
                end
            end
            me:ReleaseControl()
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if HitByHero(me) then
            SpeakLine(quest, me, hero, "TEXT_QST_B04_FIGHTINGGUARD_ENEMYDEAD_ONHIT_10")
            S.PlayerAttacksGuard = true
        end

        if S.PlayerAttacksGuard then
            if hero and not hero:IsNull() then
                quest:GiveThingBestEnemyTarget(me, hero)
            end
            while me:IsAlive() and quest:NewScriptFrame(me) do
            end
            return
        end
    end
end
