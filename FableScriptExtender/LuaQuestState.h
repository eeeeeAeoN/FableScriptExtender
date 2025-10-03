#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <map>

// Forward declarations
class LuaQuestHost;

class LuaQuestState {
public:
    LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface);

    // --- Core Methods for Lua ---
    void Log(const std::string& message);
    void CreateThread(const std::string& luaFunctionName);
    void Wait(float seconds);

    // --- Game API Wrappers ---
    void* GetHero();
    void CreateEffectOnThing(const std::string& effectName, void* pTarget, const std::string& boneName);
    void ShowMessage(const std::string& message, float duration);

    // --- State Management ---
    sol::object GetStateValue(const std::string& key, sol::this_state s);
    void SetStateValue(const std::string& key, sol::object value);

private:
    LuaQuestHost* m_pParentHost;
    CGameScriptInterfaceBase* m_pGameInterface;
    std::map<std::string, sol::object> m_state;
};

