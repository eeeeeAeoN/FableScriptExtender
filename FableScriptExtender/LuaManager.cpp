#include "LuaManager.h"
#include "LuaQuestState.h" 
#include "FableAPI.h" // [ENTITY_SYSTEM] Include for CScriptThing

void LuaManager::Initialize() {
    LogToFile("--- Initializing LuaManager ---");

    m_lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table);

    // [ENTITY_SYSTEM] Bind the CScriptThing type so Lua can use it
    auto cscriptThing_type = m_lua.new_usertype<CScriptThing>("CScriptThing");
    // We will add methods like :SetHealth() here later. For now, just binding the type is enough.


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

    // [BINDING] Bind the new entity script functions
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

void LuaManager::RegisterEntityParent(const std::string& childScriptName, LuaQuestState* parentState) {
    m_entityScriptParentMap[childScriptName] = parentState;
}

LuaQuestState* LuaManager::GetEntityParent(const std::string& childScriptName) {
    if (m_entityScriptParentMap.count(childScriptName)) {
        return m_entityScriptParentMap[childScriptName];
    }
    return nullptr;
}

