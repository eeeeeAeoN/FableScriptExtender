-- Oracle quest script (ported from NScript::CV_OracleScript)

function Main(quest)
    quest:AddEntityBinding("VO_OracleMarker", "Oracle/Entities/VO_OracleMarker")
    quest:AddEntityBinding("VO_Woman",        "Oracle/Entities/VO_Woman")
    quest:FinalizeEntityBindings()
end
