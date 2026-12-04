#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <memory>
#include <map>
#include <vector> 
#include "MasterQuest.h"

class LuaQuestState;
class LuaEntityAPI;
struct CScriptDataBase;

extern void* g_LuaQuestHostVTable[];

struct QuestThreadInfo {
    std::string functionName;
    std::vector<sol::object> args;
    lua_State* threadState = nullptr;
    int registryRef = LUA_NOREF;
};

constexpr int MAX_QUEST_THREADS = 64;

class LuaQuestHost {
public:
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;

    CQ_SunnyvaleMasterData* m_pMasterData;

    void* __thiscall Destructor(unsigned int flags);
    void RegisterMain();
    void Main();
    void Init();
    void OnPersist(void* pCtx);

    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    ~LuaQuestHost();

    const std::string& GetScriptName() const;
    LuaQuestState* GetQuestState() { return m_pQuestState.get(); }
    sol::environment& GetEnvironment() { return m_env; }
    sol::state* GetLuaState() { return m_pLuaState.get(); }
    std::shared_ptr<LuaEntityAPI> GetEntityAPI() const { return m_pEntityAPI; }

    CQ_SunnyvaleMasterData* GetMasterData() { return m_pMasterData; }

    void SetMasterData(CScriptDataBase* pdata);

    void CreateThread(const std::string& luaFunctionName, const std::string& regionName, const std::vector<sol::object>& args);

    template<int N> void ThreadRunner();

    void CleanupThreads();

private:
    std::string m_scriptName;
    std::unique_ptr<LuaQuestState> m_pQuestState;
    std::unique_ptr<sol::state> m_pLuaState;
    std::shared_ptr<LuaEntityAPI> m_pEntityAPI;
    sol::environment m_env;

    lua_State* m_mainThreadState = nullptr;
    int m_mainThreadRef = LUA_NOREF;

    bool m_activeSlots[MAX_QUEST_THREADS] = { false };
    std::map<int, QuestThreadInfo> m_threads;
};