-- ExpressionFollow.lua
-- Expression script for Follow
-- Functional parity port of NScript::CExpression_FollowScript (CExpression_Follow.c)

Quest = nil

local QUEST_NAME = "Expression_Follow"

function Init(questObject)
    Quest = questObject
    Quest:Log("ExpressionFollow: Init phase started.")
end

function FollowThread(quest)
    local targetedThing = quest:GetHeroTargetedThing()
    if targetedThing and targetedThing:IsAlive() then
        if not targetedThing:AcquireControl(4) then
            return
        end
        local hero = quest:GetHero()
        targetedThing:FollowThing(hero, 1.0, true)
        while true do
            if not quest:NewScriptFrame() then
                break
            end
            if not targetedThing:IsAlive() then
                break
            end
        end
        targetedThing:ReleaseControl()
    else
        local activeQuestName = quest:GetActiveQuestName()
        quest:DeactivateQuestLater(activeQuestName, 0)
    end
end

function Main(questObject)
    Quest = questObject
    Quest:Log("ExpressionFollow: Main() started.")

    local hero = Quest:GetHero()
    if not hero then
        Quest:Log("!!! ERROR: ExpressionFollow - Hero is nil.")
        return
    end

    if not Quest:NewScriptFrame() then
        return
    end

    while not hero:AcquireControl(5) do
        if not Quest:NewScriptFrame() then
            return
        end
    end

    Quest:StartMovieSequence()
    Quest:FadeScreenOut(0.5, 0.5)
    Quest:Pause(1.0)

    Quest:CreateThread("FollowThread")

    Quest:CameraDefault()
    Quest:Pause(1.0)
    Quest:FadeScreenIn()
    Quest:EndMovieSequence()

    hero:ReleaseControl()
    Quest:Log("ExpressionFollow: Main() finished; FollowThread active.")
end

function OnPersist(questObject, context)
    Quest = questObject
end
