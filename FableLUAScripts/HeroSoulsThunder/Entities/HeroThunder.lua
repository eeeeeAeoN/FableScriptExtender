-- HeroThunder.lua
-- Entity script for HeroThunder in Q_HeroSoulsThunder
-- Ported from NScript::CQ_HeroSoulsThunderScript::CHeroThunder

local SCRIPT_AI_PRIORITY_HIGHEST   = 5
local GROUP_SELECT_NONE            = 0
local HERO_ABILITY_HEAL_LIFE_SPELL = 14

local function HitByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local deathHandled = false

function Init(quest, me)
    deathHandled = false
end

function OnPredicateFail(quest, me)
    if deathHandled then return end
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        deathHandled = true
        quest:SetMasterGameState("KilledThunder", true)
    end
end

local function SpeakWait(quest, me, hero, key)
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() then OnPredicateFail(quest, me) return false end
            if not quest:NewScriptFrame(me) then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = HeroSoulsThunderState
    if not me:IsAlive() then OnPredicateFail(quest, me) return end
    if not quest:NewScriptFrame(me) then return end

    while not S.PlayedThunderCS do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then return end
    end

    quest:SetThingHasInformation(me, false, false, false)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then return end
    end

    local lineNumber = 10
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetAlwaysBlockAttacksFromThing(me, hero, true)
    end
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    quest:EntitySetAsKillable(me, false, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:EntitySetAsDamageable(me, false)
    quest:SetIsThingForcePushable(me, false)

    while true do
        if HitByHero(me) then
            break
        end
        if not me:IsAlive() then OnPredicateFail(quest, me) return end
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and (S.PlayedThunderCS or S.QuestStartScreened) then
            local killedWhisper = quest:GetMasterGameState("WhisperKilledByHero")
            local marriedGrey   = quest:GetMasterGameState("HeroMarriedLadyGrey")
            local prefix
            if killedWhisper and not marriedGrey then
                prefix = "TEXT_QST_B04_THUNDER_ONTALK_KILLEDWHISPER_NOTMARRIEDGREY_"
            elseif not killedWhisper and marriedGrey then
                prefix = "TEXT_QST_B04_THUNDER_ONTALK_NOTKILLEDWHISPER_MARRIEDGREY_"
            elseif not killedWhisper and not marriedGrey then
                prefix = "TEXT_QST_B04_THUNDER_ONTALK_NOTKILLEDWHISPER_NOTMARRIEDGREY_"
            else
                prefix = "TEXT_QST_B04_THUNDER_ONTALK_KILLEDWHISPER_MARRIEDGREY_"
            end

            local fullText = prefix .. lineNumber
            if not quest:TextEntryExists(fullText) then
                lineNumber = 10
                fullText = prefix .. "10"
            end
            lineNumber = lineNumber + 10

            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            hero = quest:GetHero()
            if not SpeakWait(quest, me, hero, fullText) then
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                me:ReleaseControl()
                return
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    -- Fight transition
    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)
    end
    quest:ClearThingHasInformation(me)

    local killedWhisper = quest:GetMasterGameState("WhisperKilledByHero")
    local marriedGrey   = quest:GetMasterGameState("HeroMarriedLadyGrey")
    local onHitText
    -- Preserving exact retail TLC on-hit dialogue branch mapping
    if killedWhisper and not marriedGrey then
        onHitText = "TEXT_QST_B04_THUNDER_KILLEDWHISPER_MARRIEDGREY_ONHIT_10"
    elseif not killedWhisper and marriedGrey then
        onHitText = "TEXT_QST_B04_THUNDER_KILLEDWHISPER_NOTMARRIEDGREY_ONHIT_10"
    elseif not killedWhisper and not marriedGrey then
        onHitText = "TEXT_QST_B04_THUNDER_NOTKILLEDWHISPER_NOTMARRIEDGREY_ONHIT_10"
    else
        onHitText = "TEXT_QST_B04_THUNDER_NOTKILLEDWHISPER_MARRIEDGREY_ONHIT_10"
    end

    quest:FixMovieSequenceCamera(true)
    local cam = quest:GetThingWithScriptName("CAM_THUNDERHIT")
    local thunderRef = quest:GetThingWithScriptName("HeroThunder")
    if cam and not cam:IsNull() and thunderRef and not thunderRef:IsNull() then
        quest:CameraUseCameraPoint(cam, thunderRef, -1.0, 0, -1)
    end

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    SpeakWait(quest, me, hero, onHitText)
    quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.5)
    quest:Pause(0.5)
    quest:FixMovieSequenceCamera(false)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()

    if not me:IsAlive() then OnPredicateFail(quest, me) return end

    local activeQuest = S.GetQuestName(quest)
    if not S.QuestStartScreened then
        quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_HERO_SOULS_THUNDER", activeQuest, true)
        quest:KickOffQuestStartScreen(activeQuest, true, false)
        S.QuestStartScreened = true
    end

    quest:FadeScreenIn()
    quest:DisplayQuestInfo(true)
    quest:AddQuestInfoBarHealth(me, { R = 255, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_THUNDER", 1.0)
    quest:SetQuestCardObjective("Q_HeroSouls", "TEXT_QUEST_HERO_SOULS_OBJECTIVE_05", "KnotholeGlade", "KnotholeGlade")
    quest:Pause(2.0)
    if not me:IsAlive() then OnPredicateFail(quest, me) return end

    me:ReleaseControl()

    hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityUnsetThingAsAllyOfThing(me, hero)
        quest:EntityUnsetThingAsAllyOfThing(hero, me)
        quest:GiveThingBestEnemyTarget(me, hero)
        quest:EntitySetAlwaysBlockAttacksFromThing(me, hero, false)
    end
    quest:EntitySetAsKillable(me, true, true)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, true)
    quest:MiniMapRemoveMarker(me)
    quest:EntitySetAsDamageable(me, true)

    local tauntTimer = quest:RegisterTimer()
    quest:SetTimer(tauntTimer, 15)
    local jackLowSpoken = false

    while me:IsAlive() and quest:GetHealth(me) > 5.0 do
        if not quest:NewScriptFrame(me) then
            break
        end

        if quest:GetTimer(tauntTimer) == 0 then
            hero = quest:GetHero()
            local cid = quest:AddNewConversation(me, false, false)
            if hero and not hero:IsNull() then quest:AddPersonToConversation(cid, hero) end
            local tauntLine
            if quest:GetMasterGameState("WhisperKilledByHero") and math.random(0, 1) ~= 0 then
                tauntLine = "TEXT_QST_B04_THUNDER_BATTLE_TAUNT_WHISPERDEAD"
            elseif quest:GetMasterGameState("HeroMarriedLadyGrey") and math.random(0, 1) ~= 0 then
                tauntLine = "TEXT_QST_B04_THUNDER_BATTLE_TAUNT_GREYMARRIED"
            else
                tauntLine = "TEXT_QST_B04_THUNDER_BATTLE_TAUNT"
            end
            quest:AddLineToConversation(cid, tauntLine, me, hero, false)
            quest:SetTimer(tauntTimer, 20)
        end

        if not jackLowSpoken and quest:GetHealth(me) < 120.0 then
            hero = quest:GetHero()
            if hero and not hero:IsNull() then
                local cid = quest:AddNewConversation(hero, false, false)
                quest:AddLineToConversation(cid, "TEXT_QST_B04_JACK_MSG_THUNDER_TAUNT", hero, hero, false)
            end
            jackLowSpoken = true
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
