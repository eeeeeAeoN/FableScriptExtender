-- Ransommer.lua
-- Entity script for Ransommer (kidnapper leader inside Witchwood Cavern) in Q_RansomVictim
-- Ported from NScript::CQ_RansomVictimScript::CRansommer

local SCRIPT_AI_PRIORITY_HIGHEST    = 5
local GROUP_SELECT_NONE             = 0
local GROUP_SELECT_RANDOM_NO_REPEAT = 2

local deathHandled = false

function Init(quest, me)
    deathHandled = false
end

function OnTerminated(quest, me)
    if deathHandled then return end
    local S = RansomVictimState
    if me and not me:IsNull() and (me:MsgIsKilledBy("") or me:IsDead()) then
        deathHandled = true
        S.RescuedVictim = true
        S.RansommerDied = true
        S.KidnappersKilled = S.KidnappersKilled + 1
    end
end

local function SpeakWait(quest, me, hero, key, mode)
    me:Speak(hero, key, mode, false, true, false)
    while me:IsPerformingScriptTask() do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return false end
    end
    return true
end

local function AskYesNo(quest, questionKey)
    return quest:GiveHeroYesNoQuestion(
        questionKey,
        "TEXT_OBJECT_HERO_ANSWER_YES",
        "TEXT_OBJECT_HERO_ANSWER_NO",
        ""
    )
end

function Main(quest, me)
    local S = RansomVictimState
    if not me:IsAlive() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end
    S.seh_Ransommer = me

    if not S.RescuedVictim then
        quest:EntitySetInFaction(me, "FACTION_HERO")
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_OPTIONAL")
        quest:SetThingHasInformation(me, false, false, false)

        quest:StartMovieSequence("")
        quest:PauseAllNonScriptedEntities(true)

        local introCS, qKey, cost, paidArg, refusedArg
        if not S.RansomHelpersAttacked then
            introCS    = "CS_RANSOM_CAVE_INTERIOR_1A"
            qKey       = "TEXT_QST_B06_QUESTION_RANSOM_NORMAL"
            cost       = 7500
            paidArg    = "TEXT_CS_B06_RANSOM_PAID_NORMAL_10"
            refusedArg = "TEXT_CS_B06_RANSOM_REFUSED_NORMAL_10"
        else
            introCS    = "CS_RANSOM_CAVE_INTERIOR_1B"
            qKey       = "TEXT_QST_B06_QUESTION_RANSOM_HIGHER"
            cost       = 10000
            paidArg    = "TEXT_CS_B06_RANSOM_PAID_ATTACK_10"
            refusedArg = "TEXT_CS_B06_RANSOM_REFUSED_ATTACK_10"
        end

        S.PlayCutscene(quest, introCS, "NULL")
        local ans = AskYesNo(quest, qKey)
        if ans == 1 then
            if quest:GetHeroGold() >= cost then
                S.PlayCutscene(quest, "CS_RANSOM_CAVE_INTERIOR_2", paidArg)
                S.RescuedVictim = true
                quest:MiniMapRemoveMarker(me)
                quest:ClearThingHasInformation(me)
                quest:GiveHeroGold(-cost)
                quest:EntityGiveGold(me, cost)
            else
                SpeakWait(quest, me, quest:GetHero(), "TEXT_QST_B06_RANSOM_NOT_ENOUGH_GOLD", GROUP_SELECT_RANDOM_NO_REPEAT)
            end
        elseif ans == 0 then
            S.PlayCutscene(quest, "CS_RANSOM_CAVE_INTERIOR_2", refusedArg)
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
    end

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            if me:IsTalkedToByHero() then
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)

                if not S.RescuedVictim then
                    SpeakWait(quest, me, hero, "TEXT_QST_B06_RANSOM_ASK", GROUP_SELECT_RANDOM_NO_REPEAT)
                    local cost = S.RansomHelpersAttacked and 10000 or 7500
                    local qKey = S.RansomHelpersAttacked and "TEXT_QST_B06_QUESTION_RANSOM_HIGHER" or "TEXT_QST_B06_QUESTION_RANSOM_NORMAL"
                    local ans = AskYesNo(quest, qKey)
                    if ans == 1 then
                        if quest:GetHeroGold() >= cost then
                            S.RescuedVictim = true
                            SpeakWait(quest, me, hero, "TEXT_QST_B06_RANSOM_THANKS_10", GROUP_SELECT_NONE)
                            quest:MiniMapRemoveMarker(me)
                            quest:ClearThingHasInformation(me)
                            quest:GiveHeroGold(-cost)
                            quest:EntityGiveGold(me, cost)
                        else
                            SpeakWait(quest, me, hero, "TEXT_QST_B06_RANSOM_NOT_ENOUGH_GOLD", GROUP_SELECT_RANDOM_NO_REPEAT)
                        end
                    elseif ans == 0 then
                        SpeakWait(quest, me, hero, "TEXT_QST_B06_RANSOM_ASK_REMIND", GROUP_SELECT_RANDOM_NO_REPEAT)
                    end
                else
                    SpeakWait(quest, me, hero, "TEXT_QST_B06_RANSOM_DONE", GROUP_SELECT_RANDOM_NO_REPEAT)
                end

                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
            end

            if S.HitByHero(me) then
                quest:EntitySetInFaction(me, "FACTION_BANDITS")
                local cid = quest:AddNewConversation(me, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B06_RANSOM_ON_HIT_10", me, hero, false)
                me:ReleaseControl()
                while quest:NewScriptFrame(me) do
                    if me:IsDead() or not me:IsAlive() then
                        OnTerminated(quest, me)
                        return
                    end
                end
                OnTerminated(quest, me)
                return
            end
        end

        if me:IsDead() or not me:IsAlive() then
            me:ReleaseControl()
            OnTerminated(quest, me)
            return
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            OnTerminated(quest, me)
            return
        end
    end
end
