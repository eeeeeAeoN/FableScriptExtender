#include "LuaEntityAPI.h"
#include "CScriptThingVTable.h" 
#include "GameInterface.h"
#include "FableAPI.h"
#include <windows.h>

// ** THE FIX **: Added a forward declaration to resolve the circular dependency.
struct CScriptGameResourceObjectScriptedThingImp;

// This is the VTable for the *temporary* object returned by StartScriptingEntity
struct CScriptGameResourceObjectScriptedThingImpVTable {
    void* unknown[12];
    void(__thiscall* Speak)(CScriptGameResourceObjectScriptedThingImp* This, const CScriptThing* pTarget, const char* pDialogueKey, int flags1, bool b1, bool b2, bool b3);
    void* unknown2[13];
    bool(__thiscall* IsPerformingScriptTask)(CScriptGameResourceObjectScriptedThingImp* This);
};

// This is the actual implementation object hidden inside the PImp member
struct CScriptGameResourceObjectScriptedThingImp {
    CScriptGameResourceObjectScriptedThingImpVTable* pVTable;
};


void LuaEntityAPI::SetGameInterface(CGameScriptInterfaceBase* pInterface)
{
    m_pGameInterface = pInterface;
}


bool LuaEntityAPI::IsTalkedToByHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;

    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsTalkedToBy(pMe, heroName);
}

void LuaEntityAPI::SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey) {
    LogToFile("[SpeakAndWait] === ENTRY ===");
    LogToFile("[SpeakAndWait] Dialogue key: " + dialogueKey);

    if (!m_pGameInterface) {
        LogToFile("[SpeakAndWait] ERROR: m_pGameInterface is NULL");
        return;
    }
    LogToFile("[SpeakAndWait] m_pGameInterface OK");

    if (!pMe) {
        LogToFile("[SpeakAndWait] ERROR: pMe is NULL");
        return;
    }
    LogToFile("[SpeakAndWait] pMe OK");

    if (!StartScriptingEntity_API) {
        LogToFile("[SpeakAndWait] ERROR: StartScriptingEntity_API is NULL");
        return;
    }
    LogToFile("[SpeakAndWait] StartScriptingEntity_API OK");

    if (!GetHero_API) {
        LogToFile("[SpeakAndWait] ERROR: GetHero_API is NULL");
        return;
    }
    LogToFile("[SpeakAndWait] GetHero_API OK");

    if (!NewScriptFrame_API) {
        LogToFile("[SpeakAndWait] ERROR: NewScriptFrame_API is NULL");
        return;
    }
    LogToFile("[SpeakAndWait] NewScriptFrame_API OK");

    LogToFile("[SpeakAndWait] Creating script object...");
    CScriptGameResourceObjectScriptedThingBase scriptObject;
    CBaseObject_Construct_API(&scriptObject);
    LogToFile("[SpeakAndWait] Script object created");

    LogToFile("[SpeakAndWait] Attempting to start scripting entity...");
    while (!StartScriptingEntity_API(m_pGameInterface, pMe, &scriptObject, SCRIPT_AI_PRIORITY_HIGHEST)) {
        if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) {
            LogToFile("[SpeakAndWait] Thread terminating during wait for entity control");
            CBaseObject_Destroy_API(&scriptObject);
            return;
        }
        NewScriptFrame_API(m_pGameInterface);
    }
    LogToFile("[SpeakAndWait] Successfully acquired entity control");

    LogToFile("[SpeakAndWait] Accessing PImp...");
    CScriptGameResourceObjectScriptedThingImp* pImp = (CScriptGameResourceObjectScriptedThingImp*)scriptObject.PImp_Data;

    if (!pImp) {
        LogToFile("[SpeakAndWait] ERROR: pImp is NULL");
        CBaseObject_Destroy_API(&scriptObject);
        return;
    }
    LogToFile("[SpeakAndWait] pImp OK");

    if (!pImp->pVTable) {
        LogToFile("[SpeakAndWait] ERROR: pImp->pVTable is NULL");
        CBaseObject_Destroy_API(&scriptObject);
        return;
    }
    LogToFile("[SpeakAndWait] pImp->pVTable OK");

    LogToFile("[SpeakAndWait] Getting hero...");
    CScriptThing* pHero = GetHero_API(m_pGameInterface);

    if (!pHero) {
        LogToFile("[SpeakAndWait] ERROR: GetHero returned NULL");
        CBaseObject_Destroy_API(&scriptObject);
        return;
    }
    LogToFile("[SpeakAndWait] Hero OK");

    std::stringstream ss;
    ss << "[SpeakAndWait] About to call Speak():" << std::endl;
    ss << "    pImp = 0x" << std::hex << (DWORD)pImp << std::endl;
    ss << "    pImp->pVTable = 0x" << std::hex << (DWORD)pImp->pVTable << std::endl;
    ss << "    Speak function = 0x" << std::hex << (DWORD)pImp->pVTable->Speak << std::endl;
    ss << "    pHero = 0x" << std::hex << (DWORD)pHero << std::endl;
    ss << "    dialogueKey = " << dialogueKey;
    LogToFile(ss.str());

    LogToFile("[SpeakAndWait] Calling Speak()...");
    pImp->pVTable->Speak(pImp, pHero, dialogueKey.c_str(), 4, 0, 1, 0);
    LogToFile("[SpeakAndWait] Speak() returned successfully");

    LogToFile("[SpeakAndWait] Waiting for speech to complete...");
    while (pImp->pVTable->IsPerformingScriptTask(pImp)) {
        if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) {
            LogToFile("[SpeakAndWait] Thread terminating during speech");
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
    }
    LogToFile("[SpeakAndWait] Speech completed");

    LogToFile("[SpeakAndWait] Destroying script object...");
    CBaseObject_Destroy_API(&scriptObject);
    LogToFile("[SpeakAndWait] === EXIT ===");
}


std::string LuaEntityAPI::GetDataString(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return "";

    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    CCharString result = { 0 };
    pVTable->GetDataString(pMe, &result);

    if (result.pStringData) {
        const char* text = CCharString_ToConstChar_API(&result);
        if (text) {
            std::string finalString(text);
            CCharString_Destroy(&result);
            return finalString;
        }
    }

    return "";
}

void LuaEntityAPI::TakeExclusiveControl(CScriptThing* pMe)
{
    if (!m_pGameInterface || !pMe || !EntitySetAllStategroupsEnabled_API || !EntitySetOpinionReactionsEnabled_API || !EntitySetDeedReactionsEnabled_API)
    {
        return;
    }

    EntitySetAllStategroupsEnabled_API(m_pGameInterface, pMe, false);
    EntitySetOpinionReactionsEnabled_API(m_pGameInterface, pMe, true);
    EntitySetDeedReactionsEnabled_API(m_pGameInterface, pMe, true);
}

