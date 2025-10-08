#include "LuaEntityAPI.h"
#include "CScriptThingVTable.h" 
#include "GameInterface.h"
#include "FableAPI.h"
#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include <windows.h>
#include <sstream>

void LuaEntityAPI::SetGameInterface(CGameScriptInterfaceBase* pInterface)
{
    m_pGameInterface = pInterface;
}

// This new function encapsulates the setup logic for "active" or "behavioral" entities.
// Passive entities (like bulletin boards) will simply not call this.
void LuaEntityAPI::MakeBehavioral(CScriptThing* pMe) {
    if (!m_pGameInterface || !EntityAttachToScript_API || !GetActiveQuestName_API) {
        LogToFile("!!! ERROR: MakeBehavioral - required API functions not initialized!");
        return;
    }

    CCharString questName = { 0 };
    GetActiveQuestName_API(m_pGameInterface, &questName);

    if (questName.pStringData) {
        EntityAttachToScript_API(m_pGameInterface, pMe, &questName);
        CCharString_Destroy(&questName);
        LogToFile("   Entity made behavioral and attached to active quest.");
    }
    else {
        LogToFile("!!! ERROR: MakeBehavioral - could not get active quest name.");
    }
}


bool LuaEntityAPI::IsTalkedToByHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsTalkedToBy(pMe, heroName);
}

void LuaEntityAPI::SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey) {
    typedef void(__thiscall* tSpeak)(void*, const CScriptThing*, const char*, int, int, int, int);
    typedef bool(__thiscall* tIsPerforming)(void*);

    CScriptGameResourceObjectScriptedThingBase seh_me;
    char movieBuffer[16];
    bool movieConstructed = false;
    bool worldPaused = false;
    bool controlAcquired = false;

    do
    {
        memset(&seh_me, 0, sizeof(seh_me));
        CBaseObject_Construct_API(&seh_me);
        seh_me.pVTable = ASLR<void**>(0x127094C);
        if (InitScriptObjectHelper1_API(&seh_me)) {
            InitScriptObjectHelper2_API(&seh_me);
        }

        int attemptCount = 0;
        while (true) {
            if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
                controlAcquired = true;
                break;
            }
            attemptCount++;
            if (attemptCount > 500) { break; }
            if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) { break; }
            NewScriptFrame_API(m_pGameInterface);
        }
        if (!controlAcquired || !seh_me.PImp_Data) break;

        memset(movieBuffer, 0, 16);
        CBaseObject_Construct_API((void*)movieBuffer);
        movieConstructed = true;
        *(void***)movieBuffer = g_pMovieObjectVTable;
        FableString classStr("Class");
        StartMovieSequence_API(m_pGameInterface, classStr, (CScriptGameResourceObjectMovieBase*)movieBuffer);

        PauseAllNonScriptedEntities_API(m_pGameInterface, true);
        worldPaused = true;

        CScriptThing* pHero = GetHero_API(m_pGameInterface);
        void** pDataVTable = *(void***)seh_me.PImp_Data;
        tSpeak pSpeakFunc = (tSpeak)(pDataVTable[13]);
        pSpeakFunc(seh_me.PImp_Data, pHero, dialogueKey.c_str(), 2, 0, 1, 0);

        tIsPerforming pIsPerforming = (tIsPerforming)((*(void***)seh_me.PImp_Data)[26]);
        int waitFrames = 0;
        while (seh_me.PImp_Data && pIsPerforming(seh_me.PImp_Data)) {
            waitFrames++;
            if (waitFrames > 2000) { break; }
            if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) { break; }
            NewScriptFrame_API(m_pGameInterface);
        }

    } while (false);

    if (worldPaused) { PauseAllNonScriptedEntities_API(m_pGameInterface, false); }
    if (movieConstructed) { CBaseObject_Destroy_API((void*)movieBuffer); }
    CBaseObject_Destroy_API(&seh_me);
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

