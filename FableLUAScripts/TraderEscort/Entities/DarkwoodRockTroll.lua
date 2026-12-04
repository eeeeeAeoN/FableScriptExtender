-- DarkwoodRockTroll.lua
-- Entity script for DarkwoodRockTroll in Darkwood (TraderEscort)
-- Port of NScript::CQ_TraderEscortScript::CDarkwoodRockTroll

local function ClearTrollObjectiveIfScared(quest)
    if quest:GetStateBool("TradersShouldBeScared") then
        quest:SetQuestCardObjective(
            quest:GetActiveQuestName(),
            "TEXT_QUEST_DARKWOOD_TRADER_ESCORT_OBJECTIVE_03",
            "BarrowFields",
            "BarrowFields"
        )
        quest:SetStateBool("TradersShouldBeScared", false)
    end
end

function Init(quest, me)
    quest:SetStateBool("TradersShouldBeScared", true)
    quest:SetQuestCardObjective(
        quest:GetActiveQuestName(),
        "TEXT_QUEST_DARKWOOD_TRADER_ESCORT_OBJECTIVE_04",
        "BarrowFields",
        "BarrowFields"
    )
    quest:DisplayQuestInfo(true)
    quest:AddQuestInfoBarHealth(me, { r = 255, g = 0, b = 0, a = 255 }, "HUD_QUEST_ICON_EARTH_TROLL", 1.0)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function OnPredicateFail(quest, me)
    if me:MsgIsKilledBy("") or me:IsDead() or not me:IsAlive() then
        ClearTrollObjectiveIfScared(quest)
    end
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then
        if not me:IsAlive() or me:IsDead() then
            OnPredicateFail(quest, me)
        end
        return
    end

    local hero = quest:GetHero()
    if hero then
        quest:GiveThingBestEnemyTarget(me, hero)
    end

    while (quest:GetHealth(me) or 0.0) > 0.0 do
        if not quest:NewScriptFrame(me) then
            if not me:IsAlive() or me:IsDead() then
                OnPredicateFail(quest, me)
            end
            return
        end
    end

    ClearTrollObjectiveIfScared(quest)
end
