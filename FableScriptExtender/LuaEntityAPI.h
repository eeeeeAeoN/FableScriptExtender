#pragma once
#include "FableAPI.h"
#include <string>

// Forward declaration
class CGameScriptInterfaceBase;

class LuaEntityAPI {
public:
    void SetGameInterface(CGameScriptInterfaceBase* pInterface);

    bool IsTalkedToByHero(CScriptThing* pMe);
    void SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey);
    std::string GetDataString(CScriptThing* pMe);
    void TakeExclusiveControl(CScriptThing* pMe);

    // New function for behavioral scripts to call.
    void MakeBehavioral(CScriptThing* pMe);

    void SetReadableText(CScriptThing* pMe, const std::string& textTag);

    bool IsKilledByHero(CScriptThing* pMe);

private:
    CGameScriptInterfaceBase* m_pGameInterface = nullptr;
};