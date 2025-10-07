#pragma once
#include "FableAPI.h"
#include <string>

// Forward declaration
class CGameScriptInterfaceBase;

class LuaEntityAPI {
public:
    // --- NEW ---
    // Sets the pointer to the main game interface object
    void SetGameInterface(CGameScriptInterfaceBase* pInterface);

    // API function to check for player interaction
    bool IsTalkedToByHero(CScriptThing* pMe);

    // High-level function to handle the entire dialogue sequence
    void SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey);

    // Reads the "ScriptData" field from an entity in the map
    std::string GetDataString(CScriptThing* pMe);

    // Disables default AI to allow custom script to take over
    void TakeExclusiveControl(CScriptThing* pMe);

private:
    // CGameScriptInterface is needed for some functions
    CGameScriptInterfaceBase* m_pGameInterface = nullptr;
};

