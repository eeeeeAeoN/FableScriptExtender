#include "LuaEntityAPI.h"
#include "CScriptThingVTable.h" 
#include "GameInterface.h"
#include "FableAPI.h"
#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include <windows.h>
#include <sstream>

// Helper to convert pointers to hex strings for logging
template <typename T>
std::string PtrToHex(T* ptr) {
    std::stringstream ss;
    ss << "0x" << std::hex << reinterpret_cast<uintptr_t>(ptr);
    return ss.str();
}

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
    // Typedefs for the script task's virtual functions
    typedef void(__thiscall* tSpeak)(void*, const CScriptThing*, const char*, int, int, int, int);
    typedef bool(__thiscall* tIsPerforming)(void*);

    // All local variables are declared at the top to ensure proper cleanup
    CScriptGameResourceObjectScriptedThingBase seh_me;
    char movieBuffer[16];
    bool movieConstructed = false;
    bool worldPaused = false;
    bool controlAcquired = false;

    LogToFile("[SpeakAndWait_DBG] === FUNCTION ENTRY === key=" + dialogueKey);

    // Pre-flight Checks
    if (!m_pGameInterface) { LogToFile("[SpeakAndWait_DBG] PRE-FLIGHT FAIL: m_pGameInterface is NULL"); return; }
    LogToFile("[SpeakAndWait_DBG]   m_pGameInterface = " + PtrToHex(m_pGameInterface));
    if (!pMe) { LogToFile("[SpeakAndWait_DBG] PRE-FLIGHT FAIL: pMe is NULL"); return; }
    LogToFile("[SpeakAndWait_DBG]   pMe = " + PtrToHex(pMe));
    if (!pMe->pVTable) { LogToFile("[SpeakAndWait_DBG] PRE-FLIGHT FAIL: pMe->pVTable is NULL"); return; }
    LogToFile("[SpeakAndWait_DBG]   pMe->pVTable = " + PtrToHex(pMe->pVTable));
    LogToFile("[SpeakAndWait_DBG]   pMe->pImp.Data = " + PtrToHex(pMe->pImp.Data));

    // This structure ensures cleanup code is always reached
    do
    {
        // === STEP 1: Create and FULLY initialize the wrapper object ===
        LogToFile("[SpeakAndWait_DBG] STEP 1: Creating seh_me wrapper...");
        memset(&seh_me, 0, sizeof(seh_me));
        CBaseObject_Construct_API(&seh_me);
        seh_me.pVTable = ASLR<void**>(0x127094C);
        LogToFile("[SpeakAndWait_DBG]   Base object constructed. Calling helpers...");

        if (InitScriptObjectHelper1_API(&seh_me)) {
            LogToFile("[SpeakAndWait_DBG]   Helper1 returned true. Calling Helper2...");
            InitScriptObjectHelper2_API(&seh_me);
            LogToFile("[SpeakAndWait_DBG]   Helper2 called.");
        }
        else {
            LogToFile("[SpeakAndWait_DBG]   Helper1 returned false. Skipping Helper2.");
        }
        LogToFile("[SpeakAndWait_DBG]   Full initialization complete.");

        // === STEP 2: Take script control ===
        LogToFile("[SpeakAndWait_DBG] STEP 2: Attempting to take script control...");
        int attemptCount = 0;
        while (true) {
            if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
                LogToFile("[SpeakAndWait_DBG]   Script control acquired after " + std::to_string(attemptCount) + " attempts.");
                controlAcquired = true;
                break;
            }
            attemptCount++;
            if (attemptCount > 500) { LogToFile("[SpeakAndWait_DBG]   ERROR: Failed to take script control after 500 attempts."); break; }
            if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) { LogToFile("[SpeakAndWait_DBG]   Thread terminating during script control attempt."); break; }
            NewScriptFrame_API(m_pGameInterface);
        }
        if (!controlAcquired) break;

        LogToFile("[SpeakAndWait_DBG]   State of seh_me AFTER acquiring control: PImp_Data = " + PtrToHex(seh_me.PImp_Data));
        if (!seh_me.PImp_Data) {
            LogToFile("[SpeakAndWait_DBG]   CRITICAL FAILURE: PImp_Data is NULL after acquiring control!");
            break;
        }
        LogToFile("[SpeakAndWait_DBG]     seh_me.PImp_Data->VTable = " + PtrToHex(*(void***)seh_me.PImp_Data));

        // === STEP 3 & 4: Movie Sequence ===
        LogToFile("[SpeakAndWait_DBG] STEP 3/4: Creating and starting movie sequence...");
        memset(movieBuffer, 0, 16);
        CBaseObject_Construct_API((void*)movieBuffer);
        movieConstructed = true;
        *(void***)movieBuffer = g_pMovieObjectVTable;
        FableString classStr("Class");
        StartMovieSequence_API(m_pGameInterface, classStr, (CScriptGameResourceObjectMovieBase*)movieBuffer);
        LogToFile("[SpeakAndWait_DBG]   StartMovieSequence_API called successfully.");

        // === STEP 5: Pause World ===
        LogToFile("[SpeakAndWait_DBG] STEP 5: Pausing world...");
        PauseAllNonScriptedEntities_API(m_pGameInterface, true);
        worldPaused = true;
        LogToFile("[SpeakAndWait_DBG]   PauseAllNonScriptedEntities_API(true) called successfully.");

        // === STEP 6 & 7: Call Speak ===
        LogToFile("[SpeakAndWait_DBG] STEP 6/7: Getting Hero and calling Speak...");
        CScriptThing* pHero = GetHero_API(m_pGameInterface);
        LogToFile("[SpeakAndWait_DBG]   GetHero_API returned: " + PtrToHex(pHero));

        void** pDataVTable = *(void***)seh_me.PImp_Data;
        tSpeak pSpeakFunc = (tSpeak)(pDataVTable[13]);
        LogToFile("[SpeakAndWait_DBG]   pSpeakFunc (VTable[13]) = " + PtrToHex((void*)pSpeakFunc));

        LogToFile("[SpeakAndWait_DBG]   Calling Speak...");
        pSpeakFunc(seh_me.PImp_Data, pHero, dialogueKey.c_str(), 2, 0, 1, 0);
        LogToFile("[SpeakAndWait_DBG]   Speak called successfully.");

        // === STEP 8: Wait for completion ===
        LogToFile("[SpeakAndWait_DBG] STEP 8: Entering wait loop...");
        tIsPerforming pIsPerforming = (tIsPerforming)((*(void***)seh_me.PImp_Data)[26]);
        LogToFile("[SpeakAndWait_DBG]   pIsPerforming (VTable[26]) = " + PtrToHex((void*)pIsPerforming));

        int waitFrames = 0;
        bool speechConfirmedPlaying = false;
        while (seh_me.PImp_Data && pIsPerforming(seh_me.PImp_Data)) {
            if (!speechConfirmedPlaying) {
                LogToFile("[SpeakAndWait_DBG]     Speech is confirmed playing.");
                speechConfirmedPlaying = true;
            }
            waitFrames++;
            if (waitFrames > 2000) { LogToFile("[SpeakAndWait_DBG]     WARNING: Timeout after 2000 frames."); break; }
            if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) { LogToFile("[SpeakAndWait_DBG]     Thread terminating during speech."); break; }

            // Log every 100 frames to show we are still alive in the loop
            if (waitFrames % 100 == 0) {
                LogToFile("[SpeakAndWait_DBG]     ... still waiting, frame " + std::to_string(waitFrames));
            }

            NewScriptFrame_API(m_pGameInterface);
        }
        LogToFile("[SpeakAndWait_DBG]   Wait loop finished after " + std::to_string(waitFrames) + " frames.");

    } while (false);

    // --- Unified Cleanup Stage ---
    LogToFile("[SpeakAndWait_DBG] STEP 9: Cleanup started...");
    if (worldPaused) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, false);
        LogToFile("[SpeakAndWait_DBG]   World unpaused.");
    }
    if (movieConstructed) {
        CBaseObject_Destroy_API((void*)movieBuffer);
        LogToFile("[SpeakAndWait_DBG]   Movie object destroyed.");
    }
    CBaseObject_Destroy_API(&seh_me);
    LogToFile("[SpeakAndWait_DBG]   seh_me object destroyed (script control implicitly released).");
    LogToFile("[SpeakAndWait_DBG] === FUNCTION EXIT ===");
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

