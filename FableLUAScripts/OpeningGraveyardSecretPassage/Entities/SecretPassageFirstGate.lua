-- SecretPassageFirstGate.lua
-- Entity script for SecretPassageFirstGate in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSecretPassageFirstGate

function Main(quest, me)
    local S = OpeningGraveyardSecretPassageState
    if not me:IsAlive() then return end

    if not S.HaveOpenedDemonDoor then
        quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
    end
    quest:SetThingAsUsable(me, true)
    quest:SetThingPersistent(me, true)

    while not S.doors_open do
        local keeper = quest:GetThingWithScriptName("SecretPassageGraveyardKeeper")
        if not keeper or keeper:IsNull() or not keeper:IsAlive() then
            break
        end
        if me:MsgIsUsedByHero() then
            quest:DisplayGameInfo("TEXT_QST_049_GATE_LOCKED")
            while not quest:MsgIsGameInfoClickedPast() do
                if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
            end
        end
        if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
    end

    if not S.doors_open then
        while not me:MsgIsUsedByHero() do
            if not me:IsAlive() or not quest:NewScriptFrame(me) then return end
        end
        quest:OpenDoor(me)
        quest:SetThingAsUsable(me, false)
        S.doors_open = true
        quest:TakeObjectFromHero("OBJECT_GRAVEYARD_GATE_KEY")
    end

    if not S.HaveOpenedDemonDoor then
        local skel = quest:GetThingWithScriptName("SecretPassageSkeleton")
        if skel and not skel:IsNull() and skel:IsAlive() then
            quest:MiniMapAddMarker(skel, "HUD_ORB_QUEST_CORE")
        end
        quest:MiniMapRemoveMarker(me)
    end

    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
