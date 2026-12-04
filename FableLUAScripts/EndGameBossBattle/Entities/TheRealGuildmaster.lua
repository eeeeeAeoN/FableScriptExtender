-- TheRealGuildmaster.lua
-- Entity script for TheRealGuildmaster in Q_EndGameBossBattle
-- Ported from NScript::CQ_EndGameBossBattleScript::CTheRealGuildmaster

local SCRIPT_AI_PRIORITY_HIGHEST  = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local function AcquireWait(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end
    return true
end

local function PlayDyingCutsceneWithLine(quest, me, line)
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return true end
    me:ReleaseControl()
    if quest:StartCutscene({ Hero = hero, GM = me }, nil, nil, false) then
        quest:RunCutscene("CS_GM_DYING", true, false, { ["$LINE"] = line })
        quest:EndCutscene()
    end
    if not AcquireWait(quest, me) then return false end
    me:PlayLoopingAnimation("CS_GUILDMASTER_DYING_CYCLE", -1, false, false)
    return true
end

function Main(quest, me)
    local S = EndGameBossBattleState
    if not AcquireWait(quest, me) then return end

    quest:AddCreatureScriptedMode(me, "MORTALLY_WOUNDED")
    me:SetFriendsWithEverythingFlag(true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsKillable(me, false, false)
    quest:SetThingHasInformation(me, false, true, false)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsAllowedToFollowHero(me, false)

    local gmHold = quest:GetThingWithScriptName("MK_ENDGAME_GMOUTOFWAY")
    if gmHold and not gmHold:IsNull() then
        quest:EntityTeleportToThing(me, gmHold, false)
    end
    me:PlayLoopingAnimation("CS_GUILDMASTER_DYING_CYCLE", -1, false, false)

    local trigger = quest:GetThingWithScriptName("MK_ENDGAME_CUTSCENE_TRIGGER")
    if trigger and not trigger:IsNull() then
        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, trigger, 2.0) then
                break
            end
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    if not S.GuildmasterChat then
        S.GuildmasterChat = true
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            me:ReleaseControl()
            quest:RunCutsceneWithSetup("CS_GM_DEATH", { Hero = hero, GM = me }, nil, false, true, false)
            if not AcquireWait(quest, me) then return end
        end
    end

    me:PlayLoopingAnimation("CS_GUILDMASTER_DYING_CYCLE", -1, false, false)
    quest:KickOffQuestStartScreen(S.GetQuestName(quest), true, false)

    local haveChatted = false
    local guildTimer = quest:RegisterTimer()
    quest:SetTimer(guildTimer, 15)

    while quest:NewScriptFrame(me) do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 5.5)
           and quest:GetTimer(guildTimer) <= 0 then
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, "TEXT_QST_039_GUILDMASTER_HELP_ASIDE", me, hero, false)
            quest:SetTimer(guildTimer, 15)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local line
            if haveChatted then
                line = "TEXT_QST_039_GUILDMASTER_SECOND_CHAT"
            else
                haveChatted = true
                line = "TEXT_QST_039_GUILDMASTER_FIRST_CHAT"
            end
            if not PlayDyingCutsceneWithLine(quest, me, line) then
                quest:DeregisterTimer(guildTimer)
                return
            end
        end

        local hitByHero = me:MsgIsHitBy("SCRIPT_NAME_HERO")
            or (me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
                and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO"))

        if hitByHero then
            if not PlayDyingCutsceneWithLine(quest, me, "TEXT_QST_039_GUILDMASTER_HIT") then
                quest:DeregisterTimer(guildTimer)
                return
            end
            me:SetFriendsWithEverythingFlag(true)
        end
    end

    quest:DeregisterTimer(guildTimer)
    me:ReleaseControl()
end
