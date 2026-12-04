-- NecropolisGate.lua
-- Entity script for NecropolisGate in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CNecropolisGate

function Main(quest, me)
    local S = AwakeningTheOracleState
    local stepAwayTimer = quest:RegisterTimer()
    local imaginaryGuard = quest:GetThingWithScriptName("PretendGuard")

    while not S.PlayedOpeningCS do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(stepAwayTimer)
            return
        end
        local hero = quest:GetHero()
        if quest:GetTimer(stepAwayTimer) == 0 and hero and not hero:IsNull()
           and quest:IsDistanceBetweenThingsUnder(me, hero, 10.0) then
            if imaginaryGuard and not imaginaryGuard:IsNull() and imaginaryGuard:IsAlive() then
                local cid = quest:AddNewConversation(imaginaryGuard, false, false)
                quest:AddPersonToConversation(cid, hero)
                quest:AddLineToConversation(cid, "TEXT_QST_B03_NECROPOLIS_BLOCKED", imaginaryGuard, hero, false)
            end
            quest:SetTimer(stepAwayTimer, 15)
        end
    end

    if not S.PlayedOpeningNecroCS then
        local marker = quest:GetThingWithScriptName("CUTSCENE_TRIGGER")
        if marker and not marker:IsNull() then
            while true do
                local hero = quest:GetHero()
                if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(marker, hero, 20.0) then
                    break
                end
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(stepAwayTimer)
                    return
                end
            end
        end

        imaginaryGuard = quest:GetThingWithScriptName("PretendGuard")
        if imaginaryGuard and not imaginaryGuard:IsNull() and imaginaryGuard:IsAlive() then
            quest:RemoveThing(imaginaryGuard, false, true)
        end

        local hero = quest:GetHero()
        local sideEntry  = quest:GetThingWithScriptName("SIDE_ENTRY")
        local frontEntry = quest:GetThingWithScriptName("FRONT_ENTRY")
        local useSide = false
        if hero and not hero:IsNull() and sideEntry and not sideEntry:IsNull() and frontEntry and not frontEntry:IsNull() then
            if quest:GetDistanceBetweenThings(hero, frontEntry) > quest:GetDistanceBetweenThings(hero, sideEntry) then
                useSide = true
            end
        end

        if useSide then
            AwakeningTheOracleState.PlayCutscene(quest, "CS_ORACLE_NECROPOLIS_INTRO_OUTSIDE_SIDE", true)
        else
            AwakeningTheOracleState.PlayCutscene(quest, "CS_ORACLE_NECROPOLIS_INTRO_OUTSIDE_FRONT", true)
        end
        S.PlayedOpeningNecroCS = true

        hero = quest:GetHero()
        local nw2Hsp = quest:GetThingWithScriptName("NorthernWastes2HSP")
        if hero and not hero:IsNull() and nw2Hsp and not nw2Hsp:IsNull() then
            quest:EntityTeleportToThing(hero, nw2Hsp, false)
        end
    end

    while quest:NewScriptFrame(me) do
    end
    quest:DeregisterTimer(stepAwayTimer)
end
