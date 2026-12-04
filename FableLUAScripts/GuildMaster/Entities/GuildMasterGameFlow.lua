-- GuildMasterGameFlow.lua
-- Entity script for GuildMasterGameFlow in V_GuildMaster
-- Port of NScript::CV_GuildMasterScript::CGuildMasterGameFlow

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local HERO_ABILITY_HEAL_LIFE_SPELL = 14 -- 0xE
local GROUP_SELECT_NONE = 0

local EGP_WAITING_FOR_WIZARD_BATTLE = 1450
local TITLE_CHICKEN_CHASER = 19 -- 0x13

local SIMPLE_SPEECH_BY_POSTSAVE = {
    [100]  = "TEXT_QST_081_TRAINING",
    [150]  = "TEXT_QST_081_WAITING_FOR_WASP_BOSS",
    [200]  = "TEXT_QST_081_WASP_BOSS",
    [300]  = "TEXT_QST_081_MAZE_MEETING",
    [400]  = "TEXT_QST_081_WAITING_FOR_ORCHARD_FARM",
    [450]  = "TEXT_QST_081_ORCHARD_FARM",
    [500]  = "TEXT_QST_081_WAITING_FOR_TRADER_ESCORT",
    [550]  = "TEXT_QST_081_TRADER_ESCORT",
    [700]  = "TEXT_QST_081_BANDIT_CAMP",
    [733]  = "TEXT_QST_081_WAITING_FOR_BANDIT_CAMP_TWINBLADE",
    [766]  = "TEXT_QST_081_BANDIT_CAMP_TWINBLADE",
    [850]  = "TEXT_QST_081_TROPHY_DEALER",
    [856]  = "TEXT_QST_081_WITCHWOOD_POST_TROPHY_DEALER",
    [865]  = "TEXT_QST_081_WHITE_BALVERINE_KHG",
    [870]  = "TEXT_QST_081_WHITE_BALVERINE_WITCHWOOD",
    [875]  = "TEXT_QST_081_WITCHWOOD_WAITING_FOR_ARENA",
    [900]  = "TEXT_QST_081_ARENA",
    [1000] = "TEXT_QST_081_MEET_SISTER",
    [1050] = "TEXT_QST_081_WAITING_FOR_MCC",
    [1100] = "TEXT_QST_081_MINION_CLIFFTOP_CHASE",
    [1200] = "TEXT_QST_081_GRAVEYARD",
    [1216] = "TEXT_QST_081_WAITING_FOR_FINALGRAVEYARD",
    [1233] = "TEXT_QST_081_FINALGRAVEYARD",
    [1250] = "TEXT_QST_081_PRISON",
    [1450] = "TEXT_QST_081_WAITING_FOR_WIZARD_BATTLE",
    [1500] = "TEXT_QST_081_WIZARD_BATTLE",
    [1550] = "TEXT_QST_081_WAITING_FOR_FOCAL_SITES",
    [1600] = "TEXT_QST_081_FOCAL_SITES",
    [1700] = "TEXT_QST_081_JACK_BOSS_FIGHT",
    [2100] = "TEXT_QST_081_SHIP_SUMMONING",
    [2300] = "TEXT_QST_081_THE_ORACLE",
    [2400] = "TEXT_QST_081_THE_ORACLE",
    [2600] = "TEXT_QST_081_DRAGON_FIGHT_10",
}

local HERO_SOULS_SPEECH = {
    [0] = "TEXT_QST_081_HERO_SOULS",
    [1] = "TEXT_QST_081_HERO_SOULS_1ST_SOUL_TALK_TO_THUNDER",
    [2] = "TEXT_QST_081_HERO_SOULS_1ST_SOUL_VISIT_THE_ARENA",
    [3] = "TEXT_QST_081_HERO_SOULS_2ND_SOUL_TALK_TO_BRIAR_KILLED_THUNDER",
    [4] = "TEXT_QST_081_HERO_SOULS_2ND_SOUL_TALK_TO_BRIAR_GOT_ARENA_SOUL",
    [5] = "TEXT_QST_081_HERO_SOULS_2ND_SOUL_VISIT_YOUR_MOTHER",
    [6] = "TEXT_QST_081_HERO_SOULS_3RD_SOUL_TALK_TO_BRIAR",
    [7] = "TEXT_QST_081_HERO_SOULS_3RD_SOUL_TALK_TO_SCYTHE",
}

local function distanceBetween(a, b)
    if not a or not b or a:IsNull() or b:IsNull() then return math.huge end
    local p1 = a:GetPos()
    local p2 = b:GetPos()
    if not p1 or not p2 or not p1.x or not p2.x then return math.huge end
    local dx = p1.x - p2.x
    local dy = p1.y - p2.y
    local dz = p1.z - p2.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function isAttackedByHero(me)
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then
        return true
    end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
        and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

local function isFocalSitesActive(quest)
    return quest:IsQuestActive("Q_EndGameFocalSites") or quest:IsQuestActive("Q_EndGameFocalSites")
end

local function getGuildMasterSpeech(quest)
    local pos = quest:GetMasterGameState("PostSavePosition") or 0
    local speech = SIMPLE_SPEECH_BY_POSTSAVE[pos]

    if not speech then
        if pos == 600 then
            if quest:IsQuestCompleted("QS_GuardianSisterInfo2_SisterInBanditCamp")
                or quest:IsQuestCompleted("QS_GuardianSisterInfo2_SisterInBanditCamp") then
                speech = "TEXT_QST_081_BANDIT_CAMP"
            else
                speech = "TEXT_QST_081_SECOND_MAZE_MEETING"
            end
        elseif pos == 800 then
            if quest:IsQuestActive("V_TrophyDealer") or quest:IsQuestActive("V_TrophyDealer") then
                speech = "TEXT_QST_081_TROPHY_DEALER"
            else
                speech = "TEXT_QST_081_MAZE_TELEPORT_TO_WW"
            end
        elseif pos == 1300 then
            if quest:GetMasterGameState("SeenAbbeyMotherAtGuild") then
                speech = "TEXT_QST_081_HOOK_COAST"
            else
                speech = "TEXT_QST_081_BEFORE_HOOK_COAST"
            end
        elseif pos == 2500 then
            local hsPos = quest:GetMasterGameState("CurrentHeroSoulsPosition") or 0
            speech = HERO_SOULS_SPEECH[hsPos]
            if not speech then
                return ""
            end
        else
            return ""
        end
    end

    local lastDialogue = quest:GetStateString("LastDialogueSaid") or ""
    if speech == lastDialogue and math.random(1, 4) == 1 then
        if not quest:GetStateBool("InfoGivenTeleporters") then
            quest:SetStateBool("InfoGivenTeleporters", true)
            speech = "TEXT_QST_081_INFO_TELEPORTERS"
        elseif not quest:GetStateBool("InfoGivenWeapons") then
            quest:SetStateBool("InfoGivenWeapons", true)
            speech = "TEXT_QST_081_INFO_WEAPONS"
        elseif not quest:GetStateBool("InfoGivenLogBook") then
            quest:SetStateBool("InfoGivenLogBook", true)
            speech = "TEXT_QST_081_INFO_LOG_BOOK"
        elseif quest:GetHeroTitle() == TITLE_CHICKEN_CHASER and not quest:GetStateBool("InfoGivenHeroTitle") then
            quest:SetStateBool("InfoGivenHeroTitle", true)
            speech = "TEXT_QST_081_INFO_HERO_TITLE"
        end
    end

    quest:SetStateString("LastDialogueSaid", speech)
    return speech
end

local function speakIfAlive(quest, me, hero, line)
    if line and line ~= "" and hero and not hero:IsNull() and (quest:GetHealth(me) or 0.0) > 0.0 then
        me:Speak(hero, line, GROUP_SELECT_NONE, false, true, false)
    end
end

local function speakInMovie(quest, me, hero, line)
    if not line or line == "" then return end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    speakIfAlive(quest, me, hero, line)
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Init(quest, me)
    quest:SetThingHasInformation(me, false, true, false)
    quest:EntitySetAsKillable(me, false, true)
    quest:EntitySetAsDamageable(me, false)
    quest:SetIsPushableByHero(me, false)
    quest:SetIsThingForcePushable(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() or not me:IsAlive() then
            return
        end
    end

    while quest:NewScriptFrame() and me:IsAlive() do
        if isFocalSitesActive(quest) then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                me:ReleaseControl()
                quest:FixMovieSequenceCamera(true)
                quest:PlayCutscene("CS_FOCALSITEINTRO", { HERO = hero, GUILDDUDE = me })
                quest:FixMovieSequenceCamera(false)
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not quest:NewScriptFrame() or not me:IsAlive() then
                        return
                    end
                end
            end

            quest:SetTeleportingAsActive(false)
            quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_ACTIVATE_FOCAL_SITES", "Q_EndGameFocalSites", false)
            quest:SetQuestCardObjective("Q_EndGameFocalSites", "TEXT_QUEST_ACTIVATE_FOCAL_SITES_OBJECTIVE_01", "", "")

            local teleporterResidue = quest:GetThingWithScriptName("TeleporterResidue")
            if teleporterResidue and not teleporterResidue:IsNull() then
                local pos = teleporterResidue:GetPos()
                if pos and pos.x then
                    quest:CreateEffectAtPos("NEWTELEPORTER2", pos, 0.0, false, false)
                end
                quest:MiniMapAddMarker(teleporterResidue, "HUD_ORB_QUEST_CORE")
            end

            while isFocalSitesActive(quest) do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    me:ReleaseControl()
                    return
                end

                local residue = quest:GetThingWithScriptName("TeleporterResidue")
                local curHero = quest:GetHero()
                if residue and not residue:IsNull() and curHero and not curHero:IsNull()
                    and distanceBetween(residue, curHero) < 3.0 then
                    local hsp = quest:GetThingWithScriptName("FocalSitesHSP")
                    if hsp and not hsp:IsNull() then
                        quest:EntityTeleportToThing(curHero, hsp, false)
                    end
                end

                if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                    speakInMovie(quest, me, curHero, getGuildMasterSpeech(quest))
                end

                if isAttackedByHero(me) then
                    speakInMovie(quest, me, curHero, "TEXT_QST_081_ATTACKED")
                end
            end
        end

        if isAttackedByHero(me) then
            speakInMovie(quest, me, quest:GetHero(), "TEXT_QST_081_ATTACKED")
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local hero = quest:GetHero()
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            if (quest:GetMasterGameState("PostSavePosition") or 0) == EGP_WAITING_FOR_WIZARD_BATTLE then
                speakIfAlive(quest, me, hero, "TEXT_QST_081_WAITING_FOR_WIZARD_BATTLE")

                local ans = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_081_WAITING_FOR_WIZARD_BATTLE_QUESTION_TAKE_CARD",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )

                if ans == 1 then
                    speakIfAlive(quest, me, hero, "TEXT_QST_081_WAITING_FOR_WIZARD_BATTLE_YES")
                    quest:GiveQuestCardDirectly("OBJECT_QUEST_CARD_WIZARD_BATTLE", "Q_WizardBattle", false)
                    quest:TakeObjectFromHero("OBJECT_MAZE_JOURNAL")
                elseif ans == 0 then
                    speakIfAlive(quest, me, hero, "TEXT_QST_081_WAITING_FOR_WIZARD_BATTLE_NO")
                end
            else
                speakIfAlive(quest, me, hero, getGuildMasterSpeech(quest))
            end
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end
    end

    me:ReleaseControl()
end
