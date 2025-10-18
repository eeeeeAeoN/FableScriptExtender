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

private:
    CGameScriptInterfaceBase* m_pGameInterface = nullptr;
};