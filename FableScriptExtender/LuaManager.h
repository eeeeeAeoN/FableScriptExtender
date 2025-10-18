#pragma once
#include "FableAPI.h"
#include <sol/sol.hpp> 
#include <string>
#include <map>
#include "LuaEntityAPI.h" 
#include <variant>
#include <mutex>

class LuaQuestState;
class LuaEntityHost;

struct EntityScriptData {
    std::string scriptName;
    LuaQuestState* pQuestState;
    sol::environment env;
    sol::protected_function luaMain; // Cached for performance
    bool errorLogged = false;
};

class LuaManager {
public:
    static LuaManager& GetInstance();
    void Initialize();
    sol::state& GetLuaState();
    void Shutdown();
    void Reinitialize(); // NEW: Full reinit with fresh Lua state
    void ClearAllEntityData();
    bool IsInitialized() const { return m_initialized; }

    void RegisterEntityScriptData(LuaEntityHost* pHost, const std::string& scriptName, LuaQuestState* pQuestState);
    void UnregisterEntityScriptData(LuaEntityHost* pHost);
    EntityScriptData* GetEntityScriptData(LuaEntityHost* pHost);

    // --- NEW PUBLIC GLOBAL STATE FUNCTIONS ---
    void SetGlobalStateBool(const std::string& key, bool value);
    void SetGlobalStateInt(const std::string& key, int value);
    void SetGlobalStateString(const std::string& key, const std::string& value);
    int GetGlobalStateInt(const std::string& key);
    bool GetGlobalStateBool(const std::string& key);
    std::string GetGlobalStateString(const std::string& key);

private:
    LuaManager() : m_lua() {}
    ~LuaManager() = default;
    LuaManager(const LuaManager&) = delete;
    LuaManager& operator=(const LuaManager&) = delete;

    sol::state m_lua;
    LuaEntityAPI m_entityAPI;

    std::map<LuaEntityHost*, EntityScriptData> m_entityScriptDataMap;

    std::map<std::string, std::variant<bool, int, std::string>> m_globalState;
    std::mutex m_globalStateMutex;
    bool m_initialized = false;
};