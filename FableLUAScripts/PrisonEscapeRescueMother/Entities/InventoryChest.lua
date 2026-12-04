-- InventoryChest.lua
-- Entity script for InventoryChest in Q_PrisonEscapeRescueMother
-- Ported from NScript::CQ_PrisonEscapeRescueMotherScript::CInventoryChest

function Main(quest, me)
    if not me:IsAlive() then return end
    if not PrisonEscapeRescueMotherState.HeroHasFoundWeapons then
        quest:CloseChest(me)
        quest:AddItemToContainer(me, "OBJECT_HERO_EQUIPMENT_BAG")
    end
end
