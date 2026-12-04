-- GhostGrannyNecklace.lua
-- Main quest script for V_GhostGrannyNecklace
-- Port of NScript::CV_GhostGrannyNecklaceScript

Quest = nil

local QUEST_NAME = "V_GhostGrannyNecklace"

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local GROUP_SELECT_NONE          = 0

-- Constants from main.def
local GGN_GHOST_SPAWN_NEARBY   = 5.0
local GGN_GHOST_SPAWN_DISTANCE = 5.0

local function distanceBetween(a, b)
    if not a or not b then return math.huge end
    local p1 = a:GetPos()
    local p2 = b:GetPos()
    if not p1 or not p2 or not p1.x or not p2.x then return math.huge end
    local dx = p1.x - p2.x
    local dy = p1.y - p2.y
    local dz = p1.z - p2.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")

    Quest:SetStateBool("WifeNeededForCutscene", false)
    Quest:SetStateBool("QuestCardGiven", false)
    Quest:SetStateBool("HeroKnowsAboutNecklace", false)
    Quest:SetStateBool("NecklaceReturned", false)
    Quest:SetStateBool("WarnedGettingCold", false)
    Quest:SetStateBool("GuidedToBanditLocation", false)
    Quest:SetStateBool("BanditKilled", false)
    Quest:SetStateBool("GhostToRest", false)
end

function OnPersist(questObject, context)
    Quest = questObject

    local keys = {
        "HeroKnowsAboutNecklace",
        "NecklaceReturned",
        "BanditKilled",
    }
    for _, key in ipairs(keys) do
        local val = Quest:GetStateBool(key) or false
        val = Quest:PersistTransferBool(context, key, val)
        Quest:SetStateBool(key, val)
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    Quest:AddEntityBinding("GhostGrannyNecklace",      "GhostGrannyNecklace/Entities/GhostGrannyNecklace")
    Quest:AddEntityBinding("GhostGrannyDaughterInLaw", "GhostGrannyNecklace/Entities/GhostGrannyDaughterInLaw")
    Quest:AddEntityBinding("GhostGrannySon",           "GhostGrannyNecklace/Entities/GhostGrannySon")
    Quest:FinalizeEntityBindings()

    Quest:CreateThread("CreateBandit")
    Quest:CreateThread("GhostGrannyHints")

    while not Quest:GetStateBool("NecklaceReturned") do
        if not Quest:NewScriptFrame() then return end
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:SetQuestAsCompleted(activeQuest, false, true, false)

    while Quest:IsRegionLoaded("OrchardFarm") do
        if not Quest:NewScriptFrame() then return end
    end

    activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:DeactivateQuestLater(activeQuest, 0)
end

function CreateBandit(questObject)
    Quest = questObject

    while not Quest:GetStateBool("HeroKnowsAboutNecklace") do
        if not Quest:NewScriptFrame() then return end
    end

    Quest:SetCreatureGeneratorsEnabled("GreatwoodLake", false)

    while true do
        local hero = Quest:GetHero()
        if hero and not hero:IsNull() and Quest:IsObjectInThingsPossession("OBJECT_GHOST_GRANNY_NECKLACE", hero) then
            break
        end

        if Quest:IsLevelLoaded("Greatwood_3") and not Quest:GetStateBool("BanditKilled") then
            local existing = Quest:GetThingWithScriptName("GhostGrannyBandit")
            if not existing or existing:IsNull() or not Quest:IsAlive(existing) then
                local spawn = Quest:GetThingWithScriptName("GhostGrannyBanditSpawn")
                if spawn and not spawn:IsNull() then
                    local bandit = Quest:CreateCreature("CREATURE_BANDIT_LIEUTENANT", spawn:GetPos(), "GhostGrannyBandit")
                    if bandit and not bandit:IsNull() then
                        local activeQuest = Quest:GetActiveQuestName()
                        if activeQuest == "" then activeQuest = QUEST_NAME end
                        Quest:EntityAttachToScript(bandit, activeQuest)
                        Quest:CreateThread("CheckBanditDead")
                    end
                end

                while Quest:IsLevelLoaded("Greatwood_3") do
                    if not Quest:NewScriptFrame() then return end
                end
            end
        end

        if not Quest:NewScriptFrame() then return end
    end

    Quest:SetCreatureGeneratorsEnabled("GreatwoodLake", true)
end

function CheckBanditDead(questObject)
    Quest = questObject

    local bandit = Quest:GetThingWithScriptName("GhostGrannyBandit")
    while bandit and not bandit:IsNull() and not bandit:MsgIsKilledBy("") do
        if not Quest:NewScriptFrame() then return end
        bandit = Quest:GetThingWithScriptName("GhostGrannyBandit")
    end

    Quest:SetStateBool("BanditKilled", true)

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GHOST_GRANNY_NECKLACE_OBJECTIVE_03", "OrchardFarm", "")
end

function GhostGrannyHints(questObject)
    Quest = questObject

    local hero = Quest:GetHero()
    if hero and not hero:IsNull() and Quest:IsObjectInThingsPossession("OBJECT_GHOST_GRANNY_NECKLACE", hero) then
        return
    end

    while not Quest:GetStateBool("HeroKnowsAboutNecklace") do
        if not Quest:NewScriptFrame() then return end
    end

    while not Quest:IsLevelLoaded("Greatwood_3") do
        if not Quest:NewScriptFrame() then return end
    end

    local gettingCold = Quest:GetThingWithScriptName("M_GhostGrannyGettingColder")
    local murderPoint = Quest:GetThingWithScriptName("M_GhostGrannyMurderPoint")
    if not gettingCold or gettingCold:IsNull() then
        return
    end

    local ghostGranny = Quest:CreateCreature("CREATURE_GHOST_VILLAGER_FEMALE", gettingCold:GetPos(), "")
    if not ghostGranny or ghostGranny:IsNull() then
        return
    end

    Quest:EntitySetAllStategroupsEnabled(ghostGranny, false)
    Quest:EntitySetTargetable(ghostGranny, false)

    while not ghostGranny:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not Quest:NewScriptFrame() then return end
    end

    while not Quest:GetStateBool("BanditKilled") do
        hero = Quest:GetHero()
        if hero and not hero:IsNull() then
            if distanceBetween(gettingCold, hero) < GGN_GHOST_SPAWN_DISTANCE and not Quest:GetStateBool("WarnedGettingCold") then
                Quest:CreateEffectAtPos("Ghost_Appear_01", gettingCold:GetPos(), 0.0, false, false)
                Quest:EntityTeleportToThing(ghostGranny, gettingCold, false)
                if (Quest:GetHealth(ghostGranny) or 0.0) > 0.0 then
                    ghostGranny:Speak(hero, "TEXT_QST_026_GHOST_GETTING_COLD", GROUP_SELECT_NONE, false, true, false)
                end
                Quest:SetStateBool("WarnedGettingCold", true)
            end

            if murderPoint and not murderPoint:IsNull()
                and distanceBetween(murderPoint, hero) < GGN_GHOST_SPAWN_DISTANCE
                and not Quest:GetStateBool("GuidedToBanditLocation") then
                local bandit = Quest:GetThingWithScriptName("GhostGrannyBandit")
                local actors = { HERO = hero, GRAN = ghostGranny }
                if bandit and not bandit:IsNull() then
                    actors.BANDIT = bandit
                end
                Quest:FixMovieSequenceCamera(true)
                Quest:PlayCutscene("CS_GHOSTGRANNY_MURDERED", actors)
                Quest:FixMovieSequenceCamera(false)
                Quest:SetStateBool("GuidedToBanditLocation", true)
            end

            if ghostGranny:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
                if (Quest:GetHealth(ghostGranny) or 0.0) > 0.0 then
                    ghostGranny:Speak(hero, "TEXT_QST_026_GHOST_GETTING_COLD", GROUP_SELECT_NONE, false, true, false)
                end
            end
        end

        if not Quest:NewScriptFrame() then
            ghostGranny:ReleaseControl()
            return
        end
    end

    ghostGranny:ReleaseControl()
    Quest:RemoveThing(ghostGranny, false, true)

    hero = Quest:GetHero()
    if not hero or hero:IsNull() then return end

    local finalGhost = Quest:CreateCreatureNearby("CREATURE_GHOST_VILLAGER_FEMALE", hero:GetPos(), GGN_GHOST_SPAWN_NEARBY, "")
    if finalGhost and not finalGhost:IsNull() then
        Quest:EntitySetAsDrawable(finalGhost, false)
        Quest:EntitySetAllStategroupsEnabled(finalGhost, false)
        Quest:EntitySetTargetable(finalGhost, false)

        while not finalGhost:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
            if not Quest:NewScriptFrame() then return end
        end

        Quest:FixMovieSequenceCamera(true)
        Quest:PlayCutscene("CS_GHOSTGRANNY_NECKLACE", { HERO = hero, GRAN = finalGhost })
        Quest:FixMovieSequenceCamera(false)

        Quest:GiveHeroObject("OBJECT_GHOST_GRANNY_NECKLACE", -1, false)
        finalGhost:ReleaseControl()
    end
end
