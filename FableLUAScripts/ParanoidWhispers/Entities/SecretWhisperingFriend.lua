-- SecretWhisperingFriend entity script (ported from NScript::CV_ParanoidWhispersScript::CSecretWhisperingFriend)

local StartPos = nil
local HandledDeath = false

function Init(quest, me)
    quest:SetThingPersistent(me, true)
    StartPos = me:GetPos()
    HandledDeath = false
end

function OnPredicateFail(quest, me)
    if HandledDeath then return end
    if me:MsgIsKilledBy("") then
        HandledDeath = true
        quest:SetStateInt("ParanoidState", 5)
    end
end

function Main(quest, me)
    local _man = quest:GetThingWithScriptName("SecretWhisperingMan")
    if not StartPos then
        StartPos = me:GetPos()
    end

    if not quest:NewScriptFrame() then return end

    while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
        if not quest:NewScriptFrame() then return end
    end

    if quest:IsQuestActive("Q_HeroSoulsMother") then
        quest:RemoveThing(me, false, false)
    end

    while me:IsAlive() do
        if quest:GetStateInt("ParanoidState") == 5 then
            quest:GiveThingBestEnemyTarget(me, quest:GetHero())
            me:ReleaseControl()

            while quest:GetStateInt("ParanoidState") == 5 do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end

            me:ReleaseControl()
            while not me:AcquireControl(SCRIPT_AI_PRIORITY_HIGHEST) do
                if not me:IsAlive() or not quest:NewScriptFrame() then
                    if not me:IsAlive() then OnPredicateFail(quest, me) end
                    return
                end
            end
        end

        while quest:GetStateInt("ParanoidState") == 1 do
            if not quest:NewScriptFrame() then return end

            while quest:GetDistanceBetweenThingAndPos(me, StartPos) > 0.5 do
                if quest:GetStateInt("ParanoidState") ~= 1 then
                    break
                end
                if not quest:NewScriptFrame() then return end
                if not me:IsPerformingScriptTask() then
                    me:MoveToPosition(StartPos, 0.0)
                end
            end

            if quest:GetStateInt("ParanoidState") ~= 5 then
                me:ClearCommands()
                local lookAt = quest:GetThingWithScriptName("M_SecretWhisperLookAtPos")
                if lookAt and not lookAt:IsNull() then
                    quest:EntitySetFacingAngleTowardsThing(me, lookAt, false)
                end
                while quest:GetStateInt("ParanoidState") == 1 do
                    if not quest:NewScriptFrame() then return end
                end
            end
        end

        if not quest:NewScriptFrame() then return end
    end

    OnPredicateFail(quest, me)
end
