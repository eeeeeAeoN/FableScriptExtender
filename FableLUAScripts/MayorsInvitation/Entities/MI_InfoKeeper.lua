-- MI_InfoKeeper entity script (ported from NScript::CV_MayorsInvitationScript::CMI_InfoKeeper)

local GROUP_SELECT_NONE          = 0
local SCRIPT_AI_PRIORITY_HIGH    = 3
local SCRIPT_AI_PRIORITY_HIGHEST = 5

local HaveSpoken  = false
local ChainNumber = 0

function Init(quest, me)
    HaveSpoken  = false
    ChainNumber = 0
end

function OnPersist(quest, me, context)
    HaveSpoken = quest:PersistTransferBool(context, "HaveSpoken", HaveSpoken)
end

local function CheckAlive(me)
    return me:IsAlive() and not me:MsgIsKilledBy("")
end

local function Acquire(quest, me, priority)
    while not me:AcquireControl(priority) do
        if not CheckAlive(me) or not quest:NewScriptFrame() then return false end
    end
    return true
end

local function SpeakExclusive(quest, me, key)
    me:ReleaseControl()
    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGHEST) then return false end

    quest:StartMovieSequence()
    quest:PauseAllNonScriptedEntities(true)

    local hero = quest:GetHero()
    if quest:GetHealth(me) > 0.0 and hero and not hero:IsNull() then
        me:Speak(hero, key, GROUP_SELECT_NONE, false, true, false)
    end

    quest:PauseAllNonScriptedEntities(false)
    quest:EndMovieSequence()
    return true
end

function Main(quest, me)
    local S = MayorsInvitationState

    if not quest:NewScriptFrame() then return end
    if not CheckAlive(me) then return end

    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end

    if S.HeroLearnedSecret then
        me:ReleaseControl()
        return
    end

    if HaveSpoken then
        me:ReleaseControl()
        quest:ClearThingHasInformation(me)
        while CheckAlive(me) do
            if not quest:NewScriptFrame() then return end
        end
        return
    end

    -- Before Stage 3: intro response
    while S.WhichQuest ~= 3 do
        if me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") then
            if not SpeakExclusive(quest, me, "TEXT_QST_044_GOSSIP_INTRO") then return end
            if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end
        end

        if not CheckAlive(me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    -- Stage 3: give secret gossip in sequence
    me:ReleaseControl()
    if not Acquire(quest, me, SCRIPT_AI_PRIORITY_HIGH) then return end
    ChainNumber = tonumber(me:GetDataString()) or 0
    quest:SetThingHasInformation(me, false, true, false)

    while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
        if not CheckAlive(me) or not quest:NewScriptFrame() then
            me:ReleaseControl()
            return
        end
    end

    if S.SecretsLearned == 0 then
        if not SpeakExclusive(quest, me, "TEXT_QST_044_GOSSIP1") then return end
        S.SecretsLearned = S.SecretsLearned + 1
        quest:ClearThingHasInformation(me)
    elseif S.SecretsLearned == 1 then
        if not SpeakExclusive(quest, me, "TEXT_QST_044_GOSSIP2") then return end
        S.SecretsLearned = S.SecretsLearned + 1
        quest:ClearThingHasInformation(me)
    elseif S.SecretsLearned == 2 then
        if not SpeakExclusive(quest, me, "TEXT_QST_044_GOSSIP3") then return end
        S.SecretsLearned = S.SecretsLearned + 1
        quest:ClearThingHasInformation(me)
    elseif S.SecretsLearned == 3 then
        if not SpeakExclusive(quest, me, "TEXT_QST_044_GOSSIP4") then return end
        S.HeroLearnedSecret = true
        quest:SetQuestCardObjective(S.GetQuestName(quest), "TEXT_QUEST_MAYORS_INVITATION_OBJECTIVE_04", "OakvaleMemorialGarden", "")
        S.SecretsLearned = S.SecretsLearned + 1
        quest:ClearThingHasInformation(me)
    end

    quest:ClearThingHasInformation(me)
    HaveSpoken = true
    me:ReleaseControl()

    while CheckAlive(me) do
        if not quest:NewScriptFrame() then return end
    end
end
