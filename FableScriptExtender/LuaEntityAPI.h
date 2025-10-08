#pragma once
#include "FableAPI.h"
#include <string>

// Forward declaration
class CGameScriptInterfaceBase;
class LuaEntityHost; // Forward declare to remove circular dependency

class LuaEntityAPI {
public:
    void SetGameInterface(CGameScriptInterfaceBase* pInterface);

    bool IsTalkedToByHero(CScriptThing* pMe);

    // THE FIX: Reverted to the simple signature. No Host pointer needed.
    void SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey);

    std::string GetDataString(CScriptThing* pMe);

    void TakeExclusiveControl(CScriptThing* pMe);

private:
    CGameScriptInterfaceBase* m_pGameInterface = nullptr;
};

