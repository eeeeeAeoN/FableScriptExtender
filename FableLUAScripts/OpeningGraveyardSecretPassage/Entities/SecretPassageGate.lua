-- SecretPassageGate.lua
-- Entity script for SecretPassageGate in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSecretPassageGate

function Main(quest, me)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
