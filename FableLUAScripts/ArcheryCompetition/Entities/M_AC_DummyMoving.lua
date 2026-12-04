-- M_AC_DummyMoving entity script (ported from NScript::CV_ArcheryCompetitionScript::CM_AC_DummyMoving)

function Main(quest, me)
    local dummy = quest:CreateObjectOnEntity("OBJECT_STRAW_DUMMY_01", me, "AC_DummyMoving")
    if dummy and not dummy:IsNull() then
        dummy:SetDataString(me:GetDataString())
    end
end
