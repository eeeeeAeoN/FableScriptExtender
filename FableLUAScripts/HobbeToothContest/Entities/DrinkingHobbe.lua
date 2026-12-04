-- DrinkingHobbe.lua
-- Entity script for DrinkingHobbe in OrchardFarmEast (HobbeToothContest)
-- Port of NScript::CQ_HobbeToothContestScript::CDrinkingHobbe

function Init(quest, me)
end

function Main(quest, me)
    if not quest:NewScriptFrame(me) or not me:IsAlive() then return end

    while not me:AcquireControl(4) do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then return end
    end

    while quest:GetStateBool("DrinkingHobbesNotHit") do
        if not quest:NewScriptFrame(me) or not me:IsAlive() then
            me:ReleaseControl()
            return
        end
        if me:MsgIsHitBy("") then
            quest:SetStateBool("DrinkingHobbesNotHit", false)
        end
    end

    local hero = quest:GetHero()
    local whisper = quest:GetThingWithScriptName("Q_HobbeToothWhisper")
    local heroDist = hero and quest:GetDistanceBetweenThings(me, hero) or 1000000.0
    local whisperDist = (whisper and not whisper:IsNull() and whisper:IsAlive())
        and quest:GetDistanceBetweenThings(me, whisper) or 1000000.0

    if heroDist <= whisperDist then
        if hero then
            quest:GiveThingBestEnemyTarget(me, hero)
        end
    elseif whisper and not whisper:IsNull() then
        quest:GiveThingBestEnemyTarget(me, whisper)
    end

    me:ReleaseControl()

    while me:IsAlive() do
        if not quest:NewScriptFrame(me) then return end
    end
end
