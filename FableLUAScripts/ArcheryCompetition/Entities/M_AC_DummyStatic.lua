-- M_AC_DummyStatic entity script (ported from NScript::CV_ArcheryCompetitionScript::CM_AC_DummyStatic)

function Main(quest, me)
    local dummy = quest:CreateObjectOnEntity("OBJECT_STRAW_DUMMY_01", me, "AC_DummyStatic")
    if dummy and not dummy:IsNull() then
        dummy:SetDataString(me:GetDataString())
        local playerRing = quest:GetThingWithScriptName("AC_PlayerRing")
        if playerRing and not playerRing:IsNull() then
            quest:EntitySetFacingAngleTowardsThing(dummy, playerRing, false)
        end
    end
end
