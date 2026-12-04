-- COE_AcolyteEvil entity script for ChapelOfEvil (ported from NScript::CV_ChapelOfEvilScript::CCOE_AcolyteEvil)

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_RANDOM           = 1
local GROUP_SELECT_RANDOM_NO_REPEAT = 2

local CHAPEL_ACOLYTE_PRAYER_TIMER     = 10
local CHAPEL_ACOLYTE_PRAYER_TIMER_VAR = 20

local CHAPEL_DONATION_LEVELS = { 1.0, 120.0, 160.0, 200.0, 250.0, 310.0 }
local CHAPEL_DONATION_COOL_1 = 5000.0
local CHAPEL_DONATION_COOL_2 = 10000.0
local CHAPEL_MORALITY_COOL_1 = -0.35
local CHAPEL_MORALITY_COOL_2 = -0.45
local CHAPEL_MORALITY_FRAC   = { -0.03, -0.06, -0.09, -0.15, -0.30, -0.5 }

local CHAPEL_REWARD_OBJECT   = "OBJECT_LEGENDARY_LONGBOW"
local CHAPEL_REWARD_AGE_MIN  = 5
local CHAPEL_REWARD_AGE_VAR  = 6
local CHAPEL_REWARD_TITLE    = "OBJECT_HERO_TITLE_NECROMANCER"
local CHAPEL_FIDDLE_SUPER    = 0.5
local CHAPEL_FIDDLE_VERY     = 0.7
local CHAPEL_FIDDLE_EVIL     = 0.8
local CHAPEL_RENOWN          = 100

local MORALITY_SUPER_EVIL = 0
local MORALITY_VERY_EVIL  = 1
local MORALITY_EVIL       = 2

local SEX_FEMALE = 2

local COE_TORTURE_ROPES   = 1
local COE_TORTURE_INSECTS = 2
local COE_TORTURE_FIRE    = 3
local COE_TORTURE_SAWS    = 4
local COE_TORTURE_ACID    = 5
local COE_TORTURE_KNIVES  = 6

local TORTURE_METHOD_TEXT = {
    [COE_TORTURE_ROPES]   = "TEXT_QST_019_TORTURE_METHOD_ROPES",
    [COE_TORTURE_INSECTS] = "TEXT_QST_019_TORTURE_METHOD_INSECTS",
    [COE_TORTURE_FIRE]    = "TEXT_QST_019_TORTURE_METHOD_FIRE",
    [COE_TORTURE_SAWS]    = "TEXT_QST_019_TORTURE_METHOD_SAWS",
    [COE_TORTURE_ACID]    = "TEXT_QST_019_TORTURE_METHOD_ACID",
    [COE_TORTURE_KNIVES]  = "TEXT_QST_019_TORTURE_METHOD_KNIVES",
}

local TORTURE_SOUNDS_MALE = {
    [COE_TORTURE_ROPES]   = "CHAPEL_OF_EVIL_TUG_OF_WAR_MALE",
    [COE_TORTURE_INSECTS] = "CHAPEL_OF_EVIL_PESTILENCE_MALE",
    [COE_TORTURE_FIRE]    = "CHAPEL_OF_EVIL_INFERNO_MALE",
    [COE_TORTURE_SAWS]    = "CHAPEL_OF_EVIL_BONING_MACHINE_MALE",
    [COE_TORTURE_ACID]    = "CHAPEL_OF_EVIL_ACID_BATH_MALE",
    [COE_TORTURE_KNIVES]  = "CHAPEL_OF_EVIL_EVISCERATER_MALE",
}

local TORTURE_SOUNDS_FEMALE = {
    [COE_TORTURE_ROPES]   = "CHAPEL_OF_EVIL_TUG_OF_WAR_FEMALE",
    [COE_TORTURE_INSECTS] = "CHAPEL_OF_EVIL_PESTILENCE_FEMALE",
    [COE_TORTURE_FIRE]    = "CHAPEL_OF_EVIL_INFERNO_FEMALE",
    [COE_TORTURE_SAWS]    = "CHAPEL_OF_EVIL_BONING_MACHINE_FEMALE",
    [COE_TORTURE_ACID]    = "CHAPEL_OF_EVIL_ACID_BATH_FEMALE",
    [COE_TORTURE_KNIVES]  = "CHAPEL_OF_EVIL_EVISCERATER_FEMALE",
}

local function GetFloatState(quest, key)
    return tonumber(quest:GetStateString(key)) or 0.0
end

local function SetFloatState(quest, key, val)
    quest:SetStateString(key, tostring(val))
end

local function TeleportAcolytes(quest, moi)
    local acolytes = quest:GetAllThingsWithScriptName("COE_AcolyteEvil")
    local marker1 = quest:GetThingWithScriptName("M_COE_AcolyteTeleport1")
    local marker2 = quest:GetThingWithScriptName("M_COE_AcolyteTeleport2")

    if moi and not moi:IsNull() and moi:IsAlive() then
        for _, acolyte in ipairs(acolytes) do
            if acolyte == moi then
                if marker1 and not marker1:IsNull() then
                    quest:EntityTeleportToThing(moi, marker1, false)
                end
            else
                if marker2 and not marker2:IsNull() then
                    quest:EntityTeleportToThing(acolyte, marker2, false)
                end
            end
        end
    end
end

local function GetMethodOfTorture(quest)
    local count = quest:GetStateInt("TortureCount")
    local tortureType
    if count >= 7 then
        tortureType = math.random(0, 6)
    else
        tortureType = count
        quest:SetStateInt("TortureCount", count + 1)
    end
    quest:SetStateInt("TortureType", tortureType)
    return tortureType
end

local function GetTortureSoundEffect(quest, tortureType, gender)
    local sound = ""
    if gender == SEX_FEMALE then
        sound = TORTURE_SOUNDS_FEMALE[tortureType] or ""
    else
        sound = TORTURE_SOUNDS_MALE[tortureType] or ""
    end
    quest:SetStateString("TortureSound", sound)
    return sound
end

local function GetVictimIsGuard(defName)
    return string.find(defName, "BS_SHERIFF", 1, true) ~= nil or string.find(defName, "BS_GUARD", 1, true) ~= nil
end

local function GetVictimIsBandit(defName)
    return string.sub(defName, 1, 15) == "CREATURE_BANDIT"
end

local function GetVictimIsTrader(defName)
    return string.find(defName, "CREATURE_BANDIT", 1, true) ~= nil
end

local function TortureVictim(quest, victim)
    local health = math.floor(quest:GetHealth(victim))
    quest:SetStateInt("VictimHealth", health)

    local gender = quest:EntityGetSex(victim)
    local tod = quest:GetTimeOfDay()
    local nightTime = (tod > 2159 or tod < 600)
    local sunday = (quest:GetDayOfWeek() == 6)

    quest:SetStateBool("VictimNightTime", nightTime)
    quest:SetStateBool("VictimSunday", sunday)

    local defName = victim:GetDefName()
    quest:SetStateBool("VictimIsGuard", GetVictimIsGuard(defName))
    quest:SetStateBool("VictimIsBandit", GetVictimIsBandit(defName))
    quest:SetStateBool("VictimIsTrader", GetVictimIsTrader(defName))

    local tortureType = quest:GetStateInt("TortureType")
    local sound = GetTortureSoundEffect(quest, tortureType, gender)

    quest:SetMasterGameState("HenchmanSacrificedBodge", true)
    quest:PlayCutscene(
        "CS_CHAPEL_EVIL_TORTURE",
        { HERO = quest:GetHero(), VICTIM = victim },
        {},
        { ["$SOUND"] = sound },
        true
    )
    quest:NewScriptFrame()
    quest:SetMasterGameState("HenchmanSacrificedBodge", false)

    return gender
end

local function PlayPrayerSequence(quest, me, standing)
    local animInto = standing and "ST_PRAY_STANDING_INTO" or "ST_PRAY_INTO"
    local animLoop = standing and "ST_PRAY_STANDING_LOOP" or "ST_PRAY_LOOP"
    local animOut  = standing and "ST_PRAY_STANDING_OUTOF" or "ST_PRAY_OUTOF"

    me:PlayAnimation_NonBlocking(animInto, false, true, false)
    while me:IsPerformingScriptTask() do
        if quest:GetStateBool("AttackedByHero") or me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearAllActionsIncludingLoopingAnimations()
            return true
        end
        if not quest:NewScriptFrame() then return false end
    end

    me:PlayLoopingAnimation_NonBlocking(animLoop, 2, false, true)
    while me:IsPerformingScriptTask() do
        if quest:GetStateBool("AttackedByHero") or me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearAllActionsIncludingLoopingAnimations()
            return true
        end
        if not quest:NewScriptFrame() then return false end
    end

    me:PlayAnimation_NonBlocking(animOut, false, true, true)
    while me:IsPerformingScriptTask() do
        if quest:GetStateBool("AttackedByHero") or me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            me:ClearAllActionsIncludingLoopingAnimations()
            return true
        end
        if not quest:NewScriptFrame() then return false end
    end

    return true
end

function Init(quest, me)
    quest:SetThingHasInformation(me, false, false, false)
    quest:SetIsPushableByHero(me, false)
end

function Main(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    local prayerTimer = quest:RegisterTimer()
    quest:SetTimer(prayerTimer, CHAPEL_ACOLYTE_PRAYER_TIMER)

    local altar = quest:GetThingWithScriptName("M_SoundAltar")
    quest:SetStateBool("AttackedByHero", false)
    quest:SetThingPersistent(me, false)

    while quest:NewScriptFrame() do
        if quest:GetStateBool("AttackedByHero") then
            me:ReleaseControl()
            quest:SetScriptingStateGroup(me, 0)
            local hero = quest:GetHero()
            quest:EntitySetThingAsEnemyOfThing(me, hero)
            quest:EntitySetThingAsEnemyOfThing(hero, me)
            quest:GiveThingBestEnemyTarget(me, hero)
            quest:ClearThingHasInformation(me)
            quest:DeregisterTimer(prayerTimer)
            while quest:NewScriptFrame() do
            end
            return
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") and not quest:GetStateBool("AttackedByHero") then
            me:ClearAllActionsIncludingLoopingAnimations()
            quest:SetStateBool("VictimTortured", false)

            local hero = quest:GetHero()
            local followers = quest:GetFollowingEntityList(hero)
            local victimGender = 0

            if #followers == 0 then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                if (quest:GetHealth(me) or 0.0) > 0.0 then
                    me:Speak(hero, "TEXT_QST_019_FOLLOWERS_NONE", GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false)
                    while me:IsPerformingScriptTask() do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            else
                quest:PauseAllNonScriptedEntities(true)
                quest:FixMovieSequenceCamera(true)
                quest:FadeScreenOut(0.5, 0.5)
                quest:Pause(0.5)

                TeleportAcolytes(quest, me)
                me:ReleaseControl()

                local victim = nil
                if #followers == 1 then
                    quest:PlayCutscene(
                        "CS_CHAPEL_EVIL_INTRO",
                        { HERO = hero, ACOLYTE = me },
                        {},
                        { ["$LINE2"] = "TEXT_QST_019_FOLLOWERS_CHOOSE_SINGLE" },
                        true
                    )
                    local answer = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_019_SACRIFICE_VICTIM_SINGLE",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if answer == 1 then
                        victim = followers[1]
                    end
                else
                    quest:PlayCutscene(
                        "CS_CHAPEL_EVIL_INTRO",
                        { HERO = hero, ACOLYTE = me },
                        {},
                        { ["$LINE2"] = "TEXT_QST_019_FOLLOWERS_CHOOSE_MULTIPLE" },
                        true
                    )
                    local answer = quest:GiveHeroYesNoQuestion(
                        "TEXT_QST_019_SACRIFICE_VICTIM_MULTIPLE",
                        "TEXT_OBJECT_HERO_ANSWER_YES",
                        "TEXT_OBJECT_HERO_ANSWER_NO",
                        ""
                    )
                    if answer == 1 then
                        victim = followers[math.random(1, #followers)]
                        local followerTeleport = quest:GetThingWithScriptName("M_COE_FollowerTeleport")
                        if followerTeleport and not followerTeleport:IsNull() then
                            for _, f in ipairs(followers) do
                                if f ~= victim then
                                    quest:EntityTeleportToThing(f, followerTeleport, false)
                                end
                            end
                        end
                    end
                end

                if not victim or victim:IsNull() or not victim:IsAlive() then
                    quest:PlayCutscene("CS_CHAPEL_EVIL_TORTURE_DENIED", { HERO = hero, ACOLYTE = me }, {}, {}, true)
                else
                    local tortureType = GetMethodOfTorture(quest)
                    local methodLine = TORTURE_METHOD_TEXT[tortureType]
                    local tortureStartArgs = methodLine and { ["$LINE2"] = methodLine } or {}
                    quest:PlayCutscene("CS_CHAPEL_EVIL_TORTURE_START", { HERO = hero, ACOLYTE = me }, {}, tortureStartArgs, true)

                    if victim:IsAlive() then
                        victimGender = TortureVictim(quest, victim)
                        quest:SetStateBool("VictimTortured", true)
                    end
                end

                quest:FixMovieSequenceCamera(false)
                quest:PauseAllNonScriptedEntities(false)
            end

            if quest:GetStateBool("VictimTortured") then
                local victimHealth = quest:GetStateInt("VictimHealth")
                local donationThisVisit = victimHealth * math.random(1, 3) + 50

                if quest:GetStateBool("VictimIsTrader") then
                    if quest:IsQuestActive("Q_TraderEscort") then
                        donationThisVisit = math.floor(math.random(1, 3) * (victimHealth * 0.25) + 50.0)
                    end
                    donationThisVisit = math.floor(donationThisVisit * 1.125)
                elseif quest:GetStateBool("VictimIsBandit") then
                    donationThisVisit = math.floor(donationThisVisit * 0.5)
                elseif victimGender == SEX_FEMALE then
                    donationThisVisit = math.floor(donationThisVisit * 1.175)
                elseif quest:GetStateBool("VictimIsGuard") then
                    donationThisVisit = math.floor(donationThisVisit * 1.375)
                end

                if quest:GetStateBool("VictimNightTime") then
                    donationThisVisit = math.floor(donationThisVisit * 1.75)
                end
                if quest:GetStateBool("VictimSunday") then
                    donationThisVisit = math.floor(donationThisVisit * 1.55)
                end

                quest:SetStateInt("DonationThisVisit", donationThisVisit)

                local moralityCurrent = quest:GetHeroMorality()
                SetFloatState(quest, "MoralityCurrent", moralityCurrent)

                local donationTotal = quest:GetStateInt("DonationTotal") + donationThisVisit
                quest:SetStateInt("DonationTotal", donationTotal)

                local cat = quest:GetHeroMoralityCategory()
                local donationFiddled = donationThisVisit
                if cat == MORALITY_SUPER_EVIL then
                    donationFiddled = donationThisVisit * CHAPEL_FIDDLE_SUPER
                elseif cat == MORALITY_VERY_EVIL then
                    donationFiddled = donationThisVisit * CHAPEL_FIDDLE_VERY
                elseif cat == MORALITY_EVIL then
                    donationFiddled = donationThisVisit * CHAPEL_FIDDLE_EVIL
                end

                local donationText
                local moralityFrac
                if donationFiddled >= CHAPEL_DONATION_LEVELS[6] then
                    donationText = "TEXT_QST_019_DONATION_MAXIMUM"
                    quest:SetStateBool("AwardWeapon", true)
                    moralityFrac = CHAPEL_MORALITY_FRAC[6]
                elseif donationFiddled > CHAPEL_DONATION_LEVELS[5] then
                    donationText = "TEXT_QST_019_DONATION_HIGHEST"
                    moralityFrac = CHAPEL_MORALITY_FRAC[5]
                elseif donationFiddled > CHAPEL_DONATION_LEVELS[4] then
                    donationText = "TEXT_QST_019_DONATION_HIGH"
                    moralityFrac = CHAPEL_MORALITY_FRAC[4]
                elseif donationFiddled > CHAPEL_DONATION_LEVELS[3] then
                    donationText = "TEXT_QST_019_DONATION_MIDDLE"
                    moralityFrac = CHAPEL_MORALITY_FRAC[3]
                elseif donationFiddled > CHAPEL_DONATION_LEVELS[2] then
                    donationText = "TEXT_QST_019_DONATION_LOW"
                    moralityFrac = CHAPEL_MORALITY_FRAC[2]
                else
                    donationText = "TEXT_QST_019_DONATION_LOWEST"
                    moralityFrac = CHAPEL_MORALITY_FRAC[1]
                end

                local moralityDelta = moralityFrac * moralityCurrent

                me:ReleaseControl()
                quest:PauseAllNonScriptedEntities(true)
                quest:FixMovieSequenceCamera(true)
                quest:PlayCutscene(
                    "CS_CHAPEL_EVIL_TORTURE_ENDED",
                    { HERO = hero, ACOLYTE = me },
                    {},
                    { ["$DONATION"] = donationText },
                    true
                )
                quest:FixMovieSequenceCamera(false)
                quest:PauseAllNonScriptedEntities(false)

                quest:GiveHeroMorality(moralityDelta)
                local moralityCum = GetFloatState(quest, "MoralityCumulative") + moralityDelta
                SetFloatState(quest, "MoralityCumulative", moralityCum)

                if quest:GetStateBool("AwardWeapon")
                   and not quest:GetStateBool("ReceivedReward")
                   and not quest:IsObjectInThingsPossession(CHAPEL_REWARD_OBJECT, hero) then
                    quest:GiveHeroObject(CHAPEL_REWARD_OBJECT, -1, false)
                    quest:SetStateBool("AwardWeapon", false)
                    quest:SetStateBool("ReceivedReward", true)
                elseif (moralityCum <= CHAPEL_MORALITY_COOL_1 or donationTotal >= CHAPEL_DONATION_COOL_1)
                       and not quest:GetStateBool("GivenCoolThing1")
                       and donationThisVisit ~= 0 then
                    if altar and not altar:IsNull() and altar:IsAlive() then
                        local convoId = quest:AddNewConversation(altar, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, "TEXT_QST_019_PHASE2_REMOVE_AGE", altar, hero, false)
                    end
                    local ageMinus = CHAPEL_REWARD_AGE_MIN + math.random(0, CHAPEL_REWARD_AGE_VAR - 1)
                    quest:SetHeroAge(quest:GetHeroAge() - ageMinus)
                    quest:SetStateBool("GivenCoolThing1", true)
                elseif (moralityCum <= CHAPEL_MORALITY_COOL_2 or donationTotal >= CHAPEL_DONATION_COOL_2)
                       and not quest:GetStateBool("GivenCoolThing2")
                       and donationThisVisit ~= 0 then
                    if altar and not altar:IsNull() and altar:IsAlive() then
                        local convoId = quest:AddNewConversation(altar, false, false)
                        quest:AddPersonToConversation(convoId, hero)
                        quest:AddLineToConversation(convoId, "TEXT_QST_019_NEW_TITLE_EVIL", altar, hero, false)
                    end
                    quest:GiveHeroTitle(CHAPEL_REWARD_TITLE)
                    quest:GiveHeroRenownPoints(CHAPEL_RENOWN)
                    quest:SetStateBool("GivenCoolThing2", true)
                end

                quest:SetStateInt("DonationThisVisit", 0)
                quest:SetStateBool("VictimTortured", false)
                quest:UpdateQuestInfoCounter(quest:GetStateInt("DonationCounter"), 0, -1)
            end
        elseif quest:GetTimer(prayerTimer) == 0 then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not quest:NewScriptFrame() then
                    quest:DeregisterTimer(prayerTimer)
                    return
                end
            end

            me:ClearCommands()
            local evilAltar = quest:GetThingWithScriptName("COE_AltarEvil")
            if evilAltar and not evilAltar:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, evilAltar, true)
                while me:IsPerformingScriptTask() do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(prayerTimer)
                        return
                    end
                end
            end

            local standing = (math.random(0, 4) ~= 0)
            if not PlayPrayerSequence(quest, me, standing) then
                quest:DeregisterTimer(prayerTimer)
                return
            end

            quest:SetTimer(prayerTimer, CHAPEL_ACOLYTE_PRAYER_TIMER + math.random(0, CHAPEL_ACOLYTE_PRAYER_TIMER_VAR - 1))
        end
    end

    quest:DeregisterTimer(prayerTimer)
end
