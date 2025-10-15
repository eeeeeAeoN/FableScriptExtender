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
// ADD THIS FUNCTION BACK, REPLACING THE OLD VERSION
void LuaEntityAPI::MakeBehavioral(CScriptThing* pMe) {
    if (!m_pGameInterface || !EntityAttachToScript_API || !GetActiveQuestName_API) {
        LogToFile("!!! ERROR: MakeBehavioral - required API functions not initialized!");
        return;
    }

    CCharString questName = { 0 };
    GetActiveQuestName_API(m_pGameInterface, &questName);

    if (questName.pStringData) {
        const char* text = CCharString_ToConstChar_API(&questName);
        if (text) {
            LogToFile("   [DIAGNOSTIC] GetActiveQuestName returned: '" + std::string(text) + "'. Attaching entity...");
            EntityAttachToScript_API(m_pGameInterface, pMe, &questName);
            LogToFile("   ...Entity attached successfully.");
        }
        else {
            LogToFile("   [DIAGNOSTIC] GetActiveQuestName returned a valid CCharString but the text was null.");
        }
        CCharString_Destroy(&questName);
    }
    else {
        LogToFile("   [DIAGNOSTIC] GetActiveQuestName returned a NULL CCharString. Cannot attach entity.");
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

// --- In LuaEntityAPI.cpp, replace the entire SpeakAndWait function ---

void LuaEntityAPI::SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey, int selectionMethod) {
    LogToFile("--- SpeakAndWait: INITIATED for entity '" + GetDataString(pMe) + "' ---");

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
        // STEP 1: Prepare the script control handle on the stack.
        LogToFile("    [SpeakAndWait] STEP 1: Preparing script control handle (seh_me)...");
        CBaseObject_Construct_API(&seh_me);
        seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
        seh_me.pImp.Data = nullptr;
        seh_me.pImp.Info = nullptr;

        // This check is a safety measure; for a new stack object, it will be correctly skipped.
        if (InitScriptObjectHelper1_API(&seh_me)) {
            InitScriptObjectHelper2_API(&seh_me);
        }

        // STEP 2: Gain script control. This populates seh_me.pImp.
        LogToFile("    [SpeakAndWait] STEP 2: Attempting to acquire script control...");
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            LogToFile("    [SpeakAndWait] ...Control acquired successfully on first attempt.");
        }
        else {
            LogToFile("    [SpeakAndWait] ...Initial attempt failed. Entering wait loop...");
            while (true) {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                    LogToFile("    [SpeakAndWait] ...Thread is terminating. Aborting control acquisition.");
                    break;
                }
                if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
                    controlAcquired = true;
                    LogToFile("    [SpeakAndWait] ...Control acquired successfully within wait loop.");
                    break;
                }
            }
        }

        if (!controlAcquired) {
            LogToFile("!!! ERROR: SpeakAndWait - Failed to acquire script control of entity. Aborting function.");
            break; // Jump to cleanup
        }

        // --- Steps 3, 4, 5, 6: Movie Mode & Dialogue ---
        // (This part of the logic is correct and remains unchanged)
        LogToFile("    [SpeakAndWait] STEP 3 & 4: Starting cinematic mode...");
        CBaseObject_Construct_API(&speech_movie);
        speech_movie.pVTable = g_pMovieObjectVTable;
        speech_movie.pImp.Data = nullptr;
        speech_movie.pImp.Info = nullptr;
        movieStarted = true;
        FableString classStr("Class");
        StartMovieSequence_API(m_pGameInterface, classStr, &speech_movie);
        PauseAllNonScriptedEntities_API(m_pGameInterface, true);
        worldPaused = true;
        LogToFile("    [SpeakAndWait] ...Cinematic mode started and world is paused.");

        LogToFile("    [SpeakAndWait] STEP 5 & 6: Issuing 'Speak' command...");
        CScriptGameResourceObjectScriptedThing* pExpert = (CScriptGameResourceObjectScriptedThing*)seh_me.pImp.Data;
        if (pExpert && pExpert->pVTable) {
            CScriptGameResourceObjectScriptedThingVTable* pVTable = (CScriptGameResourceObjectScriptedThingVTable*)pExpert->pVTable;
            CScriptThing* pHero = GetHero_API(m_pGameInterface);
            pVTable->Speak(pExpert, pHero, dialogueKey.c_str(), static_cast<ETextGroupSelectionMethod>(selectionMethod), false, true, false);
            LogToFile("    [SpeakAndWait] ...'Speak' command issued. Waiting for completion...");
            while (pExpert && pVTable->IsPerformingScriptTask(pExpert)) {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
            }
            LogToFile("    [SpeakAndWait] ...'Speak' command has completed.");
        }
        else {
            LogToFile("!!! ERROR: SpeakAndWait - Expert script object (pExpert) or its VTable is null!");
        }

    } while (false);

    // STEP 7: Cleanup
    LogToFile("    [SpeakAndWait] STEP 7: Starting cleanup...");
    if (worldPaused) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, false);
        LogToFile("    [SpeakAndWait] ...World unpaused.");
    }
    if (movieStarted) {
        if (CleanupMoviePImp_API) {
            CleanupMoviePImp_API(&speech_movie.pImp);
            LogToFile("    [SpeakAndWait] ...Movie implementation (pImp) cleaned up.");
        }
        CBaseObject_Destroy_API(&speech_movie);
        LogToFile("    [SpeakAndWait] ...Movie object destroyed.");
    }

    // *** THE FIX: Replicate the game's virtual destructor behavior ***
    if (controlAcquired) {
        // 1. Manually release the smart pointer reference first. This is what the virtual destructor does.
        InitScriptObjectHelper2_API(&seh_me);
        LogToFile("    [SpeakAndWait] ...Script control handle (seh_me.pImp) released via Helper2.");

        // 2. Then, destroy the base object itself.
        CBaseObject_Destroy_API(&seh_me);
        LogToFile("    [SpeakAndWait] ...Script control handle base object destroyed.");
    }

    LogToFile("--- SpeakAndWait: COMPLETED ---");
}

bool LuaEntityAPI::IsNull(CScriptThing* pMe) {
    if (!pMe) return true;

    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return true;

    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // IsNull is at vtable index 77
    return pVTable->IsNull(pImp);
}


sol::table LuaEntityAPI::GetPos(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    sol::table pos_table = lua.create_table();

    if (!pMe) return pos_table;

    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return pos_table;

    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // GetPos is at vtable index 6
    const C3DVector* pPos = pVTable->GetPos(pImp);

    if (pPos) {
        pos_table["x"] = pPos->x;
        pos_table["y"] = pPos->y;
        pos_table["z"] = pPos->z;
    }

    return pos_table;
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

// REPLACE THE PREVIOUS IsKilledByHero FUNCTION WITH THIS CORRECTED VERSION
bool LuaEntityAPI::IsKilledByHero(CScriptThing* pMe) {
    if (!pMe) return false;

    // 1. Get the real implementation object using a reinterpret_cast.
    // This forces the compiler to treat the pointer as a CGameScriptThing.
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);

    // 2. Safety check the real object and its vtable.
    if (!pImp || !pImp->pVTable) return false;

    // 3. Get the vtable, also using a reinterpret_cast.
    // This tells the compiler to treat the void** as a pointer to our vtable struct.
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // "First2" is the internal script name for the Hero.
    FableString heroName("First2");

    // 4. Call the real function on the implementation object.
    bool result = pVTable->MsgIsKilledBy(pImp, heroName);

    // Log the result for debugging.
    if (result) {
        LogToFile("    [ENTITY_API] IsKilledByHero check returned TRUE for entity '" + GetDataString(pMe) + "'.");
    }

    return result;
}

// ADD THESE NEW IMPLEMENTATIONS
bool LuaEntityAPI::MsgIsPresentedWithItem(CScriptThing* pMe, sol::this_state s) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    CCharString result = { 0 };
    // MsgIsPresentedWithItem is at vtable index 35
    bool wasPresented = pVTable->MsgIsPresentedWithItem(pImp, &result);
    if (wasPresented) {
        sol::state_view lua(s);
        const char* text = CCharString_ToConstChar_API(&result);
        if (text) {
            // Store the item name in a shared location for Lua to retrieve
            lua.set("g_PresentedItemName", std::string(text));
        }
        CCharString_Destroy(&result);
    }
    return wasPresented;
}

bool LuaEntityAPI::MsgIsHitByHero(CScriptThing* pMe) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);
    FableString heroName("SCRIPT_NAME_HERO");
    // MsgIsHitBy is at vtable index 21
    return pVTable->MsgIsHitBy(pImp, heroName);
}

// ADD THIS MISSING FUNCTION BODY
bool LuaEntityAPI::MsgIsHitByAnySpecialAbilityFromHero(CScriptThing* pMe) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);
    FableString heroName("SCRIPT_NAME_HERO");
    // MsgIsHitByAnySpecialAbilityFrom is at vtable index 42
    return pVTable->MsgIsHitByAnySpecialAbilityFrom(pImp, heroName);
}

bool LuaEntityAPI::MsgIsHitByHealLifeFromHero(CScriptThing* pMe) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);
    FableString heroName("SCRIPT_NAME_HERO");
    // MsgIsHitBySpecialAbilityFrom is at vtable index 41
    // HERO_ABILITY_HEAL_LIFE_SPELL is an enum value, likely 30 based on game data
    return pVTable->MsgIsHitBySpecialAbilityFrom(pImp, (EHeroAbility)30, heroName);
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