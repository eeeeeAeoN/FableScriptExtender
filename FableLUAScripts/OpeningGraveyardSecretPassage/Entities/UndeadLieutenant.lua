-- UndeadLieutenant.lua
-- Entity script for UndeadLieutenant in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CUndeadLieutenant

function Init(quest, me)
    quest:MiniMapAddMarker(me, "HUD_ORB_QUEST_CORE")
end

function Main(quest, me)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
