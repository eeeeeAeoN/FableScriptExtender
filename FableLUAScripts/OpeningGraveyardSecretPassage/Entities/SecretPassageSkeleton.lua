-- SecretPassageSkeleton.lua
-- Entity script for SecretPassageSkeleton (Nostro) in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSecretPassageSkeleton

local SCRIPT_AI_PRIORITY_HIGHEST = 5
local EXPERIENCE_GRANT_LARGE     = 100

local SKELETON_OBJECTS = {
    "OBJECT_CEREMONIAL_SKELETON_SWORD",
    "OBJECT_CEREMONIAL_SKELETON_SHIELD",
    "OBJECT_CEREMONIAL_SKELETON_ARMOUR",
    "OBJECT_CEREMONIAL_SKELETON_HELMET",
}

local REMIND_CUTSCENES = {
    "CS_OPENGRAVE_SKELETON_REMIND_SWORD",
    "CS_OPENGRAVE_SKELETON_REMIND_SHIELD",
    "CS_OPENGRAVE_SKELETON_REMIND_ARMOUR",
    "CS_OPENGRAVE_SKELETON_REMIND_HELMET",
}

local returned     = { false, false, false, false }
local collectedAll = false

function Init(quest, me)
    returned     = { false, false, false, false }
    collectedAll = false
end

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end

    quest:SetThingAsUsable(me, true)
    local enteredCrypt = false
    local activeQuest  = S.GetQuestName(quest)

    if not collectedAll then
        if not enteredCrypt then
            local marker = quest:GetThingWithScriptName("CryptCutsceneMarker")
            while true do
                local hero = quest:GetHero()
                if hero and not hero:IsNull() and marker and not marker:IsNull() and marker:IsAlive()
                   and quest:IsDistanceBetweenThingsUnder(hero, marker, 2.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
            enteredCrypt = true

            local hero = quest:GetHero()
            if hero and not hero:IsNull() then
                while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                    if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                end
            end
            quest:StartMovieSequence("")
            quest:PauseAllNonScriptedEntities(true)
            quest:FixMovieSequenceCamera(true)
            quest:PlayCutscene("CS_OPENGRAVE_CRYPT_ENTER", { HERO = hero }, nil, nil, true)
            quest:FixMovieSequenceCamera(false)
            quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_03", "", "Graveyard")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if hero and not hero:IsNull() then hero:ReleaseControl() end
        end

        while not collectedAll do
            S.skeleton_visited = true
            while not me:MsgIsUsedByHero() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end

            local hero = quest:GetHero()
            for i = 1, 4 do
                local itemDef = S.HeroObjects[i]
                if hero and not hero:IsNull() and quest:IsObjectInThingsPossession(itemDef, hero) then
                    returned[i] = true
                    local newItem = quest:CreateObjectOnEntity(SKELETON_OBJECTS[i], me, "")
                    if newItem and not newItem:IsNull() then
                        quest:SetThingPersistent(newItem, true)
                        quest:EntitySetAlpha(newItem, 0.0, true)
                        quest:CreateThread("OGSP_FadeObjectUp", { args = { newItem } })
                    end
                    quest:TakeObjectFromHero(itemDef)
                end
            end

            collectedAll = true
            for i = 1, 4 do
                S.SkeletonStuff[i] = not returned[i]
                if not returned[i] then
                    collectedAll = false
                end
            end

            if collectedAll then
                quest:GiveHeroExperience(EXPERIENCE_GRANT_LARGE)
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                S.DoorChange = true

                local demon = quest:GetThingWithScriptName("GraveyardDemon")
                if demon and not demon:IsNull() and demon:IsAlive() then
                    while not demon:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end
                if hero and not hero:IsNull() then
                    while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then break end
                    end
                end

                quest:FixMovieSequenceCamera(true)
                quest:PlayCutscene("CS_OPENGRAVE_SKELETON_COMPLETE", { HERO = hero, DOOR = demon }, nil, nil, true)
                quest:FixMovieSequenceCamera(false)

                local gate = quest:GetThingWithScriptName("DemonDoorGate")
                if gate and not gate:IsNull() and gate:IsAlive() then
                    quest:SetThingAsUsable(gate, true)
                    quest:OpenDoor(gate)
                    quest:SetThingPersistent(gate, true)
                end

                if hero and not hero:IsNull() then hero:ReleaseControl() end
                if demon and not demon:IsNull() and demon:IsAlive() then demon:ReleaseControl() end

                S.finished_quest = true
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_04", "GraveyardCircle", "Graveyard")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                break
            else
                if hero and not hero:IsNull() then
                    while not hero:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
                    end
                end
                quest:StartMovieSequence("")
                quest:PauseAllNonScriptedEntities(true)
                quest:FixMovieSequenceCamera(true)

                for i = 1, 4 do
                    local hasItem = hero and not hero:IsNull() and quest:IsObjectInThingsPossession(S.HeroObjects[i], hero)
                    if not hasItem and not returned[i] then
                        quest:PlayCutscene(REMIND_CUTSCENES[i], { HERO = hero }, nil, nil, true)
                        break
                    end
                end

                quest:FixMovieSequenceCamera(false)
                quest:SetQuestCardObjective(activeQuest, "TEXT_QUEST_GRAVEYARD_SECRET_PASSAGE_OBJECTIVE_03", "", "Graveyard")
                quest:PauseAllNonScriptedEntities(false)
                quest:EndMovieSequence()
                if hero and not hero:IsNull() then hero:ReleaseControl() end
            end

            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
