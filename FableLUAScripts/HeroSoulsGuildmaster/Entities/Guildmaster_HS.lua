-- Guildmaster_HS.lua
-- Entity script for Guildmaster_HS in Q_HeroSoulsGuildmaster
-- Ported from NScript::CQ_HeroSoulsGuildmasterScript::CGuildmaster_HS

local COMMENTS = {
    [0] = "TEXT_QST_B04_GM_COMMENTS_10",
    [1] = "TEXT_QST_B04_GM_COMMENTS_20",
    [2] = "TEXT_QST_B04_GM_COMMENTS_30",
    [3] = "TEXT_QST_B04_SOUL3_GM_BATTLE_TAUNTS_10",
    [4] = "TEXT_QST_B04_SOUL3_GM_BATTLE_TAUNTS_20",
    [5] = "TEXT_QST_B04_SOUL3_GM_BATTLE_TAUNTS_30",
}

local deathHandled = false

function Init(quest, me)
    deathHandled = false
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    if me and not me:IsNull() and quest:IsRegionLoaded("GuildWoods")
       and (me:MsgIsKilledBy("") or me:IsDead()) then
        deathHandled = true
        quest:SetMasterGameState("KilledGM", true)
    end
end

function Main(quest, me)
    local S = HeroSoulsGuildmasterState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then return end

    while not S.PlayedGuildMasterCS do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then return end
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:GiveThingBestEnemyTarget(me, hero)
    end
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)

    local delayTimer = quest:RegisterTimer()
    quest:SetTimer(delayTimer, 0)
    local commentsSaid = 0

    while S.GuardInWoodsCount > 0 do
        if not me:IsAlive() then
            quest:DeregisterTimer(delayTimer)
            OnPredicateFail(quest, me)
            return
        end
        if not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(delayTimer)
            OnPredicateFail(quest, me)
            return
        end

        hero = quest:GetHero()
        if commentsSaid < 6 and quest:GetTimer(delayTimer) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 15.0) then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, COMMENTS[commentsSaid], me, hero, false)
            commentsSaid = commentsSaid + 1
            quest:SetTimer(delayTimer, 18)
        end
    end

    quest:ModifyThingHealth(me, 1.0 - quest:GetHealth(me), false)

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then
            break
        end
    end

    quest:DeregisterTimer(delayTimer)
    OnPredicateFail(quest, me)
end
