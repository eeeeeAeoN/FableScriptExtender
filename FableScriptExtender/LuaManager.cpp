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

    // ADD sol::no_constructor HERE
    auto cscriptThing_type = m_lua.new_usertype<CScriptThing>("CScriptThing", sol::no_constructor);

    // This is the correct lambda-based pattern for all bindings
    cscriptThing_type["SpeakAndWait"] = sol::overload(
        // Case 1: Called the old way, Me:SpeakAndWait("key")
        [&](CScriptThing* pMe, const std::string& key) {
            m_entityAPI.SpeakAndWait(pMe, key);
        },
        // Case 2: Called the new way, Me:SpeakAndWait("key", selectionMethod)
        [&](CScriptThing* pMe, const std::string& key, int method) {
            m_entityAPI.SpeakAndWait(pMe, key, method);
        }
    );

    // ADD THIS LINE
    cscriptThing_type["IsTalkedToByHero"] = [&](CScriptThing* pMe) { return m_entityAPI.IsTalkedToByHero(pMe); };

    cscriptThing_type["IsKilledByHero"] = [&](CScriptThing* pMe) { return m_entityAPI.IsKilledByHero(pMe); };
    cscriptThing_type["SpeakAndWait"] = [&](CScriptThing* pMe, const std::string& dialogueKey) { m_entityAPI.SpeakAndWait(pMe, dialogueKey); };
    cscriptThing_type["GetDataString"] = [&](CScriptThing* pMe) { return m_entityAPI.GetDataString(pMe); };
    cscriptThing_type["TakeExclusiveControl"] = [&](CScriptThing* pMe) { m_entityAPI.TakeExclusiveControl(pMe); };
    cscriptThing_type["SetReadableText"] = [&](CScriptThing* pMe, const std::string& textTag) { m_entityAPI.SetReadableText(pMe, textTag); };
    cscriptThing_type["MakeBehavioral"] = [&](CScriptThing* pMe) { m_entityAPI.MakeBehavioral(pMe); };
    cscriptThing_type["MsgIsPresentedWithItem"] = [&](CScriptThing* pMe, sol::this_state s) { return m_entityAPI.MsgIsPresentedWithItem(pMe, s); };
    cscriptThing_type["MsgIsHitByHero"] = [&](CScriptThing* pMe) { return m_entityAPI.MsgIsHitByHero(pMe); };
    cscriptThing_type["MsgIsHitByAnySpecialAbilityFromHero"] = [&](CScriptThing* pMe) { return m_entityAPI.MsgIsHitByAnySpecialAbilityFromHero(pMe); };
    cscriptThing_type["MsgIsHitByHealLifeFromHero"] = [&](CScriptThing* pMe) { return m_entityAPI.MsgIsHitByHealLifeFromHero(pMe); };

    // CORRECT THE BINDINGS FOR IsNull and GetPos to use the same lambda pattern
    cscriptThing_type["IsNull"] = [&](CScriptThing* pMe) { return m_entityAPI.IsNull(pMe); };
    cscriptThing_type["GetPos"] = [&](CScriptThing* pMe, sol::this_state s) { return m_entityAPI.GetPos(pMe, s); };


    auto questState_type = m_lua.new_usertype<LuaQuestState>("Quest", sol::constructors<LuaQuestState(LuaQuestHost*, CGameScriptInterfaceBase*)>());

    // Bind core methods
    questState_type["Log"] = &LuaQuestState::Log;
    // REPLACE the old "CreateThread" overload with this simpler binding

    questState_type["CreateThread"] = sol::overload(
        // Case 1: User calls Quest:CreateThread("MyFunc")
        [](LuaQuestState& self, const std::string& func) {
            self.CreateThread(func, sol::lua_nil); // Pass a nil table for default options
        },
        // Case 2: User calls Quest:CreateThread("MyFunc", { region="...", args={...} })
        [](LuaQuestState& self, const std::string& func, sol::table args) {
            self.CreateThread(func, args);
        }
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
    // ADD THESE TWO BINDINGS
    questState_type["GetThing"] = &LuaQuestState::GetThing;
    questState_type["CreateCreature"] = &LuaQuestState::CreateCreature;

    // ADD ALL OF THESE NEW BINDINGS
    questState_type["EntitySetTargetable"] = &LuaQuestState::EntitySetTargetable;
    questState_type["EntityTeleportToThing"] = &LuaQuestState::EntityTeleportToThing;
    questState_type["GetHealth"] = &LuaQuestState::GetHealth;
    questState_type["EntitySetAsDrawable"] = &LuaQuestState::EntitySetAsDrawable;
    questState_type["GiveHeroObject"] = &LuaQuestState::GiveHeroObject;
    questState_type["IsDistanceBetweenThingsUnder"] = &LuaQuestState::IsDistanceBetweenThingsUnder;
    questState_type["RemoveThing"] = &LuaQuestState::RemoveThing;
    questState_type["CreateCreatureNearby"] = &LuaQuestState::CreateCreatureNearby;
    questState_type["EntitySetAllStategroupsEnabled"] = &LuaQuestState::EntitySetAllStategroupsEnabled;
    questState_type["CreateEffectAtPos"] = &LuaQuestState::CreateEffectAtPos;

    questState_type["EntitySetAsKillable"] = &LuaQuestState::EntitySetAsKillable;
    questState_type["EntitySetOpinionReactionMask"] = &LuaQuestState::EntitySetOpinionReactionMask;
    questState_type["SetThingHasInformation"] = &LuaQuestState::SetThingHasInformation;
    questState_type["EntitySetFacingAngleTowardsThing"] = &LuaQuestState::EntitySetFacingAngleTowardsThing;
    questState_type["GiveHeroYesNoQuestion"] = &LuaQuestState::GiveHeroYesNoQuestion;
    questState_type["MsgIsQuestionAnsweredYesOrNo"] = &LuaQuestState::MsgIsQuestionAnsweredYesOrNo;
    questState_type["TakeObjectFromHero"] = &LuaQuestState::TakeObjectFromHero;
    questState_type["GiveHeroGold"] = &LuaQuestState::GiveHeroGold;
    questState_type["GiveHeroMorality"] = &LuaQuestState::GiveHeroMorality;
    questState_type["GiveHeroExperience"] = &LuaQuestState::GiveHeroExperience;
    questState_type["ClearThingHasInformation"] = &LuaQuestState::ClearThingHasInformation;
    questState_type["FadeScreenOut"] = &LuaQuestState::FadeScreenOut;
    questState_type["FadeScreenIn"] = &LuaQuestState::FadeScreenIn;

    // Set shared quest state.
    questState_type["SetStateBool"] = &LuaQuestState::SetStateBool;
    questState_type["SetStateInt"] = &LuaQuestState::SetStateInt;
    questState_type["SetStateString"] = &LuaQuestState::SetStateString;
    
    // Get shared quest state.
    questState_type["GetStateInt"] = &LuaQuestState::GetStateInt;
    questState_type["GetStateBool"] = &LuaQuestState::GetStateBool;
    questState_type["GetStateString"] = &LuaQuestState::GetStateString;

    // Get master states.
    questState_type["GetMasterGameState"] = &LuaQuestState::GetMasterGameState;

    // Save states.
    questState_type["PersistTransferBool"] = &LuaQuestState::PersistTransferBool;
    questState_type["PersistTransferInt"] = &LuaQuestState::PersistTransferInt;
    questState_type["PersistTransferString"] = &LuaQuestState::PersistTransferString;
    questState_type["PersistTransferFloat"] = &LuaQuestState::PersistTransferFloat;
    questState_type["PersistTransferUInt"] = &LuaQuestState::PersistTransferUInt;

    m_lua.new_usertype<CPersistContext>("CPersistContext", sol::no_constructor);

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