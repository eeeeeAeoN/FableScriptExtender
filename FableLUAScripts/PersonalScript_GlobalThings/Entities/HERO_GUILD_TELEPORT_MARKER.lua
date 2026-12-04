-- HERO_GUILD_TELEPORT_MARKER.lua
-- Entity script for HERO_GUILD_TELEPORT_MARKER in PersonalScript_GlobalThings

function Init(quest, me)
end

function Main(quest, me)
    if quest:IsTeleporterActive(me) then
        return
    end

    while quest:NewScriptFrame() do
        if quest:IsRegionLoaded("LookoutPoint") then
            local hero = quest:GetHero()
            if hero and not hero:IsNull() and quest:IsObjectInThingsPossession("OBJECT_GUILD_SEAL_1", hero) then
                quest:SetTeleporterAsActive(me, true)
                return
            end
        end
    end
end
