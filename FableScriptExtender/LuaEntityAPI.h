#pragma once
#include "FableAPI.h"
#include "EntityScriptingAPI.h"
#include <string>
#include <unordered_map>
#include <vector>
#include "sol/sol.hpp"


class CGameScriptInterfaceBase;

class LuaEntityAPI {
public:
    LuaEntityAPI();
    ~LuaEntityAPI();
    static CScriptGameResourceObjectScriptedThingBase* FindExistingControlHandle(CScriptThing* pMe);
    void SetGameInterface(CGameScriptInterfaceBase* pInterface);
    bool AcquireControl(CScriptThing* pMe, sol::optional<int> priority = sol::nullopt);
    void ReleaseControl(CScriptThing* pMe = nullptr);
    void MoveToThing_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float radius, int moveType, sol::optional<bool> avoidDynamicObstacles = sol::nullopt, sol::optional<bool> ignorePathPreferability = sol::nullopt, sol::optional<bool> faceMovement = sol::nullopt, sol::optional<bool> wait = sol::nullopt);
    void PlayAnimation_NonBlocking(CScriptThing* pMe, const std::string& animName, sol::optional<bool> stayOnLastFrame = sol::nullopt, sol::optional<bool> allowLooking = sol::nullopt, sol::optional<bool> waitForFinish = sol::nullopt, sol::optional<bool> overwriteExistingActions = sol::nullopt, sol::optional<bool> addAsQueuedAction = sol::nullopt, sol::optional<bool> usePhysics = sol::nullopt, sol::optional<bool> updateCameraInSpeakAndWait = sol::nullopt);
    void PlayLoopingAnimation_NonBlocking(CScriptThing* pMe, const std::string& animName, int loopCount, sol::optional<bool> useMovement = sol::nullopt, sol::optional<bool> allowLooking = sol::nullopt, sol::optional<bool> overwriteExistingActions = sol::nullopt, sol::optional<bool> addAsQueuedAction = sol::nullopt, sol::optional<bool> waitForFinish = sol::nullopt, sol::optional<bool> usePhysics = sol::nullopt, sol::optional<bool> updateCameraInSpeakAndWait = sol::nullopt);
    void PlayCombatAnimation_NonBlocking(CScriptThing* pMe, const std::string& animName, sol::optional<bool> allowLooking = sol::nullopt, sol::optional<bool> usePhysics = sol::nullopt, sol::optional<bool> overwriteExistingActions = sol::nullopt, sol::optional<bool> addAsQueuedAction = sol::nullopt, sol::optional<bool> waitForFinish = sol::nullopt, sol::optional<bool> updateCameraInSpeakAndWait = sol::nullopt);
    void MoveToPosition_NonBlocking(CScriptThing* pMe, sol::table position, float radius, int moveType, sol::optional<bool> avoidDynamicObstacles = sol::nullopt, sol::optional<bool> wait = sol::nullopt);
    void FollowThing_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float distance, sol::optional<bool> avoidDynamicObstacles = sol::nullopt);
    void ClearCommands_NonBlocking(CScriptThing* pMe);
    void StopFollowingThing_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing);
    void FollowPreCalculatedRoute_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spRoute,int moveType, sol::optional<bool> avoidObstacles,sol::optional<bool> ignorePathPreferability);
    void MoveToAndPickUpGenericBox_NonBlocking(CScriptThing* pMe, CScriptThing* pBox, int moveType, sol::optional<bool> avoidObstacles);
    void DropGenericBox_NonBlocking(CScriptThing* pMe);
    void Wait_NonBlocking(CScriptThing* pMe, float seconds);
    void WaitForEntityToFinishPerformingTasks_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetEntity);
    void ClearAllActions_NonBlocking(CScriptThing* pMe);
    void ClearAllActionsIncludingLoopingAnimations_NonBlocking(CScriptThing* pMe);
    void UnsheatheWeapons_NonBlocking(CScriptThing* pMe);
    void SummonerLightningOrbAttackTarget_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing);
    void FireProjectileWeaponAtTarget_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing);
    void Speak_Blocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& dialogueKey,int selectionMethod, bool makeTargetListen, bool soundIn2D, bool overScreenFade);
    void SpeakWithID_Blocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, unsigned int dialogueID, int selectionMethod, bool makeTargetListen, bool soundIn2D, bool overScreenFade);
    void PerformExpression_WithControl(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& expressionName);
    void Converse_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& dialogueKey);
    void SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey, int selectionMethod = GROUP_SELECT_RANDOM_NO_REPEAT);
    void GainControlAndSpeak(CScriptThing* pMe, const std::string& dialogueKey, int selectionMethod = GROUP_SELECT_RANDOM_NO_REPEAT);
    void MakeBehavioral(CScriptThing* pMe);
    void SetReadableText(CScriptThing* pMe, const std::string& textTag);
    void TakeExclusiveControl(CScriptThing* pMe);
    void MoveToPosition(CScriptThing* pMe, sol::table position, float radius, int moveType, sol::optional<bool> avoidDynamicObstacles = sol::nullopt, sol::optional<bool> wait = sol::nullopt);
    void MoveToThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float radius, int moveType, sol::optional<bool> avoidDynamicObstacles = sol::nullopt, sol::optional<bool> ignorePathPreferability = sol::nullopt, sol::optional<bool> faceMovement = sol::nullopt, sol::optional<bool> wait = sol::nullopt);
    void ClearCommands(CScriptThing* pMe);
    void PerformExpression(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& expressionName);
    void PlayAnimation(CScriptThing* pMe, const std::string& animName, sol::optional<bool> waitForFinish = sol::nullopt, sol::optional<bool> stayOnLastFrame = sol::nullopt, sol::optional<bool> allowLooking = sol::nullopt, sol::optional<bool> overwriteExistingActions = sol::nullopt, sol::optional<bool> addAsQueuedAction = sol::nullopt, sol::optional<bool> usePhysics = sol::nullopt, sol::optional<bool> updateCameraInSpeakAndWait = sol::nullopt);
    void PlayCombatAnimation(CScriptThing* pMe, const std::string& animName, sol::optional<bool> waitForFinish = sol::nullopt, sol::optional<bool> allowLooking = sol::nullopt, sol::optional<bool> usePhysics = sol::nullopt, sol::optional<bool> overwriteExistingActions = sol::nullopt, sol::optional<bool> addAsQueuedAction = sol::nullopt, sol::optional<bool> updateCameraInSpeakAndWait = sol::nullopt);
    void PlayLoopingAnimation(CScriptThing* pMe, const std::string& animName, int loopCount, sol::optional<bool> waitForFinish = sol::nullopt, sol::optional<bool> useMovement = sol::nullopt, sol::optional<bool> allowLooking = sol::nullopt, sol::optional<bool> overwriteExistingActions = sol::nullopt, sol::optional<bool> addAsQueuedAction = sol::nullopt, sol::optional<bool> usePhysics = sol::nullopt, sol::optional<bool> updateCameraInSpeakAndWait = sol::nullopt);
    void MoveToAndPickUpGenericBox(CScriptThing* pMe, CScriptThing* pBox, int moveType, sol::optional<bool> avoidObstacles);
    void DropGenericBox(CScriptThing* pMe);
    void UnsheatheWeapons(CScriptThing* pMe);
    void Wait(CScriptThing* pMe, float seconds);
    void FollowThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float distance, sol::optional<bool> avoidDynamicObstacles = sol::nullopt);
    void StopFollowingThing(CScriptThing* pMe, CScriptThing* pTargetThing);
    void SetAsUsable(CScriptThing* pMe, bool isUsable);
    void SetFriendsWithEverythingFlag(CScriptThing* pMe, bool isFriends);
    void SetActivationTriggerStatus(CScriptThing* pMe, bool isActive);
    void SetToKillOnLevelUnload(CScriptThing* pMe, bool shouldKill);

    bool IsFollowActionRunning_NonBlocking(CScriptThing* pMe, sol::object target_obj);
    bool IsPerformingScriptTask(CScriptThing* pMe = nullptr);
    bool IsTalkedToByHero(CScriptThing* pMe);
    bool MsgIsTalkedToBy(CScriptThing* pMe, const std::string& talkerName);
    bool IsNull(CScriptThing* pMe);
    bool IsKilledByHero(CScriptThing* pMe);
    bool IsAwareOfHero(CScriptThing* pMe);
    bool IsAlive(CScriptThing* pMe);
    bool IsDead(CScriptThing* pMe);
    bool IsFollowActionRunning(CScriptThing* pMe, CScriptThing* pTargetThing);
    bool IsFollowingThing(CScriptThing* pMe);
    bool IsUnconscious(CScriptThing* pMe);
    bool IsOpenDoor(CScriptThing* pMe);
    bool IsSummonedCreature(CScriptThing* pMe);
    bool IsSneaking(CScriptThing* pMe);
    bool MsgIsHitByHeroWithFlourish(CScriptThing* pMe);
    bool MsgIsHitByWithFlourish(CScriptThing* pMe, const std::string& hitterName);
    bool MsgIsHitByHeroWithDecapitate(CScriptThing* pMe);
    bool MsgIsHitByHeroWithWeapon(CScriptThing* pMe, const std::string& weaponName);
    bool MsgIsHitByWithWeapon(CScriptThing* pMe, const std::string& attackerName, const std::string& weaponName);
    bool MsgIsUsedByHero(CScriptThing* pMe);
    bool MsgIsTriggeredByHero(CScriptThing* pMe);
    bool MsgIsKnockedOutByHero(CScriptThing* pMe);
    bool MsgPerformedSpecialAbility(CScriptThing* pMe, int abilityEnum);
    bool MsgPerformedAnySpecialAbility(CScriptThing* pMe);
    bool MsgPerformedAnyAggressiveSpecialAbility(CScriptThing* pMe);
    bool MsgPerformedAnyNonAggressiveSpecialAbility(CScriptThing* pMe);
    bool MsgReceivedInventoryItem(CScriptThing* pMe);
    bool MsgIsHitByHeroSpecialAbility(CScriptThing* pMe, int abilityEnum);
    bool MsgOpenedChest(CScriptThing* pMe);
    bool MsgIsKicked(CScriptThing* pMe);
    bool MsgHitEnemyWithMeleeWeapon(CScriptThing* pMe);
    bool MsgIsPresentedWithItem(CScriptThing* pMe, sol::this_state s);
    bool MsgIsHitByHero(CScriptThing* pMe);
    bool MsgIsHitByAnySpecialAbilityFromHero(CScriptThing* pMe);
    bool MsgIsHitByHealLifeFromHero(CScriptThing* pMe);
    bool MsgIsHitBy(CScriptThing* pMe, const std::string& hitterName);
    bool MsgIsHitByAnySpecialAbilityFrom(CScriptThing* pMe, const std::string& sourceName);
    bool MsgIsHitByAnyAggressiveSpecialAbilityFrom(CScriptThing* pMe, const std::string& sourceName);
    bool MsgIsHitByAnyAggressiveSpecialAbilityFromHero(CScriptThing* pMe);
    bool MsgIsHitBySpecialAbilityFrom(CScriptThing* pMe, int abilityEnum, const std::string& sourceName);
    bool MsgIsKilledBy(CScriptThing* pMe, const std::string& killerName);
    bool MsgHitFriendWithBareHands(CScriptThing* pMe);
    bool MsgHitFriendWithMeleeWeapon(CScriptThing* pMe);
    bool MsgHitFriendWithRangedWeapon(CScriptThing* pMe);
    int GetCurrentStateGroupType(CScriptThing* pMe);

    std::string GetName(CScriptThing* pMe);
    std::string GetDataString(CScriptThing* pMe);
    void SetDataString(CScriptThing* pMe, const std::string& dataString);
    bool IsBeingCarriedBy(CScriptThing* pMe, const std::string& carrierName);
    std::string GetUniqueID(CScriptThing* pMe);
    bool IsEqualTo(CScriptThing* pMe, CScriptThing* pOther);
    std::string GetCurrentMapName(CScriptThing* pMe);
    std::string GetHomeMapName(CScriptThing* pMe);
    std::string GetDefName(CScriptThing* pMe);

    sol::table GetPos(CScriptThing* pMe, sol::this_state s);
    sol::table GetHomePos(CScriptThing* pMe, sol::this_state s);
    float GetAngleXY(CScriptThing* pMe);

    std::shared_ptr<CScriptThing> MsgWhoKilledMe(CScriptThing* pMe);
    std::shared_ptr<CScriptThing> MsgWhoHitMe(CScriptThing* pMe);
    sol::table MsgGetThingsKilled(CScriptThing* pMe, sol::this_state s);

    sol::object MsgIsHitByHeroWithProjectileWeapon(CScriptThing* pMe, sol::this_state s);
    sol::object MsgIsHitByWithProjectileWeapon(CScriptThing* pMe, const std::string& hitterName, sol::this_state s);
    sol::object MsgExpressionPerformedTo(CScriptThing* pMe, sol::this_state s);
    sol::object MsgReceivedMoney(CScriptThing* pMe, sol::this_state s);

    int MsgHowLongWasExpressionPerformed(CScriptThing* pMe);

private:
    CScriptGameResourceObjectScriptedThingVTable* GetExpertVTable(CScriptThing* pMe);
    CGameScriptInterfaceBase* m_pGameInterface = nullptr;
    CScriptGameResourceObjectScriptedThingBase* m_pControlHandle = nullptr;
    std::unordered_map<CScriptThing*, CScriptGameResourceObjectScriptedThingBase*> m_controlHandles;
    CScriptGameResourceObjectScriptedThingBase* GetControlHandle(CScriptThing* pMe);
    static std::vector<LuaEntityAPI*> s_instances;
};