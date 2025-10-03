#include "LuaManager.h"
#include "LuaQuestState.h" // Include the full header

void LuaManager::Initialize() {
    LogToFile("--- Initializing LuaManager ---");

    m_lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table);

    // Create the "Quest" usertype (our toolbox)
    auto questState_type = m_lua.new_usertype<LuaQuestState>("Quest",
        // Constructor, allows lua to create it (though we won't use this)
        sol::constructors<LuaQuestState(LuaQuestHost*, CGameScriptInterfaceBase*)>()
    );

    // Bind methods to the Quest toolbox
    questState_type["Log"] = &LuaQuestState::Log;
    questState_type["CreateThread"] = &LuaQuestState::CreateThread;
    questState_type["Wait"] = &LuaQuestState::Wait;
    questState_type["GetHero"] = &LuaQuestState::GetHero;
    questState_type["CreateEffectOnThing"] = &LuaQuestState::CreateEffectOnThing;
    questState_type["ShowMessage"] = &LuaQuestState::ShowMessage;

    // Bind state management functions
    questState_type["GetStateValue"] = &LuaQuestState::GetStateValue;
    questState_type["SetStateValue"] = &LuaQuestState::SetStateValue;


    LogToFile("    'Quest' usertype created and bound in Lua.");
}

LuaManager& LuaManager::GetInstance() {
    static LuaManager instance;
    return instance;
}

sol::state& LuaManager::GetLuaState() {
    return m_lua;
}

