-- SkillTarget.lua
-- Functional parity implementation of NScript::CQ_GuildTrainingScript::CSkillTarget
-- Guild Training Archery Targets: static and moving target behavior, hit detection, scoring, and commentary.

local MY_NAME = "SkillTarget"

-- Constants from main.def
local GUI_RearDummySegements   = 40
local GUI_MiddleDummySegements = 60
local GUI_FrontDummySegements  = 80
local GUI_RearDummyWorth       = 9
local GUI_MiddleDummyWorth     = 3
local GUI_FrontDummyWorth      = 1

local function normPos(pos)
    if not pos then return { X = 0, Y = 0, Z = 0, x = 0, y = 0, z = 0 } end
    local x = pos.x or pos.X or 0
    local y = pos.y or pos.Y or 0
    local z = pos.z or pos.Z or 0
    return { X = x, Y = y, Z = z, x = x, y = y, z = z }
end

function Init(quest, me)
    quest:Log(MY_NAME .. ": Init() called.")
end

function Main(quest, me)
    local rawStr = me:GetDataString()
    local dummyNum = tonumber(rawStr) or 0
    quest:Log(MY_NAME .. ": Main() started. DummyNumber: " .. tostring(dummyNum))

    local hero = quest:GetHero()
    local initial_angle = me:GetAngleXY()
    local move_point = quest:GetNearestWithScriptName(me, "DummyEndMarker")
    local start_point = quest:GetNearestWithScriptName(me, "DummyStartMarker")
    local static_point = nil

    local speed = GUI_FrontDummySegements
    local dummyWorth = GUI_FrontDummyWorth

    if dummyNum == 1 then
        speed = GUI_FrontDummySegements
        static_point = quest:GetNearestWithScriptName(me, "StaticDummyMarker3")
        dummyWorth = GUI_FrontDummyWorth
    elseif dummyNum == 2 then
        speed = GUI_MiddleDummySegements
        static_point = quest:GetNearestWithScriptName(me, "StaticDummyMarker2")
        dummyWorth = GUI_MiddleDummyWorth
    else
        speed = GUI_RearDummySegements
        static_point = quest:GetNearestWithScriptName(me, "StaticDummyMarker1")
        dummyWorth = GUI_RearDummyWorth
    end

    if not quest:NewScriptFrame() then return end
    if not quest:NewScriptFrame() then return end

    while not quest:GetMasterGameState("SkillTrainingStarted") do
        if not quest:NewScriptFrame() then return end
    end

    local archeryRing = quest:GetThingWithScriptName("ArcheryRing")
    local theGuildmaster = quest:GetThingWithScriptName("TheRealGuildmaster")
    local theRealGuildmaster = quest:GetThingWithScriptName("TheRealGuildmaster")
    local skillApprentice = quest:GetThingWithScriptName("SkillApprentice")

    -- Main loop (can restart from LABEL_19 if repeating)
    while true do
        local my_pos = normPos(me:GetPos())
        local start_pos = normPos(start_point and start_point:GetPos())
        local destination_pos = normPos(move_point and move_point:GetPos())
        local static_pos = normPos(static_point and static_point:GetPos())

        local reverse = false
        quest:SetMasterGameState("SkillDummyReset", false)

        local v217 = (destination_pos.X - start_pos.X) / speed
        local v214 = (destination_pos.Y - start_pos.Y) / speed
        local v213 = (start_pos.X - destination_pos.X) / speed
        local v216 = (start_pos.Y - destination_pos.Y) / speed
        local v180 = (static_pos.X - my_pos.X) / speed
        local v178 = (static_pos.Y - my_pos.Y) / speed
        local v175 = (start_pos.X - static_pos.X) / speed
        local v176 = (start_pos.Y - static_pos.Y) / speed

        -- Teleport dummy into position over speed frames
        for count = 1, speed do
            if not quest:NewScriptFrame() then return end
            local curX = my_pos.X + v180 * count
            local curY = my_pos.Y + v178 * count
            quest:EntityTeleportToPosition(me, { x = curX, y = curY, z = my_pos.Z }, initial_angle, false, false)
        end

        if not quest:GetMasterGameState("MovingDummiesNeeded") then
            -- Wait for static hit from hero
            while true do
                while true do
                    if not quest:NewScriptFrame() then return end
                    local power = me:MsgIsHitByWithProjectileWeapon("SCRIPT_NAME_HERO")
                    if power then
                        if power > 0.5 then
                            break
                        else
                            quest:SetMasterGameState("SkillScore", (quest:GetMasterGameState("SkillScore") or 0) - 1)
                        end
                    end
                end

                quest:SetMasterGameState("SkillScore", (quest:GetMasterGameState("SkillScore") or 0) + 1)
                quest:EntitySetTargetable(me, false)

                for count = 1, speed do
                    if not quest:NewScriptFrame() then return end
                    local curX = static_pos.X + v175 * count
                    local curY = static_pos.Y + v176 * count
                    quest:EntityTeleportToPosition(me, { x = curX, y = curY, z = static_pos.Z }, initial_angle, false, false)
                end

                while not quest:GetMasterGameState("MovingDummiesNeeded") do
                    if not quest:NewScriptFrame() then return end
                end

                quest:EntitySetTargetable(me, true)
                break
            end
        end

        -- Moving dummies loop (LABEL_53)
        local count = 0
        local hitTimer = quest:RegisterTimer()
        quest:SetTimer(hitTimer, 0)
        local startAgain = false

        while true do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(hitTimer)
                return
            end

            if reverse then
                local curX = destination_pos.X + v213 * count
                local curY = destination_pos.Y + v216 * count
                quest:EntityTeleportToPosition(me, { x = curX, y = curY, z = destination_pos.Z }, initial_angle, false, false)
            else
                local curX = start_pos.X + v217 * count
                local curY = start_pos.Y + v214 * count
                quest:EntityTeleportToPosition(me, { x = curX, y = curY, z = start_pos.Z }, initial_angle, false, false)
            end

            local power = me:MsgIsHitByWithProjectileWeapon("SCRIPT_NAME_HERO")
            if power then
                power = power or 0.0
                if not quest:GetMasterGameState("MovingDummiesNeeded") then
                    if hero then
                        quest:PlaySoundOnThing(hero, "SND_ARROWIMPACT_02")
                    end
                    quest:EntityPlayObjectAnimation(me, "GET_HIT", false)
                else
                    if archeryRing and hero and not quest:IsDistanceBetweenThingsUnder(hero, archeryRing, 6.0) then
                        if quest:IsQuestActive("Q_GuildTrainingSkill") then
                            if theGuildmaster and hero then
                                local conv = quest:AddNewConversation(theGuildmaster, false, false)
                                quest:AddPersonToConversation(conv, hero)
                                local maSpeaker = theGuildmaster or theRealGuildmaster
if maSpeaker then
    quest:AddLineToConversation(conv, "TEXT_QST_028_MAZE_HIT_OUT", maSpeaker, hero, false)
end
                            end
                        else
                            if skillApprentice and hero then
                                local conv = quest:AddNewConversation(skillApprentice, false, false)
                                quest:AddPersonToConversation(conv, hero)
                                quest:AddLineToConversation(conv, "TEXT_QST_028_APPRENTICE_SKILL_HIT_OUT", skillApprentice, hero, false)
                            end
                        end
                    else
                        if hero then
                            quest:PlaySoundOnThing(hero, "SND_ARROWIMPACT_02")
                        end

                        local curScore = quest:GetMasterGameState("SkillScore") or 0
                        if power < 0.25 then
                            quest:SetMasterGameState("SkillScore", curScore + dummyWorth)
                        elseif power < 0.5 then
                            quest:SetMasterGameState("SkillScore", curScore + 2 * dummyWorth)
                        elseif power < 0.75 then
                            quest:SetMasterGameState("SkillScore", curScore + 3 * dummyWorth)
                        else
                            quest:SetMasterGameState("SkillScore", curScore + 4 * dummyWorth)
                        end

                        if quest:GetTimer(hitTimer) <= 0 then
                            if math.random(1, 4) == 1 then
                                quest:SetTimer(hitTimer, 8)
                                if quest:IsQuestActive("Q_GuildTrainingSkill") then
                                    if theRealGuildmaster and hero then
                                        local conv = quest:AddNewConversation(theRealGuildmaster, false, false)
                                        quest:AddPersonToConversation(conv, hero)
                                        local line = "TEXT_QST_028_GUILDMASTER_SKILL_SOFT_HIT"
                                        if power >= 0.75 then
                                            line = "TEXT_QST_028_GUILDMASTER_SKILL_EXCELLENT_HIT"
                                        elseif power >= 0.5 then
                                            line = "TEXT_QST_028_GUILDMASTER_SKILL_GOOD_HIT"
                                        elseif power >= 0.25 then
                                            line = "TEXT_QST_028_GUILDMASTER_SKILL_MEDIUM_HIT"
                                        end
                                        quest:AddLineToConversation(conv, line, theRealGuildmaster, hero, false)
                                    end
                                else
                                    if skillApprentice and hero then
                                        local conv = quest:AddNewConversation(skillApprentice, false, false)
                                        quest:AddPersonToConversation(conv, hero)
                                        local line = "TEXT_QST_028_APPRENTICE_SKILL_SOFT_HIT"
                                        if power >= 0.75 then
                                            line = "TEXT_QST_028_APPRENTICE_SKILL_EXCELLENT_HIT"
                                        elseif power >= 0.5 then
                                            line = "TEXT_QST_028_APPRENTICE_SKILL_GOOD_HIT"
                                        elseif power >= 0.25 then
                                            line = "TEXT_QST_028_APPRENTICE_SKILL_MEDIUM_HIT"
                                        end
                                        quest:AddLineToConversation(conv, line, skillApprentice, hero, false)
                                    end
                                end
                            end
                        end

                        quest:EntityPlayObjectAnimation(me, "GET_HIT", false)
                        if not quest:NewScriptFrame() then
                            quest:DeregisterTimer(hitTimer)
                            return
                        end
                        if not quest:NewScriptFrame() then
                            quest:DeregisterTimer(hitTimer)
                            return
                        end
                    end
                end
            end

            count = count + 1
            if count >= speed then
                count = 0
                reverse = not reverse
            end

            if quest:GetMasterGameState("SkillRepeatKnown") then
                if quest:GetMasterGameState("SkillRepeating") then
                    startAgain = true
                end
                quest:SetMasterGameState("SkillDummyReset", true)
                while quest:GetMasterGameState("SkillRepeatKnown") do
                    if not quest:NewScriptFrame() then
                        quest:DeregisterTimer(hitTimer)
                        return
                    end
                end
            end

            if startAgain then
                quest:DeregisterTimer(hitTimer)
                if not quest:NewScriptFrame() then return end
                break
            end
        end
    end
end

