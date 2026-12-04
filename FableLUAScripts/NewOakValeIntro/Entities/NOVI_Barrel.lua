-- NOVI_Barrel.lua
-- Entity script for warehouse barrels
-- Functional parity port of NScript::CQ_NewOakValeIntroScript::CNOVI_Barrel (Q_NewOakValeIntro.c)

local function RecordBarrelBroken(quest, pos)
    quest:Log("NOVI_Barrel: barrel broken!")
    quest:SetStateBool("BarrelBrokenInstantaneous", true)
    quest:SetStateBool("BarrelBrokenPersistent", true)
    if pos then
        quest:SetStateTable("BarrelBrokenPos", pos)
    end
end

function OnPredicateFail(quest, me)
    local pos = nil
    if me and not me:IsNull() then
        pos = me:GetPos()
    end
    RecordBarrelBroken(quest, pos)
end

function Main(quest, me)
    quest:Log("NOVI_Barrel: Main() started.")

    local hero = quest:GetHero()
    local lastPos = me:GetPos()

    while true do
        if not quest:NewScriptFrame(me) or me:IsDead() or quest:GetHealth(me) <= 0.0 then
            RecordBarrelBroken(quest, lastPos)
            return
        end

        lastPos = me:GetPos()

        -- Distance instruction check (< 2.0m to Hero)
        if not quest:GetStateBool("InstructionGiven_Barrels") then
            if hero and quest:IsDistanceBetweenThingsUnder(me, hero, 2.0) then
                if quest:IsXbox() then
                    quest:DisplayGameInfo("TEXT_QST_048_INSTRUCTION_BREAK_BARRELS")
                else
                    quest:DisplayGameInfo("TEXT_QST_048_INSTRUCTION_BREAK_BARRELS_PC")
                end

                while not quest:MsgIsGameInfoClickedPast() do
                    if not quest:NewScriptFrame(me) or me:IsDead() or quest:GetHealth(me) <= 0.0 then
                        RecordBarrelBroken(quest, lastPos)
                        return
                    end
                end

                quest:SetStateBool("InstructionGiven_Barrels", true)
            end
        end
    end
end
