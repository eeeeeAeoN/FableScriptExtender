-- TOL_AcolyteGood entity script (ported from NScript::CV_TempleOfLightScript::CTOL_AcolyteGood)

local GROUP_SELECT_RANDOM           = 1
local GROUP_SELECT_RANDOM_NO_REPEAT = 2
local ENTITY_MOVE_RUN               = 1
local SCRIPT_AI_PRIORITY_HIGHEST    = 5

local ACOLYTE_PRAYER_TIMER     = 10
local ACOLYTE_PRAYER_TIMER_VAR = 20

local DONATION_LEVELS    = { 1.0, 200.0, 400.0, 800.0, 1600.0, 32000.0 }
local MORALITY_FRACTIONS = { 0.02, 0.04, 0.08, 0.15, 0.30, 0.50 }
local DONATION_COOL_1    = 48000.0
local DONATION_COOL_2    = 64000.0
local MORALITY_COOL_1    = 0.35
local MORALITY_COOL_2    = 0.45

local REWARD_OBJECT  = "OBJECT_LEGENDARY_BATTLEMACE"
local REWARD_AGE_MIN = 5
local REWARD_AGE_VAR = 6
local REWARD_TITLE   = "OBJECT_HERO_TITLE_PALADIN"
local FIDDLE_SUPER   = 0.1
local FIDDLE_VERY    = 0.5
local FIDDLE_NORMAL  = 0.8
local RENOWN_REWARD  = 100

local MORALITY_GOOD       = 4
local MORALITY_VERY_GOOD  = 5
local MORALITY_SUPER_GOOD = 6

local PrayerTimer = -1

local function EnsurePrayerTimer(quest)
    if PrayerTimer == -1 then
        PrayerTimer = quest:RegisterTimer()
    end
end

local function PlayPrayerSequence(quest, me, standing)
    local animInto = standing and "ST_PRAY_STANDING_INTO" or "ST_PRAY_INTO"
    local animLoop = standing and "ST_PRAY_STANDING_LOOP" or "ST_PRAY_LOOP"
    local animOut  = standing and "ST_PRAY_STANDING_OUTOF" or "ST_PRAY_OUTOF"

    me:PlayAnimation_NonBlocking(animInto, false, true, false)
    while me:IsPerformingScriptTask() do
        if TempleOfLightState.AttackedByHero or me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or TempleOfLightState.DonationActive then
            me:ClearAllActionsIncludingLoopingAnimations()
            return true
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end

    me:PlayLoopingAnimation_NonBlocking(animLoop, 2, false, true)
    while me:IsPerformingScriptTask() do
        if TempleOfLightState.AttackedByHero or me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or TempleOfLightState.DonationActive then
            me:ClearAllActionsIncludingLoopingAnimations()
            return true
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end

    me:PlayAnimation_NonBlocking(animOut, false, true, true)
    while me:IsPerformingScriptTask() do
        if TempleOfLightState.AttackedByHero or me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") or TempleOfLightState.DonationActive then
            me:ClearAllActionsIncludingLoopingAnimations()
            return true
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end

    return true
end

local function SpeakInCutscene(quest, me, key, method)
    quest:StartMovieSequence("")
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), key, method, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Init(quest, me)
    local S = TempleOfLightState
    table.insert(S.WatchAcolyteHitQueue, me)
    quest:CreateThread("WatchForAcolyteHit")
    table.insert(S.WatchAcolyteDeathQueue, me)
    quest:CreateThread("WatchForAcolyteDeath")

    EnsurePrayerTimer(quest)
    quest:SetTimer(PrayerTimer, ACOLYTE_PRAYER_TIMER)
    quest:SetThingHasInformation(me, false, false, false)
    quest:SetIsPushableByHero(me, false)
    S.AttackedByHero = false
end

function Main(quest, me)
    EnsurePrayerTimer(quest)

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local S = TempleOfLightState
    local altar = quest:GetThingWithScriptName("M_SoundAltar")
    quest:SetThingPersistent(me, false)

    while not S.AttackedByHero do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            SpeakInCutscene(quest, me, "TEXT_QST_064_ACOLYTE_ADVICE", GROUP_SELECT_RANDOM_NO_REPEAT)

        elseif S.DonationActive or quest:GetBettingAccept() then
            S.DonationActive = false
            S.DonationThisVisit = quest:GetBettingAmount()
            quest:SetBettingAccept(false)
            quest:SetBettingAmount(0)
            S.DonationTotal = S.DonationTotal + S.DonationThisVisit

            me:ClearAllActionsIncludingLoopingAnimations()
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end

            S.MoralityCurrent = quest:GetHeroMorality()
            local cat = quest:GetHeroMoralityCategory()
            local donationFiddled = S.DonationThisVisit * 1.0
            if cat == MORALITY_SUPER_GOOD then
                donationFiddled = S.DonationThisVisit * FIDDLE_SUPER
            elseif cat == MORALITY_VERY_GOOD then
                donationFiddled = S.DonationThisVisit * FIDDLE_VERY
            elseif cat == MORALITY_GOOD then
                donationFiddled = S.DonationThisVisit * FIDDLE_NORMAL
            end

            local moralityReward = 0.0
            if S.DonationInvalid then
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_WEAPON_OUT", GROUP_SELECT_RANDOM)
                S.DonationInvalid = false
            elseif donationFiddled >= DONATION_LEVELS[6] then
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_MAXIMUM", GROUP_SELECT_RANDOM)
                S.AwardWeapon = true
                moralityReward = (1.0 - S.MoralityCurrent) * MORALITY_FRACTIONS[6]
            elseif donationFiddled > DONATION_LEVELS[5] then
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_HIGHEST", GROUP_SELECT_RANDOM)
                moralityReward = (1.0 - S.MoralityCurrent) * MORALITY_FRACTIONS[5]
            elseif donationFiddled > DONATION_LEVELS[4] then
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_HIGH", GROUP_SELECT_RANDOM)
                moralityReward = (1.0 - S.MoralityCurrent) * MORALITY_FRACTIONS[4]
            elseif donationFiddled > DONATION_LEVELS[3] then
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_MIDDLE", GROUP_SELECT_RANDOM)
                moralityReward = (1.0 - S.MoralityCurrent) * MORALITY_FRACTIONS[3]
            elseif donationFiddled > DONATION_LEVELS[2] then
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_LOW", GROUP_SELECT_RANDOM)
                moralityReward = (1.0 - S.MoralityCurrent) * MORALITY_FRACTIONS[2]
            elseif donationFiddled >= 0.0001 then
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_LOWEST", GROUP_SELECT_RANDOM)
                moralityReward = (1.0 - S.MoralityCurrent) * MORALITY_FRACTIONS[1]
            else
                SpeakInCutscene(quest, me, "TEXT_QST_064_DONATION_ZERO", GROUP_SELECT_RANDOM_NO_REPEAT)
                moralityReward = 0.0
            end

            S.MoralityCumulative = S.MoralityCumulative + moralityReward
            quest:Pause(1.0)
            quest:GiveHeroMorality(moralityReward)

            local hero = quest:GetHero()
            if S.AwardWeapon and not S.ReceivedReward and not quest:IsObjectInThingsPossession(REWARD_OBJECT, hero) then
                quest:GiveHeroObject(REWARD_OBJECT, -1, false)
                S.AwardWeapon = false
                S.ReceivedReward = true
            elseif (S.MoralityCumulative >= MORALITY_COOL_1 or S.DonationTotal >= DONATION_COOL_1)
                   and not S.GivenCoolThing1 and S.DonationThisVisit ~= 0 then
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local cid = quest:AddNewConversation(altar, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_064_PHASE2_REMOVE_AGE", altar, hero, false)
                end
                local ageReduction = REWARD_AGE_MIN + math.random(0, REWARD_AGE_VAR - 1)
                quest:SetHeroAge(quest:GetHeroAge() - ageReduction)
                S.GivenCoolThing1 = true
            elseif (S.MoralityCumulative >= MORALITY_COOL_2 or S.DonationTotal >= DONATION_COOL_2)
                   and not S.GivenCoolThing2 and S.DonationThisVisit ~= 0 then
                if altar and not altar:IsNull() and altar:IsAlive() then
                    local cid = quest:AddNewConversation(altar, false, false)
                    quest:AddPersonToConversation(cid, hero)
                    quest:AddLineToConversation(cid, "TEXT_QST_064_NEW_TITLE_GOOD", altar, hero, false)
                end
                quest:GiveHeroTitle(REWARD_TITLE)
                quest:GiveHeroRenownPoints(RENOWN_REWARD)
                S.GivenCoolThing2 = true
            end

            if not S.DonationInvalid then
                quest:GiveHeroGold(-S.DonationThisVisit)
            end

            S.DonationThisVisit = 0
            quest:UpdateQuestInfoCounter(S.DonationCounter, 0, -1)

            local acolytes = quest:GetAllThingsWithScriptName("TOL_AcolyteGood")
            for _, acolyte in ipairs(acolytes) do
                if acolyte and not acolyte:IsNull() and acolyte:IsAlive() then
                    quest:MiniMapRemoveMarker(acolyte)
                end
            end
            if altar and not altar:IsNull() and altar:IsAlive() then
                quest:MiniMapAddMarker(altar, "HUD_ORB_QUEST_VIGNETTE")
            end

        elseif quest:GetTimer(PrayerTimer) == 0 then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            me:ClearAllActions()

            local altarObj = quest:GetThingWithScriptName("TOL_AltarGood")
            if altarObj and not altarObj:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(me, altarObj, true)
                while me:IsPerformingScriptTask() do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            end

            local standing = (math.random(0, 4) ~= 0)
            if not PlayPrayerSequence(quest, me, standing) then return end
            quest:SetTimer(PrayerTimer, ACOLYTE_PRAYER_TIMER + math.random(0, ACOLYTE_PRAYER_TIMER_VAR - 1))
        end

        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    -- AttackedByHero: flee to M_TOL_ExitPoint
    me:ReleaseControl()
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local exitPoint = quest:GetThingWithScriptName("M_TOL_ExitPoint")
    if exitPoint and not exitPoint:IsNull() and exitPoint:IsAlive() then
        me:MoveToPosition(exitPoint:GetPos(), 1.0, ENTITY_MOVE_RUN)
        while not quest:IsDistanceBetweenThingsUnder(me, exitPoint, 2.0) do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
        quest:FadeOutAndKillEntity(me, true, 1.0, false)
    end
end
