-- MurderTwist quest script (ported from NScript::CV_MurderTwistScript)

MurderTwistState = MurderTwistState or {
    MurderTwistItemsFound = 0,
    MurderTwistState      = 1,
    MurderTwistEvent      = 1,
    MagicRuneRumbleList   = {},
}

function MurderTwistState.RemoveFromRumbleList(thing)
    if not thing or thing:IsNull() then return end
    local list = MurderTwistState.MagicRuneRumbleList
    for i = 1, #list do
        local entry = list[i]
        if entry and not entry:IsNull() and entry:IsEqualTo(thing) then
            table.remove(list, i)
            return
        end
    end
end

function Init(quest)
    local S = MurderTwistState
    S.MurderTwistItemsFound = 0
    S.MurderTwistState      = 1
    S.MurderTwistEvent      = 1
    S.MagicRuneRumbleList   = {}
end

function OnPersist(quest, context)
    local S = MurderTwistState
    S.MurderTwistState = quest:PersistTransferInt(context, "MurderTwistState", S.MurderTwistState)
end

function MagicRuneProcess(quest)
    local S = MurderTwistState
    while S.MurderTwistState <= 1 do
        if not quest:NewScriptFrame() then return end
    end

    local rumbleTimer = quest:RegisterTimer()
    while true do
        while quest:MsgOnRegionUnloaded() do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(rumbleTimer)
                return
            end
        end

        while true do
            if not quest:NewScriptFrame() then
                quest:DeregisterTimer(rumbleTimer)
                return
            end

            if quest:GetTimer(rumbleTimer) == 0 then
                quest:SetTimer(rumbleTimer, 1)
                local hero = quest:GetHero()
                if hero and not hero:IsNull() then
                    for _, thing in ipairs(S.MagicRuneRumbleList) do
                        if thing and not thing:IsNull() and thing:IsAlive() then
                            if quest:GetDistanceBetweenThings(hero, thing) < 15.0 then
                                quest:CreateRumble(thing:GetPos(), 0.3, 0.2, "")
                            end
                        end
                    end
                end
            end

            if quest:MsgOnRegionUnloaded() then break end
        end
    end
end

function GemsFoundProcess(quest)
    local S = MurderTwistState
    while quest:GetNumberOfItemsOfTypeInInventory("OBJECT_GEMSTONE_DIAMOND") <= 0 do
        if not quest:NewScriptFrame() then return end
    end

    S.MurderTwistItemsFound = S.MurderTwistItemsFound + 1
    local buriedGem = quest:GetThingWithScriptName("MurderTwistBuriedGem")
    S.RemoveFromRumbleList(buriedGem)
end

function Main(quest)
    quest:AddEntityBinding("MurderTwistLeader",             "MurderTwist/Entities/MurderTwistLeader")
    quest:AddEntityBinding("MurderTwistBrotherYounger",     "MurderTwist/Entities/MurderTwistBrotherYounger")
    quest:AddEntityBinding("MurderTwistBrother",            "MurderTwist/Entities/MurderTwistBrother")
    quest:AddEntityBinding("MurderTwistBrotherOlder",       "MurderTwist/Entities/MurderTwistBrotherOlder")
    quest:AddEntityBinding("MurderTwistBrotherFriend",      "MurderTwist/Entities/MurderTwistBrotherFriend")
    quest:AddEntityBinding("MurderTwistBrotherOlderFriend", "MurderTwist/Entities/MurderTwistBrotherOlderFriend")
    quest:AddEntityBinding("MurderTwistBuriedGem",          "MurderTwist/Entities/MurderTwistBuriedGem")
    quest:FinalizeEntityBindings()

    quest:CreateThread("MagicRuneProcess")
    quest:CreateThread("GemsFoundProcess")
end
