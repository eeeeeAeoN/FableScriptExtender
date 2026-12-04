-- ArenaHoldingScript_State.lua
-- Shared state for ArenaHoldingScript and its entity scripts.

local S = {
    PlayerAttackedFans   = false,
    FansCanLeaveNow      = false,
    OakvaleInsult        = false,
    ArenaOver            = false,
    InHitCutsceneAlready = false,
}

function S.Reset()
    S.PlayerAttackedFans   = false
    S.FansCanLeaveNow      = false
    S.OakvaleInsult        = false
    S.ArenaOver            = false
    S.InHitCutsceneAlready = false
end

return S
