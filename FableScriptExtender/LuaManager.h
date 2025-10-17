#pragma once
#include "FableAPI.h"
#include <sol/sol.hpp> 
#include <string>
#include <map>
#include "LuaEntityAPI.h" 

// Forward declarations to avoid circular includes.
class LuaQuestState;
class LuaEntityHost; // Forward declare the host class

// This struct holds all the C++/Lua-specific data for an entity script.
// This keeps the LuaEntityHost class itself a simple, binary-compatible object.
struct EntityScriptData {
    std::string scriptName;
    LuaQuestState* pQuestState;
    sol::environment env;
    sol::protected_function luaMain; // Cached for performance
    bool errorLogged = false;
};

// Singleton class to manage the global Lua state and API bindings.
class LuaManager {
public:
    static LuaManager& GetInstance();
    void Initialize();
    sol::state& GetLuaState();

    // --- Entity Script Data Management ---
    // These functions now correctly manage the lifecycle of entity script data.
    void RegisterEntityScriptData(LuaEntityHost* pHost, const std::string& scriptName, LuaQuestState* pQuestState);
    void UnregisterEntityScriptData(LuaEntityHost* pHost);
    EntityScriptData* GetEntityScriptData(LuaEntityHost* pHost);

private:
    LuaManager(); // Constructor is now private for singleton pattern
    ~LuaManager() = default;
    LuaManager(const LuaManager&) = delete;
    LuaManager& operator=(const LuaManager&) = delete;

    sol::state m_lua;
    LuaEntityAPI m_entityAPI;

    // This map is the core of the new system, associating a lightweight C++ host
    // with its complex Lua data.
    std::map<LuaEntityHost*, EntityScriptData> m_entityScriptDataMap;
};