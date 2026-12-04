-- WhiteBalverineKnotholeGlade quest script (ported from NScript::CQ_WhiteBalverineKnotholeGladeScript)

local SCRIPT_AI_PRIORITY_HIGHEST     = 5
local EXPERIENCE_GRANT_SMALL         = 10
local WBK_RENOWN_SECOND_DEFENCE      = 15
local TUTORIAL_CATEGORY_AUGMENTATION = 0x28

local REGIONS = {
    "KnotholeGlade",
    "Witchwood4",
    "DemonDoor_KnotholeGlade",
}

WhiteBalverineKnotholeGladeState = WhiteBalverineKnotholeGladeState or {
    MissionFailed         = false,
    MissionSucceeded      = false,
    WifeCutsceneStart     = false,
    WifeCutsceneStop      = false,
    GreenWife             = false,
    BalverineState        = 0,
    QuestStartScreenShown = false,
}

function WhiteBalverineKnotholeGladeState.GetQuestName(quest)
    local name = quest:GetActiveQuestName()
    if not name or name == "" then
        return "Q_WhiteBalverineKnotholeGlade"
    end
    return name
end

local function WaitForHeroControl(quest)
    while not quest:IsHeroControlledByPlayer() do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function Acquire(quest, thing, priority)
    if not thing or thing:IsNull() then return false end
    while not thing:AcquireControl(priority) do
        if not quest:NewScriptFrame() then return false end
    end
    return true
end

local function PlayChiefCutscene(quest, chief, cutsceneDef, onBeforeEnd)
    local hero     = quest:GetHero()
    local hasChief = Acquire(quest, chief, SCRIPT_AI_PRIORITY_HIGHEST)
    local hasHero  = Acquire(quest, hero,  SCRIPT_AI_PRIORITY_HIGHEST)

    local actors = {}
    if hero  and not hero:IsNull()  then actors.HERO  = hero  end
    if chief and not chief:IsNull() then actors.CHIEF = chief end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)
    quest:FixMovieSequenceCamera(true)

    quest:PlayCutscene(cutsceneDef, actors, {}, {}, true)

    quest:FixMovieSequenceCamera(false)
    if onBeforeEnd then onBeforeEnd() end

    if hasChief and chief and not chief:IsNull() then chief:ReleaseControl() end
    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    if hasHero  and hero  and not hero:IsNull()  then hero:ReleaseControl()  end
end

function Init(quest)
    local S           = WhiteBalverineKnotholeGladeState
    local activeQuest = S.GetQuestName(quest)

    for _, reg in ipairs(REGIONS) do
        quest:AddQuestRegion(activeQuest, reg)
    end

    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NAKED",    1, 800, 1800, false, "", 0)
    quest:AddBoast("TEXT_QST_BOAST_DESCRIPTION_NODAMAGE", 3, 500, 2500, false, "", 0)

    S.MissionFailed         = false
    S.MissionSucceeded      = false
    S.WifeCutsceneStart     = false
    S.WifeCutsceneStop      = false
    S.GreenWife             = false
    S.BalverineState        = 0
    S.QuestStartScreenShown = false
end

function OnPersist(quest, context)
    local S = WhiteBalverineKnotholeGladeState
    S.QuestStartScreenShown = quest:PersistTransferBool(context, "QuestStartScreenShown", S.QuestStartScreenShown)
end

function WatchForTermination(quest)
    local S = WhiteBalverineKnotholeGladeState
    while not S.MissionFailed and not S.MissionSucceeded do
        if not quest:NewScriptFrame() then return end
    end

    local activeQuest = S.GetQuestName(quest)
    if S.MissionFailed then
        quest:SetQuestAsFailed(activeQuest, false, "", true)
    end

    quest:ActivateQuest("Q_WhiteBalverineWW")
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_06", "Witchwood4", "KnotholeGlade")

    local village = quest:GetThingWithScriptName("VILLAGE_KNOTHOLEGLADE")
    if village and not village:IsNull() then
        quest:SetVillageLimbo(village, false)
    end

    while not quest:GetMasterGameState("WhiteBalverineFinished") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetQuestAsCompleted(activeQuest, true, false, false)
    quest:Pause(1.0)
    quest:FadeScreenIn()
    quest:DeactivateQuestLater(activeQuest, 0)
end

function Main(quest)
    local S = WhiteBalverineKnotholeGladeState

    while not quest:IsLevelLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end

    if S.BalverineState == 0 then
        quest:ActivateQuest("V_KnotholeGladeGates")
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_01", "KnotholeGlade", "KnotholeGlade")

    quest:AddEntityBinding("WB_Villager",       "WhiteBalverineKnotholeGlade/Entities/WB_Villager")
    quest:AddEntityBinding("WB_WhiteBalverine", "WhiteBalverineKnotholeGlade/Entities/WB_WhiteBalverine")
    quest:AddEntityBinding("WB_ScaredVillager", "WhiteBalverineKnotholeGlade/Entities/WB_ScaredVillager")
    quest:AddEntityBinding("WB_Guard1",         "WhiteBalverineKnotholeGlade/Entities/WB_Guard1")
    quest:AddEntityBinding("WB_Guard2",         "WhiteBalverineKnotholeGlade/Entities/WB_Guard2")
    quest:AddEntityBinding("KG_Chief",          "WhiteBalverineKnotholeGlade/Entities/KG_Chief")
    quest:FinalizeEntityBindings()

    while not quest:IsLevelLoaded("KnotholeGlade") do
        if not quest:NewScriptFrame() then return end
    end

    local chief   = quest:GetThingWithScriptName("KG_Chief")
    local village = quest:GetThingWithScriptName("VILLAGE_KNOTHOLEGLADE")
    if village and not village:IsNull() then
        quest:SetVillageLimbo(village, true)
    end

    if not S.QuestStartScreenShown then
        S.QuestStartScreenShown = true
        quest:KickOffQuestStartScreen(activeQuest, true, false)
    end

    quest:CreateThread("WatchForTermination")

    -- State 0/1: Wait for Knothole Glade Gates
    if S.BalverineState <= 1 then
        S.BalverineState = 1
        while quest:IsQuestActive("V_KnotholeGladeGates") do
            if not quest:NewScriptFrame() then return end
        end
        S.BalverineState = 2
    end

    -- State 2: 1st Balverine Attack
    if S.BalverineState == 2 then
        local wb = quest:GetThingWithScriptName("WB_WhiteBalverine")
        if not wb or wb:IsNull() or not wb:IsAlive() then
            local marker = quest:GetThingWithScriptName("WB_WhiteBalverineSpawnMarker")
            if marker and not marker:IsNull() then
                quest:CreateCreature("CREATURE_FULLMOON_BALVERINE", marker:GetPos(), "WB_WhiteBalverine")
            end
        end
        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_02", "KnotholeGlade", "KnotholeGlade")

        while S.BalverineState ~= 3 do
            if not quest:NewScriptFrame() then return end
        end
        quest:StopOverrideMusic(false)
    end

    -- State 3: Chief Cutscene 1 & Ambush Trigger
    if S.BalverineState == 3 then
        if not quest:NewScriptFrame() then return end
        if not WaitForHeroControl(quest) then return end

        chief = quest:GetThingWithScriptName("KG_Chief")
        PlayChiefCutscene(quest, chief, "CS_WBK_CHIEF1", function()
            S.GreenWife = true
        end)

        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_03", "KnotholeGlade", "KnotholeGlade")

        local ambush = quest:GetThingWithScriptName("WhiteBalverineAmbushMarker")
        while true do
            local hero = quest:GetHero()
            if ambush and not ambush:IsNull() and hero and not hero:IsNull()
               and quest:IsDistanceBetweenThingsUnder(ambush, hero, 10.0) then
                break
            end
            if not quest:NewScriptFrame() then return end
        end

        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_04", "KnotholeGlade", "KnotholeGlade")
        S.BalverineState = 4
    end

    -- State 4: 2nd Balverine Attack (with Z+9.0 drop offset)
    if S.BalverineState == 4 then
        local wb = quest:GetThingWithScriptName("WB_WhiteBalverine")
        if not wb or wb:IsNull() or not wb:IsAlive() then
            local ep2 = quest:GetThingWithScriptName("WB_EscapePoint2")
            if ep2 and not ep2:IsNull() then
                local p = ep2:GetPos()
                quest:CreateCreature("CREATURE_FULLMOON_BALVERINE", { x = p.x, y = p.y, z = p.z + 9.0 }, "WB_WhiteBalverine")
            end
        end

        while S.BalverineState ~= 5 do
            if not quest:NewScriptFrame() then return end
        end
        quest:StopOverrideMusic(false)
    end

    -- State 5: Chief Cutscene 2, Rewards & Augmentation Tutorial
    if S.BalverineState == 5 then
        if not quest:NewScriptFrame() then return end
        if not WaitForHeroControl(quest) then return end

        S.WifeCutsceneStart = true
        chief = quest:GetThingWithScriptName("KG_Chief")
        PlayChiefCutscene(quest, chief, "CS_WBK_CHIEF2", function()
            S.WifeCutsceneStop = true
        end)

        for _ = 1, 3 do
            if not quest:NewScriptFrame() then return end
        end

        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_WHITE_BALVERINE_KNOTHOLE_GLADE_OBJECTIVE_05", "KnotholeGlade", "KnotholeGlade")
        quest:GiveHeroExperience(EXPERIENCE_GRANT_SMALL)
        quest:GiveHeroRenownPoints(WBK_RENOWN_SECOND_DEFENCE)

        for _ = 1, 3 do
            if not quest:NewScriptFrame() then return end
        end
        quest:Pause(2.0)

        if quest:DisplayTutorial(TUTORIAL_CATEGORY_AUGMENTATION) then
            while not quest:MsgIsTutorialClickedPast() do
                if not quest:NewScriptFrame() then return end
            end
        end

        S.BalverineState = 6
    end

    -- State 6: 3rd Balverine Attack with Guards
    if S.BalverineState == 6 then
        local wb = quest:GetThingWithScriptName("WB_WhiteBalverine")
        if not wb or wb:IsNull() or not wb:IsAlive() then
            local esc2 = quest:GetThingWithScriptName("WB_BalvEscape2")
            if esc2 and not esc2:IsNull() then
                quest:CreateCreature("CREATURE_FULLMOON_BALVERINE", esc2:GetPos(), "WB_WhiteBalverine")
            end
        end

        local g1Pos = quest:GetThingWithScriptName("WB_Guard1Pos")
        if g1Pos and not g1Pos:IsNull() then
            quest:CreateCreature("CREATURE_KN_GUARD", g1Pos:GetPos(), "WB_Guard1")
        end
        local g2Pos = quest:GetThingWithScriptName("WB_Guard2Pos")
        if g2Pos and not g2Pos:IsNull() then
            quest:CreateCreature("CREATURE_KN_GUARD", g2Pos:GetPos(), "WB_Guard2")
        end

        while S.BalverineState ~= 7 do
            if not quest:NewScriptFrame() then return end
        end
        quest:StopOverrideMusic(false)
    end

    -- State 7: Chief Cutscene 3 & Hand-off
    if S.BalverineState == 7 then
        if not WaitForHeroControl(quest) then return end

        chief = quest:GetThingWithScriptName("KG_Chief")
        PlayChiefCutscene(quest, chief, "CS_WBK_CHIEF3")

        S.MissionSucceeded = true
    end
end
