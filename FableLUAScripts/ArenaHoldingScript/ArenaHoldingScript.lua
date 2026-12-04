-- ArenaHoldingScript.lua
-- Ported from NScript::CQ_ArenaHoldingScriptScript

ArenaHoldingScriptState = ArenaHoldingScriptState or {
    PlayerAttackedFans   = false,
    FansCanLeaveNow      = false,
    OakvaleInsult        = false,
    ArenaOver            = false,
    InHitCutsceneAlready = false,
}

function Init(quest)
    local S = ArenaHoldingScriptState
    S.PlayerAttackedFans   = false
    S.FansCanLeaveNow      = false
    S.OakvaleInsult        = false
    S.ArenaOver            = false
    S.InHitCutsceneAlready = false
end

function Main(quest)
    quest:AddEntityBinding("EntranceGuard",  "ArenaHoldingScript/Entities/EntranceGuard")
    quest:AddEntityBinding("EntranceGuard2", "ArenaHoldingScript/Entities/EntranceGuard2")
    quest:AddEntityBinding("OakvaleFan",     "ArenaHoldingScript/Entities/OakvaleFan")
    quest:AddEntityBinding("BowerstoneFan",  "ArenaHoldingScript/Entities/BowerstoneFan")
    quest:AddEntityBinding("HookCoastFan",   "ArenaHoldingScript/Entities/HookCoastFan")
    quest:AddEntityBinding("FanMarker",      "ArenaHoldingScript/Entities/FanMarker")
    quest:FinalizeEntityBindings()

    while not quest:IsRegionLoaded("ArenaExterior") do
        if not quest:NewScriptFrame() then return end
    end

    local arenaDoor = quest:GetThingWithScriptName("ArenaExtToHallOfHeroes")
    if arenaDoor and not arenaDoor:IsNull() then
        quest:SetThingAsUsable(arenaDoor, false)
        quest:SetThingPersistent(arenaDoor, true)
    end
end
