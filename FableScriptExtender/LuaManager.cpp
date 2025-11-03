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

void LuaManager::RegisterBindingsInState(sol::state& lua) {
    LogToFile("    [LuaManager] Registering all C++ bindings in new state...");

    auto entityAPI = std::make_shared<LuaEntityAPI>();

    entityAPI->SetGameInterface(g_pDSTGame ? *g_pDSTGame : nullptr);

    auto cscriptThing_type = lua.new_usertype<CScriptThing>("CScriptThing", sol::no_constructor);

    cscriptThing_type["AcquireControl"] = [entityAPI](CScriptThing* pMe) {entityAPI->AcquireControl(pMe);};
    cscriptThing_type["ReleaseControl"] = [entityAPI]() {entityAPI->ReleaseControl();};
    cscriptThing_type["IsPerformingScriptTask"] = [entityAPI]() {return entityAPI->IsPerformingScriptTask();};

    cscriptThing_type["GetDefName"] = [entityAPI](CScriptThing* pMe) {return entityAPI->GetDefName(pMe);};
    cscriptThing_type["GetHomePos"] = [entityAPI](CScriptThing* pMe, sol::this_state s) {return entityAPI->GetHomePos(pMe, s);};
    cscriptThing_type["GetCurrentMapName"] = [entityAPI](CScriptThing* pMe) {return entityAPI->GetCurrentMapName(pMe);};
    cscriptThing_type["GetHomeMapName"] = [entityAPI](CScriptThing* pMe) {return entityAPI->GetHomeMapName(pMe);};
    cscriptThing_type["IsSneaking"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsSneaking(pMe);};
    cscriptThing_type["MsgWhoKilledMe"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgWhoKilledMe(pMe);};
    cscriptThing_type["MsgWhoHitMe"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgWhoHitMe(pMe);};
    cscriptThing_type["MsgIsHitByHeroWithFlourish"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsHitByHeroWithFlourish(pMe);};
    cscriptThing_type["MsgIsHitByHeroWithDecapitate"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsHitByHeroWithDecapitate(pMe);};
    cscriptThing_type["MsgIsHitByHeroWithWeapon"] = [entityAPI](CScriptThing* pMe, const std::string& weaponName) {return entityAPI->MsgIsHitByHeroWithWeapon(pMe, weaponName);};
    cscriptThing_type["MsgIsHitByHeroWithProjectileWeapon"] = [entityAPI](CScriptThing* pMe, sol::this_state s) {return entityAPI->MsgIsHitByHeroWithProjectileWeapon(pMe, s);};
    cscriptThing_type["MsgIsUsedByHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsUsedByHero(pMe);};
    cscriptThing_type["MsgIsTriggeredByHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsTriggeredByHero(pMe);};
    cscriptThing_type["MsgIsKnockedOutByHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsKnockedOutByHero(pMe);};
    cscriptThing_type["MsgPerformedSpecialAbility"] = [entityAPI](CScriptThing* pMe, int abilityEnum) {return entityAPI->MsgPerformedSpecialAbility(pMe, abilityEnum);};
    cscriptThing_type["MsgPerformedAnySpecialAbility"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgPerformedAnySpecialAbility(pMe);};
    cscriptThing_type["MsgPerformedAnyAggressiveSpecialAbility"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgPerformedAnyAggressiveSpecialAbility(pMe);};
    cscriptThing_type["MsgPerformedAnyNonAggressiveSpecialAbility"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgPerformedAnyNonAggressiveSpecialAbility(pMe);};
    cscriptThing_type["MsgReceivedInventoryItem"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgReceivedInventoryItem(pMe);};
    cscriptThing_type["MsgIsHitByHeroSpecialAbility"] = [entityAPI](CScriptThing* pMe, int abilityEnum) {return entityAPI->MsgIsHitByHeroSpecialAbility(pMe, abilityEnum);};
    cscriptThing_type["MsgOpenedChest"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgOpenedChest(pMe);};
    cscriptThing_type["MsgIsKicked"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsKicked(pMe);};
    cscriptThing_type["IsUnconscious"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsUnconscious(pMe);};
    cscriptThing_type["IsOpenDoor"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsOpenDoor(pMe);};
    cscriptThing_type["SetAsUsable"] = [entityAPI](CScriptThing* pMe, bool isUsable) {entityAPI->SetAsUsable(pMe, isUsable);};
    cscriptThing_type["SetFriendsWithEverythingFlag"] = [entityAPI](CScriptThing* pMe, bool isFriends) {entityAPI->SetFriendsWithEverythingFlag(pMe, isFriends);};
    cscriptThing_type["SetActivationTriggerStatus"] = [entityAPI](CScriptThing* pMe, bool isActive) {entityAPI->SetActivationTriggerStatus(pMe, isActive);};
    cscriptThing_type["SetToKillOnLevelUnload"] = [entityAPI](CScriptThing* pMe, bool shouldKill) {entityAPI->SetToKillOnLevelUnload(pMe, shouldKill);};

    cscriptThing_type["SpeakAndWait"] = sol::overload([entityAPI](CScriptThing* pMe, const std::string& key) {entityAPI->SpeakAndWait(pMe, key, GROUP_SELECT_RANDOM_NO_REPEAT);},[entityAPI](CScriptThing* pMe, const std::string& key, int method) {entityAPI->SpeakAndWait(pMe, key, method);});
    cscriptThing_type["IsTalkedToByHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsTalkedToByHero(pMe);};
    cscriptThing_type["IsKilledByHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsKilledByHero(pMe);};
    cscriptThing_type["GetDataString"] = [entityAPI](CScriptThing* pMe) {return entityAPI->GetDataString(pMe);};
    cscriptThing_type["TakeExclusiveControl"] = [entityAPI](CScriptThing* pMe) {entityAPI->TakeExclusiveControl(pMe);};
    cscriptThing_type["SetReadableText"] = [entityAPI](CScriptThing* pMe, const std::string& textTag) {entityAPI->SetReadableText(pMe, textTag);};
    cscriptThing_type["MakeBehavioral"] = [entityAPI](CScriptThing* pMe) {entityAPI->MakeBehavioral(pMe);};
    cscriptThing_type["MsgIsPresentedWithItem"] = [entityAPI](CScriptThing* pMe, sol::this_state s) {return entityAPI->MsgIsPresentedWithItem(pMe, s);};
    cscriptThing_type["MsgIsHitByHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsHitByHero(pMe);};
    cscriptThing_type["MsgIsHitByAnySpecialAbilityFromHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsHitByAnySpecialAbilityFromHero(pMe);};
    cscriptThing_type["MsgIsHitByHealLifeFromHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgIsHitByHealLifeFromHero(pMe);};
    cscriptThing_type["IsNull"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsNull(pMe);};
    cscriptThing_type["GetPos"] = [entityAPI](CScriptThing* pMe, sol::this_state s) {return entityAPI->GetPos(pMe, s);};
    cscriptThing_type["MsgIsKilledBy"] = [entityAPI](CScriptThing* pMe, const std::string& killerName) {return entityAPI->MsgIsKilledBy(pMe, killerName);};
    cscriptThing_type["IsAwareOfHero"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsAwareOfHero(pMe);};
    cscriptThing_type["MsgExpressionPerformedTo"] = [entityAPI](CScriptThing* pMe, sol::this_state s) {return entityAPI->MsgExpressionPerformedTo(pMe, s);};
    cscriptThing_type["MsgHowLongWasExpressionPerformed"] = [entityAPI](CScriptThing* pMe) {return entityAPI->MsgHowLongWasExpressionPerformed(pMe);};
    cscriptThing_type["MsgReceivedMoney"] = [entityAPI](CScriptThing* pMe, sol::this_state s) {return entityAPI->MsgReceivedMoney(pMe, s);};

    cscriptThing_type["GainControlAndSpeak"] = sol::overload([entityAPI](CScriptThing* pMe, const std::string& key) {entityAPI->GainControlAndSpeak(pMe, key, GROUP_SELECT_RANDOM_NO_REPEAT); }, [entityAPI](CScriptThing* pMe, const std::string& key, int method) {entityAPI->GainControlAndSpeak(pMe, key, method); });
    cscriptThing_type["GainControlAndMoveToPosition"] = [entityAPI](CScriptThing* pMe, sol::table pos, float radius, sol::optional<int> moveType) {entityAPI->MoveToPosition(pMe, pos, radius, moveType.value_or(ENTITY_MOVE_WALK));};
    cscriptThing_type["GainControlAndMoveToThing"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, float radius, sol::optional<int> moveType) {entityAPI->MoveToThing(pMe, target, radius, moveType.value_or(ENTITY_MOVE_WALK));};
    cscriptThing_type["GainControlAndClearCommands"] = [entityAPI](CScriptThing* pMe) {entityAPI->ClearCommands(pMe);};
    cscriptThing_type["GainControlAndPerformExpression"] = sol::overload([entityAPI](CScriptThing* pMe, const std::string& exprName) {entityAPI->PerformExpression(pMe, nullptr, exprName);},[entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, const std::string& exprName) {entityAPI->PerformExpression(pMe, target, exprName);});
    cscriptThing_type["GainControlAndPlayAnimation"] = [entityAPI](CScriptThing* pMe, const std::string& animName, sol::optional<bool> waitForFinish, sol::optional<bool> stayOnLastFrame, sol::optional<bool> allowLooking) {entityAPI->PlayAnimation(pMe, animName, waitForFinish, stayOnLastFrame, allowLooking);};
    cscriptThing_type["GainControlAndPlayCombatAnimation"] = [entityAPI](CScriptThing* pMe, const std::string& animName, sol::optional<bool> waitForFinish, sol::optional<bool> allowLooking) {entityAPI->PlayCombatAnimation(pMe, animName, waitForFinish, allowLooking);};
    cscriptThing_type["GainControlAndPlayLoopingAnimation"] = [entityAPI](CScriptThing* pMe, const std::string& animName, int loopCount, sol::optional<bool> waitForFinish, sol::optional<bool> useMovement, sol::optional<bool> allowLooking) {entityAPI->PlayLoopingAnimation(pMe, animName, loopCount, waitForFinish, useMovement, allowLooking);};
    cscriptThing_type["GainControlAndMoveToAndPickUpGenericBox"] = [entityAPI](CScriptThing* pMe, CScriptThing* pBox, sol::optional<int> moveType, sol::optional<bool> avoidObstacles) {entityAPI->MoveToAndPickUpGenericBox(pMe, pBox, moveType.value_or(ENTITY_MOVE_WALK), avoidObstacles);};
    cscriptThing_type["GainControlAndDropGenericBox"] = [entityAPI](CScriptThing* pMe) {entityAPI->DropGenericBox(pMe);};
    cscriptThing_type["GainControlAndUnsheatheWeapons"] = [entityAPI](CScriptThing* pMe) {entityAPI->UnsheatheWeapons(pMe);};
    cscriptThing_type["GainControlAndWait"] = [entityAPI](CScriptThing* pMe, float seconds) {entityAPI->Wait(pMe, seconds);};

    cscriptThing_type["IsAlive"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsAlive(pMe);};
    cscriptThing_type["IsDead"] = [entityAPI](CScriptThing* pMe) {return entityAPI->IsDead(pMe);};
    cscriptThing_type["FollowThing"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, float distance, bool avoidObstacles) {entityAPI->FollowThing(pMe, target, distance, avoidObstacles);};
    cscriptThing_type["IsFollowActionRunning"] =
        [entityAPI](CScriptThing* pMe, sol::object target_obj) -> bool {
        if (!pMe) { return false; }
        CScriptThing* rawTarget = nullptr;
        if (target_obj.is<std::shared_ptr<CScriptThing>>()) {rawTarget = target_obj.as<std::shared_ptr<CScriptThing>>().get();}
        else if (target_obj.is<CScriptThing*>()) {rawTarget = target_obj.as<CScriptThing*>();}
        if (!rawTarget) { return false; }
        try {return entityAPI->IsFollowActionRunning(pMe, rawTarget);}
        catch (...) { return false; }};

    cscriptThing_type["StopFollowingThing"] =
        [entityAPI](CScriptThing* pMe, sol::object target_obj) {
        if (!pMe) { return; }
        CScriptThing* rawTarget = nullptr;
        if (target_obj.is<std::shared_ptr<CScriptThing>>()) {
            rawTarget = target_obj.as<std::shared_ptr<CScriptThing>>().get();}
        else if (target_obj.is<CScriptThing*>()) {rawTarget = target_obj.as<CScriptThing*>();}
        if (!rawTarget) { return; }
        try {entityAPI->StopFollowingThing(pMe, rawTarget);}
        catch (...) { }};

    cscriptThing_type["IsFollowingThing"] = [entityAPI](CScriptThing* pMe) -> bool {
        if (!pMe) { return false; }
        try {return entityAPI->IsFollowingThing(pMe);}
        catch (...) { return false; }};

    cscriptThing_type["MoveToThing"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, float radius, sol::optional<int> moveType) {
        entityAPI->MoveToThing_NonBlocking(pMe, target, radius, moveType.value_or(ENTITY_MOVE_WALK));};
    cscriptThing_type["PlayAnimation"] = [entityAPI](CScriptThing* pMe, const std::string& animName, sol::optional<bool> stayOnLastFrame, sol::optional<bool> allowLooking) {
        entityAPI->PlayAnimation_NonBlocking(pMe, animName, stayOnLastFrame, allowLooking);};
    cscriptThing_type["PlayLoopingAnimation"] = [entityAPI](CScriptThing* pMe, const std::string& animName, int loopCount, sol::optional<bool> useMovement, sol::optional<bool> allowLooking) {
        entityAPI->PlayLoopingAnimation_NonBlocking(pMe, animName, loopCount, useMovement, allowLooking);};
    cscriptThing_type["PlayCombatAnimation"] = [entityAPI](CScriptThing* pMe, const std::string& animName, sol::optional<bool> allowLooking) {
        entityAPI->PlayCombatAnimation_NonBlocking(pMe, animName, allowLooking);};
    cscriptThing_type["MoveToPosition"] = [entityAPI](CScriptThing* pMe, sol::table pos, float radius, sol::optional<int> moveType) {
        entityAPI->MoveToPosition_NonBlocking(pMe, pos, radius, moveType.value_or(ENTITY_MOVE_WALK));};
    cscriptThing_type["FollowThing"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, float distance, bool avoidObstacles) {
        entityAPI->FollowThing_NonBlocking(pMe, target, distance, avoidObstacles);};
    cscriptThing_type["ClearCommands"] = [entityAPI](CScriptThing* pMe) {
        entityAPI->ClearCommands_NonBlocking(pMe);};
    cscriptThing_type["StopFollowingThing"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target) {
        entityAPI->StopFollowingThing_NonBlocking(pMe, target);};
    cscriptThing_type["MoveToAndPickUpGenericBox"] = [entityAPI](CScriptThing* pMe, CScriptThing* pBox, sol::optional<int> moveType, sol::optional<bool> avoidObstacles) {
        entityAPI->MoveToAndPickUpGenericBox_NonBlocking(pMe, pBox, moveType.value_or(ENTITY_MOVE_WALK), avoidObstacles);};
    cscriptThing_type["DropGenericBox"] = [entityAPI](CScriptThing* pMe) {
        entityAPI->DropGenericBox_NonBlocking(pMe);};
    cscriptThing_type["FollowPreCalculatedRoute"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& route, sol::optional<int> moveType, sol::optional<bool> avoidObstacles, sol::optional<bool> ignorePathPref) {
        entityAPI->FollowPreCalculatedRoute_NonBlocking(pMe, route, moveType.value_or(ENTITY_MOVE_WALK), avoidObstacles, ignorePathPref);};
    cscriptThing_type["IsFollowActionRunning"] = [entityAPI](CScriptThing* pMe, sol::object target) -> bool {return 
        entityAPI->IsFollowActionRunning_NonBlocking(pMe, target);};
    cscriptThing_type["Wait"] = [entityAPI](CScriptThing* pMe, float seconds) {
        entityAPI->Wait_NonBlocking(pMe, seconds);};
    cscriptThing_type["WaitForEntityToFinishPerformingTasks"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& targetEntity) {
        entityAPI->WaitForEntityToFinishPerformingTasks_NonBlocking(pMe, targetEntity);};
    cscriptThing_type["ClearAllActions"] = [entityAPI](CScriptThing* pMe) {
        entityAPI->ClearAllActions_NonBlocking(pMe);};
    cscriptThing_type["ClearAllActionsIncludingLoopingAnimations"] = [entityAPI](CScriptThing* pMe) {
        entityAPI->ClearAllActionsIncludingLoopingAnimations_NonBlocking(pMe);};
    cscriptThing_type["UnsheatheWeapons"] = [entityAPI](CScriptThing* pMe) {
        entityAPI->UnsheatheWeapons_NonBlocking(pMe);};
    cscriptThing_type["SummonerLightningOrbAttackTarget"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target) {
        entityAPI->SummonerLightningOrbAttackTarget_NonBlocking(pMe, target);};
    cscriptThing_type["FireProjectileWeaponAtTarget"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target) {
        entityAPI->FireProjectileWeaponAtTarget_NonBlocking(pMe, target);};
    cscriptThing_type["Speak"] = sol::overload(
        [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, const std::string& key) {
            entityAPI->Speak_Blocking(pMe, target, key, GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false);},
        [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, const std::string& key, int method) {
            entityAPI->Speak_Blocking(pMe, target, key, method, false, true, false);},
        [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, const std::string& key, int method, bool listen, bool sound2D, bool overFade) {
            entityAPI->Speak_Blocking(pMe, target, key, method, listen, sound2D, overFade);});
    cscriptThing_type["Converse"] = [entityAPI](CScriptThing* pMe, const std::shared_ptr<CScriptThing>& target, const std::string& key) {
        entityAPI->Converse_NonBlocking(pMe, target, key);};

    auto questState_type = lua.new_usertype<LuaQuestState>("Quest", sol::no_constructor);

    questState_type["NewScriptFrame"] = sol::overload(sol::resolve<bool()>(&LuaQuestState::NewScriptFrame),sol::resolve<bool(CScriptThing*)>(&LuaQuestState::NewScriptFrame));
    questState_type["Log"] = &LuaQuestState::Log;
    questState_type["CreateThread"] = sol::overload([](LuaQuestState& self, const std::string& func) {self.CreateThread(func, sol::lua_nil); }, [](LuaQuestState& self, const std::string& func, sol::table args) {self.CreateThread(func, args); });
    questState_type["GetHero"] = &LuaQuestState::GetHero;
    questState_type["CreateEffectAtPos"] = [](LuaQuestState& self, const std::string& effectName, sol::table position, sol::optional<float> angle, sol::optional<bool> independent, sol::optional<bool> alwaysUpdate) {self.CreateEffectAtPos(effectName, position, angle, independent, alwaysUpdate); };
    questState_type["CreateEffectOnThing"] = [](LuaQuestState& self, const std::string& effectName, CScriptThing* pTarget, const std::string& boneName, sol::optional<bool> independent, sol::optional<bool> alwaysUpdate) {self.CreateEffectOnThing(effectName, pTarget, boneName, independent, alwaysUpdate); };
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
    questState_type["AddEntityBinding"] = &LuaQuestState::AddEntityBinding;
    questState_type["FinalizeEntityBindings"] = &LuaQuestState::FinalizeEntityBindings;
    questState_type["SetCreatureGeneratorsEnabled"] = &LuaQuestState::SetCreatureGeneratorsEnabled;
    questState_type["IsObjectInHeroPossession"] = &LuaQuestState::IsObjectInHeroPossession;
    questState_type["GetThingWithScriptName"] = &LuaQuestState::GetThingWithScriptName;
    questState_type["GetThingWithUID"] = &LuaQuestState::GetThingWithUID;
    questState_type["GetThingWithScriptNameAtRegion"] = &LuaQuestState::GetThingWithScriptNameAtRegion;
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
    questState_type["GetHeroTargetedThing"] = &LuaQuestState::GetHeroTargetedThing;
    questState_type["GetNearestWithScriptName"] = &LuaQuestState::GetNearestWithScriptName;
    questState_type["GetFurthestWithScriptName"] = &LuaQuestState::GetFurthestWithScriptName;
    questState_type["GetAllThingsWithDefName"] = &LuaQuestState::GetAllThingsWithDefName;
    questState_type["GetNearestWithDefName"] = &LuaQuestState::GetNearestWithDefName;
    questState_type["GetFurthestWithDefName"] = &LuaQuestState::GetFurthestWithDefName;
    questState_type["EntitySetInFaction"] = &LuaQuestState::EntitySetInFaction;
    questState_type["EntityGetStockItemPrice"] = &LuaQuestState::EntityGetStockItemPrice;
    questState_type["EntitySetStockItemPrice"] = &LuaQuestState::EntitySetStockItemPrice;
    questState_type["EntitySetAsForSale"] = &LuaQuestState::EntitySetAsForSale;
    questState_type["CreateObject"] = sol::overload(&LuaQuestState::CreateObject, &LuaQuestState::CreateObjectWithRotation);
    questState_type["GiveHeroItem"] = &LuaQuestState::GiveHeroItem;
    questState_type["PlaySoundOnThing"] = &LuaQuestState::PlaySoundOnThing;
    questState_type["GetHeroAge"] = &LuaQuestState::GetHeroAge;
    questState_type["EntitySetAppearanceSeed"] = &LuaQuestState::EntitySetAppearanceSeed;
    questState_type["GetWorldFrame"] = &LuaQuestState::GetWorldFrame;
    questState_type["ShowOnScreenMessageWithFont"] = &LuaQuestState::ShowOnScreenMessageWithFont;
    questState_type["Play2DSound"] = &LuaQuestState::Play2DSound;
    questState_type["PlaySoundAtPos"] = &LuaQuestState::PlaySoundAtPos;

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
    questState_type["EntitySetThingAsEnemyOfThing"] = &LuaQuestState::EntitySetThingAsEnemyOfThing;
    questState_type["ChangeHeroHealthBy"] = &LuaQuestState::ChangeHeroHealthBy;
    questState_type["CameraShake"] = &LuaQuestState::CameraShake;
    questState_type["GetHeroHasMarried"] = &LuaQuestState::GetHeroHasMarried;
    questState_type["GetHeroHasMurderedWife"] = &LuaQuestState::GetHeroHasMurderedWife;
    questState_type["GetHeroRenownLevel"] = &LuaQuestState::GetHeroRenownLevel;
    questState_type["GetHeroTitle"] = &LuaQuestState::GetHeroTitle;
    questState_type["MsgOnHeroCastSpell"] = &LuaQuestState::MsgOnHeroCastSpell;
    questState_type["GiveHeroAbility"] = &LuaQuestState::GiveHeroAbility;

    questState_type["PauseAllNonScriptedEntities"] = &LuaQuestState::PauseAllNonScriptedEntities;
    questState_type["StartMovieSequence"] = &LuaQuestState::StartMovieSequence;
    questState_type["EndMovieSequence"] = &LuaQuestState::EndMovieSequence;
    questState_type["StartAmbientConversation"] = sol::overload([&](LuaQuestState& self, const std::shared_ptr<CScriptThing>& speaker, const std::shared_ptr<CScriptThing>& listener) {return self.StartAmbientConversation(speaker, listener, sol::nullopt, sol::nullopt);},&LuaQuestState::StartAmbientConversation);
    questState_type["AddLineToConversation"] = sol::overload(
        [&](LuaQuestState& self, int convoID, const std::string& key, const std::shared_ptr<CScriptThing>& speaker, const std::shared_ptr<CScriptThing>& listener) {
            self.AddLineToConversation(convoID, key, speaker, listener, sol::nullopt);},
        [&](LuaQuestState& self, int convoID, const std::string& key, const std::shared_ptr<CScriptThing>& speaker, const std::shared_ptr<CScriptThing>& listener, bool showSubtitle) {
            self.AddLineToConversation(convoID, key, speaker, listener, showSubtitle);});
    questState_type["IsConversationActive"] = &LuaQuestState::IsConversationActive;
    questState_type["RemoveConversation"] = sol::overload([&](LuaQuestState& self, int convoID) {self.RemoveConversation(convoID, sol::nullopt);},&LuaQuestState::RemoveConversation);

    questState_type["GetRegionName"] = &LuaQuestState::GetRegionName;
    questState_type["MsgIsLevelLoaded"] = &LuaQuestState::MsgIsLevelLoaded;
    questState_type["MsgIsLevelUnloaded"] = &LuaQuestState::MsgIsLevelUnloaded;
    questState_type["MsgOnQuestCompleted"] = &LuaQuestState::MsgOnQuestCompleted;
    questState_type["MsgOnQuestFailed"] = &LuaQuestState::MsgOnQuestFailed;
    questState_type["MsgOnQuestAccepted"] = &LuaQuestState::MsgOnQuestAccepted;
    questState_type["MsgOnHeroPickedPocket"] = &LuaQuestState::MsgOnHeroPickedPocket;
    questState_type["MsgOnHeroPickedLock"] = &LuaQuestState::MsgOnHeroPickedLock;
    questState_type["MsgOnFishingGameFinished"] = &LuaQuestState::MsgOnFishingGameFinished;
    questState_type["MsgOnTavernGameFinished"] = &LuaQuestState::MsgOnTavernGameFinished;
    questState_type["MsgOnHeroRewardedWithItemsFrom"] = &LuaQuestState::MsgOnHeroRewardedWithItemsFrom;
    questState_type["IsHeroAllowedHenchmenInCurrentRegion"] = &LuaQuestState::IsHeroAllowedHenchmenInCurrentRegion;
    questState_type["IsHeroAllowedHenchmenInRegion"] = &LuaQuestState::IsHeroAllowedHenchmenInRegion;
    questState_type["DontPopulateNextLoadedRegion"] = &LuaQuestState::DontPopulateNextLoadedRegion;
    questState_type["DisplayQuestInfo"] = [&](LuaQuestState& self, bool bDisplay) {self.DisplayQuestInfo(bDisplay); };
    questState_type["SetQuestInfoName"] = [&](LuaQuestState& self, const std::string& name) {self.SetQuestInfoName(name); };
    questState_type["SetQuestInfoText"] = [&](LuaQuestState& self, const std::string& text) {self.SetQuestInfoText(text); };
    questState_type["AddQuestInfoBar"] = &LuaQuestState::AddQuestInfoBar;
    questState_type["AddQuestInfoBarHealth"] = [&](LuaQuestState& self, const std::shared_ptr<CScriptThing>& spThing, sol::table color, const std::string& texture, float scale) {return self.AddQuestInfoBarHealth(spThing, color, texture, scale); };
    questState_type["AddQuestInfoCounter"] = &LuaQuestState::AddQuestInfoCounter;
    questState_type["UpdateQuestInfoCounter"] = &LuaQuestState::UpdateQuestInfoCounter;

    lua.new_usertype<CPersistContext>("CPersistContext", sol::no_constructor);

    LogToFile("    'Quest','CScriptThing' and 'CPersistContext' usertypes created and bound in Lua.");
}

void LuaManager::Initialize() {
        if (m_initialized) {
            LogToFile("--- LuaManager already initialized, skipping ---");
            return;
        }

        LogToFile("--- Initializing LuaManager (in Isolated State mode) ---");

        m_initialized = true;

        LogToFile("    'LuaManager' initialized. States will be created per-script.");
    }

void LuaManager::Shutdown() {
    LogToFile("--- Shutting down LuaManager ---");

    ClearAllEntityData();

    {
        m_globalState.clear();
    }

    //m_entityAPI.SetGameInterface(nullptr);
    m_initialized = false;

    LogToFile("--- LuaManager shutdown complete ---");
}

void LuaManager::Reinitialize() {
    LogToFile("--- Reinitializing LuaManager (full reset) ---");

    Shutdown();

    // m_lua = sol::state(); // <-- REMOVE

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

void LuaManager::RegisterEntityScriptData(LuaEntityHost* pHost, const std::string& scriptName, LuaQuestState* pQuestState) {
    std::stringstream ss;
    ss << "    [LuaManager] Registered entity script data for host at 0x" << std::hex << (DWORD)pHost;
    LogToFile(ss.str());

    // Create a NEW, ISOLATED Lua state for this entity
    auto pNewState = std::make_unique<sol::state>();
    pNewState->open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table);

    // Register all C++ bindings in this new state
    RegisterBindingsInState(*pNewState);

    // Create an environment in THIS state
    sol::environment newEnv(*pNewState, sol::create, pNewState->globals());

    m_entityScriptDataMap[pHost] = EntityScriptData{
        scriptName,
        pQuestState,
        newEnv,
        sol::protected_function(),
        false,
        std::move(pNewState) // <-- Store the new state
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
    // std::lock_guard<std::mutex> lock(m_globalStateMutex); // <-- REMOVE
    m_globalState[key] = value;
}

void LuaManager::SetGlobalStateInt(const std::string& key, int value) {
    // std::lock_guard<std::mutex> lock(m_globalStateMutex); // <-- REMOVE
    m_globalState[key] = value;
}

void LuaManager::SetGlobalStateString(const std::string& key, const std::string& value) {
    // std::lock_guard<std::mutex> lock(m_globalStateMutex); // <-- REMOVE
    m_globalState[key] = value;
}

int LuaManager::GetGlobalStateInt(const std::string& key) {
    // std::lock_guard<std::mutex> lock(m_globalStateMutex); // <-- REMOVE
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
    // std::lock_guard<std::mutex> lock(m_globalStateMutex); // <-- REMOVE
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
    // std::lock_guard<std::mutex> lock(m_globalStateMutex); // <-- REMOVE
    auto it = m_globalState.find(key);
    if (it == m_globalState.end()) {
        return "";
    }
    if (std::holds_alternative<std::string>(it->second)) {
        return std::get<std::string>(it->second);
    }
    return "";
}
