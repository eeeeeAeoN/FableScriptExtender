-- AssassinChest entity script (ported from NScript::CV_AssassinAttacksScript::CAssassinChest)

local CHEST_PROXIMITY = 8.0

function Main(quest, me)
    while not quest:IsDistanceBetweenThingsUnder(me, quest:GetHero(), CHEST_PROXIMITY) do
        if not quest:NewScriptFrame() then return end
    end

    quest:PlaySoundOnThing(me, "SND_CHESTOPEN")
    quest:EntityPlayObjectAnimation(me, "CHEST_OPEN", false)

    local assassin = quest:CreateCreature("CREATURE_ASSASSIN", me:GetPos(), "ChestHidingAssassin")
    if assassin and not assassin:IsNull() then
        local hero = quest:GetHero()
        if not quest:IsObjectInThingsPossession("OBJECT_TREASURE_CLUE_3", hero) then
            quest:AddItemToContainer(assassin, "OBJECT_TREASURE_CLUE_3")
        else
            quest:AddItemToContainer(assassin, "OBJECT_FISH_CARP_MEDIUM_01")
        end
        quest:EntitySetFacingAngle(assassin, me:GetAngleXY(), true)
    end
end
