#include "LuaManager.h"
#include "FableAPI.h"
#include "GameInterface.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"

LuaManager& LuaManager::GetInstance() {
    static LuaManager instance;
    return instance;
}

sol::state& LuaManager::GetLuaState() {
    return m_lua;
}

void LuaManager::Initialize() {
    LogToFile("--- Initializing LuaManager ---");
    m_lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table);

    // --- Create the usertype for our Quest State object ---
    auto questState_type = m_lua.new_usertype<LuaQuestState>("Quest");

    // Bind the explicit getter and setter for the state map.
    questState_type["GetStateValue"] = &LuaQuestState::GetStateValue;
    questState_type["SetStateValue"] = &LuaQuestState::SetStateValue;

    // Bind the API functions as methods of the Quest object.
    questState_type["Log"] = &LuaQuestState::Log;
    questState_type["CreateThread"] = &LuaQuestState::CreateThread;
    questState_type["ShowMessage"] = &LuaQuestState::ShowMessage;
    questState_type["Wait"] = &LuaQuestState::Wait;

    // --- Bind the restored functions ---
    questState_type["GetHero"] = &LuaQuestState::GetHero;
    questState_type["CreateEffectOnThing"] = &LuaQuestState::CreateEffectOnThing;

    LogToFile("    'Quest' usertype created and bound in Lua.");

    // --- Global functions for simple, non-quest-related debugging ---
    m_lua.set_function("GlobalLog", [](const std::string& message) {
        LogToFile("[LUA-GLOBAL] " + message);
        });
}

