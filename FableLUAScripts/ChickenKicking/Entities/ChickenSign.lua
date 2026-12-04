-- ChickenSign.lua
-- Entity script for ChickenSign in OakBay
-- Port of NScript::CV_ChickenKickingScript::CChickenSign

local TEXT_KEYS = {
    [0] = "TEXT_QST_B17_SIGN_WON_NOTHING",
    [1] = "TEXT_QST_B17_SIGN_WON_EXPR",
    [2] = "TEXT_QST_B17_SIGN_WON_KEY",
    [3] = "TEXT_QST_B17_SIGN_WON_KEY_EXPR",
    [4] = "TEXT_QST_B17_SIGN_WON_HAT",
    [5] = "TEXT_QST_B17_SIGN_WON_HAT_EXPR",
    [6] = "TEXT_QST_B17_SIGN_WON_HAT_KEY",
    [7] = "TEXT_QST_B17_SIGN_WON_HAT_KEY_EXPR",
}

local function updateSignText(quest, me, prizesWon)
    local sign = quest:GetThingWithScriptName("ChickenSign")
    if not sign or sign:IsNull() then
        sign = me
    end
    local key = TEXT_KEYS[prizesWon] or TEXT_KEYS[0]
    quest:SetReadableObjectText(sign, key)
end

function Main(quest, me)
    quest:SetThingAsUsable(me, true)

    local prizesWon = quest:GetStateInt("PrizesWon") or 0
    updateSignText(quest, me, prizesWon)

    while prizesWon ~= 7 do
        if not quest:NewScriptFrame(me) then return end

        local current = quest:GetStateInt("PrizesWon") or 0
        if current ~= prizesWon then
            if quest:IsActiveThreadTerminating() then return end
            prizesWon = current
            updateSignText(quest, me, prizesWon)
        end
    end
end
