#pragma once
#include "FableAPI.h"
#include "EntityScriptingAPI.h"
#include <string>
#include "sol/sol.hpp" // <-- ADD THIS INCLUDE

// Forward declaration
class CGameScriptInterfaceBase;

class LuaEntityAPI {
public:
    void SetGameInterface(CGameScriptInterfaceBase* pInterface);

    bool IsTalkedToByHero(CScriptThing* pMe);
    void SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey, int selectionMethod = GROUP_SELECT_RANDOM_NO_REPEAT);
    std::string GetDataString(CScriptThing* pMe);
    void TakeExclusiveControl(CScriptThing* pMe);
    bool IsNull(CScriptThing* pMe);
    sol::table GetPos(CScriptThing* pMe, sol::this_state s);

    // New function for behavioral scripts to call.
    void MakeBehavioral(CScriptThing* pMe);

    void SetReadableText(CScriptThing* pMe, const std::string& textTag);

    bool IsKilledByHero(CScriptThing* pMe);

private:
    CGameScriptInterfaceBase* m_pGameInterface = nullptr;
};