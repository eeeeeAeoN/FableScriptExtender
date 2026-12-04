-- GlobalTeleportToHeroGuild.lua
-- Global quest script for Global_TeleportToHeroGuild
-- Port of NScript::CGlobal_TeleportToHeroGuildScript

Quest = nil

local QUEST_NAME = "Global_TeleportToHeroGuild"
local SCRIPT_AI_PRIORITY_LOW_HIGH = 4 -- 4 in CGlobal_TeleportToHeroGuildScript::Main

local function isHeroConscious()
    local hero = Quest:GetHero()
    return hero and not hero:IsNull() and hero:IsAlive() and not hero:IsUnconscious()
end

function Init(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Init()")
end

function Main(questObject)
    Quest = questObject
    Quest:Log(QUEST_NAME .. ": Main()")

    if not Quest:NewScriptFrame() or not isHeroConscious() then
        return
    end

    if Quest:IsTeleportingActive() then
        local marker = Quest:GetThingWithScriptName("HERO_GUILD_TELEPORT_MARKER")
        if marker and not marker:IsNull() and marker:IsAlive() then
            local hero = Quest:GetHero()
            if hero and not hero:IsNull() then
                if Quest:IsDistanceBetweenThingsUnder(marker, hero, 5.0)
                    or Quest:IsRegionLoaded("HeroGuildComplexInside") then
                    local recallPos = Quest:GetGuildSealRecallPos()
                    if recallPos and recallPos.x and recallPos.y and recallPos.z then
                        local lenSq = recallPos.x * recallPos.x + recallPos.y * recallPos.y + recallPos.z * recallPos.z
                        if lenSq > (0.0001 * 0.0001) then
                            Quest:EntityTeleportToPosition(hero, recallPos, 0.0, true, true)
                            local recallAngle = Quest:GetGuildSealRecallAngleXY() or 0.0
                            Quest:EntitySetFacingAngle(hero, recallAngle, true)
                        end
                    end
                    Quest:SetGuildSealRecallLocation({ x = 0.0, y = 0.0, z = 0.0 }, 0.0)
                else
                    local followers = Quest:GetFollowingEntityList(hero)
                    if hero:AcquireControl(SCRIPT_AI_PRIORITY_LOW_HIGH) then
                        for _, follower in ipairs(followers or {}) do
                            if follower and not follower:IsNull() then
                                hero:PerformExpression(follower, "EXPRESSION_WAIT")
                            end
                        end
                        hero:ReleaseControl()
                    end
                    local heroPos = hero:GetPos()
                    local heroAngle = hero:GetAngleXY() or 0.0
                    if heroPos and heroPos.x then
                        Quest:SetGuildSealRecallLocation(heroPos, heroAngle)
                    end
                    Quest:EntityTeleportToThing(hero, marker, true)
                end
            end
        end
    end

    local activeQuest = Quest:GetActiveQuestName()
    if activeQuest == "" then
        activeQuest = QUEST_NAME
    end
    Quest:DeactivateQuestLater(activeQuest, 0)
end
