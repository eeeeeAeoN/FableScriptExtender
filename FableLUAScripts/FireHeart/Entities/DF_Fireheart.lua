-- DF_Fireheart.lua
-- Entity script for DF_Fireheart in Q_FireHeart
-- Ported from NScript::CQ_FireHeartScript::CDF_Fireheart

function Main(quest, me)
    local S = FireHeartState
    if not me:IsAlive() then return end
    if not quest:NewScriptFrame(me) then return end

    if not S.HasDemonDoorBeenEnabled then
        local unused = quest:GetThingWithScriptName("DD_FireheartUnused")
        if unused and not unused:IsNull() then
            local pos = unused:GetPos()
            local angle = unused:GetAngleXY()
            local dd = quest:CreateObject("OBJECT_DEMON_DOOR_01", pos, "DD_Fireheart")
            quest:EntitySetAsDamageable(me, false)
            if dd and not dd:IsNull() then
                quest:EntitySetTargetable(dd, false)
                quest:EntitySetAsDamageable(dd, false)
                quest:EntityTeleportToPosition(dd, pos, angle, false, false)
                quest:SetThingPersistent(dd, true)
            end
            quest:SetThingPersistent(me, true)
            quest:SetThingPersistent(unused, true)
            quest:RemoveThing(unused, false, true)
            S.HasDemonDoorBeenEnabled = true
        end
    end

    local ddMarker = quest:GetThingWithScriptName("DD_Fireheart")
    if ddMarker and not ddMarker:IsNull() then
        quest:MiniMapAddMarker(ddMarker, "HUD_ORB_QUEST_CORE")
    end

    while not me:MsgIsTalkedToBy("SCRIPT_NAME_HERO") do
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    FireHeartState.PlayCutscene(quest, "CS_FIREHEART_DEMONDOOR")
    quest:RemoveThing(me, false, true)
end
