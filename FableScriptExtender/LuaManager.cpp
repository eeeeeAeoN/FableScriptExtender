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
        if (thing->pImp.Info->RefCount > 0) {
            thing->pImp.Info->RefCount--;

        }
        else {
            LogToFile("!!! WARNING: Tried to decrement RefCount for CScriptThing* 0x"
                + std::to_string(reinterpret_cast<uintptr_t>(thing))
                + " but it was already 0 during GC!");
        }
    }
    else {
        LogToFile("!!! WARNING: Releasing CScriptThing* 0x"
            + std::to_string(reinterpret_cast<uintptr_t>(thing))
            + " with no pImp.Info block during GC. Cannot decrement ref count.");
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

    auto cscriptThing_type = m_lua.new_usertype<CScriptThing>("CScriptThing",sol::no_constructor);

    cscriptThing_type["SpeakAndWait"] = sol::overload([&](CScriptThing* pMe, const std::string& key) {m_entityAPI.SpeakAndWait(pMe, key);},[&](CScriptThing* pMe, const std::string& key, int method) {m_entityAPI.SpeakAndWait(pMe, key, method);});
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
    cscriptThing_type["MsgIsKilledBy"] = [&](CScriptThing* pMe, const std::string& killerName) { return m_entityAPI.MsgIsKilledBy(pMe, killerName);};
    cscriptThing_type["IsAwareOfHero"] = [&](CScriptThing* pMe) {return m_entityAPI.IsAwareOfHero(pMe);};
    cscriptThing_type["MsgExpressionPerformedTo"] = [&](CScriptThing* pMe, sol::this_state s) {return m_entityAPI.MsgExpressionPerformedTo(pMe, s);};
    cscriptThing_type["MsgHowLongWasExpressionPerformed"] = [&](CScriptThing* pMe) {return m_entityAPI.MsgHowLongWasExpressionPerformed(pMe);};
    cscriptThing_type["MsgReceivedMoney"] = [&](CScriptThing* pMe, sol::this_state s) {return m_entityAPI.MsgReceivedMoney(pMe, s);};
    cscriptThing_type["MoveToPosition"] = [&](CScriptThing* pMe, sol::table pos, float radius, sol::optional<int> moveType) {m_entityAPI.MoveToPosition(pMe, pos, radius, moveType.value_or(ENTITY_MOVE_WALK));};
    cscriptThing_type["MoveToThing"] = [&](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, float radius, sol::optional<int> moveType) {m_entityAPI.MoveToThing(pMe, target, radius, moveType.value_or(ENTITY_MOVE_WALK));};
    cscriptThing_type["ClearCommands"] = [&](CScriptThing* pMe) {m_entityAPI.ClearCommands(pMe);};
    cscriptThing_type["PerformExpression"] = sol::overload([&](CScriptThing* pMe, const std::string& exprName) {m_entityAPI.PerformExpression(pMe, nullptr, exprName);},[&](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, const std::string& exprName) {m_entityAPI.PerformExpression(pMe, target, exprName);});
    cscriptThing_type["PlayAnimation"] = [&](CScriptThing* pMe, const std::string& animName, sol::optional<bool> waitForFinish, sol::optional<bool> stayOnLastFrame, sol::optional<bool> allowLooking) {m_entityAPI.PlayAnimation(pMe, animName, waitForFinish, stayOnLastFrame, allowLooking);};    
    cscriptThing_type["PlayCombatAnimation"] = [&](CScriptThing* pMe, const std::string& animName, sol::optional<bool> waitForFinish, sol::optional<bool> allowLooking) {m_entityAPI.PlayCombatAnimation(pMe, animName, waitForFinish, allowLooking);};
    cscriptThing_type["PlayLoopingAnimation"] = [&](CScriptThing* pMe, const std::string& animName, int loopCount, sol::optional<bool> waitForFinish, sol::optional<bool> useMovement, sol::optional<bool> allowLooking) {m_entityAPI.PlayLoopingAnimation(pMe, animName, loopCount, waitForFinish, useMovement, allowLooking);};
    cscriptThing_type["MoveToAndPickUpGenericBox"] = [&](CScriptThing* pMe, CScriptThing* pBox, sol::optional<int> moveType, sol::optional<bool> avoidObstacles) {m_entityAPI.MoveToAndPickUpGenericBox(pMe, pBox, moveType.value_or(ENTITY_MOVE_WALK), avoidObstacles);};
    cscriptThing_type["DropGenericBox"] = [&](CScriptThing* pMe) {m_entityAPI.DropGenericBox(pMe);};
    cscriptThing_type["UnsheatheWeapons"] = [&](CScriptThing* pMe) {m_entityAPI.UnsheatheWeapons(pMe);};
    cscriptThing_type["Wait"] = [&](CScriptThing* pMe, float seconds) {m_entityAPI.Wait(pMe, seconds);};
    cscriptThing_type["IsAlive"] = [&](CScriptThing* pMe) {return m_entityAPI.IsAlive(pMe);};
    cscriptThing_type["IsDead"] = [&](CScriptThing* pMe) {return m_entityAPI.IsDead(pMe);};
    cscriptThing_type["IsPerformingScriptTask"] = [&](CScriptThing* pMe) {return m_entityAPI.IsPerformingScriptTask(pMe);};
    cscriptThing_type["FollowThing"] = [&](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, float distance, bool avoidObstacles) {
        m_entityAPI.FollowThing(pMe, target, distance, avoidObstacles);
        };
    cscriptThing_type["IsFollowActionRunning"] =
        [&](CScriptThing* pMe, sol::object target_obj) -> bool {
        if (!pMe) { /* Log Error */ return false; }
        CScriptThing* rawTarget = nullptr;
        if (target_obj.is<std::shared_ptr<CScriptThing>>()) {
            rawTarget = target_obj.as<std::shared_ptr<CScriptThing>>().get();
        }
        else if (target_obj.is<CScriptThing*>()) {
            rawTarget = target_obj.as<CScriptThing*>();
        }
        if (!rawTarget) { /* Log Error: Invalid target type */ return false; }

        try {
            return m_entityAPI.IsFollowActionRunning(pMe, rawTarget);
        }
        catch (...) { /* Exception Log */ return false; }
        };
    cscriptThing_type["StopFollowingThing"] =
        [&](CScriptThing* pMe, sol::object target_obj) {
        if (!pMe) { /* Log Error */ return; }
        CScriptThing* rawTarget = nullptr;
        if (target_obj.is<std::shared_ptr<CScriptThing>>()) {
            rawTarget = target_obj.as<std::shared_ptr<CScriptThing>>().get();
        }
        else if (target_obj.is<CScriptThing*>()) {
            rawTarget = target_obj.as<CScriptThing*>();
        }
        // StopFollowing might accept null target? Check pseudocode/assembly if available. Assume requires target for now.
        if (!rawTarget) { /* Log Error: Invalid target type */ return; }

        try {
            m_entityAPI.StopFollowingThing(pMe, rawTarget);
        }
        catch (...) { /* Exception Log */ }
        };
    cscriptThing_type["IsFollowingThing"] = [&](CScriptThing* pMe) -> bool {
        if (!pMe) { /* Log Error */ return false; }
        try {
            return m_entityAPI.IsFollowingThing(pMe);
        }
        catch (...) { /* Exception Log */ return false; }
        };

    auto questState_type = m_lua.new_usertype<LuaQuestState>("Quest", sol::constructors<LuaQuestState(LuaQuestHost*, CGameScriptInterfaceBase*)>());

    questState_type["Log"] = &LuaQuestState::Log;
    questState_type["CreateThread"] = sol::overload([](LuaQuestState& self, const std::string& func) {self.CreateThread(func, sol::lua_nil); },[](LuaQuestState& self, const std::string& func, sol::table args) {self.CreateThread(func, args);});
    questState_type["NewScriptFrame"] = &LuaQuestState::NewScriptFrame;
    questState_type["GetHero"] = &LuaQuestState::GetHero;
    questState_type["CreateEffectAtPos"] = [](LuaQuestState& self, const std::string& effectName, sol::table position,sol::optional<float> angle, sol::optional<bool> independent, sol::optional<bool> alwaysUpdate) {self.CreateEffectAtPos(effectName, position, angle, independent, alwaysUpdate);};
    questState_type["CreateEffectOnThing"] = [](LuaQuestState& self, const std::string& effectName, CScriptThing* pTarget, const std::string& boneName,sol::optional<bool> independent, sol::optional<bool> alwaysUpdate) {self.CreateEffectOnThing(effectName, pTarget, boneName, independent, alwaysUpdate);};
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
    questState_type["CreateObject"] = sol::overload(&LuaQuestState::CreateObject,&LuaQuestState::CreateObjectWithRotation);
    questState_type["GiveHeroItem"] = &LuaQuestState::GiveHeroItem;
    questState_type["PlaySoundOnThing"] = &LuaQuestState::PlaySoundOnThing;
    questState_type["GetHeroAge"] = &LuaQuestState::GetHeroAge;
    questState_type["EntitySetAppearanceSeed"] = &LuaQuestState::EntitySetAppearanceSeed;
    questState_type["GetWorldFrame"] = &LuaQuestState::GetWorldFrame;
    questState_type["ShowOnScreenMessageWithFont"] = &LuaQuestState::ShowOnScreenMessageWithFont;
    questState_type["Play2DSound"] = &LuaQuestState::Play2DSound;
    questState_type["PlaySoundAtPos"] = &LuaQuestState::PlaySoundAtPos;
    questState_type["GetThingWithScriptNameAtRegion"] = &LuaQuestState::GetThingWithScriptNameAtRegion;

    questState_type["SetStateBool"] = &LuaQuestState::SetStateBool;
    questState_type["SetStateInt"] = &LuaQuestState::SetStateInt;
    questState_type["SetStateString"] = &LuaQuestState::SetStateString;
    questState_type["GetStateInt"] = &LuaQuestState::GetStateInt;
    questState_type["GetStateBool"] = &LuaQuestState::GetStateBool;
    questState_type["GetStateString"] = &LuaQuestState::GetStateString;
    questState_type["SetHeroGuideShowsQuestCards"] = &LuaQuestState::SetHeroGuideShowsQuestCards;

    questState_type["SetGlobalBool"] = &LuaQuestState::SetGlobalBool;
    questState_type["SetGlobalInt"] = &LuaQuestState::SetGlobalInt;
    questState_type["SetGlobalString"] = &LuaQuestState::SetGlobalString;
    questState_type["GetGlobalInt"] = &LuaQuestState::GetGlobalInt;
    questState_type["GetGlobalBool"] = &LuaQuestState::GetGlobalBool;
    questState_type["GetGlobalString"] = &LuaQuestState::GetGlobalString;
 
    questState_type["GetMasterGameState"] = &LuaQuestState::GetMasterGameState;
    questState_type["PersistTransferBool"] = &LuaQuestState::PersistTransferBool;
    questState_type["PersistTransferInt"] = &LuaQuestState::PersistTransferInt;
    questState_type["PersistTransferString"] = &LuaQuestState::PersistTransferString;
    questState_type["PersistTransferFloat"] = &LuaQuestState::PersistTransferFloat;
    questState_type["PersistTransferUInt"] = &LuaQuestState::PersistTransferUInt;

    questState_type["GetThingDebugInfo"] = &LuaQuestState::GetThingDebugInfo;
    questState_type["ReleaseThing"] = &LuaQuestState::ReleaseThing;
    questState_type["LogReceivedPointer"] = &LuaQuestState::LogReceivedPointer;

    questState_type["SetThingPersistent"] = &LuaQuestState::SetThingPersistent;
    questState_type["EntitySetAsDamageable"] = &LuaQuestState::EntitySetAsDamageable;
    questState_type["EntitySetAsToAddToComboMultiplierWhenHit"] = &LuaQuestState::EntitySetAsToAddToComboMultiplierWhenHit;
    questState_type["SetRegionExitAsActive"] = &LuaQuestState::SetRegionExitAsActive;
    questState_type["GetHeroFatness"] = &LuaQuestState::GetHeroFatness;
    questState_type["EntityFadeOut"] = &LuaQuestState::EntityFadeOut;
    questState_type["OpenDoor"] = &LuaQuestState::OpenDoor;
    questState_type["GetHeroGold"] = &LuaQuestState::GetHeroGold;
    questState_type["CallParentFunction"] = &LuaQuestState::CallParentFunction;
    questState_type["EntitySetThingAsEnemyOfThing"] = &LuaQuestState::EntitySetThingAsEnemyOfThing;
    questState_type["ChangeHeroHealthBy"] = &LuaQuestState::ChangeHeroHealthBy;
    questState_type["CameraShake"] = &LuaQuestState::CameraShake;
    questState_type["GetHeroHasMarried"] = &LuaQuestState::GetHeroHasMarried;
    questState_type["GetHeroHasMurderedWife"] = &LuaQuestState::GetHeroHasMurderedWife;
    questState_type["GetHeroRenownLevel"] = &LuaQuestState::GetHeroRenownLevel;
    questState_type["GetHeroTitle"] = &LuaQuestState::GetHeroTitle;
    questState_type["MsgOnHeroCastSpell"] = &LuaQuestState::MsgOnHeroCastSpell;
    questState_type["GiveHeroAbility"] = &LuaQuestState::GiveHeroAbility;

    m_lua.new_usertype<CPersistContext>("CPersistContext", sol::no_constructor);

    m_initialized = true;

    LogToFile("    'Quest','CScriptThing' and 'CPersistContext' usertypes created and bound in Lua.");
}

void LuaManager::Shutdown() {
    LogToFile("--- Shutting down LuaManager ---");

    ClearAllEntityData();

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

    m_lua = sol::state();

    m_initialized = false;
    Initialize(); 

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
