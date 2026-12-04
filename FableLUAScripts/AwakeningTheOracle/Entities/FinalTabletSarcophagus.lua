-- FinalTabletSarcophagus.lua
-- Entity script for FinalTabletSarcophagus in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::CFinalTabletSarcophagus

function Main(quest, me)
    local S = AwakeningTheOracleState
    quest:SetThingAsUsable(me, false)
    if S.GotA then return end

    local barrierMarker = quest:GetThingWithScriptName("ATO_MagicBarrierHere")
    if barrierMarker and not barrierMarker:IsNull() then
        quest:CreateObjectOnEntity("OBJECT_SCRIPT_PALISADE_FORCEFIELD", barrierMarker, "ATO_MagicBarrier")
    end

    while S.TabletsCollected <= 2 do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")

    barrierMarker = quest:GetThingWithScriptName("ATO_MagicBarrierHere")
    if barrierMarker and not barrierMarker:IsNull() then
        while true do
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(barrierMarker, hero, 6.0) then
                break
            end
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
    end

    if not S.SpawnedFinalSpotsStuff then
        S.SpawnedFinalSpotsStuff = true
        AwakeningTheOracleState.PlayCutscene(quest, "CS_ORACLE_NECROPOLIS_SUMMONERS_APPEAR", true)
        barrierMarker = quest:GetThingWithScriptName("ATO_MagicBarrierHere")
        if barrierMarker and not barrierMarker:IsNull() then
            quest:CreateObjectOnEntity("OBJECT_SCRIPT_PALISADE_FORCEFIELD", barrierMarker, "ATO_MagicBarrier")
        end
    end

    quest:SetTeleportingAsActive(false)
    if not quest:NewScriptFrame(me) then return end
    while true do
        local summoners = quest:GetAllThingsWithScriptName("FinalSummoner") or {}
        local aliveCount = 0
        for _, s in ipairs(summoners) do
            if s and not s:IsNull() and s:IsAlive() then
                aliveCount = aliveCount + 1
            end
        end
        S.FinalSummonersAlive = aliveCount
        if aliveCount == 0 then
            break
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    quest:Pause(1.0)
    AwakeningTheOracleState.PlayCutscene(quest, "CS_ORACLE_NECROPOLIS_OPEN_SARC", true)
    quest:SetTeleportingAsActive(true)

    S.TabletsCollected = S.TabletsCollected + 1
    quest:GiveHeroExpression("EXPRESSION_A", -1, false)
    S.GotA = true
    quest:TakeObjectFromHero("OBJECT_SS_EXPRESSION_TABLET_A")
    quest:MiniMapRemoveMarker(me)

    local hero = quest:GetHero()
    if hero and not hero:IsNull() then
        local cid = quest:AddNewConversation(hero, false, false)
        quest:AddLineToConversation(cid, "TEXT_QST_B03_SCYTHE_RETURN_TO_SNOWSPIRE_10", hero, hero, false)
        quest:AddLineToConversation(cid, "TEXT_QST_B03_SCYTHE_RETURN_TO_SNOWSPIRE_20", hero, hero, false)
    end

    quest:SetCreatureGeneratorsEnabled("NorthernWastes2", true)

    while quest:NewScriptFrame(me) do
    end
end
