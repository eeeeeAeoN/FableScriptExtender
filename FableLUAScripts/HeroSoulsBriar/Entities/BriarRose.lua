-- BriarRose.lua
-- Entity script for BriarRose in Q_HeroSoulsBriar
-- Ported from NScript::CQ_HeroSoulsBriarScript::CBriarRose (Init COMDAT-merged)

local SCRIPT_AI_PRIORITY_HIGHEST     = 5
local GROUP_SELECT_NONE              = 0
local GROUP_SELECT_SEQUENTIAL        = 1
local HERO_ABILITY_HEAL_LIFE_SPELL   = 14
local EPIHS_2ND_SOUL_VISIT_YOUR_MOTHER = 5

local FirstSpeakAndWaitDone = false
local deathHandled = false

function Init(quest, me)
    FirstSpeakAndWaitDone = false
    deathHandled = false
end

local function HitByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        deathHandled = true
        quest:SetMasterGameState("KilledBriar", true)
    end
end

local function SpeakWait(quest, me, hero, key, method)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, method, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() then OnPredicateFail(quest, me) return false end
            if not quest:NewScriptFrame(me) then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = HeroSoulsBriarState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then return end
    end

    S.BriarRose = me
    quest:SetIsPushableByHero(me, false)

    if not S.PlayedBriarCS then
        local line1 = quest:GetMasterGameState("KilledThunder")
            and "TEXT_CS_B04_SOUL2_INTRO_10B"
            or  "TEXT_CS_B04_SOUL2_INTRO_10"
        me:ReleaseControl()
        HeroSoulsBriarState.PlayCutscene(quest, "CS_HEROSOULS_SOUL2_INTRO", { ["$LINE1"] = line1 })
        while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not me:IsAlive() then OnPredicateFail(quest, me) return end
            if not quest:NewScriptFrame(me) then return end
        end
        S.PlayedBriarCS = true
        quest:SetMasterGameState("CurrentHeroSoulsPosition", EPIHS_2ND_SOUL_VISIT_YOUR_MOTHER)
        quest:SetMasterGameState("DeliveredSoul", (quest:GetMasterGameState("DeliveredSoul") or 0) + 1)
    end

    quest:SetThingHasInformation(me, false, false, false)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetAlwaysBlockAttacksFromThing(me, hero, true)
    end
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsDamageable(me, false)

    local middleOfShrine = quest:GetThingWithScriptName("HS_MiddleOfShrine")

    while true do
        hero = quest:GetHero()
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            if not FirstSpeakAndWaitDone then
                if not SpeakWait(quest, me, hero, "TEXT_QST_B04_BRIAR_SECONDSOUL_ONTALK_10", GROUP_SELECT_NONE) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end
                if not SpeakWait(quest, me, hero, "TEXT_QST_B04_BRIAR_SECONDSOUL_ONTALK_20", GROUP_SELECT_NONE) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end
                FirstSpeakAndWaitDone = true
            else
                if not SpeakWait(quest, me, hero, "TEXT_QST_B04_BRIAR_SECONDSOUL_ONTALK", GROUP_SELECT_SEQUENTIAL) then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    me:ReleaseControl()
                    return
                end
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if HitByHero(me) then
            hero = quest:GetHero()
            if hero and not hero:IsNull() and middleOfShrine and not middleOfShrine:IsNull()
               and quest:IsDistanceBetweenThingsUnder(hero, middleOfShrine, 13.0) then
                break
            elseif hero and not hero:IsNull() then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
        end

        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- Fight transition
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    SpeakWait(quest, me, hero, "TEXT_QST_B04_BRIAR_SECONDSOUL_ONHITTWICE_10", GROUP_SELECT_NONE)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if not me:IsAlive() then OnPredicateFail(quest, me) return end

    local activeQuest = S.GetQuestName(quest)
    quest:ActivateQuest("Q_HeroSoulsBriarMagicBarrier")
    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HERO_SOULS_BRIAR", activeQuest, true)
    quest:KickOffQuestStartScreen(activeQuest, true, false)
    S.KickOffQuestStartScreen = true
    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_08", "NorthernWastes3", "NorthernWastes3")

    quest:DisplayQuestInfo(true)
    quest:AddQuestInfoBarHealth(me, { R = 255, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_BRIAR_ROSE", 1.0)
    quest:ClearThingHasInformation(me)
    quest:MiniMapRemoveMarker(me)

    me:ReleaseControl()
    S.BriarRose = nil

    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityUnsetThingAsAllyOfThing(me, hero)
        quest:EntityUnsetThingAsAllyOfThing(hero, me)
        quest:GiveThingBestEnemyTarget(me, hero)
        quest:EntitySetAlwaysBlockAttacksFromThing(me, hero, false)
    end
    quest:EntitySetAsDamageable(me, true)
    quest:SetIsPushableByHero(me, true)

    local tauntTimer = quest:RegisterTimer()
    quest:SetTimer(tauntTimer, 15)
    local tauntLine  = 20
    local saidPhase1 = false

    while me:IsAlive() and quest:GetHealth(me) > 5.0 do
        if not quest:NewScriptFrame(me) then
            break
        end

        if not saidPhase1 and quest:EntityGetBossPhase(me) == 1 then
            hero = quest:GetHero()
            local cid = quest:AddNewConversation(me, false, false)
            if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
            quest:AddLineToConversation(cid, "TEXT_QST_B04_BRIAR_SECONDSOUL_TAUNT_10", me, hero, false)
            quest:SetTimer(tauntTimer, 30)
            saidPhase1 = true
        end

        if quest:GetTimer(tauntTimer) == 0 then
            local key = "TEXT_QST_B04_BRIAR_SECONDSOUL_TAUNT_" .. tauntLine
            if not quest:TextEntryExists(key) then
                tauntLine = 20
                key = "TEXT_QST_B04_BRIAR_SECONDSOUL_TAUNT_20"
            end
            hero = quest:GetHero()
            local cid = quest:AddNewConversation(me, false, false)
            if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
            quest:AddLineToConversation(cid, key, me, hero, false)
            quest:SetTimer(tauntTimer, 35)
            tauntLine = tauntLine + 10
        end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then
            break
        end
    end

    quest:DeregisterTimer(tauntTimer)
    OnPredicateFail(quest, me)
end
