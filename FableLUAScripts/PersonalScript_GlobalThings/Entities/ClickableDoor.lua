-- ClickableDoor.lua
-- Entity script for ClickableDoor in PersonalScript_GlobalThings

function Init(quest, me)
end

function Main(quest, me)
    local isDoorOpen = false
    quest:CloseDoor(me)

    while quest:NewScriptFrame() do
        if me:MsgIsUsedByHero() then
            isDoorOpen = not isDoorOpen
            if isDoorOpen then
                quest:OpenDoor(me)
            else
                quest:CloseDoor(me)
            end
        end
    end
end
