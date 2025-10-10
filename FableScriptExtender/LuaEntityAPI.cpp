#include "LuaEntityAPI.h"
#include "EntityScriptingAPI.h" 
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
    // 1. Basic safety check on the wrapper object
    if (!pMe) return false;

    // 2. Get the real implementation object from the pImp pointer
    CGameScriptThing* pImp = (CGameScriptThing*)pMe->pImp.Data;

    // 3. Safety check the real object and its vtable
    if (!pImp || !pImp->pVTable) return false;

    // 4. Get the vtable of the IMPLEMENTATION object
    CGameScriptThingVTable* pVTable = (CGameScriptThingVTable*)pImp->pVTable;

    // 5. Create the "SCRIPT_NAME_HERO" string
    FableString heroName("SCRIPT_NAME_HERO");

    // --- NEW DEBUGGING ---
    LogToFile("        [DEBUG] IsTalkedToByHero: PRE-CALL to game function.");

    // 6. Call the REAL MsgIsTalkedToBy function
    bool result = pVTable->MsgIsTalkedToBy(pImp, heroName);

    // --- NEW DEBUGGING ---
    std::string resultStr = result ? "true" : "false";
    LogToFile("        [DEBUG] IsTalkedToByHero: POST-CALL. Game function returned: " + resultStr);

    return result;
}

// --- In LuaEntityAPI.cpp, replace the entire SpeakAndWait function ---

void LuaEntityAPI::SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey) {
    if (!m_pGameInterface || !StartScriptingEntity_API || !StartMovieSequence_API || !PauseAllNonScriptedEntities_API || !GetHero_API || !InitScriptObjectHelper1_API || !InitScriptObjectHelper2_API || !CBaseObject_Construct_API || !CBaseObject_Destroy_API || !CleanupMoviePImp_API) {
        LogToFile("!!! ERROR: SpeakAndWait - one or more required game API functions are null!");
        return;
    }

    CScriptGameResourceObjectScriptedThingBase seh_me;
    CScriptGameResourceObjectMovieBase speech_movie;
    bool controlAcquired = false;
    bool movieStarted = false;
    bool worldPaused = false;

    do
    {
        // STEP 1: Full Initialization of seh_me (Competitor Pattern)
        CBaseObject_Construct_API(&seh_me);
        seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
        seh_me.pImp.Data = nullptr;
        seh_me.pImp.Info = nullptr;
        if (InitScriptObjectHelper1_API(&seh_me)) {
            InitScriptObjectHelper2_API(&seh_me);
        }

        // STEP 2: Gain script control (Universal)
        if (!StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            while (true) {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
                if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
                    controlAcquired = true;
                    break;
                }
            }
        }
        else {
            controlAcquired = true;
        }
        if (!controlAcquired || !seh_me.pImp.Data) {
            LogToFile("!!! ERROR: SpeakAndWait - Failed to acquire script control of entity.");
            break;
        }

        // STEP 3 & 4: Enter cinematic mode & Pause world (Universal)
        CBaseObject_Construct_API(&speech_movie);
        speech_movie.pVTable = g_pMovieObjectVTable;
        speech_movie.pImp.Data = nullptr;
        speech_movie.pImp.Info = nullptr;
        movieStarted = true;
        FableString classStr("Class");
        StartMovieSequence_API(m_pGameInterface, classStr, &speech_movie);
        PauseAllNonScriptedEntities_API(m_pGameInterface, true);
        worldPaused = true;

        // STEP 5 & 6: Speak and Wait (Competitor Pattern)
        CScriptGameResourceObjectScriptedThing* pExpert = (CScriptGameResourceObjectScriptedThing*)seh_me.pImp.Data;
        if (pExpert && pExpert->pVTable) {
            CScriptGameResourceObjectScriptedThingVTable* pVTable = (CScriptGameResourceObjectScriptedThingVTable*)pExpert->pVTable;
            CScriptThing* pHero = GetHero_API(m_pGameInterface);

            // 'make_target_listen' is FALSE, matching the native scripts.
            // The facing is handled automatically by the movie sequence.
            pVTable->Speak(pExpert, pHero, dialogueKey.c_str(), GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false);

            while (pExpert && pVTable->IsPerformingScriptTask(pExpert)) {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
            }
        }

    } while (false);

    // STEP 7: Cleanup (Following the "Competitor" retail assembly EXACTLY)
    if (worldPaused) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, false);
    }
    if (movieStarted) {
        if (CleanupMoviePImp_API) {
            CleanupMoviePImp_API(&speech_movie.pImp);  // THE FIX
        }
        // Use the generic destructor for the movie object.
        CBaseObject_Destroy_API(&speech_movie);
    }
    if (controlAcquired) {
        // Use the generic destructor for the script control handle.
        CBaseObject_Destroy_API(&seh_me);
    }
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

// ADD THIS NEW FUNCTION IMPLEMENTATION
void LuaEntityAPI::SetReadableText(CScriptThing* pMe, const std::string& textTag)
{
    if (!m_pGameInterface || !pMe || !SetReadableObjectTextTag_API)
    {
        return;
    }
    // Use the FableString RAII wrapper to handle CCharString creation and destruction
    FableString fsTextTag(textTag.c_str());
    SetReadableObjectTextTag_API(m_pGameInterface, pMe, fsTextTag);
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