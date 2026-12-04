-- GlobalWatchForHeroDeath.lua
-- Global quest script for Global_WatchForHeroDeath
-- Port of NScript::CGlobal_WatchForHeroDeathScript

Quest = nil

local QUEST_NAME = "Global_WatchForHeroDeath"

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    while Quest:NewScriptFrame() do
        local hero = Quest:GetHero()
        if hero and not hero:IsNull() then
            if not hero:IsAlive() or hero:IsUnconscious() then
                -- Intentional parity with CGlobal_WatchForHeroDeathScript::WatchForHeroDeath
            end
        end
    end
end
