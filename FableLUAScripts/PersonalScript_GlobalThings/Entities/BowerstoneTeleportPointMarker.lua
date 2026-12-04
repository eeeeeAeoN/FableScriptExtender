-- BowerstoneTeleportPointMarker.lua
-- Entity script for BowerstoneTeleportPointMarker in PersonalScript_GlobalThings

local TELEPORTER_ACTIVATION_DIST = 7.0
local TUTORIAL_CATEGORY_TELEPORTING = 31 -- 0x1F

function Init(quest, me)
end

function Main(quest, me)
    while true do
        local hero = quest:GetHero()
        if hero and not hero:IsNull() and quest:IsDistanceBetweenThingsUnder(me, hero, TELEPORTER_ACTIVATION_DIST) then
            break
        end
        if not quest:NewScriptFrame() then return end
    end

    if quest:DisplayTutorial(TUTORIAL_CATEGORY_TELEPORTING) then
        while not quest:MsgIsTutorialClickedPast() do
            if not quest:NewScriptFrame() then return end
        end
    end

    quest:DeactivateQuestLater("Hook_BowerstoneTeleportTutorial", 0)
end
