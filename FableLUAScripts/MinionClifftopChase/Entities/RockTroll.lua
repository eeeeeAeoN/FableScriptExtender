-- RockTroll.lua
-- Entity script for RockTroll in Q_MinionClifftopChase
-- Ported from NScript::CQ_MinionClifftopChaseScript::CRockTroll

local HealthBarID = 0

function Main(quest, me)
    local S = MinionClifftopChaseState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    quest:EntityAttachToScript(me, S.GetQuestName(quest))

    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, 20.0) then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:DisplayQuestInfo(true)
    HealthBarID = quest:AddQuestInfoBarHealth(me, { R = 0, G = 255, B = 0, A = 255 }, "HUD_QUEST_ICON_ROCK_TROLL", 1.0)
end
