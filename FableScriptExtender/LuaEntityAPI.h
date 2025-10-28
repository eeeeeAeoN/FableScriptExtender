#pragma once
#include "FableAPI.h"
#include "EntityScriptingAPI.h"
#include <string>
#include "sol/sol.hpp"


class CGameScriptInterfaceBase;

class LuaEntityAPI {
public:
    void SetGameInterface(CGameScriptInterfaceBase* pInterface);
    bool IsTalkedToByHero(CScriptThing* pMe);
    void SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey, int selectionMethod = GROUP_SELECT_RANDOM_NO_REPEAT);
    std::string GetDataString(CScriptThing* pMe);
    void TakeExclusiveControl(CScriptThing* pMe);
    bool IsNull(CScriptThing* pMe);
    sol::table GetPos(CScriptThing* pMe, sol::this_state s);
    void MakeBehavioral(CScriptThing* pMe);
    bool MsgIsPresentedWithItem(CScriptThing* pMe, sol::this_state s);
    bool MsgIsHitByHero(CScriptThing* pMe);
    bool MsgIsHitByAnySpecialAbilityFromHero(CScriptThing* pMe);
    bool MsgIsHitByHealLifeFromHero(CScriptThing* pMe);
    bool MsgIsKilledBy(CScriptThing* pMe, const std::string& killerName);
    void SetReadableText(CScriptThing* pMe, const std::string& textTag);
    bool IsKilledByHero(CScriptThing* pMe);
    bool IsAwareOfHero(CScriptThing* pMe);
    sol::object MsgExpressionPerformedTo(CScriptThing* pMe, sol::this_state s);
    int MsgHowLongWasExpressionPerformed(CScriptThing* pMe);
    sol::object MsgReceivedMoney(CScriptThing* pMe, sol::this_state s);
    bool IsAlive(CScriptThing* pMe);
    bool IsDead(CScriptThing* pMe);
    void MoveToPosition(CScriptThing* pMe, sol::table position, float radius, int moveType /*EScriptEntityMoveType*/);
    void MoveToThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float radius, int moveType /*EScriptEntityMoveType*/);
    void ClearCommands(CScriptThing* pMe);
    void PerformExpression(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& expressionName);
    void PlayAnimation(CScriptThing* pMe, const std::string& animName,
        sol::optional<bool> waitForFinish, sol::optional<bool> stayOnLastFrame, sol::optional<bool> allowLooking);
    void PlayCombatAnimation(CScriptThing* pMe, const std::string& animName,
        sol::optional<bool> waitForFinish, sol::optional<bool> allowLooking);
    void PlayLoopingAnimation(CScriptThing* pMe, const std::string& animName, int loopCount,
        sol::optional<bool> waitForFinish, sol::optional<bool> useMovement, sol::optional<bool> allowLooking);
    void MoveToAndPickUpGenericBox(CScriptThing* pMe, CScriptThing* pBox, int moveType, sol::optional<bool> avoidObstacles);
    void DropGenericBox(CScriptThing* pMe);
    void UnsheatheWeapons(CScriptThing* pMe);
    void Wait(CScriptThing* pMe, float seconds);
    bool IsPerformingScriptTask(CScriptThing* pMe);
    void FollowThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float distance, bool avoidObstacles);
    bool IsFollowActionRunning(CScriptThing* pMe, CScriptThing* pTargetThing);
    void StopFollowingThing(CScriptThing* pMe, CScriptThing* pTargetThing);
    bool IsFollowingThing(CScriptThing* pMe);

private:
    CScriptGameResourceObjectScriptedThingVTable* GetExpertVTable(CScriptThing* pMe);
    CGameScriptInterfaceBase* m_pGameInterface = nullptr;
};