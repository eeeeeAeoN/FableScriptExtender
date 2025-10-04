#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <memory>
#include <map>

// Forward declarations
class LuaQuestHost;
class LuaQuestState;

// This is the VTable for the C++ script host that wraps our Lua entity scripts.
extern void* g_LuaEntityHostVTable[];

class LuaEntityHost {
public:
    // [FIX] The class layout now matches the game's 28-byte CEntityScriptBase structure.
    // This is the object the game engine will interact with directly.
    // --- Game's Expected Layout (First 28 bytes) ---
    void** pVTable;
    CGameScriptInterfaceBase* pInterface;
    CScriptThing m_Me;
    LuaQuestHost* m_pParentHost; // This is the pParentScript
    CScriptDataBase* pData;

    // --- Custom Data (Immediately follows the game's struct) ---
    std::string m_scriptName;
    sol::environment m_env;
    LuaQuestState* m_pQuestState; // A borrowed pointer

    // --- Game's Virtual Interface ---
    void Destructor(bool bDelete);
    void Main();
    void Init();
    void OnPersist_Stub(void* pCtx);
    CScriptBase_Retail* GetParentScript_Stub(); // [FIX] Added for VTable compatibility.

    // --- Constructor & Destructor ---
    LuaEntityHost(CScriptDataBase* data, LuaQuestHost* parent, const CScriptThing* thing, const std::string& scriptName);
    ~LuaEntityHost();

    // --- Public Accessors ---
    const std::string& GetScriptName() const;
};