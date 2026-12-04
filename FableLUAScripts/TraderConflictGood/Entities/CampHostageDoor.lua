-- CampHostageDoor entity script (ported from NScript::CQ_TraderConflictGoodScript::CCampHostageDoor)

function Main(quest, me)
    quest:CloseDoor(me)
    while not me:MsgIsUsedByHero() do
        if not quest:NewScriptFrame() then return end
    end
    quest:OpenDoor(me)
    TraderConflictGoodState.OpenedCage = true
end
