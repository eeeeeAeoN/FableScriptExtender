#pragma once
#include "FableAPI.h"
#include <sol/sol.hpp> 
#include <string>
#include <map>
#include "LuaEntityAPI.h" 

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

    void RegisterEntityScriptData(LuaEntityHost* pHost, const std::string& scriptName, LuaQuestState* pQuestState);
    void UnregisterEntityScriptData(LuaEntityHost* pHost);
    EntityScriptData* GetEntityScriptData(LuaEntityHost* pHost);

private:
    LuaManager();
    ~LuaManager() = default;
    LuaManager(const LuaManager&) = delete;
    LuaManager& operator=(const LuaManager&) = delete;

    sol::state m_lua;
    LuaEntityAPI m_entityAPI;

    std::map<LuaEntityHost*, EntityScriptData> m_entityScriptDataMap;
};