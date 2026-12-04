-- TheRealGuildmaster.lua
-- Entity script for TheRealGuildmaster (Guildmaster at graduation)
-- Functional parity port of NScript::CQ_GuildTrainingDepartureScript::CTheRealGuildmaster (Q_GuildTrainingDeparture.c)

local function IsWoodsDepartureActive(quest)
    return quest:IsQuestActive("Q_GuildTrainingWoodsDeparture")
end

function Init(quest, me)
    quest:Log("TheRealGuildmaster: Init() started.")

    -- Reset non-persistent entity state (Rule 6)
    quest:SetStateBool("HeroSpokenToMe", false)
    quest:SetStateBool("TeleportToWoods", false)

    quest:Log("TheRealGuildmaster: Init() completed.")
end

function Main(quest, me)
    quest:Log("TheRealGuildmaster: Main() started.")

    if not quest:NewScriptFrame(me) then
        return
    end

    -- Get hero once outside loops (Rule 3: avoid memory leak)
    local hero = quest:GetHero()

    -- Initial visual and behavioral configuration (lines 260-295)
    quest:FadeScreenOut(0.5, 0.0)
    quest:SetThingHasInformation(me, false, false, false)
    quest:EntitySetAsKillable(me, false, true)
    quest:SetIsPushableByHero(me, false)
    quest:SetHeroGuideToShowQuestCardsWhenSpokenTo(false)

    -- Teleport Guildmaster to the departure stand marker
    local standMarker = quest:GetThingWithScriptName("M_DepartureTeacherStand")
    if standMarker then
        quest:EntityTeleportToThing(me, standMarker, false)
    end

    -- Acquire script control of the Guildmaster
    while not me:AcquireControl(5) do
        if not quest:NewScriptFrame(me) then
            return
        end
    end

    -- If the Woods Departure test quest is not yet active, play graduation cutscene
    if not IsWoodsDepartureActive(quest) then
        -- Release control handle before launching cutscene so PlayCutscene acquires GM and HERO cleanly
        me:ReleaseControl()

        if hero then
            quest:PlayCutscene("CS_GUILD_DEPARTURE_GM_DONE", { GM = me, HERO = hero })
        end

        -- Re-acquire control following cutscene completion
        while not me:AcquireControl(5) do
            if not quest:NewScriptFrame(me) then
                return
            end
        end

        quest:SetQuestCardObjective("Q_GuildTraining", "TEXT_QUEST_GUILD_TRAINING_OBJECTIVE_09", "GuildWoods", "")
        quest:ActivateQuest("Q_GuildTrainingWoodsDeparture")
        quest:SetQuestAsPersistent("Q_GuildTrainingWoodsDeparture", false)
        quest:SetMasterGameState("HeroTakingGuildTest", true)
    end

    -- While Woods Departure quest is active, handle Hero interaction dialogue
    while IsWoodsDepartureActive(quest) do
        if me:IsTalkedToByHero() then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)

            if quest:GetHealth(me) > 0.0 and hero then
                me:Speak(hero, "TEXT_QST_028_GUILDMASTER_WOODS_DEPARTURE_MOAN", 0, false, true, false)
            end

            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
        end

        if not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    -- Test ended / quest finished: clear information icon and release control
    quest:ClearThingHasInformation(me)
    me:ReleaseControl()

    quest:Log("TheRealGuildmaster: Main() completed.")
end
