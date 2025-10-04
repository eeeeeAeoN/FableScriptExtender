#pragma once
#include <sol/sol.hpp> 
#include <string>
#include <map>

// Forward declarations to avoid circular includes.
struct CScriptThing;
class LuaQuestState;

// Singleton class to manage the global Lua state and API bindings.
class LuaManager {
public:
    static LuaManager& GetInstance();
    void Initialize();
    sol::state& GetLuaState();

    void RegisterEntityParent(const std::string& childScriptName, LuaQuestState* parentState);
    LuaQuestState* GetEntityParent(const std::string& childScriptName);

private:
    LuaManager() = default;
    ~LuaManager() = default;
    LuaManager(const LuaManager&) = delete;
    LuaManager& operator=(const LuaManager&) = delete;

    sol::state m_lua;

    std::map<std::string, LuaQuestState*> m_entityScriptParentMap;
};

