-- AssassinMarker entity script (ported from NScript::CQ_BanditCampBossBattleScript::CAssassinMarker)

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(priority) do
        if not thing:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function SpeakWait(quest, speaker, hero, key)
    if speaker and not speaker:IsNull() and quest:GetHealth(speaker) > 0.0 and hero and not hero:IsNull() then
        speaker:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while speaker:IsPerformingScriptTask() do
            if not speaker:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

function Main(quest, me)
    local S = BanditCampBossBattleState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end

    local ass1 = quest:GetThingWithScriptName("Assassin1")
    local ass2 = quest:GetThingWithScriptName("Assassin2")
    local ass3 = quest:GetThingWithScriptName("Assassin3")
    for _, a in ipairs({ ass1, ass2, ass3 }) do
        if a and not a:IsNull() then
            quest:EntitySetAsKillable(a, false, true)
        end
    end

    local angerLevel          = 0
    local convoId             = -1

    local anyAssassinAlive = (ass1 and not ass1:IsNull() and ass1:IsAlive())
        or (ass2 and not ass2:IsNull() and ass2:IsAlive())
        or (ass3 and not ass3:IsNull() and ass3:IsAlive())

    while not S.AssassinCutsceneTriggered and not S.AssassinsGoneMental and anyAssassinAlive do
        local hero = quest:GetHero()

        if S.AssassinsUnderAttack then
            -- Yield 1 frame so Assassin1/2/3 exit their loop and release control before we acquire them
            if not me:IsAlive() or not quest:NewScriptFrame() then return end

            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            local has1 = Acquire(quest, ass1, SCRIPT_AI_PRIORITY_HIGHEST)
            local has2 = Acquire(quest, ass2, SCRIPT_AI_PRIORITY_HIGHEST)
            local has3 = Acquire(quest, ass3, SCRIPT_AI_PRIORITY_HIGHEST)

            if SpeakWait(quest, ass1, hero, "TEXT_QST_009_ASSASSIN1_ATTACKED") then
                if SpeakWait(quest, ass2, hero, "TEXT_QST_009_ASSASSIN2_ATTACKED") then
                    SpeakWait(quest, ass3, hero, "TEXT_QST_009_ASSASSIN3_ATTACKED")
                end
            end

            if hero and not hero:IsNull() then
                for _, a in ipairs({ ass1, ass2, ass3 }) do
                    if a and not a:IsNull() and a:IsAlive() then
                        quest:GiveThingBestEnemyTarget(a, hero)
                    end
                end
            end

            S.AssassinsGoneMental = true
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if has3 and ass3 and not ass3:IsNull() then ass3:ReleaseControl() end
            if has2 and ass2 and not ass2:IsNull() then ass2:ReleaseControl() end
            if has1 and ass1 and not ass1:IsNull() then ass1:ReleaseControl() end
            break

        elseif hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(hero, me, 4.0)
               and (convoId < 0 or not quest:IsConversationActive(convoId))
               and not S.TalkedToAssassin then
            if angerLevel == 0 and ass1 and ass2 and not ass1:IsNull() and not ass2:IsNull() then
                convoId = quest:AddNewConversation(ass1, false, false)
                quest:AddPersonToConversation(convoId, ass2)
                quest:AddLineToConversation(convoId, "TEXT_QST_009_ASSASSIN1_LISTENED_ONE", ass1, ass2, false)
            elseif angerLevel == 1 and ass1 and ass2 and not ass1:IsNull() and not ass2:IsNull() then
                convoId = quest:AddNewConversation(ass2, false, false)
                quest:AddPersonToConversation(convoId, ass1)
                quest:AddLineToConversation(convoId, "TEXT_QST_009_ASSASSIN2_LISTENED_ONE", ass2, ass1, false)
            elseif angerLevel == 2 and ass1 and ass2 and not ass1:IsNull() and not ass2:IsNull() then
                convoId = quest:AddNewConversation(ass1, false, false)
                quest:AddPersonToConversation(convoId, ass2)
                quest:AddLineToConversation(convoId, "TEXT_QST_009_ASSASSIN1_LISTENED_TWO", ass1, ass2, false)
            elseif angerLevel == 3 and ass1 and ass2 and not ass1:IsNull() and not ass2:IsNull() then
                convoId = quest:AddNewConversation(ass2, false, false)
                quest:AddPersonToConversation(convoId, ass1)
                quest:AddLineToConversation(convoId, "TEXT_QST_009_ASSASSIN2_LISTENED_TWO", ass2, ass1, false)
            elseif angerLevel == 4 and ass1 and not ass1:IsNull() then
                convoId = quest:AddNewConversation(ass1, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_009_ASSASSIN1_LISTENED_THREE", ass1, hero, false)
            elseif angerLevel == 5 and ass1 and not ass1:IsNull() then
                convoId = quest:AddNewConversation(ass1, false, false)
                quest:AddPersonToConversation(convoId, hero)
                quest:AddLineToConversation(convoId, "TEXT_QST_009_ASSASSIN1_LISTENED_FOUR", ass1, hero, false)
            end
            angerLevel = angerLevel + 1
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    for _, a in ipairs({ ass1, ass2, ass3 }) do
        if a and not a:IsNull() then
            quest:EntitySetAsKillable(a, true, true)
        end
    end

    if S.AssassinCutsceneTriggered then
        local hero    = quest:GetHero()
        local hasHero = Acquire(quest, hero, SCRIPT_AI_PRIORITY_HIGHEST)
        local has1    = Acquire(quest, ass1, SCRIPT_AI_PRIORITY_HIGHEST)
        local has2    = Acquire(quest, ass2, SCRIPT_AI_PRIORITY_HIGHEST)
        local has3    = Acquire(quest, ass3, SCRIPT_AI_PRIORITY_HIGHEST)

        for _, a in ipairs({ ass1, ass2, ass3 }) do
            if a and not a:IsNull() then
                quest:EntitySetInFaction(a, "FACTION_TWINBLADE_CAMP_BANDITS")
            end
        end

        local actors = {}
        if hero and not hero:IsNull() then actors.HERO = hero end
        if ass1 and not ass1:IsNull() then actors.ASS1 = ass1 end
        if ass2 and not ass2:IsNull() then actors.ASS2 = ass2 end
        if ass3 and not ass3:IsNull() then actors.ASS3 = ass3 end

        quest:StartMovieSequence()
        quest:PauseAllNonScriptedEntities(true)
        quest:FixMovieSequenceCamera(true)
        quest:PlayCutscene("CS_BANDITCAMP_ASSATTACK", actors, {}, {}, true)
        quest:FixMovieSequenceCamera(false)

        S.Gate3Open = true
        local g3 = quest:GetThingWithScriptName("Gate3Guard")
        if g3 and not g3:IsNull() then
            quest:RemoveThing(g3, false, true)
        end

        quest:PauseAllNonScriptedEntities(false)
        quest:EndMovieSequence()
        if has3 and ass3 and not ass3:IsNull() then ass3:ReleaseControl() end
        if has2 and ass2 and not ass2:IsNull() then ass2:ReleaseControl() end
        if has1 and ass1 and not ass1:IsNull() then ass1:ReleaseControl() end
        if hasHero and hero and not hero:IsNull() then hero:ReleaseControl() end
    end

    while me:IsAlive() do
        if not quest:NewScriptFrame() then return end
    end
end
