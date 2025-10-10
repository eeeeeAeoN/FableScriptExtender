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
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsTalkedToBy(pMe, heroName);
}

void LuaEntityAPI::SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey) {
    // Stack-allocated objects (matching the game exactly)
    CScriptGameResourceObjectScriptedThingBase seh_me;
    CScriptGameResourceObjectMovieBase speech_movie;
    bool controlAcquired = false;
    bool movieStarted = false;
    bool worldPaused = false;

    // Match the game's do-while(false) pattern for cleanup
    do
    {
        // Step 1: Initialize seh_me (script execution helper for Me)
        // This matches lines 114-120 in the game code
        CBaseObject_Construct_API(&seh_me);
        seh_me.pVTable = ASLR<void**>(0x127094C);  // CScriptGameResourceObjectScriptedThingBase::`vftable'
        seh_me.PImp.Data = nullptr;
        seh_me.PImp.Info = nullptr;

        // Step 2: Acquire scripting control over the entity
        // This matches lines 121-135 in the game code
        if (!StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST))
        {
            // Loop until we get control (or game terminates)
            while (true)
            {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) {
                    break;  // Game is shutting down
                }
                if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
                    controlAcquired = true;
                    break;  // Successfully acquired control
                }
            }
        }
        else
        {
            controlAcquired = true;
        }

        if (!controlAcquired || !seh_me.PImp.Data) {
            break;  // Couldn't get control, exit
        }

        // Step 3: Check for termination before proceeding
        if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) {
            break;
        }

        // Step 4: Set up the movie sequence (cinematic/dialogue mode)
        // This matches lines 140-151 in the game code
        CBaseObject_Construct_API(&speech_movie);
        speech_movie.pVTable = g_pMovieObjectVTable;  // CScriptGameResourceObjectMovieBase::`vftable'
        speech_movie.PImp.Data = nullptr;
        speech_movie.PImp.Info = nullptr;
        movieStarted = true;

        FableString classStr("Class");
        StartMovieSequence_API(m_pGameInterface, classStr, &speech_movie);

        // Step 5: Pause all non-scripted entities
        PauseAllNonScriptedEntities_API(m_pGameInterface, true);
        worldPaused = true;

        // Step 6: Check entity health before speaking (game does this)
        // We'll skip this check for simplicity, but it's at lines 152-154

        // Step 7: THE ACTUAL SPEAKING (lines 155-162)
        // Use the proper VTable structure for type safety
        CScriptThing* pHero = GetHero_API(m_pGameInterface);
        if (seh_me.PImp.Data)
        {
            CScriptGameResourceObjectScriptedThingBaseVTable* pVTable =
                (CScriptGameResourceObjectScriptedThingBaseVTable*)seh_me.PImp.Data->pVTable;

            // Call Speak with the exact parameters from the game:
            // - target = Hero
            // - dialogue = our key
            // - method = GROUP_SELECT_RANDOM_NO_REPEAT
            // - flags = 0, 1, 0
            pVTable->Speak(seh_me.PImp.Data, pHero, dialogueKey.c_str(), GROUP_SELECT_RANDOM_NO_REPEAT, false, true, false);

            // Step 8: Wait for speech to complete (lines 158-162)
            while (seh_me.PImp.Data && pVTable->IsPerformingScriptTask(seh_me.PImp.Data))
            {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) {
                    break;  // Game is terminating, exit speech loop
                }
            }
        }

        // Check for termination one more time before cleanup
        if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(pMe)) {
            break;
        }

    } while (false);

    // Step 9: Cleanup (matches lines 163-170 and other cleanup points)
    // The order matters: unpause world, then clean up and destruct objects.

    if (worldPaused) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, false);
    }

    if (movieStarted) {
        // ======================= THE RETAIL FIX =======================
        // The retail assembly shows an explicit call to a cleanup function
        // for the movie object's internal data BEFORE its destructor is called.
        // This prevents a resource leak and memory corruption.
        if (CleanupMoviePImp_API) {
            CleanupMoviePImp_API(&speech_movie);
        }
        // ==============================================================

        CBaseObject_Destroy_API(&speech_movie);
    }

    // Always destroy seh_me (the game's destructor handles its PImp cleanup implicitly
    // when script control is released, so no explicit cleanup call is needed for it).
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