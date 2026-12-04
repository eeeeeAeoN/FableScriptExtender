-- OrchardFarmWhisper.lua
-- Entity script for Whisper boss fight in Orchard Farm Raid
-- Port of NScript::CQ_OrchardFarmRaidScript::COrchardFarmWhisper

function Init(quest, me)
    local heroTeam = quest:GetStateInt("HeroTeam") or 0
    if heroTeam == 1 then
        quest:EntitySetInFaction(me, "FACTION_GUARDS_ENEMY")
    else
        quest:EntitySetInFaction(me, "FACTION_BANDITS")
    end

    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAsAwareOfThing(me, quest:GetHero())
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAllowBossPhaseChanges(me, false)
end

function Main(quest, me)
    while quest:GetStateBool("WhisperInCutscene") do
        if not quest:NewScriptFrame(me) then return end
    end

    if not me:IsAlive() then return end

    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetCombatType(me, "HERO_WHISPER_TUTORIAL_ATTACK_STYLE_ORCHARD_FARM_BLOCK")

    local convID = quest:AddNewConversation(me, false, false)
    local hero = quest:GetHero()
    quest:AddPersonToConversation(convID, hero)
    quest:AddLineToConversation(convID, "TEXT_QST_051_WHISPER_ATTACK_WITH_FLOURISH_10", me, hero, false)

    while not me:MsgIsHitByWithFlourish("SCRIPT_NAME_HERO") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    local convID2 = quest:AddNewConversation(me, false, false)
    hero = quest:GetHero()
    quest:AddPersonToConversation(convID2, hero)
    quest:AddLineToConversation(convID2, "TEXT_QST_051_WHISPER_HAS_BEEN_HIT_WITH_FLOURISH_10", me, hero, false)

    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAsDamageable(me, true)
    quest:DisplayQuestInfo(true)
    quest:AddQuestInfoBarHealth(me, { r = 0, g = 255, b = 0, a = 255 }, "HUD_WHISPER_ICON", 1.0)
    quest:EntitySetCombatType(me, "HERO_WHISPER_ATTACK_STYLE_OFARM")

    while me:IsAlive() do
        if quest:GetHealth(me) <= 1.0 then
            quest:SetStateBool("MissionSucceeded", true)
        end
        if not quest:NewScriptFrame(me) then return end
    end
end
