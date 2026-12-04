-- NOVI_CreatedBeetle.lua
-- Entity script for beetles spawned when smashing warehouse barrels
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_CreatedBeetle (Q_NewOakValeIntro.c)

function Main(quest, me)
    quest:Log("NOVI_CreatedBeetle: Main() started.")

    if not quest:NewScriptFrame(me) then return end

    local timer = quest:RegisterTimer()
    quest:SetTimer(timer, 5)

    while quest:GetTimer(timer) > 0 do
        if not quest:NewScriptFrame(me) or me:IsDead() then
            quest:DeregisterTimer(timer)
            return
        end
    end

    if not me:IsDead() then
        quest:RemoveThing(me, true, true)
    end

    quest:DeregisterTimer(timer)
    quest:Log("NOVI_CreatedBeetle: Beetle despawned/removed.")
end

