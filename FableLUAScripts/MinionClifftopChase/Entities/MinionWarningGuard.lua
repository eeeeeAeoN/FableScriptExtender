-- MinionWarningGuard.lua
-- Entity script for MinionWarningGuard in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CMinionWarningGuard

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local HealthBarID = 0

function Init(quest, me)
    HealthBarID = 0
    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
end

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    while not quest:IsRegionLoaded("BowerstoneJail") do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            me:ReleaseControl()
            return
        end
    end

    if not S.IsIntroCSFinished then
        me:ReleaseControl()
        local hero = quest:GetHero()
        if hero and not hero:IsNull() then
            quest:RunCutsceneWithSetup("CS_MINIONCHASE_INTRO", { HERO = hero, GUARD = me }, nil, false, true, true)
        end
        S.IsIntroCSFinished = true
    else
        me:ReleaseControl()
    end

    local activeQuest = S.GetQuestName(quest)
    quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_MINION_CLIFFTOP_CHASE_OBJECTIVE_02", "DesertedFarm", "BowerstoneSlums")

    if not S.QuestStartScreened then
        quest:KickOffQuestStartScreen(activeQuest, true, false)
        S.QuestStartScreened = true
    end

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        quest:EntityFollowThing(me, hero, 1.0, true)
        quest:SetEntityAsRegionFollowing(me, hero, true)
    end

    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end

    quest:DisplayQuestInfo(true)
    HealthBarID = quest:AddQuestInfoBarHealth(me, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_GUARD", 1.0)

    quest:CreateThread("MCC_GuardChatter", { args = { me } })

    while not S.MissionFailed and not S.MissionSucceeded do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if me:IsAlive() then
        quest:RemoveThing(me, false, true)
    end
end
