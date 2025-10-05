#include "LuaManager.h"
#include "LuaQuestState.h" 
#include "FableAPI.h" 
#include "LuaEntityHost.h" // Include full header
#include <sstream>

// Private constructor for singleton
LuaManager::LuaManager() {}

void LuaManager::Initialize() {
    LogToFile("--- Initializing LuaManager ---");

    m_lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table);

    // Bind CScriptThing so Lua scripts can receive it as an object
    auto cscriptThing_type = m_lua.new_usertype<CScriptThing>("CScriptThing");
    // (Methods for CScriptThing can be added here later)

    // Bind LuaQuestState, which is the main API object for Lua scripts
    auto questState_type = m_lua.new_usertype<LuaQuestState>("Quest",
        sol::constructors<LuaQuestState(LuaQuestHost*, CGameScriptInterfaceBase*)>()
    );

    // Bind core methods
    questState_type["Log"] = &LuaQuestState::Log;
    questState_type["CreateThread"] = &LuaQuestState::CreateThread;
    questState_type["Wait"] = &LuaQuestState::Wait;
    questState_type["GetHero"] = &LuaQuestState::GetHero;
    questState_type["CreateEffectOnThing"] = &LuaQuestState::CreateEffectOnThing;
    questState_type["ShowMessage"] = &LuaQuestState::ShowMessage;

    // BIND QUEST FUNCTIONS
    questState_type["AddQuestRegion"] = &LuaQuestState::AddQuestRegion;
    questState_type["IsRegionLoaded"] = &LuaQuestState::IsRegionLoaded;
    questState_type["ActivateQuest"] = &LuaQuestState::ActivateQuest;
    questState_type["AddQuestCard"] = &LuaQuestState::AddQuestCard;
    questState_type["GiveQuestCardDirectly"] = &LuaQuestState::GiveQuestCardDirectly;
    questState_type["SetQuestGoldReward"] = &LuaQuestState::SetQuestGoldReward;
    questState_type["SetQuestRenownReward"] = &LuaQuestState::SetQuestRenownReward;
    questState_type["SetQuestCardObjective"] = &LuaQuestState::SetQuestCardObjective;
    questState_type["KickOffQuestStartScreen"] = &LuaQuestState::KickOffQuestStartScreen;
    questState_type["GetActiveQuestName"] = &LuaQuestState::GetActiveQuestName;

    // BIND CUTSCENE FUNCTIONS
    questState_type["Pause"] = &LuaQuestState::Pause;
    questState_type["PlayCutscene"] = &LuaQuestState::PlayCutscene;
    questState_type["FixMovieSequenceCamera"] = &LuaQuestState::FixMovieSequenceCamera;
    questState_type["PauseAllNonScriptedEntities"] = &LuaQuestState::PauseAllNonScriptedEntities;

    // BIND ENTITY SCRIPT FUNCTIONS
    questState_type["AddEntityBinding"] = &LuaQuestState::AddEntityBinding;
    questState_type["FinalizeEntityBindings"] = &LuaQuestState::FinalizeEntityBindings;

    // Bind state management
    questState_type["GetStateValue"] = &LuaQuestState::GetStateValue;
    questState_type["SetStateValue"] = &LuaQuestState::SetStateValue;

    LogToFile("    'Quest' and 'CScriptThing' usertypes created and bound in Lua.");
}

LuaManager& LuaManager::GetInstance() {
    static LuaManager instance;
    return instance;
}

sol::state& LuaManager::GetLuaState() {
    return m_lua;
}

// --- Entity Script Data Management Implementation ---

void LuaManager::RegisterEntityScriptData(LuaEntityHost* pHost, const std::string& scriptName, LuaQuestState* pQuestState) {
    std::stringstream ss;
    ss << "    [LuaManager] Registered entity script data for host at 0x" << std::hex << (DWORD)pHost;
    LogToFile(ss.str());

    // Create a new entry in the map for the given host pointer.
    // This populates the EntityScriptData struct with all the complex objects
    // needed for the script to run.
    m_entityScriptDataMap[pHost] = EntityScriptData{
        scriptName,
        pQuestState,
        sol::environment(m_lua, sol::create, m_lua.globals()),
        sol::protected_function(), // luaMain starts as invalid
        false // errorLogged starts as false
    };
}

void LuaManager::UnregisterEntityScriptData(LuaEntityHost* pHost) {
    std::stringstream ss;
    ss << "    [LuaManager] Unregistered entity script data for host at 0x" << std::hex << (DWORD)pHost;
    LogToFile(ss.str());
    m_entityScriptDataMap.erase(pHost);
}

EntityScriptData* LuaManager::GetEntityScriptData(LuaEntityHost* pHost) {
    auto it = m_entityScriptDataMap.find(pHost);
    if (it != m_entityScriptDataMap.end()) {
        // Return a pointer to the found data struct
        return &it->second;
    }
    return nullptr;
}

