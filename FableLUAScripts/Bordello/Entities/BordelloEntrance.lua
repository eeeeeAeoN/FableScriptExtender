-- BordelloEntrance entity script (ported from NScript::CV_BordelloScript::CBordelloEntrance)

function Main(quest, me)
    quest:EntitySetAsLocked(me, true)

    while not quest:IsQuestCompleted("Q_TraderEscort") do
        if me:MsgIsUsedByHero() then
            quest:DisplayGameInfo("TEXT_QST_B13_BORDELLO_CLOSED")
            while not quest:MsgIsGameInfoClickedPast() do
                if not quest:NewScriptFrame() then return end
            end
            if not quest:NewScriptFrame() then return end
        end
        if not quest:NewScriptFrame() then return end
    end

    local bordelloSign = quest:GetThingWithScriptName("BordelloSign")
    if bordelloSign and not bordelloSign:IsNull() then
        local tag = BordelloState.BecomeNunnery
            and "TEXT_QST_B13_BORDELLO_REFUGE"
            or  "TEXT_QST_B13_BORDELLO_OPEN"
        quest:SetReadableObjectTextTag(bordelloSign, tag)
    end

    quest:EntitySetAsLocked(me, false)

    while quest:NewScriptFrame() do
    end
end
