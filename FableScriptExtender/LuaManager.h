#pragma once
#include <sol/sol.hpp> 
#include <string>

// Forward declarations to avoid circular includes.
// Using 'struct' consistently to resolve compiler warnings.
struct CScriptThing;

// Singleton class to manage the global Lua state and API bindings.
class LuaManager {
public:
    static LuaManager& GetInstance();
    void Initialize();
    sol::state& GetLuaState();

private:
    LuaManager() = default;
    ~LuaManager() = default;
    LuaManager(const LuaManager&) = delete;
    LuaManager& operator=(const LuaManager&) = delete;

    sol::state m_lua;
};

