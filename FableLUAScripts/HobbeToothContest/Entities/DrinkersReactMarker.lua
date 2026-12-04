-- DrinkersReactMarker.lua
-- Entity script for DrinkersReactMarker in OrchardFarmEast (HobbeToothContest)
-- Port of NScript::CQ_HobbeToothContestScript::CDrinkersReactMarker

function Init(quest, me)
end

function Main(quest, me)
    while true do
        local hero = quest:GetHero()
        local whisper = quest:GetThingWithScriptName("Q_HobbeToothWhisper")

        local heroNear = hero and quest:IsDistanceBetweenThingsUnder(hero, me, 4.0)
        local whisperNear = whisper and not whisper:IsNull() and quest:IsDistanceBetweenThingsUnder(whisper, me, 4.0)

        if heroNear or whisperNear then
            quest:SetStateBool("DrinkingHobbesNotHit", false)
            return
        end

        if not quest:NewScriptFrame(me) then return end
    end
end
