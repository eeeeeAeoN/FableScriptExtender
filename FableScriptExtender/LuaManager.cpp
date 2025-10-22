#include "LuaManager.h"
#include "LuaQuestState.h" 
#include "FableAPI.h" 
#include "LuaEntityHost.h"
#include "LuaEntityAPI.h"
#include "GameInterface.h"
#include <sstream>

void ReleaseScriptThing(CScriptThing* thing) {
    if (!thing) return;

    if (thing->pImp.Info) {
        // Only log and decrement if the count is positive
        if (thing->pImp.Info->RefCount > 0) {
            // Optional: Log before decrementing
            // LogToFile("Decrementing RefCount for CScriptThing* 0x"
            //    + std::to_string(reinterpret_cast<uintptr_t>(thing))
            //    + ". Current: " + std::to_string(thing->pImp.Info->RefCount));

            thing->pImp.Info->RefCount--; // Just decrement

            // Optional: Log after decrementing
            // LogToFile("  New RefCount: " + std::to_string(thing->pImp.Info->RefCount));

        }
        else {
            // This case should ideally not happen if everything is balanced
            LogToFile("!!! WARNING: Tried to decrement RefCount for CScriptThing* 0x"
                + std::to_string(reinterpret_cast<uintptr_t>(thing))
                + " but it was already 0 during GC!");
        }
        // --- DO NOT CALL DeleteFunc ---
        // --- DO NOT CALL Game_free ---
    }
    else {
        // If there's no Info block, we can't decrement anything. Log it.
        LogToFile("!!! WARNING: Releasing CScriptThing* 0x"
            + std::to_string(reinterpret_cast<uintptr_t>(thing))
            + " with no pImp.Info block during GC. Cannot decrement ref count.");
        // --- Definitely DO NOT CALL Game_free here ---
    }
}

void LuaManager::Initialize() {
    if (m_initialized) {
        LogToFile("--- LuaManager already initialized, skipping ---");
        return;
    }

    LogToFile("--- Initializing LuaManager ---");

    m_lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table);

    m_entityAPI.SetGameInterface(g_pDSTGame ? *g_pDSTGame : nullptr);

    auto cscriptThing_type = m_lua.new_usertype<CScriptThing>("CScriptThing",
        sol::no_constructor,
        // Tell Sol2 to call this destructor when Lua GCs the pointer
        sol::meta_function::garbage_collect, [](CScriptThing* pThing) {
            if (!pThing) return;

            LogToFile("===== Lua GC: Cleaning up CScriptThing* =====");
            LogCScriptThingDetails("    Pointer being GC'd", pThing);

            // Decrement the ref count (the game manages the actual object)
            if (pThing->pImp.Info && pThing->pImp.Info->RefCount > 0) {
                pThing->pImp.Info->RefCount--;
                LogToFile("    Decremented RefCount. New value: " +
                    std::to_string(pThing->pImp.Info->RefCount));
            }

            // Free the heap allocation we made in GetThingWithScriptName
            if (Game_free) {
                Game_free(pThing);
                LogToFile("    Freed heap allocation.");
            }

            LogToFile("===== Lua GC: Cleanup complete =====");
        }
    );

    cscriptThing_type["SpeakAndWait"] = sol::overload(
        [&](CScriptThing* pMe, const std::string& key) {
            m_entityAPI.SpeakAndWait(pMe, key);
        },
        [&](CScriptThing* pMe, const std::string& key, int method) {
            m_entityAPI.SpeakAndWait(pMe, key, method);
        }
    );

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
    cscriptThing_type["IsNull"] = [&](CScriptThing* pMe) { return m_entityAPI.IsNull(pMe); };
    cscriptThing_type["GetPos"] = [&](CScriptThing* pMe, sol::this_state s) { return m_entityAPI.GetPos(pMe, s); };
    cscriptThing_type["MsgIsKilledBy"] = [&](CScriptThing* pMe, const std::string& killerName) {
        return m_entityAPI.MsgIsKilledBy(pMe, killerName);
        };

    auto questState_type = m_lua.new_usertype<LuaQuestState>("Quest", sol::constructors<LuaQuestState(LuaQuestHost*, CGameScriptInterfaceBase*)>());

    questState_type["Log"] = &LuaQuestState::Log;

    questState_type["CreateThread"] = sol::overload(
        [](LuaQuestState& self, const std::string& func) {
            self.CreateThread(func, sol::lua_nil); 
        },
        [](LuaQuestState& self, const std::string& func, sol::table args) {
            self.CreateThread(func, args);
        }
    );

    questState_type["Wait"] = &LuaQuestState::Wait;
    questState_type["GetHero"] = &LuaQuestState::GetHero;
    questState_type["CreateEffectOnThing"] = &LuaQuestState::CreateEffectOnThing;
    questState_type["ShowMessage"] = &LuaQuestState::ShowMessage;
    questState_type["ShowMessageWithButtons"] = &LuaQuestState::ShowMessageWithButtons;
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
    questState_type["Pause"] = &LuaQuestState::Pause;
    questState_type["PlayCutscene"] = &LuaQuestState::PlayCutscene;
    questState_type["FixMovieSequenceCamera"] = &LuaQuestState::FixMovieSequenceCamera;
    questState_type["PauseAllNonScriptedEntities"] = &LuaQuestState::PauseAllNonScriptedEntities;
    questState_type["AddEntityBinding"] = &LuaQuestState::AddEntityBinding;
    questState_type["FinalizeEntityBindings"] = &LuaQuestState::FinalizeEntityBindings;
    questState_type["SetCreatureGeneratorsEnabled"] = &LuaQuestState::SetCreatureGeneratorsEnabled;
    questState_type["IsObjectInHeroPossession"] = &LuaQuestState::IsObjectInHeroPossession;
    questState_type["GetThingWithScriptName"] = &LuaQuestState::GetThingWithScriptName;
    questState_type["GetThingWithUID"] = &LuaQuestState::GetThingWithUID;
    questState_type["CreateCreature"] = &LuaQuestState::CreateCreature;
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
    questState_type["SetQuestWorldMapOffset"] = &LuaQuestState::SetQuestWorldMapOffset;
    questState_type["HeroReceiveMessageFromGuildMaster"] = &LuaQuestState::HeroReceiveMessageFromGuildMaster;
    questState_type["IsLevelLoaded"] = &LuaQuestState::IsLevelLoaded;
    questState_type["OverrideMusic"] = &LuaQuestState::OverrideMusic;
    questState_type["RegisterTimer"] = &LuaQuestState::RegisterTimer;
    questState_type["SetTimer"] = &LuaQuestState::SetTimer;
    questState_type["GetTimer"] = &LuaQuestState::GetTimer;
    questState_type["GiveHeroTutorial"] = &LuaQuestState::GiveHeroTutorial;
    questState_type["SetQuestAsFailed"] = &LuaQuestState::SetQuestAsFailed;
    questState_type["StopOverrideMusic"] = &LuaQuestState::StopOverrideMusic;
    questState_type["ResetPlayerCreatureCombatMultiplier"] = &LuaQuestState::ResetPlayerCreatureCombatMultiplier;
    questState_type["SetQuestAsCompleted"] = &LuaQuestState::SetQuestAsCompleted;
    questState_type["DeactivateQuestLater"] = &LuaQuestState::DeactivateQuestLater;
    questState_type["AddRumourCategory"] = &LuaQuestState::AddRumourCategory;
    questState_type["AddNewRumourToCategory"] = &LuaQuestState::AddNewRumourToCategory;
    questState_type["AddGossipFactionToCategory"] = &LuaQuestState::AddGossipFactionToCategory;
    questState_type["GetThingWithUID"] = &LuaQuestState::GetThingWithUID;
    questState_type["GetAllThingsWithScriptName"] = &LuaQuestState::GetAllThingsWithScriptName;
    questState_type["EntitySetCutsceneBehaviour"] = &LuaQuestState::EntitySetCutsceneBehaviour;
    questState_type["CameraDefault"] = &LuaQuestState::CameraDefault;
    questState_type["GetNearestWithDefName"] = &LuaQuestState::GetNearestWithDefName;
    questState_type["EntitySetInFaction"] = &LuaQuestState::EntitySetInFaction;
    questState_type["DisplayQuestInfo"] = &LuaQuestState::DisplayQuestInfo;
    questState_type["EntityGetStockItemPrice"] = &LuaQuestState::EntityGetStockItemPrice;
    questState_type["EntitySetStockItemPrice"] = &LuaQuestState::EntitySetStockItemPrice;
    questState_type["EntitySetAsForSale"] = &LuaQuestState::EntitySetAsForSale;
    questState_type["CreateObject"] = sol::overload(
        &LuaQuestState::CreateObject,
        &LuaQuestState::CreateObjectWithRotation
    );
    questState_type["GiveHeroItem"] = &LuaQuestState::GiveHeroItem;
    questState_type["PlaySoundOnThing"] = &LuaQuestState::PlaySoundOnThing;
    questState_type["GetHeroAge"] = &LuaQuestState::GetHeroAge;
    questState_type["EntitySetAppearanceSeed"] = &LuaQuestState::EntitySetAppearanceSeed;
    questState_type["GetWorldFrame"] = &LuaQuestState::GetWorldFrame;
    questState_type["ShowOnScreenMessageWithFont"] = &LuaQuestState::ShowOnScreenMessageWithFont;
    questState_type["Play2DSound"] = &LuaQuestState::Play2DSound;
    questState_type["PlaySoundAtPos"] = &LuaQuestState::PlaySoundAtPos;
    questState_type["GetThingWithScriptNameAtRegion"] = &LuaQuestState::GetThingWithScriptNameAtRegion;

    // --- SHARED STATE BINDINGS ---
    questState_type["SetStateBool"] = &LuaQuestState::SetStateBool;
    questState_type["SetStateInt"] = &LuaQuestState::SetStateInt;
    questState_type["SetStateString"] = &LuaQuestState::SetStateString;
    questState_type["GetStateInt"] = &LuaQuestState::GetStateInt;
    questState_type["GetStateBool"] = &LuaQuestState::GetStateBool;
    questState_type["GetStateString"] = &LuaQuestState::GetStateString;
    questState_type["SetHeroGuideShowsQuestCards"] = &LuaQuestState::SetHeroGuideShowsQuestCards;

    // --- NEW GLOBAL BINDINGS ---
    questState_type["SetGlobalBool"] = &LuaQuestState::SetGlobalBool;
    questState_type["SetGlobalInt"] = &LuaQuestState::SetGlobalInt;
    questState_type["SetGlobalString"] = &LuaQuestState::SetGlobalString;
    questState_type["GetGlobalInt"] = &LuaQuestState::GetGlobalInt;
    questState_type["GetGlobalBool"] = &LuaQuestState::GetGlobalBool;
    questState_type["GetGlobalString"] = &LuaQuestState::GetGlobalString;
    
    // --- PERSISTANCE BINDINGS ---
    questState_type["GetMasterGameState"] = &LuaQuestState::GetMasterGameState;
    questState_type["PersistTransferBool"] = &LuaQuestState::PersistTransferBool;
    questState_type["PersistTransferInt"] = &LuaQuestState::PersistTransferInt;
    questState_type["PersistTransferString"] = &LuaQuestState::PersistTransferString;
    questState_type["PersistTransferFloat"] = &LuaQuestState::PersistTransferFloat;
    questState_type["PersistTransferUInt"] = &LuaQuestState::PersistTransferUInt;

    questState_type["GetThingDebugInfo"] = &LuaQuestState::GetThingDebugInfo;
    questState_type["ReleaseThing"] = &LuaQuestState::ReleaseThing;
    questState_type["LogReceivedPointer"] = &LuaQuestState::LogReceivedPointer;


    m_lua.new_usertype<CPersistContext>("CPersistContext", sol::no_constructor);

    m_initialized = true; // Set this at the END

    LogToFile("    'Quest' and 'CScriptThing' usertypes created and bound in Lua.");
    LogToFile("    'CPersistContext' usertype created and bound in Lua.");
}

void LuaManager::Shutdown() {
    LogToFile("--- Shutting down LuaManager ---");

    ClearAllEntityData();

    // Clear global state
    {
        std::lock_guard<std::mutex> lock(m_globalStateMutex);
        m_globalState.clear();
    }

    m_entityAPI.SetGameInterface(nullptr);
    m_initialized = false;

    LogToFile("--- LuaManager shutdown complete ---");
}

void LuaManager::Reinitialize() {
    LogToFile("--- Reinitializing LuaManager (full reset) ---");

    Shutdown();

    // This is key: create a completely new Lua state
    m_lua = sol::state(); // <-- This is now the only place a new state is made (besides constructor)

    m_initialized = false;
    Initialize(); // This will now use the new state we just created

    LogToFile("--- LuaManager reinitialization complete ---");
}

void LuaManager::ClearAllEntityData() {
    LogToFile("--- Clearing all entity script data ---");
    size_t count = m_entityScriptDataMap.size();
    m_entityScriptDataMap.clear();
    LogToFile("--- Entity data cleared (" + std::to_string(count) + " entries removed) ---");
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

void LuaManager::SetGlobalStateBool(const std::string& key, bool value) {
    std::lock_guard<std::mutex> lock(m_globalStateMutex);
    m_globalState[key] = value;
}

void LuaManager::SetGlobalStateInt(const std::string& key, int value) {
    std::lock_guard<std::mutex> lock(m_globalStateMutex);
    m_globalState[key] = value;
}

void LuaManager::SetGlobalStateString(const std::string& key, const std::string& value) {
    std::lock_guard<std::mutex> lock(m_globalStateMutex);
    m_globalState[key] = value;
}

int LuaManager::GetGlobalStateInt(const std::string& key) {
    std::lock_guard<std::mutex> lock(m_globalStateMutex);
    auto it = m_globalState.find(key);
    if (it == m_globalState.end()) {
        return 0;
    }
    if (std::holds_alternative<int>(it->second)) {
        return std::get<int>(it->second);
    }
    return 0;
}

bool LuaManager::GetGlobalStateBool(const std::string& key) {
    std::lock_guard<std::mutex> lock(m_globalStateMutex);
    auto it = m_globalState.find(key);
    if (it == m_globalState.end()) {
        return false;
    }
    if (std::holds_alternative<bool>(it->second)) {
        return std::get<bool>(it->second);
    }
    return false;
}

std::string LuaManager::GetGlobalStateString(const std::string& key) {
    std::lock_guard<std::mutex> lock(m_globalStateMutex);
    auto it = m_globalState.find(key);
    if (it == m_globalState.end()) {
        return "";
    }
    if (std::holds_alternative<std::string>(it->second)) {
        return std::get<std::string>(it->second);
    }
    return "";
}
