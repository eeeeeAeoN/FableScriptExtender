-- PW_NecklaceDiggingSpot entity script (ported from NScript::CV_ParanoidWhispersScript::CPW_NecklaceDiggingSpot)

function Init(quest, me)
    quest:SetDiggingSpotAsHidden(me, true)
end

function Main(quest, me)
    while quest:GetStateBool("HideDiggingSpot") do
        if not quest:NewScriptFrame() then return end
    end

    quest:SetDiggingSpotAsHidden(me, false)
end
