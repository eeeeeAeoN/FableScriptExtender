#pragma once

#include "FableAPI.h"
#include <string>
#include <map>
#include <memory>

// Forward declaration for the state object to be held in a unique_ptr
class LuaQuestState;

// This struct is the C++ host for our Lua-based quest scripts.
struct LuaQuestHost {
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    class CScriptDataBase* pData;
    std::string m_scriptName;
    std::unique_ptr<LuaQuestState> m_pQuestState;
    std::map<int, std::string> m_threadFunctions;
    int m_threadCount;

    // --- Constructor & Destructor ---
    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    ~LuaQuestHost(); // Destructor is required for unique_ptr to an incomplete type

    static void* operator new(size_t size) { return Game_malloc(size); }
    static void operator delete(void* p) {}
    LuaQuestHost(const LuaQuestHost&) = delete;
    LuaQuestHost& operator=(const LuaQuestHost&) = delete;

    // --- VTable Functions ---
    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init();
    void OnPersist_Stub(void* pPersistContext);

    // --- Internal Threading API ---
    void CreateThread(const std::string& luaFunctionName);
    template<int N> void ThreadRunner();
};

