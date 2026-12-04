-- GuildTrainingPreMelee.lua
-- Main quest script for GuildTrainingPreMelee
-- Functional parity port of NScript::CQ_GuildTrainingPreMeleeScript (DECOMPILED-CODE/Q_GuildTrainingPreMelee.c)

local QUEST_NAME = "Q_GuildTrainingPreMelee"

function Init(quest)
    quest:Log("GuildTrainingPreMelee: Init() started.")

    -- Reset all quest-scoped variables (Rule 6: no OnPersist in original C++)
    quest:SetStateInt("PreMeleeMode", 0)
    quest:SetStateBool("WhisperCutsceneFinished", false)
    quest:SetStateBool("GuildmasterTeleport", false)
    quest:SetStateBool("HeroSleeps", false)
    quest:SetStateInt("DummyHits", 0)
    quest:SetStateBool("WhisperStopFollowing", false)
    quest:SetStateBool("ScorpionsDestroyedCutscenePlayed", false)
    quest:SetStateBool("GuildmasterSmashedDummy", false)

    quest:Log("GuildTrainingPreMelee: Init() completed.")
end

function Main(quest)
    quest:Log("GuildTrainingPreMelee: Main() started. Registering entity bindings...")

    -- Bind entities (lines 81-164)
    quest:AddEntityBinding("TheRealGuildmaster", "GuildTrainingPreMelee/Entities/TheRealGuildmaster")
    quest:AddEntityBinding("PreMeleeDummy", "GuildTrainingPreMelee/Entities/PreMeleeDummy")
    quest:AddEntityBinding("PreMeleeWhisper", "GuildTrainingPreMelee/Entities/PreMeleeWhisper")
    quest:FinalizeEntityBindings()

    -- Line 166: MasterScriptData->GuildWarningOccuring = 1
    quest:SetMasterGameState("GuildWarningOccuring", true)

    -- Retrieve actors outside of loops (Rule 3)
    local maze = quest:GetThingWithScriptName("PreMeleeMaze")
    local whisper = quest:GetThingWithScriptName("PreMeleeWhisper")
    local guildMaster = quest:GetThingWithScriptName("TheRealGuildmaster")
    local hero = quest:GetHero()

    -- Line 192: GiveHeroTitle("OBJECT_HERO_TITLE_CHICKEN_CHASER")
    quest:GiveHeroTitle("OBJECT_HERO_TITLE_CHICKEN_CHASER")

    quest:SetStateInt("PreMeleeMode", 0)

    -- Lines 346-360: Play cutscenes trio CS_GUILD_PREMELEE_INTRO, CS_GUILD_PREMELEE_BOOHOO, CS_GUILD_PREMELEE_WAKEUP
    local actors = {
        HERO = hero,
        MAZE = maze,
        WHISPER = whisper,
        MASTER = guildMaster
    }
    local cutsceneList = {
        "CS_GUILD_PREMELEE_INTRO",
        "CS_GUILD_PREMELEE_BOOHOO",
        "CS_GUILD_PREMELEE_WAKEUP"
    }
    quest:PlayCutscene(cutsceneList, actors)

    -- Lines 362-363: ChangeHeroHealthBy(1000.0, 1, 0) and ResetPlayerCreatureCombatMultiplier()
    quest:ChangeHeroHealthBy(1000.0, true, false)
    quest:ResetPlayerCreatureCombatMultiplier()

    -- Lines 380-382: Set states
    quest:SetStateBool("WhisperCutsceneFinished", true)
    quest:SetStateBool("GuildmasterTeleport", true)
    quest:SetMasterGameState("GuildWarningOccuring", false)

    -- Lines 377-413: Wait 5 seconds, then award expressions
    local exprTimer = quest:RegisterTimer()
    quest:SetTimer(exprTimer, 5)
    while quest:GetTimer(exprTimer) > 0 do
        if not quest:NewScriptFrame() then
            quest:DeregisterTimer(exprTimer)
            return
        end
    end
    quest:DeregisterTimer(exprTimer)

    quest:GiveHeroExpression("EXPRESSION_FART", -1, true)
    quest:GiveHeroExpression("EXPRESSION_BELCH", -1, true)
    quest:GiveHeroExpression("EXPRESSION_GIGGLE", -1, true)

    -- Lines 420-447: Wait until HeroSleeps is set by Guildmaster
    while not quest:GetStateBool("HeroSleeps") do
        if not quest:NewScriptFrame() then
            return
        end
    end

    -- Lines 425-432: DeactivateQuestLater("Q_GuildTrainingPreMelee", 0)
    quest:DeactivateQuestLater("Q_GuildTrainingPreMelee", 0)

    quest:Log("GuildTrainingPreMelee: Main() completed.")
end
