-- NOVI_Victim.lua
-- Entity script for NOVI_Victim (Bully victim little boy)
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_Victim (Q_NewOakValeIntro.c)

local BD_VIOLENCE = 2
local MORALITY_CHANGE_PER_DEED = 0.001

local function AddBadDeed(quest, me, whichDeed)
    local badDeeds = (quest:GetStateInt("BadDeedsPerformed") or 0) + 1
    quest:SetStateInt("BadDeedsPerformed", badDeeds)
    local goodDeeds = quest:GetStateInt("GoodDeedsPerformed") or 0

    quest:GiveHeroMorality(-MORALITY_CHANGE_PER_DEED)

    local alreadyDone = quest:GetStateBool("WhichBadDeedsPerformed_" .. whichDeed) or false

    if badDeeds == 1 and goodDeeds == 0 then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_FIRST_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then return end
        end
        quest:AddLogbookTutorialEntry("TEXT_QST_LOG_BASICS_MAP")
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
        return
    end

    if not alreadyDone then
        quest:DisplayGameInfo("TEXT_QST_048_SCRMSG_DID_BAD_DEED")
        while not quest:MsgIsGameInfoClickedPast() do
            if not quest:NewScriptFrame(me) then return end
        end
        quest:SetStateBool("WhichBadDeedsPerformed_" .. whichDeed, true)
    end
end

local function DoSpeak(quest, me, hero, speechKey)
    if not speechKey or speechKey == "" then return end
    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    if quest:GetHealth(me) > 0.0 then
        me:Speak(hero, speechKey, 0, false, true, false)
        while me:IsPerformingScriptTask() do
            if not quest:NewScriptFrame(me) then break end
        end
    end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
end

function Init(quest, me)
    quest:Log("NOVI_Victim: Init() started.")
    quest:EntitySetAsDamageable(me, false)
    quest:EntitySetAsKillable(me, false)
    quest:EntitySetAsToAddToComboMultiplierWhenHit(me, false)
    quest:SetThingHasInformation(me, false, false, false)
    quest:SetIsPushableByHero(me, false)
    quest:EntitySetAsUseMovementInActions(me, false)
end

function Main(quest, me)
    quest:Log("NOVI_Victim: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    me:AcquireControl()
    me:ClearCommands()

    local homePos = me:GetHomePos()
    if homePos and quest:GetDistanceBetweenThingAndPos(me, homePos) > 1.0 then
        me:MoveToPosition(homePos, 0.0, 1)
        while me:IsPerformingTask() do
            if not quest:NewScriptFrame(me) then
                me:ReleaseControl()
                return
            end
        end
    end

    quest:EntitySetAsScared(me, true)

    local hero = quest:GetHero()
    local bully = quest:GetThingWithScriptName("NOVI_Bully")
    while not bully do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
        bully = quest:GetThingWithScriptName("NOVI_Bully")
    end

    local displayedGameInfo = false

    -- Phase 1: Bully is harassing victim (while not BullySubdued)
    while not quest:GetStateBool("BullySubdued") do
        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end

        -- Bully intimidates victim
        if quest:GetStateBool("VictimShake") then
            quest:SetStateBool("VictimShake", false)
            quest:EntitySetFacingAngleTowardsThing(me, bully, false)
        end

        -- Hero talks to victim before subduing bully
        if me:IsTalkedToByHero() then
            quest:EntitySetAsScared(me, false)
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end
            if quest:GetStateBool("HeroAttackedVictim") then
                DoSpeak(quest, me, hero, "TEXT_QST_048_VICTIM_PLEA_AFTER_ATTACK")
            else
                DoSpeak(quest, me, hero, "TEXT_QST_048_VICTIM_PLEA")
            end
            quest:EntitySetAsScared(me, true)
            quest:EntitySetFacingAngleTowardsThing(me, bully, false)

            if not displayedGameInfo then
                quest:DisplayGameInfo("TEXT_QST_048_INSTRUCTION_HITTING_FRIENDS_PC")
                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) then
                        me:ReleaseControl()
                        return
                    end
                end
                displayedGameInfo = true
            end
        end

        -- Hero hits victim
        local wasHit = me:MsgIsHitByHero() or me:MsgIsHitByAnySpecialAbilityFromHero()
        if wasHit and not me:MsgIsHitByHealLifeFromHero() then
            if hero then
                quest:EntitySetThingAsAllyOfThing(me, hero)
                quest:EntitySetThingAsAllyOfThing(hero, me)
            end
            AddBadDeed(quest, me, BD_VIOLENCE)
            quest:SetStateBool("HeroAttackedVictim", true)

            if quest:GetStateBool("GivenHeroTeddy") then
                if bully and quest:GetHealth(bully) > 0.0 then
                    local hitConv = quest:AddNewConversation(me, 0, 0)
                    quest:AddPersonToConversation(hitConv, bully)
                    quest:AddLineToConversation(hitConv, "TEXT_QST_048_VICTIM_EVIL_BROS", false, me, bully)
                    quest:AddLineToConversation(hitConv, "TEXT_QST_048_BULLY_HERO_ATTACKS_VICTIM", false, bully, me)
                else
                    DoSpeak(quest, me, hero, "TEXT_QST_048_VICTIM_EVIL_BROS")
                end
            else
                quest:SetStateBool("GivenHeroTeddy", true)
                me:ReleaseControl()
                quest:StartCutscene({ HERO = hero, BRAT = me })
                quest:RunCutscene("CS_OAKVALEINTRO_BRATHIT")
                quest:EndCutscene()
                me:AcquireControl()
                quest:FixMovieSequenceCamera(false)
                quest:ClearThingHasInformation(me)
                quest:EntitySetFacingAngleTowardsThing(me, bully, false)
            end
        end

        -- Hero handed teddy bear to bully
        if quest:GetStateBool("VictimComplainsAboutLosingTeddy") then
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end
            if quest:GetHealth(me) > 0.0 then
                me:Speak(hero, "TEXT_QST_048_VICTIM_EVIL_BROS_10", 0, false, true, false)
            end
            quest:SetStateBool("VictimComplainsAboutLosingTeddy", false)
        end
    end

    -- Phase 2: Bully is subdued, waiting for bully to run off
    me:ReleaseControl()
    quest:EntitySetAsScared(me, false)
    quest:SetStateBool("VictimReleasedControl", true)

    while not quest:GetStateBool("BullyRanOff") do
        if not quest:NewScriptFrame(me) then return end
    end

    quest:SetIsPushableByHero(me, true)
    quest:EntitySetAsUseMovementInActions(me, true)
    quest:ClearThingHasInformation(me)

    -- Phase 3: Post-rescue talk loop
    while true do
        if not quest:NewScriptFrame(me) then return end

        if me:IsTalkedToByHero() then
            if hero then
                quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            end
            me:AcquireControl()
            if quest:GetStateBool("HeroAttackedVictim") then
                DoSpeak(quest, me, hero, "TEXT_QST_048_VICTIM_THANKS_AFTER_HIT")
            else
                DoSpeak(quest, me, hero, "TEXT_QST_048_VICTIM_THANKS")
            end
            me:ReleaseControl()
        end
    end
end


