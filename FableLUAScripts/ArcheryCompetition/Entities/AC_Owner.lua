-- AC_Owner entity script (ported from NScript::CV_ArcheryCompetitionScript::CAC_Owner)

local GROUP_SELECT_NONE   = 0
local GROUP_SELECT_RANDOM = 1
local ENTITY_MOVE_RUN     = 1

local CONTEST_WAITING   = 0
local CONTEST_COUNTDOWN = 1
local CONTEST_FINISHED  = 2
local CONTEST_STARTED   = 3

local COST                  = -10
local GAME_TIME_LIMIT       = 60
local MAX_OUTSIDE_RING      = 2.0
local EXPERIENCE_REWARD     = 100
local RENOWN_REWARD         = 100
local SCORE_PRIZE_HIGH      = 0.9
local SCORE_PRIZE_MEDIUM    = 0.8
local SCORE_PRIZE_LOW       = 0.7
local REWARD_OBJECT         = "OBJECT_TREASURE_CLUE_4"
local REALLY_HIGH_PRIZE     = "OBJECT_TROPHY_SILVER_ARROW_01"

local NORMAL_PRIZES_LOW = {
    "OBJECT_PIE_APPLE_01",
    "OBJECT_CARROT",
    "OBJECT_RED_MEAT_01",
}
local NORMAL_PRIZES_MEDIUM = {
    "OBJECT_HEALTH_POTION",
    "OBJECT_MANA_POTION",
    "OBJECT_CHOCOLATE_BOX_01",
    "OBJECT_ROSE_RED_01",
    "OBJECT_TOFU",
    "OBJECT_CRUNCHY_CHICK",
}
local NORMAL_PRIZES_HIGH = {
    "OBJECT_GOLDEN_CARROT",
    "OBJECT_MOONFISH",
    "OBJECT_PERFUME",
}
local MATCH_HIGH_SCORE_PRIZES = {
    "OBJECT_SKILL_POTION",
    "OBJECT_WILL_POTION",
    "OBJECT_STRENGTH_POTION",
}
local NEW_HIGH_SCORE_PRIZES = {
    "OBJECT_GEMSTONE_SAPPHIRE",
    "OBJECT_GEMSTONE_RUBY",
    "OBJECT_GEMSTONE_EMERALD",
    "OBJECT_GEMSTONE_DIAMOND",
    "OBJECT_GEMSTONE_JET",
}

local LastRandomSpeechIdx1 = 11
local LastRandomSpeechIdx2 = 11

function Init(quest, me)
    local S = ArcheryCompetitionState
    S.AttackedByHero = false
    S.ResetRandomSpeechTime(quest)
    LastRandomSpeechIdx1 = 11
    LastRandomSpeechIdx2 = 11

    quest:SetThingHasInformation(me, false, true, false)
    local hero = quest:GetHero()
    quest:EntitySetThingAsAllyOfThing(me, hero)
    quest:EntitySetThingAsAllyOfThing(hero, me)
    quest:SetIsPushableByHero(me, false)
end

function OnPredicateFail(quest, me)
    if quest:IsRegionLoaded("KnotholeGlade") and me:MsgIsKilledBy("") then
        ArcheryCompetitionState.IsOwnerDead = true
    end
end

local function GetRandomSpeech(quest)
    local list = ArcheryCompetitionState.RandomSpeech
    while true do
        local idx = math.random(1, #list)
        if idx ~= LastRandomSpeechIdx1 and idx ~= LastRandomSpeechIdx2 then
            LastRandomSpeechIdx2 = LastRandomSpeechIdx1
            LastRandomSpeechIdx1 = idx
            return list[idx]
        end
        if not quest:NewScriptFrame() then return list[1] end
    end
end

local function SpeakIfAlive(quest, me, key, method)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(quest:GetHero(), key, method, false, true, false)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame() then
        OnPredicateFail(quest, me)
        return
    end

    local S = ArcheryCompetitionState
    table.insert(S.WatchAttackQueue, me)
    quest:CreateThread("WatchForAttack")

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then
            OnPredicateFail(quest, me)
            return
        end
    end

    if quest:IsQuestActive("Q_HeroSoulsThunder") then
        quest:RemoveThing(me, false, false)
    end

    local playerRing = quest:GetThingWithScriptName("AC_PlayerRing")

    if not S.GivenReallyCoolPrize and not S.Pickpocketed then
        quest:AddItemToContainer(me, REALLY_HIGH_PRIZE)
    end
    if not S.GivenFirstHighScorePrize and not S.Pickpocketed then
        quest:AddItemToContainer(me, REWARD_OBJECT)
    end

    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_VIGNETTE")

    while me:IsAlive() do
        if quest:GetTimer(S.RandomSpeechTimer) == 0 and S.ContestState == CONTEST_WAITING and not S.AttackedByHero then
            local randomLine = GetRandomSpeech(quest)
            if not quest:NewScriptFrame() then break end
            if not quest:NewScriptFrame() then break end
            quest:EntitySetFacingAngleTowardsThing(me, quest:GetHero(), false)
            if not quest:NewScriptFrame() then break end
            if not quest:NewScriptFrame() then break end

            local hero = quest:GetHero()
            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, randomLine, me, hero, false)
            S.ResetRandomSpeechTime(quest)
        end

        if S.AttackedByHero and quest:GetHealth(me) > 0.0001 then
            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    OnPredicateFail(quest, me)
                    return
                end
            end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            SpeakIfAlive(quest, me, "TEXT_QST_004_OWNER_ATTACK", GROUP_SELECT_NONE)
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()

            local exitMkr = quest:GetThingWithScriptName("M_AC_OwnerExitPoint")
            if exitMkr and not exitMkr:IsNull() and exitMkr:IsAlive() then
                me:MoveToPosition(exitMkr:GetPos(), 1.0, ENTITY_MOVE_RUN)
                while not quest:IsDistanceBetweenThingsUnder(me, exitMkr, 2.0) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        OnPredicateFail(quest, me)
                        return
                    end
                end
                quest:FadeOutAndKillEntity(me, true, 1.0, true)
                S.IsOwnerDead = true
                return
            end
        end

        if S.ContestState == CONTEST_WAITING then
            if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if not quest:NewScriptFrame() then break end
                if not quest:NewScriptFrame() then break end
                quest:EntitySetFacingAngleTowardsThing(me, quest:GetHero(), false)
                if not quest:NewScriptFrame() then break end
                if not quest:NewScriptFrame() then break end

                quest:StartMovieSequence()
                quest:PauseAllNonScriptedEntities(true)

                if not S.WelcomeComplete then
                    SpeakIfAlive(quest, me, "TEXT_QST_004_INTRO", GROUP_SELECT_NONE)
                    quest:GiveHeroQuestCardDirectly("OBJECT_QUEST_CARD_ARCHERY_COMPETITION", quest:GetActiveQuestName(), true)
                    S.WelcomeComplete = true
                elseif S.GiveAttackWarning then
                    SpeakIfAlive(quest, me, "TEXT_QST_004_BEHAVE_YOURSELF", GROUP_SELECT_RANDOM)
                    S.GiveAttackWarning = false
                else
                    SpeakIfAlive(quest, me, "TEXT_QST_004_WELCOME_BACK", GROUP_SELECT_RANDOM)
                end

                S.ResetRandomSpeechTime(quest)
                local rulesAns = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_004_RULES_Q",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                S.ResetRandomSpeechTime(quest)
                if rulesAns == 1 then
                    SpeakIfAlive(quest, me, "TEXT_QST_004_RULES", GROUP_SELECT_NONE)
                end

                if not quest:NewScriptFrame() then
                    quest:PauseAllNonScriptedEntities(false)
                    quest:EndMovieSequence()
                    break
                end

                local startAns = quest:GiveHeroYesNoQuestion(
                    "TEXT_QST_004_START_Q",
                    "TEXT_OBJECT_HERO_ANSWER_YES",
                    "TEXT_OBJECT_HERO_ANSWER_NO",
                    ""
                )
                S.ResetRandomSpeechTime(quest)
                if startAns == 1 then
                    if quest:GetHeroGold() < -COST then
                        SpeakIfAlive(quest, me, "TEXT_QST_004_CASH_POOR", 2)
                    else
                        quest:GiveHeroGold(COST)
                        S.ContestState = CONTEST_COUNTDOWN
                    end
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

        elseif S.ContestState == CONTEST_COUNTDOWN then
            quest:FadeScreenOut(1.0, 0.5)
            quest:Pause(1.0)

            local hero = quest:GetHero()
            if playerRing and not playerRing:IsNull() then
                quest:EntityTeleportToThing(hero, playerRing, false)
            end
            quest:EntityUnsheatheRangedWeapon(hero, false)
            quest:SetHeroWillAsUsable(false)

            if not quest:NewScriptFrame() then break end
            if not quest:NewScriptFrame() then break end

            local faceMe = quest:GetThingWithScriptName("M_AC_HeroFaceMe")
            if faceMe and not faceMe:IsNull() then
                quest:EntitySetFacingAngleTowardsThing(hero, faceMe, false)
            end

            if not quest:NewScriptFrame() then break end
            if not quest:NewScriptFrame() then break end

            local ownerTeleport = quest:GetThingWithScriptName("M_AC_OwnerTeleport")
            if ownerTeleport and not ownerTeleport:IsNull() and ownerTeleport:IsAlive() then
                quest:EntityTeleportToThing(me, ownerTeleport, false)
                if not quest:NewScriptFrame() then break end
                if not quest:NewScriptFrame() then break end
                if playerRing and not playerRing:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, playerRing, false)
                end
                if not quest:NewScriptFrame() then break end
                if not quest:NewScriptFrame() then break end
            end

            quest:FadeScreenIn()
            quest:SetTeleportingAsActive(false)
            quest:Pause(0.5)
            S.DoCountDown(quest, 3)

            quest:SetTimer(S.GameTimeLeftTimer, GAME_TIME_LIMIT)
            quest:DisplayQuestInfo(true)
            S.ContestState = CONTEST_STARTED

        elseif S.ContestState == CONTEST_STARTED then
            local hero = quest:GetHero()
            if playerRing and not playerRing:IsNull()
               and quest:IsDistanceBetweenThingsOver(hero, playerRing, MAX_OUTSIDE_RING) then
                S.ContestState = CONTEST_FINISHED
                S.SteppedOut = true
                quest:SetTimer(S.GameTimeLeftTimer, 0)
            elseif hero and not hero:IsNull() and hero:MsgPerformedAnySpecialAbility() and not S.UsedMagic then
                S.ContestState = CONTEST_FINISHED
                S.UsedMagic = true
                quest:SetTimer(S.GameTimeLeftTimer, 0)
            else
                local shot = me:MsgIsHitByWithProjectileWeapon("SCRIPT_NAME_HERO")
                if shot and quest:GetHealth(me) > 0.0001 then
                    S.ContestState = CONTEST_FINISHED
                    S.ShotOwner = true
                    quest:SetTimer(S.GameTimeLeftTimer, 0)
                    S.GiveAttackWarning = true
                end
            end

        elseif S.ContestState == CONTEST_FINISHED then
            quest:EntitySheatheWeapons(quest:GetHero(), false)
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if not S.SteppedOut and not S.UsedMagic and not S.ShotOwner then
                local ownerThing = quest:GetThingWithScriptName("AC_Owner")
                S.DoTimesUp(quest, ownerThing)
                me:ReleaseControl()
                while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame() then
                        quest:PauseAllNonScriptedEntities(false)
                        quest:EndMovieSequence()
                        OnPredicateFail(quest, me)
                        return
                    end
                end
            end

            if S.SteppedOut then
                SpeakIfAlive(quest, me, "TEXT_QST_004_DISQUALIFIED_STEPPED_OUT", GROUP_SELECT_RANDOM)
            elseif S.UsedMagic then
                SpeakIfAlive(quest, me, "TEXT_QST_004_DISQUALIFIED_USED_MAGIC", GROUP_SELECT_RANDOM)
            elseif S.ShotOwner then
                SpeakIfAlive(quest, me, "TEXT_QST_004_DISQUALIFIED_SHOT_OWNER", GROUP_SELECT_RANDOM)
            else
                local score     = S.Score
                local highScore = quest:GetMasterGameState("ArcheryHighScore") or 0
                local hero      = quest:GetHero()

                if score > highScore then
                    quest:SetMasterGameState("ArcheryHighScore", score)
                    S.UpdateHighScore(quest, score)

                    local giveFirst = (not quest:IsObjectInThingsPossession(REWARD_OBJECT, hero))
                                      and quest:IsObjectInThingsPossession(REWARD_OBJECT, me)
                                      and (not S.GivenFirstHighScorePrize)

                    if giveFirst then
                        SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_HIGH_NEW", GROUP_SELECT_RANDOM)
                        quest:RemoveItemFromContainer(me, REWARD_OBJECT)
                        quest:GiveHeroObject(REWARD_OBJECT, -1, false)
                        quest:GiveHeroExperience(EXPERIENCE_REWARD)
                        S.GivenFirstHighScorePrize = true
                    else
                        local giveCool = (not quest:IsObjectInThingsPossession(REALLY_HIGH_PRIZE, hero))
                                         and quest:IsObjectInThingsPossession(REALLY_HIGH_PRIZE, me)
                                         and (not S.GivenReallyCoolPrize)
                        if giveCool then
                            SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_HIGH_NEW_REALLY", GROUP_SELECT_NONE)
                            quest:RemoveItemFromContainer(me, REALLY_HIGH_PRIZE)
                            quest:GiveHeroObject(REALLY_HIGH_PRIZE, -1, false)
                            S.GivenReallyCoolPrize = true
                        else
                            SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_HIGH_NEW", GROUP_SELECT_RANDOM)
                            local prize = NEW_HIGH_SCORE_PRIZES[math.random(1, #NEW_HIGH_SCORE_PRIZES)]
                            quest:GiveHeroObject(prize, -1, false)
                        end
                    end
                    quest:GiveHeroRenownPoints(RENOWN_REWARD)

                elseif score == highScore then
                    SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_HIGH_MATCH", GROUP_SELECT_RANDOM)
                    local prize = MATCH_HIGH_SCORE_PRIZES[math.random(1, #MATCH_HIGH_SCORE_PRIZES)]
                    quest:GiveHeroObject(prize, -1, false)

                elseif score >= highScore * SCORE_PRIZE_HIGH then
                    SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_LOW_PRIZE", GROUP_SELECT_RANDOM)
                    local prize = NORMAL_PRIZES_HIGH[math.random(1, #NORMAL_PRIZES_HIGH)]
                    quest:GiveHeroObject(prize, -1, false)

                elseif score >= highScore * SCORE_PRIZE_MEDIUM then
                    SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_LOW_PRIZE", GROUP_SELECT_RANDOM)
                    local prize = NORMAL_PRIZES_MEDIUM[math.random(1, #NORMAL_PRIZES_MEDIUM)]
                    quest:GiveHeroObject(prize, -1, false)

                elseif score >= highScore * SCORE_PRIZE_LOW then
                    SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_LOW_PRIZE", GROUP_SELECT_RANDOM)
                    local prize = NORMAL_PRIZES_LOW[math.random(1, #NORMAL_PRIZES_LOW)]
                    quest:GiveHeroObject(prize, -1, false)

                else
                    SpeakIfAlive(quest, me, "TEXT_QST_004_SCORE_LOW", GROUP_SELECT_RANDOM)
                end
            end

            quest:SetTeleportingAsActive(true)
            quest:SetHeroWillAsUsable(true)
            S.ContestState = CONTEST_WAITING
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if not quest:NewScriptFrame() then break end
    end

    OnPredicateFail(quest, me)
end
