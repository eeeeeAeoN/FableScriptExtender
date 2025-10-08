#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>

// Forward declarations
class LuaQuestHost;
class LuaQuestState;

// This is the VTable for the C++ script host that wraps our Lua entity scripts.
extern void* g_LuaEntityHostVTable[];

// This class now has the EXACT same memory layout as the game's native entity scripts.
// All complex C++/Lua data has been moved to the LuaManager.
class LuaEntityHost {
public:
    // --- Members that match the game's structure (Total size: 0x20 / 32 bytes) ---
    void** pVTable;        // 0x00
    CGameScriptInterfaceBase* pInterface;     // 0x04
    CScriptThing     m_Me;           // 0x08
    LuaQuestHost* m_pParentHost;  // 0x14
    CScriptDataBase* pData;          // 0x18
    DWORD            unknown_1C;     // 0x1C

    // --- C++ Implementation Members (Not part of the game's memory layout) ---
    bool m_bAttachedToQuest; // NEW: Flag to ensure one-time setup in Main()

    // --- Game's Virtual Interface (as non-static member functions) ---
    void Destructor(bool bDelete);
    void Main();
    void Init();
    CScriptBase_Retail* GetParentScript_Stub();
    void OnPersist_Stub(void* pCtx);
    void OnPredicateFail_Stub();
    void OnInterrupted_Stub();

    // --- Constructor & Destructor ---
    LuaEntityHost(CScriptDataBase* data, LuaQuestHost* parent, const CScriptThing* thing, const std::string& scriptName);
    ~LuaEntityHost();
};
