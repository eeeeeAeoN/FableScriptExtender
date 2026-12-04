-- TC_GuardSpawnPoint entity script (ported from NScript::CQ_TraderConflictEvilScript::CTC_GuardSpawnPoint)

function Main(quest, me)
    local S = TraderConflictEvilState
    local C = TraderConflictEvilConstants

    while not S.QuestStartScreened do
        if not quest:NewScriptFrame() then return end
    end

    while (25 - S.InitialNumberInRegion) ~= S.NumberSpawned do
        local remaining = #S.AllCreatures - S.InitialNumberInRegion - S.NumberSpawned + 25
        if remaining < S.NextTimeToSpawnGuards or #S.AllCreatures < 7 then
            if not quest:IsCameraPosOnScreen(me:GetPos()) then
                local hero = quest:GetHero()
                for _ = 1, 2 do
                    local toSpawnLeft = 25 - S.InitialNumberInRegion - S.NumberSpawned
                    if toSpawnLeft <= 0 then break end

                    local guardType
                    if toSpawnLeft <= C.TCE_GuardRangeHighest then
                        if toSpawnLeft <= C.TCE_GuardRangeHigh then
                            if toSpawnLeft <= C.TCE_GuardRangeLow then
                                guardType = "CREATURE_BS_GUARD_BLACK"
                            else
                                guardType = "CREATURE_BS_GUARD_RED"
                            end
                        else
                            guardType = "CREATURE_BS_GUARD_BLUE_CROSSBOW"
                        end
                    else
                        guardType = "CREATURE_BS_GUARD_BLUE"
                    end

                    if math.random(0, 499) == 0 then
                        guardType = "CREATURE_BS_SHERIFF"
                    end

                    local created = quest:CreateCreature(guardType, me:GetPos(), "IsAGuard")
                    if created and not created:IsNull() then
                        quest:SetCombatNearbyBreakOffRange(created, 10.0)
                        quest:EntitySetInFaction(created, "FACTION_MONSTERS")
                        quest:MiniMapAddMarker(created, "HUD_ORB_RED_SMALL")
                        if hero and not hero:IsNull() then
                            quest:GiveThingBestEnemyTarget(created, hero)
                        end
                    end
                    S.NumberSpawned = S.NumberSpawned + 1
                end
            end

            S.NextTimeToSpawnGuards = #S.AllCreatures - S.InitialNumberInRegion - S.NumberSpawned + 24
        end

        if not quest:NewScriptFrame() then return end
    end
end
