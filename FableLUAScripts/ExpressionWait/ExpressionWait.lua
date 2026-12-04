-- ExpressionWait.lua
-- Expression script for Wait
-- Functional parity port of NScript::CExpression_WaitScript (CExpression_Wait.c)

Quest = nil

local QUEST_NAME = "Expression_Wait"

function Init(questObject)
    Quest = questObject
    Quest:Log("ExpressionWait: Init phase started.")
end

function Main(questObject)
    Quest = questObject
    Quest:Log("ExpressionWait: Main() started.")

    local hero = Quest:GetHero()
    if not hero then
        Quest:Log("!!! ERROR: ExpressionWait - Hero is nil.")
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

    Quest:DeactivateQuest("Expression_Follow", 0)
    Quest:DeactivateQuest("Expression_Follow", 0)

    Quest:CameraDefault()
    Quest:Pause(1.0)
    Quest:FadeScreenIn()
    Quest:EndMovieSequence()

    hero:ReleaseControl()

    local activeQuestName = Quest:GetActiveQuestName()
    Quest:DeactivateQuestLater(activeQuestName, 0)
    Quest:Log("ExpressionWait: Finished.")
end

function OnPersist(questObject, context)
    Quest = questObject
end
