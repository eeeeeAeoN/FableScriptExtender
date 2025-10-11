#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <memory>
#include <map>
#include <vector> // <-- ADD THIS INCLUDE

// Forward declarations
class LuaQuestState;
struct CScriptDataBase;

// This is the VTable for the C++ script host that wraps our Lua quest scripts.
extern void* g_LuaQuestHostVTable[];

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
    void OnPersist(void* pCtx);

    // --- Constructor & Destructor ---
    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    ~LuaQuestHost();

    // --- Public Accessors ---
    const std::string& GetScriptName() const;
    LuaQuestState* GetQuestState() { return m_pQuestState.get(); }

    // --- Threading ---
    // NEW
    void CreateThread(const std::string& luaFunctionName, const std::string& regionName, sol::variadic_args args);

    template<int N> void ThreadRunner();

private:
    std::string m_scriptName;
    std::unique_ptr<LuaQuestState> m_pQuestState;
    sol::environment m_env;

    // --- Threading Members ---
    int m_threadCount;
    std::map<int, std::string> m_threadFunctions;
    // ADD THIS MAP to store arguments for each thread
    std::map<int, std::vector<sol::object>> m_threadArgs;
};