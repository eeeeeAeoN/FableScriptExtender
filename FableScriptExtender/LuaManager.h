#pragma once
#include "FableAPI.h"
#include <sol/sol.hpp> 
#include <string>
#include <map>
#include "LuaEntityAPI.h" 
#include <variant>
#include <mutex>

class LuaQuestHost;
class LuaQuestState;
class LuaEntityHost;
struct CPersistContext;

struct EntityScriptData {
    sol::state* pLuaState = nullptr;      // Non-owning pointer to parent LuaQuestHost's VM
    LuaQuestHost* pParentHost = nullptr;  // Owning parent quest host
    lua_State* threadState = nullptr;     // Dedicated coroutine stack for Init()/Main()
    int threadRef = LUA_NOREF;            // Registry ref pinning threadState on parent mainL
    std::string scriptName;
    LuaQuestState* pQuestState = nullptr;
    sol::environment env;                 // Per-entity env with __index = parentQuestEnv (NO __newindex)
    bool errorLogged = false;
};

class LuaManager {
public:
    static LuaManager& GetInstance();
    void Initialize();
    void Shutdown();
    void Reinitialize();
    void ClearAllEntityData();
    bool IsInitialized() const { return m_initialized; }

    std::shared_ptr<LuaEntityAPI> RegisterBindingsInState(sol::state& lua);

    void RegisterEntityScriptData(LuaEntityHost* pHost, const std::string& scriptName, LuaQuestHost* pParentQuest);
    void UnregisterEntityScriptData(LuaEntityHost* pHost);
    void UnregisterEntitiesForParent(LuaQuestHost* pParentQuest);
    EntityScriptData* GetEntityScriptData(LuaEntityHost* pHost);

    void SetGlobalStateBool(const std::string& key, bool value);
    void SetGlobalStateInt(const std::string& key, int value);
    void SetGlobalStateString(const std::string& key, const std::string& value);
    void SetGlobalStateTable(const std::string& key, const std::map<std::string, double>& value);
    int GetGlobalStateInt(const std::string& key);
    bool GetGlobalStateBool(const std::string& key);
    std::string GetGlobalStateString(const std::string& key);
    std::map<std::string, double> GetGlobalStateTable(const std::string& key);

private:
    LuaManager() {}
    ~LuaManager() = default;
    LuaManager(const LuaManager&) = delete;
    LuaManager& operator=(const LuaManager&) = delete;

    std::map<LuaEntityHost*, EntityScriptData> m_entityScriptDataMap;

    std::map<std::string, std::variant<bool, int, std::string>> m_globalState;
    std::map<std::string, std::map<std::string, double>> m_globalStateTables;
    bool m_initialized = false;
};