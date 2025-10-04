#pragma once
#include <sol/sol.hpp> 
#include <string>
#include <map>

// Forward declarations to avoid circular includes.
struct CScriptThing;
class LuaQuestState; // [CONTEXT_FIX] Forward declare for the map

// Singleton class to manage the global Lua state and API bindings.
class LuaManager {
public:
    static LuaManager& GetInstance();
    void Initialize();
    sol::state& GetLuaState();

    // [CONTEXT_FIX] Functions to manage parent-child script relationships
    void RegisterEntityParent(const std::string& childScriptName, LuaQuestState* parentState);
    LuaQuestState* GetEntityParent(const std::string& childScriptName);

private:
    LuaManager() = default;
    ~LuaManager() = default;
    LuaManager(const LuaManager&) = delete;
    LuaManager& operator=(const LuaManager&) = delete;

    sol::state m_lua;

    // [CONTEXT_FIX] Map to link a child script name to its parent's QuestState object.
    std::map<std::string, LuaQuestState*> m_entityScriptParentMap;
};
