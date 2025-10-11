#include "LuaManager.h"
#include "LuaQuestState.h" 
#include "FableAPI.h" 
#include "LuaEntityHost.h"
#include "LuaEntityAPI.h"
#include "GameInterface.h"
#include <sstream>

// Private constructor for singleton
LuaManager::LuaManager() {}

void LuaManager::Initialize() {
    LogToFile("--- Initializing LuaManager ---");

    m_lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table);

    m_entityAPI.SetGameInterface(g_pDSTGame ? *g_pDSTGame : nullptr);

    auto cscriptThing_type = m_lua.new_usertype<CScriptThing>("CScriptThing");

    cscriptThing_type["IsTalkedToByHero"] = [&](CScriptThing* pMe) { return m_entityAPI.IsTalkedToByHero(pMe); };
    cscriptThing_type["SpeakAndWait"] = [&](CScriptThing* pMe, const std::string& dialogueKey) { m_entityAPI.SpeakAndWait(pMe, dialogueKey); };
    cscriptThing_type["GetDataString"] = [&](CScriptThing* pMe) { return m_entityAPI.GetDataString(pMe); };
    cscriptThing_type["TakeExclusiveControl"] = [&](CScriptThing* pMe) { m_entityAPI.TakeExclusiveControl(pMe); };
    cscriptThing_type["SetReadableText"] = [&](CScriptThing* pMe, const std::string& textTag) { m_entityAPI.SetReadableText(pMe, textTag); };
    cscriptThing_type["IsKilledByHero"] = [&](CScriptThing* pMe) { return m_entityAPI.IsKilledByHero(pMe); };

    // Bind the new function so Lua scripts can call Me:MakeBehavioral()
    cscriptThing_type["MakeBehavioral"] = [&](CScriptThing* pMe) { m_entityAPI.MakeBehavioral(pMe); };


    auto questState_type = m_lua.new_usertype<LuaQuestState>("Quest", sol::constructors<LuaQuestState(LuaQuestHost*, CGameScriptInterfaceBase*)>());

    // Bind core methods
    questState_type["Log"] = &LuaQuestState::Log;
    questState_type["CreateThread"] = sol::overload(
        // Case 1: User provides function name and region
        [](LuaQuestState& self, const std::string& func, const std::string& region) { self.CreateThread(func, region); },
        // Case 2: User only provides function name (defaults to "Class")
        [](LuaQuestState& self, const std::string& func) { self.CreateThread(func); }
    );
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
    questState_type["CompleteQuest"] = &LuaQuestState::CompleteQuest;
    questState_type["DeactivateQuest"] = &LuaQuestState::DeactivateQuest;

    // BIND CUTSCENE FUNCTIONS
    questState_type["Pause"] = &LuaQuestState::Pause;
    questState_type["PlayCutscene"] = &LuaQuestState::PlayCutscene;
    questState_type["FixMovieSequenceCamera"] = &LuaQuestState::FixMovieSequenceCamera;
    questState_type["PauseAllNonScriptedEntities"] = &LuaQuestState::PauseAllNonScriptedEntities;

    // BINDING
    questState_type["AddEntityBinding"] = &LuaQuestState::AddEntityBinding;
    questState_type["FinalizeEntityBindings"] = &LuaQuestState::FinalizeEntityBindings;

    questState_type["SetCreatureGeneratorsEnabled"] = &LuaQuestState::SetCreatureGeneratorsEnabled;
    questState_type["IsObjectInHeroPossession"] = &LuaQuestState::IsObjectInHeroPossession;

    // Bind state management
    questState_type["GetStateValue"] = &LuaQuestState::GetStateValue;
    questState_type["SetStateValue"] = &LuaQuestState::SetStateValue;

    questState_type["PersistTransferBool"] = &LuaQuestState::PersistTransferBool;

    LogToFile("    'Quest' and 'CScriptThing' usertypes created and bound in Lua.");
    LogToFile("    'CPersistContext' usertype created and bound in Lua.");
}

LuaManager& LuaManager::GetInstance() {
    static LuaManager instance;
    return instance;
}

sol::state& LuaManager::GetLuaState() {
    return m_lua;
}

void LuaManager::RegisterEntityScriptData(LuaEntityHost* pHost, const std::string& scriptName, LuaQuestState* pQuestState) {
    std::stringstream ss;
    ss << "    [LuaManager] Registered entity script data for host at 0x" << std::hex << (DWORD)pHost;
    LogToFile(ss.str());

    m_entityScriptDataMap[pHost] = EntityScriptData{
        scriptName,
        pQuestState,
        sol::environment(m_lua, sol::create, m_lua.globals()),
        sol::protected_function(),
        false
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
        return &it->second;
    }
    return nullptr;
}