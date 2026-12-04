-- SpeedFriend.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CSpeedFriend)

function Init(quest, me)
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end

    while not me:AcquireControl(5) do
        if not quest:NewScriptFrame(me) then return end
    end

    quest:SetIsPushableByHero(me, false)

    while me:IsAlive() and not me:IsUnconscious() do
        if not quest:NewScriptFrame(me) then return end
    end
end
