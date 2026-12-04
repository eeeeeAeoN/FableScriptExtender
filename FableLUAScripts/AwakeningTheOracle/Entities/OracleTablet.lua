-- OracleTablet.lua
-- Entity script for OracleTablet in Q_AwakeningTheOracle
-- Ported from NScript::CQ_AwakeningTheOracleScript::COracleTablet (Init COMDAT-merged)

local AlreadyDugHere = false

function Init(quest, me)
    AlreadyDugHere = false
end

function OnPersist(quest, me, context)
    AlreadyDugHere = quest:PersistTransferBool(context, "AlreadyDugHere", AlreadyDugHere)
end

local function RemoveSpotFromList(me)
    local list = AwakeningTheOracleState.DiggingPoints
    for i, dp in ipairs(list) do
        if dp and not dp:IsNull() and me:IsEqualTo(dp) then
            table.remove(list, i)
            return
        end
    end
end

local function RemoveCursedTablets(quest, hero)
    for i = 1, 8 do
        local defName = "OBJECT_SS_EXPRESSION_TABLET_CURSED_" .. i
        if quest:IsObjectInThingsPossession(defName, hero) then
            quest:TakeObjectFromHero(defName)
            return
        end
    end
end

function Main(quest, me)
    local S = AwakeningTheOracleState
    while not S.GivenDiggingSpotsRewards do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    local dataStr = me:GetDataString() or ""
    if dataStr == "BAD_ONE" or dataStr == "GOOD_ONE" then
        quest:MiniMapAddMarker(me, "HUD_ORB_GREEN_SMALL")
    end

    local graveFX = quest:CreateEffectAtPos("GRAVEYARD_SPARKLES_GRAVE", me:GetPos(), 0.0, false, true)
    local fxTimer = quest:RegisterTimer()

    while quest:IsDiggingSpotEnabled(me) do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then
            quest:DeregisterTimer(fxTimer)
            return
        end

        if quest:GetTimer(fxTimer) == 0 and (not graveFX or graveFX:IsNull() or not graveFX:IsAlive()) then
            graveFX = quest:CreateEffectAtPos("GRAVEYARD_SPARKLES_GRAVE", me:GetPos(), 0.0, false, true)
            quest:SetTimer(fxTimer, 4)
        end

        if S.TabletsCollected > 2 then
            quest:MiniMapRemoveMarker(me)
            RemoveSpotFromList(me)
            if graveFX and not graveFX:IsNull() and graveFX:IsAlive() then
                quest:FadeOutAndKillEntity(graveFX, true, 1.0, true)
            end
            quest:DeregisterTimer(fxTimer)
            quest:RemoveThing(me, false, true)
            return
        end
    end

    quest:MiniMapRemoveMarker(me)
    local hero = quest:GetHero()

    if not AlreadyDugHere and dataStr ~= "BAD_ONE" and hero and not hero:IsNull() then
        if not S.GotY and quest:IsObjectInThingsPossession("OBJECT_SS_EXPRESSION_TABLET_Y", hero) then
            quest:GiveHeroExpression("EXPRESSION_Y", -1, false)
            S.GotY = true
            quest:TakeObjectFromHero("OBJECT_SS_EXPRESSION_TABLET_Y")
            quest:PlaySoundOnThing(me, "SND_MM_GLYPH_PICK_UP_CRUMBLING")
            quest:DisplayGameInfo("TEXT_QST_B03_TABLET_INFO_Y")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(fxTimer)
                    return
                end
            end
            S.TabletsCollected = S.TabletsCollected + 1
        elseif not S.GotM and quest:IsObjectInThingsPossession("OBJECT_SS_EXPRESSION_TABLET_M", hero) then
            quest:GiveHeroExpression("EXPRESSION_M", -1, false)
            S.GotM = true
            quest:TakeObjectFromHero("OBJECT_SS_EXPRESSION_TABLET_M")
            quest:PlaySoundOnThing(me, "SND_MM_GLYPH_PICK_UP_CRUMBLING")
            quest:DisplayGameInfo("TEXT_QST_B03_TABLET_INFO_M")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(fxTimer)
                    return
                end
            end
            S.TabletsCollected = S.TabletsCollected + 1
        elseif not S.GotC and quest:IsObjectInThingsPossession("OBJECT_SS_EXPRESSION_TABLET_C", hero) then
            quest:GiveHeroExpression("EXPRESSION_C", -1, false)
            S.GotC = true
            quest:TakeObjectFromHero("OBJECT_SS_EXPRESSION_TABLET_C")
            quest:PlaySoundOnThing(me, "SND_MM_GLYPH_PICK_UP_CRUMBLING")
            quest:DisplayGameInfo("TEXT_QST_B03_TABLET_INFO_C")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(fxTimer)
                    return
                end
            end
            S.TabletsCollected = S.TabletsCollected + 1
        end
    elseif not AlreadyDugHere and dataStr == "BAD_ONE" then
        quest:PlaySoundOnThing(me, "SND_MM_GLYPH_PICK_UP_CRUMBLING")
        if not S.DisplayedBadTabletMessage then
            quest:DisplayGameInfo("TEXT_QST_B03_TABLET_INFO_CURSED")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then
                    quest:DeregisterTimer(fxTimer)
                    return
                end
            end
            S.DisplayedBadTabletMessage = true
        end

        local enemyRef = quest:GetNearestWithScriptName(me, "ATO_Enemy")
        if enemyRef and not enemyRef:IsNull() then
            local markers = quest:GetAllThingsWithScriptName(enemyRef:GetDataString() or "") or {}
            for _, marker in ipairs(markers) do
                if S.TotalSpawnedCreaturesAlive > S.ATO_MAX_SPAWNED_CREATURES then
                    break
                end
                if marker and not marker:IsNull() then
                    local creatureDef = marker:GetDataString() or ""
                    if creatureDef == "NULL" or creatureDef == "" then
                        creatureDef = "CREATURE_MINION_DREADWINGS"
                    end
                    quest:CreateCreature(creatureDef, marker:GetPos(), "NecropolisEnemy", true)
                end
            end
        end

        if hero and not hero:IsNull() then
            RemoveCursedTablets(quest, hero)
        end
    end

    AlreadyDugHere = true
    RemoveSpotFromList(me)
    if graveFX and not graveFX:IsNull() and graveFX:IsAlive() then
        quest:FadeOutAndKillEntity(graveFX, true, 1.0, true)
    end

    while quest:NewScriptFrame(me) do
    end
    quest:DeregisterTimer(fxTimer)
end
