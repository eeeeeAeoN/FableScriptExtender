-- MurderTwistFinal quest script (ported from NScript::CV_MurderTwistFinalScript)

local GROUP_SELECT_NONE          = 0
local HERO_ABILITY_ENFLAME_SPELL = 3
local MORALITY_NEUTRAL           = 3

MurderTwistSheriffState = {
    SS_LOOKING_FOR_HERO = 0,
    SS_WAITING          = 1,
    SS_ANGERED          = 2,
    SS_PLEASED          = 3,
    SS_KILLED           = 4,
}

MurderTwistAssassinState = {
    AS_WAITING = 0,
    AS_FOUND   = 1,
    AS_ANGERED = 2,
    AS_PLEASED = 3,
    AS_KILLED  = 4,
}

MurderTwistConstants = {
    HeroKillsAssassinMorality     = 0.02,
    HeroKillsSheriffMorality      = -0.03,
    HeroTakesAssassinGoldMorality = -0.01,
    HeroKillsAssassinRenown       = 150,
    HeroKillsAssassinProofOfKill  = "OBJECT_ASSASSINS_DIPLOMA",
    HeroKillsSheriffRenown        = 150,
    AssassinThreatDist            = 3.0,
}

local BANDIT_CLOTHING = {
    "OBJECT_HERO_SHIRT_BANDITCAMP",
    "OBJECT_HERO_TROUSERS_BANDITCAMP",
    "OBJECT_HERO_HAT_BANDITCAMP",
    "OBJECT_HERO_BOOTS_BANDITCAMP",
    "OBJECT_HERO_GLOVES_BANDITCAMP",
}

local GUARD_CLOTHING = {
    "OBJECT_HERO_SHIRT_GUARD",
    "OBJECT_HERO_TROUSERS_GUARD",
    "OBJECT_HERO_HAT_GUARD",
    "OBJECT_HERO_BOOTS_GUARD",
    "OBJECT_HERO_GLOVES_GUARD",
}

local HERO_TITLE_TAGS = {
    [0]  = "_NONE",
    [1]  = "_REAPER",
    [2]  = "_SHADOWHUNTER",
    [3]  = "_MALEFICUS",
    [4]  = "_DEATH",
    [5]  = "_ASSASSIN",
    [6]  = "_NECRO",
    [7]  = "_AVATAR",
    [8]  = "_PILGRIM",
    [9]  = "_LIBERATOR",
    [10] = "_PALADIN",
    [11] = "_DRUID",
    [12] = "_RANGER",
    [13] = "_RUNE",
    [14] = "_HOOD",
    [15] = "_GLADIATOR",
    [16] = "_SABRE",
    [17] = "_ARROW",
    [18] = "_PIE",
    [19] = "_CHICKEN",
    [20] = "_ARSE",
}

MurderTwistFinalState = MurderTwistFinalState or {
    SheriffState               = MurderTwistSheriffState.SS_LOOKING_FOR_HERO,
    AssassinState              = MurderTwistAssassinState.AS_WAITING,
    TaskDeclined               = false,
    PreemptiveAttackInProgress = false,

    Sheriff = nil,
    Guards  = {},
}

function MurderTwistFinalState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "V_MurderTwistFinal"
    end
    return name
end

function MurderTwistFinalState.GetHeroTitleAsLHTSTag(quest)
    local titleId = quest:GetHeroTitle() or 0
    return HERO_TITLE_TAGS[titleId] or ""
end

local function HeroWearingAll(quest, hero, items)
    for _, item in ipairs(items) do
        if not quest:IsWearingClothingItem(hero, item) then
            return false
        end
    end
    return true
end

function MurderTwistFinalState.DoesAssassinTrustHero(quest)
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        if HeroWearingAll(quest, hero, BANDIT_CLOTHING) then
            return true
        end
        if HeroWearingAll(quest, hero, GUARD_CLOTHING) then
            return false
        end
    end
    return (quest:GetHeroMoralityCategory() or MORALITY_NEUTRAL) < MORALITY_NEUTRAL
end

function MurderTwistFinalState.HasHeroEnflamedEntity(entity)
    if not entity or entity:IsNull() then return false end
    return entity:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_ENFLAME_SPELL, "SCRIPT_NAME_HERO")
end

function MurderTwistFinalState.WaitForEnflameReactionIfNecessary(quest, entity)
    if not MurderTwistFinalState.HasHeroEnflamedEntity(entity) then return end

    quest:SetHeroWillAsUsable(false)
    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, 3)

    while quest:GetTimer(timer) > 0 do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(timer)
            return
        end
    end

    quest:SetHeroWillAsUsable(true)
    quest:DeregisterTimer(timer)
end

local function SpeakWait(quest, speaker, target, key)
    if speaker and not speaker:IsNull() and target and not target:IsNull()
       and quest:GetHealth(speaker) > 0.0 then
        speaker:Speak(target, key, GROUP_SELECT_NONE, false, true, false)
        while speaker:IsPerformingScriptTask() do
            if not speaker:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function MurderTwistFinalState.PlayBeingRumbledCutscene(quest)
    local S       = MurderTwistFinalState
    local guard0  = S.Guards[0]
    local guard1  = S.Guards[1]
    local sheriff = S.Sheriff
    local hero    = quest:GetHero()

    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)

    local lines = {
        { guard0,  sheriff, "TEXT_QST_B07_RUMBLED_10" },
        { sheriff, guard0,  "TEXT_QST_B07_RUMBLED_20" },
        { sheriff, guard0,  "TEXT_QST_B07_RUMBLED_30" },
        { guard0,  sheriff, "TEXT_QST_B07_RUMBLED_40" },
        { guard1,  guard0,  "TEXT_QST_B07_RUMBLED_50" },
        { sheriff, guard0,  "TEXT_QST_B07_RUMBLED_60" },
        { guard1,  hero,    "TEXT_QST_B07_RUMBLED_70" },
    }
    for _, l in ipairs(lines) do
        if not SpeakWait(quest, l[1], l[2], l[3]) then break end
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Init(quest)
    local S = MurderTwistFinalState
    S.SheriffState               = MurderTwistSheriffState.SS_LOOKING_FOR_HERO
    S.AssassinState              = MurderTwistAssassinState.AS_WAITING
    S.TaskDeclined               = false
    S.PreemptiveAttackInProgress = false
    S.Sheriff                    = nil
    S.Guards                     = {}
end

function OnPersist(quest, context)
    local S = MurderTwistFinalState
    S.SheriffState               = quest:PersistTransferInt(context,  "SheriffState",               S.SheriffState)
    S.AssassinState              = quest:PersistTransferInt(context,  "AssassinState",              S.AssassinState)
    S.TaskDeclined               = quest:PersistTransferBool(context, "TaskDeclined",               S.TaskDeclined)
    S.PreemptiveAttackInProgress = quest:PersistTransferBool(context, "PreemptiveAttackInProgress", S.PreemptiveAttackInProgress)
end

function Main(quest)
    local S  = MurderTwistFinalState
    local SS = MurderTwistSheriffState

    quest:AddEntityBinding("MurderTwistSheriff",       "MurderTwistFinal/Entities/MurderTwistSheriff")
    quest:AddEntityBinding("MurderTwistSheriffGuard",  "MurderTwistFinal/Entities/MurderTwistSheriffGuard")
    quest:AddEntityBinding("MurderTwistAssassin",      "MurderTwistFinal/Entities/MurderTwistAssassin")
    quest:AddEntityBinding("MurderTwistAssassinGuard", "MurderTwistFinal/Entities/MurderTwistAssassinGuard")
    quest:FinalizeEntityBindings()

    while S.SheriffState ~= SS.SS_KILLED and S.SheriffState ~= SS.SS_PLEASED do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestAsCompleted(activeQuest, false, false, false)

    if S.SheriffState == SS.SS_PLEASED then
        while quest:IsLevelLoaded("OakBay") do
            if not quest:NewScriptFrame() then return end
        end
    end

    quest:DeactivateQuestLater(activeQuest, 1)
end
