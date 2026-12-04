-- M_AssassinTrigger entity script (ported from NScript::CV_AssassinAttacksScript::CM_AssassinTrigger)

local TRIGGER_PROXIMITY      = 3.0
local CAMERA_OFF_SCREEN_TIME = 3

local RegionName = ""
local RegionId   = 0

function OnPersist(quest, me, context)
    RegionName = quest:PersistTransferString(context, "regionName", RegionName)
    RegionId   = quest:PersistTransferInt(context, "regionId", RegionId)
end

function Main(quest, me)
    if not quest:NewScriptFrame() then return end

    if quest:IsRegionLoaded("KnotholeGlade") and quest:IsQuestActive("Q_RansomVictim") then
        return
    end

    local spawnMarkerName = me:GetDataString()
    local spawnMarker = quest:GetThingWithScriptName(spawnMarkerName)
    local spawnPos = (spawnMarker and not spawnMarker:IsNull()) and spawnMarker:GetPos() or me:GetPos()

    while not quest:IsDistanceBetweenThingsUnder(quest:GetHero(), me, TRIGGER_PROXIMITY) do
        if not me:IsAlive() or not quest:NewScriptFrame() then return end
    end

    local timer = quest:RegisterTimer()
    while true do
        while quest:IsCameraPosOnScreen(spawnPos) do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                quest:DeregisterTimer(timer)
                return
            end
        end

        quest:SetTimer(timer, CAMERA_OFF_SCREEN_TIME)
        while quest:IsCameraPosOnScreen(spawnPos) and quest:GetTimer(timer) > 0 do
            if not me:IsAlive() or not quest:NewScriptFrame() then
                quest:DeregisterTimer(timer)
                return
            end
        end

        if not quest:IsCameraPosOnScreen(spawnPos) then
            break
        end

        if not me:IsAlive() or not quest:NewScriptFrame() then
            quest:DeregisterTimer(timer)
            return
        end
    end
    quest:DeregisterTimer(timer)

    RegionName = quest:GetRegionName()
    local S = AssassinAttacksState
    local regionId = S.GetRegionIdForRegion(RegionName)
    RegionId = regionId or 0

    if regionId and not S.RegionAssassinActive[regionId] and RegionName ~= S.RegionOfMostRecentKill then
        local assassin = quest:CreateCreature("CREATURE_ASSASSIN", spawnPos, "AttackingAssassin")
        S.RegionAssassinActive[regionId] = true
        if assassin and not assassin:IsNull() then
            quest:AddItemToContainer(assassin, S.GetNextObject())
        end
    end
end
