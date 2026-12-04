-- COE_Victim entity script for ChapelOfEvil (ported from NScript::CV_ChapelOfEvilScript::CCOE_Victim)

function Init(quest, me)
end

function Main(quest, me)
    quest:EntitySetAsAllowedToFollowHero(me, true)

    local victims = quest:GetAllThingsWithScriptName("COE_Victim")
    local acolytes = quest:GetAllThingsWithScriptName("COE_AcolyteEvil")
    local hero = quest:GetHero()

    for _, otherVictim in ipairs(victims) do
        quest:EntitySetThingAsAllyOfThing(me, hero)
        quest:EntitySetThingAsAllyOfThing(hero, me)

        if not me:IsEqualTo(otherVictim) then
            quest:EntitySetThingAsAllyOfThing(me, otherVictim)
            quest:EntitySetThingAsAllyOfThing(otherVictim, me)
        end

        for _, acolyte in ipairs(acolytes) do
            if acolyte and acolyte:IsAlive() then
                quest:EntitySetThingAsAllyOfThing(me, acolyte)
                quest:EntitySetThingAsAllyOfThing(acolyte, me)
            end
        end
    end

    while quest:NewScriptFrame() do
    end
end
