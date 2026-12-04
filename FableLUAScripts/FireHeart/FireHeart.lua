-- FireHeart.lua
-- Main quest script for Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript

local MUSIC_SET_HAUNTED_HOUSE          = 17
local HERO_ABILITY_HEAL_LIFE_SPELL     = 14
local SCRIPT_AI_PRIORITY_HIGHEST       = 5

local FH_TIME_LIMIT = { [0] = 44, [1] = 40, [2] = 36, [3] = 32, [4] = 28 }
local FH_WARN_TIME                      = 8
local FH_HEALTH_ZAPPED                  = -50.0
local FH_MORALITY_KILLED                = -0.03
local FH_MORALITY_FREED                 = 0.03
local FH_FREE_ALL_MORALITY              = 0.15
local FH_FREE_ALL_RENOWN                = 10
local FH_KILL_ALL_MORALITY              = -0.15
local FH_KILL_ALL_RENOWN                = 10
local FH_PAD_RADIUS                     = 0.8
local FH_NUMBER_OF_PADS                 = 16
local FH_NUMBER_OF_PROPHETS             = 5
local FH_NUMBER_OF_VILLAGERS            = 5
local FH_PAD_SUN_FX                     = "TILE_FRAME_ORANGE"
local FH_PAD_MOON_FX                    = "TILE_FRAME_BLUE"

local EMH_NO_HISTORY                    = 0
local EMH_ALL_PROPHETS_FREED            = 1
local EMH_SOME_PROPHETS_FREED           = 2
local EMH_ALL_PROPHETS_KILLED           = 3

-- 21 patterns indexed by 5 * GoodRounds + EvilRounds (each 0-based 0..15, 1 = Sun, 0 = Moon)
local FH_PATTERNS = {
    [0]  = { [0]=0,0,0,0,0,0,1,1,0,1,1,1,0,1,1,1 },
    [1]  = { [0]=1,1,1,1,1,0,0,0,1,1,1,0,1,0,0,0 },
    [2]  = { [0]=0,1,1,0,1,0,0,1,1,0,0,1,1,1,1,1 },
    [3]  = { [0]=0,1,1,1,0,1,1,1,0,1,1,1,1,0,0,1 },
    [4]  = { [0]=1,1,1,1,1,0,1,0,1,0,1,0,1,1,1,1 },
    [5]  = { [0]=0,0,0,0,0,1,1,1,0,0,0,1,1,1,1,1 },
    [6]  = { [0]=0,1,1,0,1,1,0,1,1,0,1,1,0,1,1,0 },
    [7]  = { [0]=1,0,0,1,0,1,0,0,0,0,1,1,1,0,0,1 },
    [8]  = { [0]=1,0,0,1,0,1,0,1,0,1,1,0,1,0,0,1 },
    [9]  = { [0]=1,0,0,1,0,1,0,0,0,0,1,1,1,0,0,1 },
    [10] = { [0]=1,0,0,1,0,1,1,0,0,1,1,0,0,0,0,0 },
    [11] = { [0]=1,0,1,1,0,0,1,0,1,0,1,1,1,1,0,1 },
    [12] = { [0]=0,1,1,0,0,0,1,0,1,0,1,1,0,0,1,0 },
    [13] = { [0]=0,1,1,0,0,0,1,0,1,0,1,1,0,0,1,0 },
    [14] = { [0]=0,1,1,0,0,0,1,0,1,0,1,1,0,0,1,0 },
    [15] = { [0]=1,0,0,0,1,0,0,0,1,0,0,0,0,1,1,0 },
    [16] = { [0]=1,0,1,0,0,1,1,1,1,1,1,0,0,1,0,1 },
    [17] = { [0]=0,1,1,0,0,0,1,0,1,0,1,1,0,0,1,0 },
    [18] = { [0]=0,1,1,0,0,0,1,0,1,0,1,1,0,0,1,0 },
    [19] = { [0]=0,1,1,0,0,0,1,0,1,0,1,1,0,0,1,0 },
    [20] = { [0]=0,0,0,0,0,1,0,1,0,1,0,1,0,0,0,0 },
}

FireHeartState = FireHeartState or {}

function FireHeartState.Reset(quest)
    local S = FireHeartState
    S.QuestStartScreenShown      = false
    S.MissionSucceeded           = false
    S.MissionFailed              = false
    S.ResetBlocks                = false
    S.RoundEnded                 = false
    S.RoundBeginning             = false
    S.PreventRoundEnd            = false
    S.HasHeroHitVillagersGroupOne = false
    S.HasHeroHitVillagersGroupTwo = false
    S.InfoDisplayed              = false
    S.HasDemonDoorBeenEnabled    = false
    S.HasScytheCutscenePlayed    = false
    S.KilledAllPrisoners         = true
    S.FreedAllPrisoners          = true

    S.FreedProphets              = 0
    S.KilledProphets             = 0
    local startSuns = 8
    if quest then
        startSuns = (quest:GetHeroMorality() >= 0.5) and 8 or 8
    end
    S.StartNumberOfSuns          = startSuns
    S.NumberOfRounds             = 5
    S.NumberOfPatterns           = 1
    S.NumberOfProphets           = FH_NUMBER_OF_PROPHETS
    S.NumberOfPads               = FH_NUMBER_OF_PADS
    S.NumberOfSuns               = 0
    S.NumberOfVillagers          = FH_NUMBER_OF_VILLAGERS
    S.PuzzleRound                = 0
    S.NumBlocksReset             = 0
    S.EvilRounds                 = 0
    S.GoodRounds                 = 0
    S.Guest                      = 0
    S.ProphetsScripted           = 0
    S.MissionHistory             = EMH_NO_HISTORY

    S.PadRadius                  = FH_PAD_RADIUS
    S.MoralityChangeOnKilled     = FH_MORALITY_KILLED
    S.MoralityChangeOnFreed      = FH_MORALITY_FREED
    S.PadSunFX                   = FH_PAD_SUN_FX
    S.PadMoonFX                  = FH_PAD_MOON_FX
    S.ProphetComment             = ""

    S.StartingPattern            = {}
    for i = 0, FH_NUMBER_OF_PADS - 1 do
        S.StartingPattern[i] = false
    end

    S.ProphetsKilled             = {}
    S.ProphetsReleased           = {}
    S.ShouldProphetSpeak         = {}
    S.Prophets                   = {}
    for i = 0, FH_NUMBER_OF_PROPHETS - 1 do
        S.ProphetsKilled[i]     = false
        S.ProphetsReleased[i]   = false
        S.ShouldProphetSpeak[i] = false
        S.Prophets[i]           = nil
    end

    S.ShouldVillagerSpeak        = {}
    S.Villagers                  = {}
    for i = 0, FH_NUMBER_OF_VILLAGERS - 1 do
        S.ShouldVillagerSpeak[i] = false
        S.Villagers[i]           = nil
    end

    S.CommentGivenThisRound      = {}
    for i = 0, 4 do
        S.CommentGivenThisRound[i] = false
    end

    S.Followers                  = {}
    S.Effect                     = nil
    S.VillagerEscapeMarker       = nil
    S.BriarRose                  = nil
    S.Scythe                     = nil
    S.GuildMaster                = nil

    S.EMH_NO_HISTORY             = EMH_NO_HISTORY
    S.EMH_ALL_PROPHETS_FREED     = EMH_ALL_PROPHETS_FREED
    S.EMH_SOME_PROPHETS_FREED    = EMH_SOME_PROPHETS_FREED
    S.EMH_ALL_PROPHETS_KILLED    = EMH_ALL_PROPHETS_KILLED
end

function FireHeartState.GetQuestName(quest)
    local q = quest:GetActiveQuestName()
    if q and q ~= "" then return q end
    return "Q_FireHeart"
end

function FireHeartState.HitByHero(me)
    if not me or me:IsNull() then return false end
    if me:MsgIsHitBy("SCRIPT_NAME_HERO") then return true end
    if me:MsgIsHitByAnySpecialAbilityFrom("SCRIPT_NAME_HERO")
       and not me:MsgIsHitBySpecialAbilityFrom(HERO_ABILITY_HEAL_LIFE_SPELL, "SCRIPT_NAME_HERO") then
        return true
    end
    return false
end

function FireHeartState.PlayCutscene(quest, cutsceneDef, args)
    local S = FireHeartState
    local actors = {}
    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        actors.HERO = hero
    end
    local guest = S.Prophets[S.Guest]
    if guest and not guest:IsNull() and guest:IsAlive() then
        actors.GUEST = guest
    end
    for i = 0, FH_NUMBER_OF_PROPHETS - 1 do
        local p = S.Prophets[i]
        if p and not p:IsNull() and p:IsAlive() then
            actors["PROPHET" .. (i + 1)] = p
        end
    end
    if S.BriarRose and not S.BriarRose:IsNull() and S.BriarRose:IsAlive() then
        actors.ROSE = S.BriarRose
    end
    if S.Scythe and not S.Scythe:IsNull() and S.Scythe:IsAlive() then
        actors.SCYTHE = S.Scythe
    end
    if S.GuildMaster and not S.GuildMaster:IsNull() and S.GuildMaster:IsAlive() then
        actors.GM = S.GuildMaster
    end

    if quest:StartCutscene(actors, { OPENCAGE = false }, true, args) then
        quest:RunCutscene(cutsceneDef, true, false, args)
        quest:EndCutscene()
    end
end

function FireHeartState.TriggerProphetComment(comment)
    local S = FireHeartState
    local idx = S.FreedProphets + S.KilledProphets
    S.ProphetComment = "TEXT_QST_B01_PROPHET" .. (idx + 1) .. "_" .. comment
    S.ShouldProphetSpeak[idx] = true
end

function FireHeartState.IncNumberOfSuns()
    local S = FireHeartState
    S.NumberOfSuns = S.NumberOfSuns + 1
    local rem = S.NumberOfPads - S.NumberOfSuns
    if rem == 2 and not S.CommentGivenThisRound[2] then
        FireHeartState.TriggerProphetComment("NEARLYFREE")
        S.CommentGivenThisRound[2] = true
    elseif (S.NumberOfSuns - S.StartNumberOfSuns) == 2 and rem > 2 and not S.CommentGivenThisRound[0] then
        FireHeartState.TriggerProphetComment("NEWSUNS")
        S.CommentGivenThisRound[0] = true
    end
end

function FireHeartState.DecNumberOfSuns()
    local S = FireHeartState
    S.NumberOfSuns = S.NumberOfSuns - 1
    if S.NumberOfSuns == 2 and not S.CommentGivenThisRound[3] then
        FireHeartState.TriggerProphetComment("NEARLYDEAD")
        S.CommentGivenThisRound[3] = true
    elseif (S.StartNumberOfSuns - S.NumberOfSuns) == 2 and S.NumberOfSuns > 2 and not S.CommentGivenThisRound[1] then
        FireHeartState.TriggerProphetComment("NEWMOONS")
        S.CommentGivenThisRound[1] = true
    end
end

function FireHeartState.UpdateHistory(prophetKilled)
    local S = FireHeartState
    if prophetKilled then
        if S.MissionHistory == EMH_NO_HISTORY or S.MissionHistory == EMH_ALL_PROPHETS_KILLED then
            S.MissionHistory = EMH_ALL_PROPHETS_KILLED
        else
            S.MissionHistory = EMH_SOME_PROPHETS_FREED
        end
    else
        if S.MissionHistory < EMH_SOME_PROPHETS_FREED then
            S.MissionHistory = EMH_ALL_PROPHETS_FREED
        else
            S.MissionHistory = EMH_SOME_PROPHETS_FREED
        end
    end
end

local function SetupPuzzleBlocks(quest)
    local S = FireHeartState
    local patternIdx = 5 * S.GoodRounds + S.EvilRounds
    local pattern = FH_PATTERNS[patternIdx] or FH_PATTERNS[0]
    for i = 0, FH_NUMBER_OF_PADS - 1 do
        S.StartingPattern[i] = (pattern[i] == 1)
    end
    S.NumBlocksReset = 0
    S.ResetBlocks = true
    while S.NumBlocksReset < S.NumberOfPads do
        if not quest:NewScriptFrame() then
            S.ResetBlocks = false
            return
        end
    end
    S.ResetBlocks = false
end

local function DisableFollowers(quest)
    local S = FireHeartState
    local hero = quest:GetHero()
    if not hero or hero:IsNull() then return end
    S.Followers = quest:GetFollowingEntityList(hero) or {}
    for _, f in ipairs(S.Followers) do
        if f and not f:IsNull() and f:IsAlive() then
            while not f:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not f:IsAlive() or not quest:NewScriptFrame() then break end
            end
            quest:EntitySetAlpha(f, 0.0, true)
            quest:EntitySetAsDisplayingEmoteIcon(f, false)
        end
    end
end

local function RestoreFollowers(quest)
    local S = FireHeartState
    for _, f in ipairs(S.Followers) do
        if f and not f:IsNull() and f:IsAlive() then
            f:ReleaseControl()
            quest:EntitySetAlpha(f, 1.0, true)
            quest:EntitySetAsDisplayingEmoteIcon(f, true)
        end
    end
    S.Followers = {}
end

function Init(quest)
    FireHeartState.Reset(quest)
    local activeQuest = FireHeartState.GetQuestName(quest)
    quest:AddQuestRegion(activeQuest, "DemonDoor_LookoutPoint")
end

function OnPersist(quest, context)
    local S = FireHeartState
    S.HasHeroHitVillagersGroupOne = quest:PersistTransferBool(context, "HasHeroHitVillagersGroupOne", S.HasHeroHitVillagersGroupOne)
    S.HasHeroHitVillagersGroupTwo = quest:PersistTransferBool(context, "HasHeroHitVillagersGroupTwo", S.HasHeroHitVillagersGroupTwo)
    S.HasDemonDoorBeenEnabled     = quest:PersistTransferBool(context, "HasDemonDoorBeenEnabled",     S.HasDemonDoorBeenEnabled)
    S.HasScytheCutscenePlayed     = quest:PersistTransferBool(context, "HasScytheCutscenePlayed",     S.HasScytheCutscenePlayed)
end

function FireHeart_StartRound(quest)
    local S = FireHeartState
    S.RoundBeginning = true
    quest:HeroPlayFireheartMinigame()
    S.RoundEnded = false
    SetupPuzzleBlocks(quest)
    S.RoundBeginning = false

    local cam = quest:GetThingWithScriptName("CAM_FH_OVERHEAD")
    if cam and not cam:IsNull() then
        quest:CameraUseCameraPoint(cam, {}, {}, -1.0, 1, 1)
    end

    quest:FadeScreenIn()
    quest:Play2DSound("SND_MM_MINIGAME_START")

    if not S.InfoDisplayed then
        if quest:IsTutorialSystemEnabled() then
            quest:SetHUDEnabled(false)
            quest:DisplayGameInfo("TEXT_QST_B01_MINIGAME_INFO_10")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then return end
            end
            quest:DisplayGameInfo("TEXT_QST_B01_MINIGAME_INFO_20")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then return end
            end
            quest:DisplayGameInfo("TEXT_QST_B01_MINIGAME_INFO_30")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then return end
            end
            quest:SetHUDEnabled(true)
        end
        S.InfoDisplayed = true
    end

    for i = 0, 4 do
        S.CommentGivenThisRound[i] = false
    end

    local countDown = quest:RegisterTimer()
    local limit = FH_TIME_LIMIT[S.PuzzleRound] or 28
    quest:SetTimer(countDown, limit)
    quest:DisplayQuestInfo(true)
    local countDownID = quest:AddQuestInfoTimer(countDown, "HUD_CLOCK_ICON", 1.5)

    local heartBeat = quest:RegisterTimer()
    quest:SetTimer(heartBeat, 3)

    while quest:GetTimer(countDown) >= 0 and not S.RoundEnded do
        if not quest:NewScriptFrame() then
            quest:RemoveQuestInfoElement(countDownID)
            quest:DeregisterTimer(countDown)
            quest:DeregisterTimer(heartBeat)
            return
        end

        local curCount = quest:GetTimer(countDown)
        quest:UpdateQuestInfoTimer(countDownID, curCount)

        if quest:GetTimer(heartBeat) <= 0 then
            if curCount > 20 then
                quest:Play2DSound("SND_MM_FIREHEART_BEAT_SLOW")
                quest:SetTimer(heartBeat, 3)
            elseif curCount > 10 then
                quest:Play2DSound("SND_MM_FIREHEART_BEAT_MEDIUM")
                quest:SetTimer(heartBeat, 2)
            else
                quest:Play2DSound("SND_MM_FIREHEART_BEAT_FAST")
                quest:SetTimer(heartBeat, 1)
            end
        end

        if curCount <= FH_WARN_TIME and not S.CommentGivenThisRound[4] then
            FireHeartState.TriggerProphetComment("TIMEWARNING")
            S.CommentGivenThisRound[4] = true
        elseif curCount == 0 and not S.RoundEnded and not S.PreventRoundEnd then
            S.RoundEnded = true
            quest:HeroQuitFireheartMinigame()
            FireHeartState.PlayCutscene(quest, "CS_FIREHEART_HEROZAPPED")
            quest:ChangeHeroHealthBy(FH_HEALTH_ZAPPED, true, false)
            quest:CreateThread("FireHeart_StartRound")
        end
    end

    quest:RemoveQuestInfoElement(countDownID)
    quest:DeregisterTimer(countDown)
    quest:DeregisterTimer(heartBeat)
end

function FireHeart_CheckCompletion(quest)
    local S = FireHeartState
    if (S.FreedProphets + S.KilledProphets) == S.NumberOfProphets then
        FireHeartState.PlayCutscene(quest, "CS_FIREHEART_OUTRO")
        S.MissionSucceeded = true
    else
        quest:CreateThread("FireHeart_StartRound")
    end
end

function FireHeart_CheckGameEnding(quest)
    while not quest:HasHeroForceQuitFireheartMinigame() do
        if not quest:NewScriptFrame() then return end
    end
    quest:RespawnHero(true)
end

function FireHeart_RunThemeOverriding(quest)
    while not quest:IsLevelLoaded("DemonDoor_LookoutPoint") do
        if not quest:NewScriptFrame() then return end
        while not quest:IsLevelLoaded("LookoutPoint") do
            if quest:IsLevelLoaded("DemonDoor_LookoutPoint") then return end
            if not quest:NewScriptFrame() then return end
        end

        quest:OverrideMusic(MUSIC_SET_HAUNTED_HOUSE, false, false)
        quest:TransitionToTheme("ENVIRONMENT_HAUNTED", 0.5)

        while quest:IsLevelLoaded("LookoutPoint") do
            if not quest:NewScriptFrame() then return end
        end

        quest:StopOverrideMusic(false)
        quest:ResetToDefaultTheme(0.5)
    end
end

function FireHeart_RunVillagerComments(quest)
    local S = FireHeartState
    local commentTimer = quest:RegisterTimer()
    quest:SetTimer(commentTimer, 25)

    while not S.MissionSucceeded do
        while quest:GetTimer(commentTimer) > 0 do
            if S.MissionSucceeded or not quest:NewScriptFrame() then
                quest:DeregisterTimer(commentTimer)
                return
            end
        end

        local candidates = {}
        while #candidates == 0 do
            if S.MissionSucceeded or not quest:NewScriptFrame() then
                quest:DeregisterTimer(commentTimer)
                return
            end
            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                for i = 0, FH_NUMBER_OF_VILLAGERS - 1 do
                    local v = S.Villagers[i]
                    if v and not v:IsNull() and v:IsAlive()
                       and quest:IsDistanceBetweenThingsUnder(hero, v, 5.0) then
                        table.insert(candidates, i)
                    end
                end
            end
        end

        local chosen = candidates[math.random(1, #candidates)]
        S.ShouldVillagerSpeak[chosen] = true
        quest:SetTimer(commentTimer, 25)
    end

    quest:DeregisterTimer(commentTimer)
end

function Main(quest)
    local S = FireHeartState
    S.Reset(quest)
    local activeQuest = S.GetQuestName(quest)

    quest:AddEntityBinding("DF_Fireheart",              "FireHeart/Entities/DF_Fireheart")
    quest:AddEntityBinding("PuzzleBlockMoon",           "FireHeart/Entities/PuzzleBlockMoon")
    quest:AddEntityBinding("PuzzleBlockSun",            "FireHeart/Entities/PuzzleBlockSun")
    quest:AddEntityBinding("ProphetCage",               "FireHeart/Entities/ProphetCage")
    quest:AddEntityBinding("FH_Prisoner",               "FireHeart/Entities/FH_Prisoner")
    quest:AddEntityBinding("FH_BriarRose",              "FireHeart/Entities/FH_BriarRose")
    quest:AddEntityBinding("FH_GuildMaster",            "FireHeart/Entities/FH_GuildMaster")
    quest:AddEntityBinding("FH_Scythe",                 "FireHeart/Entities/FH_Scythe")
    quest:AddEntityBinding("FH_Villager",               "FireHeart/Entities/FH_Villager")
    quest:AddEntityBinding("FH_MemorialCutsceneMarker", "FireHeart/Entities/FH_MemorialCutsceneMarker")
    quest:FinalizeEntityBindings()

    quest:SetBoastingEnabled(false)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_FIRE_HEART_OBJECTIVE_01", "LookoutPoint", "HeroGuildComplexInside")

    while not quest:IsLevelLoaded("LookoutPoint") do
        if not quest:NewScriptFrame() then return end
    end

    local exitDoor = quest:GetThingWithScriptName("FireHeartExit")
    if exitDoor and not exitDoor:IsNull() then
        quest:SetThingPersistent(exitDoor, true)
        quest:SetRegionExitAsActive(exitDoor, true)
    end

    quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)
    quest:CreateThread("FireHeart_RunThemeOverriding")
    S.VillagerEscapeMarker = quest:GetThingWithScriptName("FH_VillagerEscapeMarker")
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_FIRE_HEART_OBJECTIVE_02", "LookoutPoint", "HeroGuildComplexInside")

    quest:CreateThread("FireHeart_RunVillagerComments")
    quest:CreateThread("FireHeart_CheckGameEnding")

    local scythe = quest:GetThingWithScriptName("FH_SCYTHE")
    if not scythe or scythe:IsNull() or not scythe:IsAlive() then
        quest:FadeScreenIn()
    end

    while not quest:IsLevelLoaded("DemonDoor_LookoutPoint") do
        if not quest:NewScriptFrame() then return end
    end

    S.BriarRose = nil
    S.Scythe = nil
    S.GuildMaster = nil

    quest:FadeScreenOutUntilNextCallToFadeScreenIn(0.5, 0.0)
    SetupPuzzleBlocks(quest)
    DisableFollowers(quest)
    quest:MiniMapSetAsEnabled(false)

    while S.ProphetsScripted < FH_NUMBER_OF_PROPHETS do
        if not quest:NewScriptFrame() then return end
    end

    FireHeartState.PlayCutscene(quest, "CS_FIREHEART_INTRO")

    if not S.QuestStartScreenShown then
        quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_FIRE_HEART_OBJECTIVE_03", "", "HeroGuildComplexInside")
        quest:KickOffQuestStartScreen(activeQuest, true, false)
    end

    quest:ConfiscateAllHeroWeapons()
    quest:SetHeroWillAsUsable(false)
    quest:SetTeleportingAsActive(false)

    FireHeart_StartRound(quest)

    while not S.MissionSucceeded and not S.MissionFailed do
        if not quest:NewScriptFrame() then return end
    end

    if S.MissionSucceeded then
        quest:GiveHeroObject("OBJECT_LPDD_FIREHEART_01", -1, false)
        quest:ReturnAllConfiscatedItemsToHero()
        quest:SetHeroWillAsUsable(true)
        quest:SetTeleportingAsActive(true)
        RestoreFollowers(quest)
        quest:SetBoastingEnabled(false)
    end

    quest:AddQuestRegion(activeQuest, "LookoutPoint")
    local hero = quest:GetHero()
    local questExit = quest:GetThingWithScriptName("FH_QuestExit")
    if hero and not hero:IsNull() and questExit and not questExit:IsNull() then
        quest:EntityTeleportToPosition(hero, questExit:GetPos(), 0.0, false, false)
    end

    while not quest:IsLevelLoaded("LookoutPoint") do
        if not quest:NewScriptFrame() then return end
    end

    local gm = quest:GetThingWithScriptName("FH_GuildMaster")
    if gm and not gm:IsNull() and gm:IsAlive() then
        quest:RemoveThing(gm, false, true)
    end

    quest:FadeScreenIn()

    local demonDoor = quest:GetThingWithScriptName("DD_Fireheart")
    if demonDoor and not demonDoor:IsNull() then
        quest:SetThingAsUsable(demonDoor, false)
        quest:CloseDoor(demonDoor)
    end

    local result = quest:GetMasterGameState("JackBossBattleResult") or 0
    if result == 1 then
        FireHeartState.PlayCutscene(quest, "CS_EXIT_DEMONDOOR_HAVESWORD")
    else
        FireHeartState.PlayCutscene(quest, "CS_EXIT_DEMONDOOR_NOSWORD")
    end

    if S.KilledAllPrisoners then
        quest:GiveHeroMorality(FH_KILL_ALL_MORALITY)
        quest:GiveHeroRenownPoints(FH_KILL_ALL_RENOWN)
    elseif S.FreedAllPrisoners then
        quest:GiveHeroMorality(FH_FREE_ALL_MORALITY)
        quest:GiveHeroRenownPoints(FH_FREE_ALL_RENOWN)
    end

    quest:SetBoastingEnabled(true)
    if demonDoor and not demonDoor:IsNull() then
        quest:MiniMapRemoveMarker(demonDoor)
    end
    quest:MiniMapSetAsEnabled(true)

    quest:SetQuestAsCompleted(activeQuest, true, false, false)
    quest:DeactivateQuestLater(activeQuest, 0)
end
