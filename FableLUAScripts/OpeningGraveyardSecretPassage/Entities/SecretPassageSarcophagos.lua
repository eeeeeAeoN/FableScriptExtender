-- SecretPassageSarcophagos.lua
-- Entity script for SecretPassageSarcophagos in Q_OpeningGraveyardSecretPassage
-- Ported from NScript::CQ_OpeningGraveyardSecretPassageScript::CSecretPassageSarcophagos

function Main(quest, me)
    while me:IsAlive() and quest:NewScriptFrame(me) do end
end
