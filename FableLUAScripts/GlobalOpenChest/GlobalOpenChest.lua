-- GlobalOpenChest.lua
-- Global quest script for Global_OpenChest
-- Port of NScript::CGlobal_OpenChestScript

Quest = nil

local QUEST_NAME = "Global_OpenChest"
local CUTSCENE_BEHAVIOUR_DEFAULT    = 0
local CUTSCENE_BEHAVIOUR_NOT_PAUSED = 2
local SCRIPT_AI_PRIORITY_CONTROL    = 4

local function isHeroConscious()
    local hero = Quest:GetHero()
    return hero and not hero:IsNull() and hero:IsAlive() and not hero:IsUnconscious()
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    if not Quest:NewScriptFrame() or not isHeroConscious() then
        return
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:SetQuestAsPersistent(activeQuest, false)

    if not Quest:IsHeroControlledByPlayer() then
        Quest:DeactivateQuestLater(activeQuest, 0)
        return
    end

    local target = Quest:GetMostRecentValidUsedTarget()
    if not target or target:IsNull() or not target:IsAlive() then
        Quest:DeactivateQuestLater(activeQuest, 0)
        return
    end

    local keyInfo = Quest:GetNumberOfKeysNeededToUnlockChest(target)
    if keyInfo and (keyInfo.count or 0) > 0 then
        local keyName = keyInfo.keyName or ""
        if (Quest:GetNumberOfItemsOfTypeInInventory(keyName) or 0) < keyInfo.count then
            Quest:PlayCriteriaSoundOnThing(target, "CHEST_OPEN_FAIL")
            Quest:DisplayLockedChestMessage(target)
            Quest:DeactivateQuestLater(activeQuest, 0)
            return
        end
    end

    local hero = Quest:GetHero()
    if not hero or hero:IsNull() then
        return
    end
    while not hero:AcquireControl(SCRIPT_AI_PRIORITY_CONTROL) do
        if not Quest:NewScriptFrame() or not isHeroConscious() then
            return
        end
        hero = Quest:GetHero()
        if not hero or hero:IsNull() then
            return
        end
    end

    local function cleanupCutsceneState()
        Quest:PauseAllEntities(false)
        Quest:EntitySetCutsceneBehaviour(target, CUTSCENE_BEHAVIOUR_DEFAULT)
        Quest:SetCutsceneMode(false, true)
        Quest:CameraDefault()
        Quest:SetToKeepHeroAbilitiesDuringCutscenes(false)
        Quest:SetToDisplayTutorialsDuringCutscenes(false)
        Quest:EndMovieSequence()
        hero:ReleaseControl()
    end

    local wieldingMelee  = Quest:IsEntityWieldingMeleeWeapon(hero)
    local wieldingRanged = Quest:IsEntityWieldingRangedWeapon(hero)

    Quest:SetToKeepHeroAbilitiesDuringCutscenes(true)
    Quest:SetToDisplayTutorialsDuringCutscenes(true)
    hero:ClearAllActionsIncludingLoopingAnimations()

    Quest:StartMovieSequence()
    Quest:SetCutsceneMode(true, false)
    Quest:EntitySetCutsceneBehaviour(target, CUTSCENE_BEHAVIOUR_NOT_PAUSED)
    Quest:PauseAllEntities(true)

    local defNames = Quest:GetItemDefNamesFromContainer(target)
    local containsItems = (defNames ~= nil and #defNames > 0)

    local cancelled = true
    if Quest:OpenChest(target, true) then
        cancelled = Quest:MsgOnChestOpeningCancelled()
        while not Quest:IsChestOpen(target) and not cancelled do
            if not Quest:NewScriptFrame() or not isHeroConscious() then
                cleanupCutsceneState()
                return
            end
            cancelled = Quest:MsgOnChestOpeningCancelled()
            if not cancelled then
                local curHero = Quest:GetHero()
                if curHero and not curHero:IsNull()
                    and (curHero:MsgIsHitBy("") or curHero:MsgIsHitByAnySpecialAbilityFrom("")) then
                    cancelled = true
                end
            end
        end
    end

    Quest:PauseAllEntities(false)
    Quest:EntitySetCutsceneBehaviour(target, CUTSCENE_BEHAVIOUR_DEFAULT)
    Quest:SetCutsceneMode(false, true)
    Quest:CameraDefault()

    if containsItems and not cancelled then
        while not Quest:MsgOnHeroRewardedWithItemsFrom() do
            if not Quest:NewScriptFrame() or not isHeroConscious() then
                Quest:SetToKeepHeroAbilitiesDuringCutscenes(false)
                Quest:SetToDisplayTutorialsDuringCutscenes(false)
                Quest:EndMovieSequence()
                hero:ReleaseControl()
                return
            end
        end
    end

    Quest:SetToKeepHeroAbilitiesDuringCutscenes(false)
    Quest:SetToDisplayTutorialsDuringCutscenes(false)

    local finalHero = Quest:GetHero()
    if finalHero and not finalHero:IsNull() then
        if wieldingMelee then
            Quest:EntityUnsheatheMeleeWeapon(finalHero, false)
        elseif wieldingRanged then
            Quest:EntityUnsheatheRangedWeapon(finalHero, false)
        end
    end

    Quest:EndMovieSequence()
    hero:ReleaseControl()
    Quest:DeactivateQuestLater(activeQuest, 0)
end
