-- KillBird.lua
-- Entity script for Quest GuildTraining (CQ_GuildTrainingScript::CKillBird)

function Init(quest, me)
    local hero = quest:GetHero()
    if hero then
        quest:EntitySetThingAsEnemyOfThing(me, hero)
    end
end

function Main(quest, me)
    if not me or not me:IsAlive() then return end

    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) then return end
    end

    while me:IsAlive() and not me:IsUnconscious() do
        if not quest:NewScriptFrame(me) then
            break
        end
    end

    if me:MsgIsKilledBy("") or me:IsKilledByHero() then
        quest:SetStateBool("DisplayBirdKilledMessage", true)
        quest:SetStateInt("CurrentBirdsKilled", (quest:GetStateInt("CurrentBirdsKilled") or 0) + 1)
    end
end
