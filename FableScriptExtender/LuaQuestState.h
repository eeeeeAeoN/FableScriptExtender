#pragma once
#include <sol/sol.hpp>
#include <string>
#include <map>
#include "FableAPI.h"

// Forward declaration to break the circular dependency between Host and State.
struct LuaQuestHost;

// This class is the C++ "brain" and "memory" for a single Lua quest instance.
// An instance of this class is created for each quest and passed to Lua.
class LuaQuestState {
public:
    LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface);

    // --- Core API exposed to Lua ---
    void Log(const std::string& message);
    void CreateThread(const std::string& luaFunctionName);
    void ShowMessage(const std::string& message, float duration);
    void Wait(float seconds);

    // --- Restored Game API Functions ---
    sol::object GetHero(const sol::this_state& s);
    void CreateEffectOnThing(const std::string& effectName, sol::object pTarget, const std::string& boneName);

    // --- State Management API for Lua ---
    sol::object GetStateValue(const std::string& key, const sol::this_state& s);
    void SetStateValue(const std::string& key, const sol::object& value);

private:
    std::map<std::string, sol::object> m_state; // The map that holds the quest's variables.
    LuaQuestHost* m_pParentHost; // Pointer back to the CScriptBase object.
    CGameScriptInterfaceBase* m_pGameInterface; // Safe, instance-specific pointer to the game API.
};

