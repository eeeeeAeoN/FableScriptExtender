#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <memory>
#include <map>

// Forward declarations to break circular dependencies
class LuaQuestState;

class LuaQuestHost {
public:
    // --- Game's Virtual Interface ---
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    CScriptDataBase* pData;
    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init();
    void OnPersist_Stub(void* pCtx);

    // --- Constructor & Destructor ---
    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    ~LuaQuestHost();

    // --- Public Accessors ---
    const std::string& GetScriptName() const;

    // --- Threading ---
    void CreateThread(const std::string& luaFunctionName);
    template<int N> void ThreadRunner();

private:
    std::string m_scriptName;
    // [CONTEXT_FIX] Use a raw pointer, as we might be borrowing it from a parent
    LuaQuestState* m_pQuestState;
    // [CONTEXT_FIX] Flag to track if we need to delete the pointer in the destructor
    bool m_bOwnsQuestState;
    sol::environment m_env;

    // --- Threading Members ---
    int m_threadCount;
    std::map<int, std::string> m_threadFunctions;
};
