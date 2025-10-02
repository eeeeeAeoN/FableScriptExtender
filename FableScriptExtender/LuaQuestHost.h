#pragma once

#include "FableAPI.h"
#include <string>
#include <map>

// This struct is the C++ host for our Lua-based quest scripts.
// It mimics the structure of native Fable scripts.
struct LuaQuestHost {
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    class CScriptDataBase* pData;
    std::string m_scriptName;

    // Members for thread management
    std::map<int, std::string> m_threadFunctions;
    int m_threadCount;

    // --- Constructor & VTable Functions ---
    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    static void* operator new(size_t size) { return Game_malloc(size); }
    static void operator delete(void* p) {}

    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init_Stub();
    void OnPersist_Stub(void* pPersistContext);

    // --- Threading API ---
    void CreateThread(const std::string& luaFunctionName);

    // This is the template for the functions that will be called by the game engine for each thread.
    template<int N> void ThreadRunner();
};
