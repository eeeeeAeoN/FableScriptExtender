-- TB_Bard.lua
-- Entity script for TB_Bard in V_TalentlessBard
-- Port of NScript::CV_TalentlessBardScript::CTB_Bard and song/watcher helpers

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local HERO_ABILITY_HEAL_LIFE_SPELL  = 14 -- 0xE
local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2

-- Morality categories
local MORALITY_SUPER_EVIL = 0
local MORALITY_VERY_EVIL  = 1
local MORALITY_EVIL       = 2
local MORALITY_NEUTRAL    = 3
local MORALITY_GOOD       = 4
local MORALITY_VERY_GOOD  = 5
local MORALITY_SUPER_GOOD = 6

-- Constants from main.def
local BARD_SINGING_FEE         = 10
local BARD_NUM_VERSES_PER_VISIT = 3
local BARD_WANDER_RESET_TIME   = 10
local BARD_WANDER_DISTANCE_MIN = 5.0
local BARD_WANDER_DISTANCE_MAX = 10.0
local BARD_HERO_AGE_HIGH       = 40
local BARD_HERO_AGE_MEDIUM     = 30

local QUEST_SONG_TAGS = {
    [1]  = "TEXT_QST_163_QUEST_ARENA",
    [2]  = "TEXT_QST_163_QUEST_BANDIT_CAMP",
    [3]  = "TEXT_QST_163_QUEST_GRAVEYARD",
    [4]  = "TEXT_QST_163_QUEST_JACK",
    [6]  = "TEXT_QST_163_QUEST_ORCHARD_FARM_GOOD",
    [7]  = "TEXT_QST_163_QUEST_ORCHARD_FARM_EVIL",
    [8]  = "TEXT_QST_163_QUEST_PRISON",
    [9]  = "TEXT_QST_163_QUEST_DARKWOOD_TRADERS",
    [10] = "TEXT_QST_163_QUEST_WASP_BOSS",
    [11] = "TEXT_QST_163_QUEST_WHITE_BALV",
    [12] = "TEXT_QST_163_QUEST_WIZARD_BATTLE",
}

local DRESS_SETS = {
    { "OBJECT_HERO_SHIRT_DRESS",      "OBJECT_HERO_GLOVES_DRESS",      "OBJECT_HERO_TROUSERS_DRESS" },
    { "OBJECT_HERO_SHIRT_DRESS_GOOD", "OBJECT_HERO_GLOVES_DRESS_GOOD", "OBJECT_HERO_TROUSERS_DRESS_GOOD" },
    { "OBJECT_HERO_SHIRT_DRESS_EVIL", "OBJECT_HERO_GLOVES_DRESS_EVIL", "OBJECT_HERO_TROUSERS_DRESS_EVIL" },
}

local WILLROBE_SETS = {
    { "OBJECT_HERO_SHIRT_WILLROBE_EVIL", "OBJECT_HERO_GLOVES_WILLROBE_EVIL", "OBJECT_HERO_TROUSERS_WILLROBE_EVIL", "OBJECT_HERO_BOOTS_WILLROBE_EVIL" },
    { "OBJECT_HERO_SHIRT_WILLROBE",      "OBJECT_HERO_GLOVES_WILLROBE",      "OBJECT_HERO_TROUSERS_WILLROBE",      "OBJECT_HERO_BOOTS_WILLROBE" },
    { "OBJECT_HERO_SHIRT_WILLROBE_GOOD", "OBJECT_HERO_GLOVES_WILLROBE_GOOD", "OBJECT_HERO_TROUSERS_WILLROBE_GOOD", "OBJECT_HERO_BOOTS_WILLROBE_GOOD" },
}

local ARMOUR_SETS = {
    { "OBJECT_HERO_SHIRT_ARMOUR",      "OBJECT_HERO_GLOVES_ARMOUR",      "OBJECT_HERO_TROUSERS_ARMOUR",      "OBJECT_HERO_BOOTS_ARMOUR" },
    { "OBJECT_HERO_SHIRT_ARMOUR_GOOD", "OBJECT_HERO_GLOVES_ARMOUR_GOOD", "OBJECT_HERO_TROUSERS_ARMOUR_GOOD", "OBJECT_HERO_BOOTS_ARMOUR_GOOD" },
    { "OBJECT_HERO_SHIRT_ARMOUR_EVIL", "OBJECT_HERO_GLOVES_ARMOUR_EVIL", "OBJECT_HERO_TROUSERS_ARMOUR_EVIL", "OBJECT_HERO_BOOTS_ARMOUR_EVIL" },
}

local APPRENTICE_SETS = {
    { "OBJECT_HERO_SHIRT_APPRENTICE", "OBJECT_HERO_GLOVES_APPRENTICE", "OBJECT_HERO_TROUSERS_APPRENTICE", "OBJECT_HERO_BOOTS_APPRENTICE" },
}

local function isWearingAnySet(quest, hero, sets)
    for _, items in ipairs(sets) do
        local allWorn = true
        for _, item in ipairs(items) do
            if not quest:IsWearingClothingItem(hero, item) then
                allWorn = false
                break
            end
        end
        if allWorn then
            return true
        end
    end
    return false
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

local function speakIfAlive(quest, me, hero, line, method)
    if line and line ~= "" and hero and not hero:IsNull() and (quest:GetHealth(me) or 0.0) > 0.0 then
        me:Speak(hero, line, method or GROUP_SELECT_NONE, false, true, false)
    end
end

local function buildSongItems(quest)
    local items = {}

    local renown = quest:GetHeroRenownLevel() or 0
    if renown <= 2 then
        table.insert(items, "TEXT_QST_163_RENOWN_NONE")
    elseif renown <= 5 then
        table.insert(items, "TEXT_QST_163_RENOWN_SOME")
    elseif renown <= 7 then
        table.insert(items, "TEXT_QST_163_RENOWN_LOTS")
    end

    local morality = quest:GetHeroMoralityCategory()
    if morality == MORALITY_SUPER_EVIL then
        table.insert(items, "TEXT_QST_163_MORAL_EVIL")
    elseif morality == MORALITY_VERY_EVIL or morality == MORALITY_EVIL then
        table.insert(items, "TEXT_QST_163_MORAL_BAD")
    elseif morality == MORALITY_NEUTRAL then
        table.insert(items, "TEXT_QST_163_MORAL_NEUT")
    elseif morality == MORALITY_GOOD or morality == MORALITY_VERY_GOOD then
        table.insert(items, "TEXT_QST_163_MORAL_GOOD")
    elseif morality == MORALITY_SUPER_GOOD then
        table.insert(items, "TEXT_QST_163_MORAL_PERFECT")
    end

    local age = quest:GetHeroAge() or 18.0
    if age > BARD_HERO_AGE_HIGH then
        table.insert(items, "TEXT_QST_163_AGE_OLD")
    elseif age > BARD_HERO_AGE_MEDIUM then
        table.insert(items, "TEXT_QST_163_AGE_MEDIUM")
    else
        table.insert(items, "TEXT_QST_163_AGE_YOUNG")
    end

    if not quest:GetHeroHasMarried() then
        table.insert(items, "TEXT_QST_163_WED_BACHELOR")
    else
        if quest:GetHeroHasCurrentMarriage() then
            table.insert(items, "TEXT_QST_163_WED_MARRIED")
        end
        if quest:GetHeroHasDivorcedMarriage() then
            table.insert(items, "TEXT_QST_163_WED_DIVORCE")
        end
        if quest:GetHeroHasMurderedWife() then
            table.insert(items, "TEXT_QST_163_WED_MURDER")
        end
    end

    local hero = quest:GetHero()
    if quest:IsHeroNaked() then
        table.insert(items, "TEXT_QST_163_WEAR_NOTHING")
    elseif hero and not hero:IsNull() then
        if isWearingAnySet(quest, hero, DRESS_SETS) then
            table.insert(items, "TEXT_QST_163_WEAR_DRESS")
        elseif isWearingAnySet(quest, hero, WILLROBE_SETS) then
            table.insert(items, "TEXT_QST_163_WEAR_WILL")
        elseif isWearingAnySet(quest, hero, ARMOUR_SETS) then
            table.insert(items, "TEXT_QST_163_WEAR_ARMOUR")
        elseif isWearingAnySet(quest, hero, APPRENTICE_SETS) then
            table.insert(items, "TEXT_QST_163_WEAR_APPRENTICE")
        end
    end

    for idx, tag in pairs(QUEST_SONG_TAGS) do
        if quest:GetStateBool("SongThingAvailable_" .. idx) then
            table.insert(items, tag)
        end
    end

    return items
end

local function pickRandomSpeech(quest, last1, last2, last3)
    local items = buildSongItems(quest)
    if #items == 0 then
        return ""
    end

    local candidates = {}
    for _, line in ipairs(items) do
        if line ~= last1 and line ~= last2 and line ~= last3 then
            table.insert(candidates, line)
        end
    end

    if #candidates > 0 then
        return candidates[math.random(1, #candidates)]
    end
    return items[math.random(1, #items)]
end

function Init(quest, me)
    quest:SetThingHasInformation(me, true, true, false)
    local pos = me:GetPos()
    if pos and pos.x then
        quest:SetWanderCentrePoint(me, pos)
    end
    quest:SetWanderMinDistance(me, BARD_WANDER_DISTANCE_MIN)
    quest:SetWanderMaxDistance(me, BARD_WANDER_DISTANCE_MAX)
    quest:SetScriptingStateGroup(me, 4)
    quest:EntitySetWillBeUsingNarrator(me, "NoAIVoice")
    quest:EntitySetAllStategroupsEnabled(me, false)
    quest:EntitySetStategroupEnabled(me, "SG_MINION_WANDER", true)
    quest:EntitySetStategroupEnabled(me, "SG_MINION_SIT_OUTSIDE", false)
    quest:EntitySetStategroupEnabled(me, "SG_SEEK_ENEMY", true)
    quest:EntitySetStategroupEnabled(me, "SG_SEEK_SCRIPT_TARGET", true)
    quest:EntitySetStategroupEnabled(me, "SG_MELEE_COMBAT_NEARBY2", true)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    local lastRandomSpeech1 = ""
    local lastRandomSpeech2 = ""
    local lastRandomSpeech3 = ""

    local wanderTimer = quest:RegisterTimer()
    quest:SetTimer(wanderTimer, BARD_WANDER_RESET_TIME)

    local function cleanup()
        quest:DeregisterTimer(wanderTimer)
    end

    while quest:NewScriptFrame() and me:IsAlive() do
        if (quest:GetTimer(wanderTimer) or 0) <= 0 then
            local centre = nil
            if quest:GetStateBool("BardFollowing") then
                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    centre = hero:GetPos()
                end
            else
                centre = me:GetPos()
            end
            if centre and centre.x then
                quest:SetWanderCentrePoint(me, centre)
            end
            quest:SetWanderMinDistance(me, BARD_WANDER_DISTANCE_MIN)
            quest:SetWanderMaxDistance(me, BARD_WANDER_DISTANCE_MAX)
            quest:SetScriptingStateGroup(me, 4)
            quest:SetTimer(wanderTimer, BARD_WANDER_RESET_TIME)
        end

        if isAttackedByHero(me) and (quest:GetHealth(me) or 0.0) > 0.0 then
            quest:SetStateBool("AttackedByHero", true)
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    cleanup()
                    return
                end
            end
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            speakIfAlive(quest, me, quest:GetHero(), "TEXT_QST_163_ON_HIT", GROUP_SELECT_NONE)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() or not me:IsAlive() then
                    cleanup()
                    return
                end
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            hero = quest:GetHero()
            if not quest:GetStateBool("BardIntroComplete") then
                speakIfAlive(quest, me, hero, "TEXT_QST_163_INTRO", GROUP_SELECT_NONE)
                quest:SetStateBool("BardIntroComplete", true)
            else
                speakIfAlive(quest, me, hero, string.format("TEXT_QST_163_RETURN%d", math.random(1, 4)), GROUP_SELECT_NONE)
            end

            local ans = quest:GiveHeroYesNoQuestion(
                "TEXT_QST_163_QUESTION_SONG",
                "TEXT_OBJECT_HERO_ANSWER_YES",
                "TEXT_OBJECT_HERO_ANSWER_NO",
                ""
            )

            hero = quest:GetHero()
            if ans == 1 then
                if (quest:GetHeroGold() or 0) <= BARD_SINGING_FEE then
                    speakIfAlive(quest, me, hero, string.format("TEXT_QST_163_NO_CASH%d", math.random(1, 2)), GROUP_SELECT_NONE)
                else
                    quest:GiveHeroGold(-BARD_SINGING_FEE)
                    speakIfAlive(quest, me, hero, "TEXT_QST_163_START", GROUP_SELECT_RANDOM_NO_REPEAT)

                    for _ = 1, BARD_NUM_VERSES_PER_VISIT do
                        quest:PlaySoundOnThing(me, "SND_MANDOLINCHORD_01")
                        if not quest:Pause(2.0) or not me:IsAlive() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            cleanup()
                            return
                        end

                        local chosen = pickRandomSpeech(quest, lastRandomSpeech1, lastRandomSpeech2, lastRandomSpeech3)
                        lastRandomSpeech3 = lastRandomSpeech2
                        lastRandomSpeech2 = lastRandomSpeech1
                        lastRandomSpeech1 = chosen

                        speakIfAlive(quest, me, quest:GetHero(), chosen, GROUP_SELECT_NONE)

                        if not quest:Pause(1.0) or not me:IsAlive() then
                            quest:PauseAllNonScriptedEntities(false)
                            quest:EndMovieSequence()
                            me:ReleaseControl()
                            cleanup()
                            return
                        end
                    end
                end
            elseif ans == 0 then
                speakIfAlive(quest, me, hero, "TEXT_QST_163_REJECTED", GROUP_SELECT_RANDOM_NO_REPEAT)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            me:ReleaseControl()
        end
    end

    cleanup()
end
