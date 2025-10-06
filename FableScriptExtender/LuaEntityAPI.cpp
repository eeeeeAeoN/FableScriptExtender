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

// The complete, corrected function
void LuaEntityAPI::SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey) {
    if (!m_pGameInterface || !pMe || !pMe->pVTable || !CBaseObject_Construct_API || !GetHero_API || !NewScriptFrame_API) {
        LogToFile("[SpeakAndWait] ERROR: Required API not initialized");
        return;
    }

    LogToFile("[SpeakAndWait] Starting for key: " + dialogueKey);

    // 1. Create the temporary wrapper object on the stack
    CScriptGameResourceObjectScriptedThingBase scriptObject;
    memset(&scriptObject, 0, sizeof(scriptObject));
    CBaseObject_Construct_API(&scriptObject);

    // 2. Get the actual CThing* from the CScriptThing handle
    LogToFile("[SpeakAndWait] Getting underlying CThing pointer from CScriptThing handle...");
    void* pGameObject = ((CScriptThingVTable*)pMe->pVTable)->GetPThing(pMe);

    if (!pGameObject) {
        LogToFile("[SpeakAndWait] CRITICAL: GetPThing() returned null!");
        CBaseObject_Destroy_API(&scriptObject);
        return;
    }

    // 3. Call the correct initializer function from the game object's vtable (offset 0x20)
    LogToFile("[SpeakAndWait] Initializing scriptObject via pGameObject vtable call...");
    void** pGameObjectVTable = *(void***)pGameObject;
    typedef bool(__thiscall* tInitActionObject)(void* This, void* pScriptParams, CScriptGameResourceObjectScriptedThingBase* pObjectToInit, int unknown_flag);
    tInitActionObject pfnInitActionObject = (tInitActionObject)pGameObjectVTable[8];

    // --- NEW LOGGING BLOCK ---
    std::stringstream ss;
    ss << "[SpeakAndWait] PRE-CALL CHECK:" << std::endl;
    ss << "    pGameObject address = 0x" << std::hex << (DWORD)pGameObject << std::endl;
    ss << "    &scriptObject address = 0x" << std::hex << (DWORD)&scriptObject << std::endl;
    ss << "    pfnInitActionObject address = 0x" << std::hex << (DWORD)pfnInitActionObject << std::endl;
    LogToFile(ss.str());
    // --- END OF LOGGING BLOCK ---

    pfnInitActionObject(pGameObject, nullptr, &scriptObject, 4);

    LogToFile("[SpeakAndWait] Calling Speak on scriptObject");

    // Create and start movie sequence (this is your existing logic)
    char movieBuffer[16];
    memset(movieBuffer, 0, 16);
    CBaseObject_Construct_API((void*)movieBuffer);
    void** ppVTable = (void**)movieBuffer;
    *ppVTable = g_pMovieObjectVTable;

    FableString classStr("Class");
    StartMovieSequence_API(m_pGameInterface, classStr, (CScriptGameResourceObjectMovieBase*)movieBuffer);
    PauseAllNonScriptedEntities_API(m_pGameInterface, true);

    CScriptThing* pHero = GetHero_API(m_pGameInterface);
    if (pHero) {
        LogToFile("[SpeakAndWait] Calling Speak on scriptObject");

        typedef void(__thiscall* tSpeak)(void*, const CScriptThing*, const char*, int, bool, bool, bool);
        tSpeak pSpeakFunc = (tSpeak)(scriptObject.pVTable[13]); // Using corrected index 13
        pSpeakFunc(&scriptObject, pMe, dialogueKey.c_str(), 2, 0, 1, 0); // Changed target to pMe to match assembly

        typedef bool(__thiscall* tIsPerforming)(void*);
        tIsPerforming pIsPerforming = (tIsPerforming)(scriptObject.pVTable[26]);

        while (pIsPerforming(&scriptObject)) {
            if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) break;
            NewScriptFrame_API(m_pGameInterface);
        }

        LogToFile("[SpeakAndWait] Speech completed");
    }

    // Cleanup
    PauseAllNonScriptedEntities_API(m_pGameInterface, false);
    CBaseObject_Destroy_API((void*)movieBuffer);
    CBaseObject_Destroy_API(&scriptObject); // Destroy the main scriptObject
    LogToFile("[SpeakAndWait] Complete");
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

