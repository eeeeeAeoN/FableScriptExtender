-- CampHostage entity script (ported from NScript::CQ_BanditCampBossBattleScript::CCampHostage)

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGHEST = 5
local OPINION_REACTION_TYPE_FLEE = 34

function Init(quest, me)
    quest:EntitySetInFaction(me, "FACTION_NEUTRALS")
    quest:EntitySetOpinionReactionEnabled(me, OPINION_REACTION_TYPE_FLEE, false)
    quest:SetThingHasInformation(me, false, false, false)
end

local function SpeakWait(quest, me, key)
    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
        while me:IsPerformingScriptTask() do
            if not me:IsAlive() or not quest:NewScriptFrame() then return false end
        end
    end
    return true
end

local function Acquire(quest, me)
    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return false end
    end
    return true
end

function Main(quest, me)
    local S = BanditCampBossBattleState
    if not quest:NewScriptFrame() then return end
    if not me:IsAlive() then return end
    if not Acquire(quest, me) then return end

    local helpTimer = quest:RegisterTimer()
    quest:SetTimer(helpTimer, 0)
    local helpLevel = 0

    local SHOUT_KEYS = {
        [0] = "TEXT_QST_009_HOSTAGE_SHOUT_FIRST",
        [1] = "TEXT_QST_009_HOSTAGE_SHOUT_SECOND",
        [2] = "TEXT_QST_009_HOSTAGE_SHOUT_THIRD",
        [3] = "TEXT_QST_009_HOSTAGE_SHOUT_FOURTH",
    }

    while not S.HostagesRescued and not S.HostageKilled and me:IsAlive() do
        local hero = quest:GetHero()

        if quest:GetTimer(helpTimer) <= 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 8.0) then
            quest:EntitySetFacingAngleTowardsThing(me, hero, false)
            me:PlayAnimation("CS_SHOUT_FOR_HELP", false, false, false)

            local tag = SHOUT_KEYS[helpLevel]
            if helpLevel < 3 then
                helpLevel = helpLevel + 1
            else
                helpLevel = 2
            end

            local cid = quest:AddNewConversation(me, false, false)
            quest:AddPersonToConversation(cid, hero)
            quest:AddLineToConversation(cid, tag, me, hero, false)
            quest:SetTimer(helpTimer, 10)
        end

        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, "TEXT_QST_009_HOSTAGE_HELP")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            if not ok then break end
        end

        if S.PlayGuardTooCloseCutscene then
            quest:StartMovieSequence()
            quest:PauseAllNonScriptedEntities(true)
            local ok = SpeakWait(quest, me, "TEXT_QST_009_HOSTAGE_CLOSE")
            quest:PauseAllNonScriptedEntities(false)
            quest:EndMovieSequence()
            S.PlayGuardTooCloseCutscene = false
            if not ok then break end
        end

        if not quest:NewScriptFrame() then break end
    end

    me:ReleaseControl()
    quest:DeregisterTimer(helpTimer)
end
