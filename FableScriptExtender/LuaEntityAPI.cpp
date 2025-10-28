#include "LuaEntityAPI.h"
#include "EntityScriptingAPI.h" 
#include "GameInterface.h"
#include "FableAPI.h"
#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include <windows.h>
#include <sstream>

CScriptGameResourceObjectScriptedThingVTable* LuaEntityAPI::GetExpertVTable(CScriptThing* pMe) {
    // Basic null checks
    if (!pMe) {
        // LogToFile("!!! GetExpertVTable Error: pMe is NULL!"); // Optional detailed log
        return nullptr;
    }
    if (!pMe->pImp.Data) {
        std::stringstream ss_log;
        ss_log << "!!! GetExpertVTable Error: pMe (0x" << pMe << ")->pImp.Data is NULL!";
        LogToFile(ss_log.str());
        return nullptr;
    }
    // Get the implementation object (expert)
    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pMe->pImp.Data);
    if (!pExpert->pVTable) {
        std::stringstream ss_log;
        ss_log << "!!! GetExpertVTable Error: pExpert (0x" << pExpert << ")->pVTable is NULL!";
        LogToFile(ss_log.str());
        return nullptr;
    }
    // Return the VTable pointer, cast to our struct type
    return reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable);
}

void LuaEntityAPI::SetGameInterface(CGameScriptInterfaceBase* pInterface)
{
    m_pGameInterface = pInterface;
}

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

    if (!pMe) return false;

    CGameScriptThing* pImp = (CGameScriptThing*)pMe->pImp.Data;

    if (!pImp || !pImp->pVTable) return false;

    CGameScriptThingVTable* pVTable = (CGameScriptThingVTable*)pImp->pVTable;

    FableString heroName("SCRIPT_NAME_HERO");

    bool result = pVTable->MsgIsTalkedToBy(pImp, heroName);

    return result;
}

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
        LogToFile("    [SpeakAndWait] STEP 1: Preparing script control handle (seh_me)...");
        CBaseObject_Construct_API(&seh_me);
        seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
        seh_me.pImp.Data = nullptr;
        seh_me.pImp.Info = nullptr;

        if (InitScriptObjectHelper1_API(&seh_me)) {
            InitScriptObjectHelper2_API(&seh_me);
        }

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
            break;
        }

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

    if (controlAcquired) {
        InitScriptObjectHelper2_API(&seh_me);
        LogToFile("    [SpeakAndWait] ...Script control handle (seh_me.pImp) released via Helper2.");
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

    return pVTable->IsNull(pImp);
}

sol::table LuaEntityAPI::GetPos(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    sol::table pos_table = lua.create_table();

    if (!pMe) return pos_table;

    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return pos_table;

    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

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

void LuaEntityAPI::SetReadableText(CScriptThing* pMe, const std::string& textTag)
{
    if (!m_pGameInterface || !pMe || !SetReadableObjectTextTag_API)
    {
        return;
    }
    FableString fsTextTag(textTag.c_str());
    SetReadableObjectTextTag_API(m_pGameInterface, pMe, fsTextTag);
}

bool LuaEntityAPI::IsKilledByHero(CScriptThing* pMe) {
    if (!pMe) return false;

    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);

    if (!pImp || !pImp->pVTable) return false;

    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    FableString heroName("First2");

    bool result = pVTable->MsgIsKilledBy(pImp, heroName);

    if (result) {
        LogToFile("    [ENTITY_API] IsKilledByHero check returned TRUE for entity '" + GetDataString(pMe) + "'.");
    }

    return result;
}

bool LuaEntityAPI::MsgIsPresentedWithItem(CScriptThing* pMe, sol::this_state s) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    CCharString result = { 0 };
    bool wasPresented = pVTable->MsgIsPresentedWithItem(pImp, &result);
    if (wasPresented) {
        sol::state_view lua(s);
        const char* text = CCharString_ToConstChar_API(&result);
        if (text) {
            lua.set("g_PresentedItemName", std::string(text));
        }
        CCharString_Destroy(&result);
    }
    return wasPresented;
}

bool LuaEntityAPI::MsgIsKilledBy(CScriptThing* pMe, const std::string& killerName) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);
    if (!pVTable->MsgIsKilledBy) {
        LogToFile("!!! ERROR: MsgIsKilledBy - function pointer is null in CGameScriptThing VTable!");
        return false;
    }
    FableString fsKillerName(killerName.c_str());
    bool result = pVTable->MsgIsKilledBy(pImp, fsKillerName.get());
    if (result) {
        LogToFile("    [ENTITY_API] MsgIsKilledBy check returned TRUE for entity '" + GetDataString(pMe) + "' and killer '" + killerName + "'.");
    }
    return result;
}

bool LuaEntityAPI::MsgIsHitByHero(CScriptThing* pMe) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitBy(pImp, heroName);
}

bool LuaEntityAPI::MsgIsHitByAnySpecialAbilityFromHero(CScriptThing* pMe) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitByAnySpecialAbilityFrom(pImp, heroName);
}

bool LuaEntityAPI::MsgIsHitByHealLifeFromHero(CScriptThing* pMe) {
    if (!pMe) return false;
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitBySpecialAbilityFrom(pImp, (EHeroAbility)30, heroName);
}

bool LuaEntityAPI::IsAwareOfHero(CScriptThing* pMe) {
    if (!pMe) return false;
    // Get implementation pointer and vtable
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // Check function pointer validity
    if (!pVTable->IsAwareOfHero) {
        // LogToFile("!!! ERROR: IsAwareOfHero - function pointer is null in VTable!"); // Optional log
        return false;
    }
    // Call the function
    return pVTable->IsAwareOfHero(pImp);
}

bool LuaEntityAPI::IsPerformingScriptTask(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingVTable* pVTable = GetExpertVTable(pMe);
    // Check VTable and the specific function pointer
    if (!pVTable || !pVTable->IsPerformingScriptTask) {
        // LogToFile("!!! ERROR: IsPerformingScriptTask function pointer invalid!"); // Optional log
        return false; // Assume not performing task if we can't check
    }
    // Call the function using the implementation pointer (pMe->pImp.Data)
    return pVTable->IsPerformingScriptTask(pMe->pImp.Data);
}

sol::object LuaEntityAPI::MsgExpressionPerformedTo(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    if (!pMe) return sol::make_object(lua, sol::nil);
    // Get implementation pointer and vtable
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return sol::make_object(lua, sol::nil);
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // Check function pointer validity
    if (!pVTable->MsgExpressionPerformedTo || !CCharString_ToConstChar_API || !CCharString_Destroy) {
        // LogToFile("!!! ERROR: MsgExpressionPerformedTo prerequisites failed!"); // Optional log
        return sol::make_object(lua, sol::nil);
    }

    CCharString expressionNameResult = { 0 }; // Output parameter
    bool messageTriggered = pVTable->MsgExpressionPerformedTo(pImp, &expressionNameResult);

    if (messageTriggered && expressionNameResult.pStringData) {
        const char* text = CCharString_ToConstChar_API(&expressionNameResult);
        if (text) {
            std::string name(text);
            CCharString_Destroy(&expressionNameResult);
            return sol::make_object(lua, name); // Return expression name string
        }
        CCharString_Destroy(&expressionNameResult); // Destroy even if conversion failed
    }

    // Message not triggered or string conversion failed
    if (expressionNameResult.pStringData) CCharString_Destroy(&expressionNameResult); // Ensure cleanup if message was false but string was allocated
    return sol::make_object(lua, sol::nil); // Return nil
}

int LuaEntityAPI::MsgHowLongWasExpressionPerformed(CScriptThing* pMe) {
    if (!pMe) return 0; // Or return -1 to indicate error
    // Get implementation pointer and vtable
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return 0;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // Check function pointer validity
    if (!pVTable->MsgHowLongWasExpressionPerformed) {
        // LogToFile("!!! ERROR: MsgHowLongWasExpressionPerformed - function pointer is null in VTable!"); // Optional log
        return 0;
    }
    // Call the function
    return pVTable->MsgHowLongWasExpressionPerformed(pImp);
}

sol::object LuaEntityAPI::MsgReceivedMoney(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    if (!pMe) return sol::make_object(lua, sol::nil);
    // Get implementation pointer and vtable
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return sol::make_object(lua, sol::nil);
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // Check function pointer validity
    if (!pVTable->MsgReceivedMoney) {
        // LogToFile("!!! ERROR: MsgReceivedMoney - function pointer is null in VTable!"); // Optional log
        return sol::make_object(lua, sol::nil);
    }

    int amountReceived = 0; // Output parameter
    bool messageTriggered = pVTable->MsgReceivedMoney(pImp, &amountReceived);

    if (messageTriggered) {
        return sol::make_object(lua, amountReceived); // Return the amount
    }
    else {
        return sol::make_object(lua, sol::nil); // Return nil if message not triggered
    }
}

void LuaEntityAPI::MoveToPosition(CScriptThing* pMe, sol::table position, float radius, int moveType) {
    LogToFile("===== MoveToPosition Wrapper (With Wait Loop) START =====");
    std::stringstream ss_log;

    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: MoveToPosition - one or more required game API functions are null!");
        LogToFile("===== MoveToPosition Wrapper END (Failure: API Missing) =====");
        return;
    }

    // --- Input Validation ---
    if (!pMe) {
        LogToFile("!!! ERROR: MoveToPosition - pMe is NULL!");
        return;
    }
    if (!pMe->pImp.Data) {
        LogToFile("!!! ERROR: MoveToPosition - pMe->pImp.Data is NULL!");
        return;
    }

    // Extract position from Lua table
    sol::optional<float> optX = position["x"];
    sol::optional<float> optY = position["y"];
    sol::optional<float> optZ = position["z"];
    C3DVector pos = {
        optX ? *optX : 0.0f,
        optY ? *optY : 0.0f,
        optZ ? *optZ : 0.0f
    };

    ss_log << "    Target position: x=" << pos.x << ", y=" << pos.y << ", z=" << pos.z
        << ", radius=" << radius << ", moveType=" << moveType;
    LogToFile(ss_log.str());

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    LogToFile("    [MoveToPosition] STEP 1: Preparing script control handle (seh_me)...");
    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr;
    seh_me.pImp.Info = nullptr;

    LogToFile("    [MoveToPosition] STEP 2: Attempting to acquire script control...");
    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            LogToFile("    [MoveToPosition] ...Control acquired successfully.");
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            LogToFile("    [MoveToPosition] ...Thread is terminating during control acquisition. Aborting.");
            break;
        }
    }

    // --- If Control Acquired, Issue Command and Wait ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
            reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) {
                LogToFile("    [MoveToPosition] STEP 3: Clearing existing commands...");
                try {
                    pVTable->ClearCommands(pExpert);
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during ClearCommands call!");
                }
            }
            else {
                LogToFile("!!! WARNING: ClearCommands function pointer is null!");
            }

            // --- Issue MoveToPosition Command ---
            if (pVTable->MoveToPosition) {
                LogToFile("    [MoveToPosition] STEP 4: Issuing MoveToPosition command...");
                EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);

                // Parameters: b1 = avoid_obstacles (true), b2 = ignore_path_preferability (false)
                bool bAvoidObstacles = true;
                bool bIgnorePathPref = false;

                ss_log.str("");
                ss_log << "  Parameters for API call:"
                    << "\n    this (pExpert): 0x" << std::hex << pExpert
                    << "\n    position: (" << std::dec << pos.x << ", " << pos.y << ", " << pos.z << ")"
                    << "\n    radius: " << radius
                    << "\n    moveType: " << moveType
                    << "\n    avoid_obstacles: " << (bAvoidObstacles ? "true" : "false")
                    << "\n    ignore_path_pref: " << (bIgnorePathPref ? "true" : "false");
                LogToFile(ss_log.str());

                try {
                    pVTable->MoveToPosition(pExpert, &pos, radius, eMoveType, bAvoidObstacles, bIgnorePathPref);
                    LogToFile("    [MoveToPosition] ...MoveToPosition command issued successfully.");

                    // *** CRITICAL: Wait for the action to complete ***
                    if (pVTable->IsPerformingScriptTask) {
                        LogToFile("    [MoveToPosition] STEP 5: Waiting for movement to complete...");
                        int waitFrames = 0;
                        while (pVTable->IsPerformingScriptTask(pExpert)) {
                            NewScriptFrame_API(m_pGameInterface);
                            waitFrames++;

                            // Check for thread termination
                            if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                                LogToFile("    [MoveToPosition] ...Thread terminated during movement (waited " + std::to_string(waitFrames) + " frames).");
                                break;
                            }
                        }
                        LogToFile("    [MoveToPosition] ...Movement completed after " + std::to_string(waitFrames) + " frames.");
                    }
                    else {
                        LogToFile("!!! WARNING: IsPerformingScriptTask not available - cannot wait for completion!");
                    }
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during MoveToPosition call or wait loop!");
                }
            }
            else {
                LogToFile("!!! ERROR: MoveToPosition function pointer is null in derived VTable!");
            }
        }
        else {
            LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!");
        }

        // --- Cleanup ---
        LogToFile("    [MoveToPosition] STEP 6: Releasing script control handle...");
        CSGROSTB_Destroy_API(&seh_me);
        LogToFile("    [MoveToPosition] ...Script control handle destroyed.");
    }
    else {
        LogToFile("!!! WARN: Control not acquired, calling destructor on unlinked handle...");
        CSGROSTB_Destroy_API(&seh_me);
    }

    LogToFile("===== MoveToPosition Wrapper END =====");
}

void LuaEntityAPI::MoveToThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float radius, int moveType /*EScriptEntityMoveType*/) {
    LogToFile("===== MoveToThing Wrapper (With Wait Loop) START =====");
    std::stringstream ss_log;

    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: MoveToThing - one or more required game API functions are null!");
        LogToFile("===== MoveToThing Wrapper END (Failure: API Missing) =====");
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();

    // --- Input Validation ---
    if (!pMe) {
        LogToFile("!!! ERROR: MoveToThing - pMe is NULL!");
        return;
    }
    if (!pTargetThing) {
        LogToFile("!!! ERROR: MoveToThing - pTargetThing is NULL!");
        return;
    }
    if (!pMe->pImp.Data) {
        LogToFile("!!! ERROR: MoveToThing - pMe->pImp.Data is NULL!");
        return;
    }

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    LogToFile("    [MoveToThing] STEP 1: Preparing script control handle (seh_me)...");
    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr;
    seh_me.pImp.Info = nullptr;

    LogToFile("    [MoveToThing] STEP 2: Attempting to acquire script control...");
    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            LogToFile("    [MoveToThing] ...Control acquired successfully.");
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            LogToFile("    [MoveToThing] ...Thread is terminating during control acquisition. Aborting.");
            break;
        }
    }

    // --- If Control Acquired, Issue Command and Wait ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
            reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) {
                LogToFile("    [MoveToThing] STEP 3: Clearing existing commands...");
                try {
                    pVTable->ClearCommands(pExpert);
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during ClearCommands call!");
                }
            }

            // --- Issue MoveToThing Command ---
            if (pVTable->MoveToThing) {
                LogToFile("    [MoveToThing] STEP 4: Issuing MoveToThing command...");
                EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);
                const CScriptThing* pConstTargetThing = pTargetThing;
                float proximity = radius;
                CTCScriptedControl* pWait = nullptr;
                bool bAvoidObstacles = true;
                bool bIgnorePathPref = false;
                bool bFaceMovement = true;

                try {
                    pVTable->MoveToThing(pExpert, pConstTargetThing, proximity, eMoveType,
                        pWait, bAvoidObstacles, bIgnorePathPref, bFaceMovement);
                    LogToFile("    [MoveToThing] ...MoveToThing command issued successfully.");

                    // *** CRITICAL: Wait for the action to complete ***
                    if (pVTable->IsPerformingScriptTask) {
                        LogToFile("    [MoveToThing] STEP 5: Waiting for movement to complete...");
                        int waitFrames = 0;
                        while (pVTable->IsPerformingScriptTask(pExpert)) {
                            NewScriptFrame_API(m_pGameInterface);
                            waitFrames++;

                            // Check for thread termination
                            if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                                LogToFile("    [MoveToThing] ...Thread terminated during movement (waited " + std::to_string(waitFrames) + " frames).");
                                break;
                            }
                        }
                        LogToFile("    [MoveToThing] ...Movement completed after " + std::to_string(waitFrames) + " frames.");
                    }
                    else {
                        LogToFile("!!! WARNING: IsPerformingScriptTask not available - cannot wait for completion!");
                    }
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during MoveToThing call or wait loop!");
                }
            }
            else {
                LogToFile("!!! ERROR: MoveToThing function pointer is null in derived VTable!");
            }
        }
        else {
            LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!");
        }

        // --- Cleanup ---
        LogToFile("    [MoveToThing] STEP 6: Releasing script control handle...");
        CSGROSTB_Destroy_API(&seh_me);
        LogToFile("    [MoveToThing] ...Script control handle destroyed.");
    }
    else {
        LogToFile("!!! WARN: Control not acquired, calling destructor on unlinked handle...");
        CSGROSTB_Destroy_API(&seh_me);
    }

    LogToFile("===== MoveToThing Wrapper END =====");
}

void LuaEntityAPI::ClearCommands(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingVTable* pVTable = GetExpertVTable(pMe);
    if (!pVTable || !pVTable->ClearCommands) return;

    pVTable->ClearCommands(pMe->pImp.Data);
}

void LuaEntityAPI::PerformExpression(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& expressionName) {
    CScriptGameResourceObjectScriptedThingVTable* pVTable = GetExpertVTable(pMe);
    CScriptThing* pTargetThing = spTargetThing.get(); // Target can be null/optional in game
    if (!pVTable || !pVTable->PerformExpression) return;

    FableString fsExpr(expressionName.c_str());
    pVTable->PerformExpression(pMe->pImp.Data, pTargetThing, fsExpr);
}

void LuaEntityAPI::PlayAnimation(CScriptThing* pMe, const std::string& animName,
    sol::optional<bool> waitForFinish, sol::optional<bool> stayOnLastFrame, sol::optional<bool> allowLooking)
{
    LogToFile("===== PlayAnimation Wrapper (Correct Destructor Cleanup) START ====="); // Log updated
    std::stringstream ss_log;

    // --- Prerequisite Checks ---
    // Make sure we have pointers to necessary game functions and the correct destructor
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API || // Use the correct destructor check
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: PlayAnimation - one or more required game API functions, VTables, or the CSGROSTB_Destroy_API pointer are null!");
        LogToFile("===== PlayAnimation Wrapper END (Failure: API Missing) =====");
        return;
    }

    // --- Input Validation ---
    if (!pMe) {
        LogToFile("!!! ERROR: PlayAnimation - pMe is NULL.");
        LogToFile("===== PlayAnimation Wrapper END (Failure: pMe Null) =====");
        return;
    }
    if (!pMe->pImp.Data) {
        ss_log << "!!! ERROR: PlayAnimation - pMe->pImp.Data is NULL for pMe 0x" << std::hex << pMe << ".";
        LogToFile(ss_log.str());
        LogToFile("===== PlayAnimation Wrapper END (Failure: pMe->pImp Null) =====");
        return;
    }

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me; // Stack-allocated handle
    bool controlAcquired = false;

    LogToFile("    [PlayAnimation] STEP 1: Preparing script control handle (seh_me)...");
    CBaseObject_Construct_API(&seh_me); // Construct base object part on stack
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable; // Assign base VTable
    seh_me.pImp.Data = nullptr; seh_me.pImp.Info = nullptr;
    // No Helper1/Helper2 needed for initialization here based on assembly

    LogToFile("    [PlayAnimation] STEP 2: Attempting to acquire script control...");
    while (true) { // Loop to acquire control
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            LogToFile("    [PlayAnimation] ...Control acquired successfully.");
            break; // Exit loop on success
        }

        // Yield if control failed
        NewScriptFrame_API(m_pGameInterface);

        // Check for termination
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            LogToFile("    [PlayAnimation] ...Thread is terminating during control acquisition. Aborting.");
            break; // Exit loop if script is ending
        }
    }

    // --- If Control Acquired, Issue Command ---
    if (controlAcquired) {
        // Get the actual implementation pointer (Expert) and its VTable from the handle
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) {
                LogToFile("    [PlayAnimation] STEP 3: Clearing existing commands...");
                try { pVTable->ClearCommands(pExpert); }
                catch (...) { LogToFile("!!! EXCEPTION during ClearCommands call!"); }
            }
            else { LogToFile("!!! WARNING: ClearCommands function pointer is null in derived VTable!"); }

            // --- Prepare Parameters and Call PlayAnimation ---
            if (pVTable->PlayAnimation) {
                LogToFile("    [PlayAnimation] STEP 4: Issuing PlayAnimation command...");
                FableString fsAnim(animName.c_str());

                // Determine blocking flag from Lua input
                bool bWaitForFinish = waitForFinish.value_or(true); // Default to blocking if Lua provides nil or nothing

                // Set other flags based on Lua input or defaults
                bool bStayOnLastFrame = stayOnLastFrame.value_or(false);
                bool bAllowLooking = allowLooking.value_or(false);
                CTCScriptedControl* overwrite_actions = nullptr; // We clear manually
                bool add_as_queued = false;
                bool use_physics = true;
                bool camera_update = false;

                // Log parameters before call
                ss_log.str("");
                ss_log << "  Parameters for API call:"
                    << "\n    this (pExpert): 0x" << std::hex << pExpert
                    << "\n    animName: " << animName
                    << "\n    stay_on_last_frame: " << (bStayOnLastFrame ? "true" : "false")
                    << "\n    overwrite_existing_actions: 0x" << std::hex << overwrite_actions
                    << "\n    add_as_queued_action: " << (add_as_queued ? "true" : "false")
                    << "\n    wait_for_anim_to_finish: " << (bWaitForFinish ? "true" : "false") // Passed to game
                    << "\n    use_physics: " << (use_physics ? "true" : "false")
                    << "\n    camera_update: " << (camera_update ? "true" : "false")
                    << "\n    allow_looking: " << (bAllowLooking ? "true" : "false");
                LogToFile(ss_log.str());

                try {
                    // Call the VTable function using pExpert as 'this'
                    pVTable->PlayAnimation(
                        pExpert,
                        fsAnim,
                        bStayOnLastFrame,
                        overwrite_actions,
                        add_as_queued,
                        bWaitForFinish,      // Pass blocking flag to game
                        use_physics,
                        camera_update,
                        bAllowLooking
                    );
                    LogToFile("    [PlayAnimation] ...PlayAnimation command issued successfully.");

                    // --- Conditional Wait Loop (If blocking was requested) ---
                    if (bWaitForFinish) {
                        LogToFile("    [PlayAnimation] STEP 4.5: Entering wait loop (blocking)...");
                        if (pVTable->IsPerformingScriptTask) {
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface); // Yield
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                                    LogToFile("    [PlayAnimation] ...Thread terminated during wait loop.");
                                    break; // Exit wait loop if script is ending
                                }
                            }
                            LogToFile("    [PlayAnimation] ...Wait loop finished.");
                        }
                        else {
                            LogToFile("!!! WARNING: IsPerformingScriptTask function pointer is null! Cannot block properly.");
                        }
                    } // --- End Wait Loop ---

                }
                catch (const std::exception& e) {
                    ss_log.str("");
                    ss_log << "!!! C++ EXCEPTION during PlayAnimation call or wait loop: " << e.what();
                    LogToFile(ss_log.str());
                }
                catch (...) {
                    LogToFile("!!! UNKNOWN C++ EXCEPTION during PlayAnimation call or wait loop!");
                }

            }
            else { LogToFile("!!! ERROR: PlayAnimation function pointer is null in derived VTable!"); }
        }
        else { LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!"); }

        // --- CORRECTED ASSEMBLY-ACCURATE Cleanup ---
        LogToFile("    [PlayAnimation] STEP 5: Releasing script control handle (seh_me) via Correct Destructor ONLY...");
        // Call the specific destructor for CScriptGameResourceObjectScriptedThingBase
        CSGROSTB_Destroy_API(&seh_me);
        LogToFile("    [PlayAnimation] ...Script control handle object destroyed via CSGROSTB_Destroy_API.");
        // No Helper2 needed here as the correct destructor should handle full release.
        // --- End Corrected Cleanup ---

    }
    else {
        // Control acquisition failed cleanup
        LogToFile("!!! WARN: Control not acquired, calling CSGROSTB_Destroy_API on potentially unlinked handle...");
        CSGROSTB_Destroy_API(&seh_me); // Still need to call destructor on the stack object
    }
    LogToFile("===== PlayAnimation Wrapper END =====");
}

void LuaEntityAPI::PlayCombatAnimation(CScriptThing* pMe, const std::string& animName,
    sol::optional<bool> waitForFinish, sol::optional<bool> allowLooking) // Keep optionals for flexibility, override below
{
    LogToFile("===== PlayCombatAnimation Wrapper (Correct Cleanup) START =====");
    std::stringstream ss_log;

    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    { /* ... Error Log ... */ return;
    }

    // --- Input Validation ---
    if (!pMe) { /* ... Null check log ... */ return; }
    if (!pMe->pImp.Data) { /* ... Null check log ... */ return; }

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    LogToFile("    [PlayCombatAnimation] STEP 1: Preparing script control handle (seh_me)...");
    CBaseObject_Construct_API(&seh_me);
    // seh_me.pVTable = ...; // No need to set VTable manually
    seh_me.pImp.Data = nullptr; seh_me.pImp.Info = nullptr;

    LogToFile("    [PlayCombatAnimation] STEP 2: Attempting to acquire script control...");
    while (true) { // Loop to acquire control
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true; LogToFile("    [PlayCombatAnimation] ...Control acquired successfully."); break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            LogToFile("    [PlayCombatAnimation] ...Thread is terminating during control acquisition. Aborting."); break;
        }
    }

    // --- If Control Acquired, Issue Command ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) { /* ... ClearCommands call ... */ }
            else { /* ... Warning log ... */ }

            // --- Prepare Parameters and Call PlayCombatAnimation ---
            if (pVTable->PlayCombatAnimation) { // Check function pointer
                LogToFile("    [PlayCombatAnimation] STEP 4: Issuing PlayCombatAnimation command...");
                FableString fsAnim(animName.c_str());

                // --- Set parameters based on user request ---
                bool bWaitForFinish = true; // Hardcoded true as requested
                bool bAllowLooking = true;  // Hardcoded true as requested
                bool use_physics = true;    // Hardcoded true as requested
                CTCScriptedControl* overwrite_actions = nullptr; // Pass nullptr
                bool add_as_queued = true;   // Hardcoded true as requested
                bool camera_update = true;   // Hardcoded true as requested
                // --- End Parameter Setup ---

                ss_log.str(""); ss_log << "  Parameters for API call:" /* ... logging ... */; LogToFile(ss_log.str());

                try {
                    // Call the VTable function using pExpert as 'this'
                    pVTable->PlayCombatAnimation(
                        pExpert,
                        fsAnim,
                        use_physics,
                        overwrite_actions,
                        add_as_queued,
                        bWaitForFinish,      // Pass blocking flag to game
                        camera_update,
                        bAllowLooking
                    );
                    LogToFile("    [PlayCombatAnimation] ...PlayCombatAnimation command issued successfully.");

                    // --- Conditional Wait Loop (If blocking was requested) ---
                    if (bWaitForFinish) { // Always true based on hardcoded value above
                        LogToFile("    [PlayCombatAnimation] STEP 4.5: Entering wait loop (blocking)...");
                        if (pVTable->IsPerformingScriptTask) {
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface); // Yield
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
                            }
                            LogToFile("    [PlayCombatAnimation] ...Wait loop finished.");
                        }
                        else { /* ... Warning log ... */ }
                    } // --- End Wait Loop ---

                }
                catch (...) { /* Exception log */ }

            }
            else { LogToFile("!!! ERROR: PlayCombatAnimation function pointer is null in derived VTable!"); }
        }
        else { /* Error log */ }

        // --- CORRECTED ASSEMBLY-ACCURATE Cleanup ---
        LogToFile("    [PlayCombatAnimation] STEP 5: Releasing script control handle (seh_me) via Correct Destructor ONLY...");
        CSGROSTB_Destroy_API(&seh_me);
        LogToFile("    [PlayCombatAnimation] ...Script control handle object destroyed via CSGROSTB_Destroy_API.");
        // --- End Corrected Cleanup ---

    }
    else { /* ... Failed acquisition cleanup ... */ }

    LogToFile("===== PlayCombatAnimation Wrapper END =====");
}

void LuaEntityAPI::PlayLoopingAnimation(CScriptThing* pMe, const std::string& animName, int loopCount,
    sol::optional<bool> waitForFinish, sol::optional<bool> useMovement, sol::optional<bool> allowLooking) // Keep allowLooking optional
{
    LogToFile("===== PlayLoopingAnimation Wrapper (Correct Cleanup) START =====");
    std::stringstream ss_log;

    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    { /* ... Error Log ... */ return;
    }

    // --- Input Validation ---
    if (!pMe) { /* ... Null check log ... */ return; }
    if (!pMe->pImp.Data) { /* ... Null check log ... */ return; }

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    LogToFile("    [PlayLoopingAnimation] STEP 1: Preparing script control handle (seh_me)...");
    CBaseObject_Construct_API(&seh_me);
    // seh_me.pVTable = ...; // No need to set VTable manually
    seh_me.pImp.Data = nullptr; seh_me.pImp.Info = nullptr;

    LogToFile("    [PlayLoopingAnimation] STEP 2: Attempting to acquire script control...");
    while (true) { // Loop to acquire control
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true; LogToFile("    [PlayLoopingAnimation] ...Control acquired successfully."); break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            LogToFile("    [PlayLoopingAnimation] ...Thread is terminating during control acquisition. Aborting."); break;
        }
    }

    // --- If Control Acquired, Issue Command ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) { /* ... ClearCommands call ... */ }
            else { /* ... Warning log ... */ }

            // --- Prepare Parameters and Call PlayLoopingAnimation ---
            if (pVTable->PlayLoopingAnimation) { // Check function pointer
                LogToFile("    [PlayLoopingAnimation] STEP 4: Issuing PlayLoopingAnimation command...");
                FableString fsAnim(animName.c_str());

                // --- Set parameters based on user request ---
                bool bWaitForFinish = waitForFinish.value_or(false); // Default non-blocking for loops
                bool bUseMovement = useMovement.value_or(false);     // Default no root motion for loops
                bool bAllowLooking = true; // Hardcoded true as requested
                int num_loops = loopCount; // Direct from Lua

                // Hardcoded defaults based on user request / common sense
                CTCScriptedControl* overwrite_actions = nullptr; // Pass nullptr
                bool add_as_queued = true;   // Hardcoded true as requested
                bool use_physics = true;     // Hardcoded true as requested
                bool camera_update = true;   // Hardcoded true as requested
                // --- End Parameter Setup ---


                ss_log.str(""); ss_log << "  Parameters for API call:" /* ... logging ... */; LogToFile(ss_log.str());

                try {
                    // Call the VTable function using pExpert as 'this'
                    pVTable->PlayLoopingAnimation(
                        pExpert,
                        fsAnim,
                        num_loops,
                        bUseMovement,
                        overwrite_actions,
                        add_as_queued,
                        bWaitForFinish,      // Pass blocking flag to game
                        use_physics,
                        camera_update,
                        bAllowLooking
                    );
                    LogToFile("    [PlayLoopingAnimation] ...PlayLoopingAnimation command issued successfully.");

                    // --- Conditional Wait Loop (If blocking was requested) ---
                    if (bWaitForFinish) {
                        LogToFile("    [PlayLoopingAnimation] STEP 4.5: Entering wait loop (blocking)...");
                        if (pVTable->IsPerformingScriptTask) {
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface); // Yield
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
                            }
                            LogToFile("    [PlayLoopingAnimation] ...Wait loop finished.");
                        }
                        else { /* ... Warning log ... */ }
                    } // --- End Wait Loop ---

                }
                catch (...) { /* Exception log */ }

            }
            else { LogToFile("!!! ERROR: PlayLoopingAnimation function pointer is null in derived VTable!"); }
        }
        else { /* Error log */ }

        // --- CORRECTED ASSEMBLY-ACCURATE Cleanup ---
        LogToFile("    [PlayLoopingAnimation] STEP 5: Releasing script control handle (seh_me) via Correct Destructor ONLY...");
        CSGROSTB_Destroy_API(&seh_me);
        LogToFile("    [PlayLoopingAnimation] ...Script control handle object destroyed via CSGROSTB_Destroy_API.");
        // --- End Corrected Cleanup ---

    }
    else { /* ... Failed acquisition cleanup ... */ }

    LogToFile("===== PlayLoopingAnimation Wrapper END =====");
}

void LuaEntityAPI::MoveToAndPickUpGenericBox(CScriptThing* pMe, CScriptThing* pBox, int moveType, sol::optional<bool> avoidObstacles) {
    CScriptGameResourceObjectScriptedThingVTable* pVTable = GetExpertVTable(pMe);
    // Note: This API might be on the Base VTable (CScriptGameResourceObjectScriptedThingBaseVTable)
    // Adjust GetExpertVTable or use the correct VTable pointer if necessary.
    // Assuming GetExpertVTable works for now.
    if (!pVTable || !pVTable->MoveToAndPickUpGenericBox || !pBox) return;

    EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);
    BOOL bAvoidObstacles = avoidObstacles.value_or(true); // Default: try to avoid

    // Call the function using pMe->pImp.Data as 'This'
    pVTable->MoveToAndPickUpGenericBox(pMe->pImp.Data, pBox, eMoveType, bAvoidObstacles);
}

void LuaEntityAPI::DropGenericBox(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingVTable* pVTable = GetExpertVTable(pMe);
    if (!pVTable || !pVTable->DropGenericBox) return;

    pVTable->DropGenericBox(pMe->pImp.Data);
}

void LuaEntityAPI::UnsheatheWeapons(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingVTable* pVTable = GetExpertVTable(pMe);
    if (!pVTable || !pVTable->UnsheatheWeapons) return;

    pVTable->UnsheatheWeapons(pMe->pImp.Data);
}

void LuaEntityAPI::Wait(CScriptThing* pMe, float seconds) {
    CScriptGameResourceObjectScriptedThingVTable* pVTable = GetExpertVTable(pMe);
    if (!pVTable || !pVTable->Wait) return;

    pVTable->Wait(pMe->pImp.Data, seconds);
}

bool LuaEntityAPI::IsAlive(CScriptThing* pMe) {
    if (!pMe) return false;
    // Get implementation pointer and vtable
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return false;
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // Check function pointer validity
    if (!pVTable->IsAlive) {
        // LogToFile("!!! ERROR: IsAlive - function pointer is null in VTable!"); // Optional log
        return false; // Assume not alive if check fails
    }
    // Call the function
    return pVTable->IsAlive(pImp);
}

bool LuaEntityAPI::IsDead(CScriptThing* pMe) {
    if (!pMe) return true; // Treat null pointer as "dead" or invalid
    // Get implementation pointer and vtable
    CGameScriptThing* pImp = reinterpret_cast<CGameScriptThing*>(pMe->pImp.Data);
    if (!pImp || !pImp->pVTable) return true; // Treat invalid implementation as "dead"
    CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pImp->pVTable);

    // Check function pointer validity
    if (!pVTable->IsDead) {
        // LogToFile("!!! ERROR: IsDead - function pointer is null in VTable!"); // Optional log
        return true; // Assume dead if check fails
    }
    // Call the function
    return pVTable->IsDead(pImp);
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

void LuaEntityAPI::FollowThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float distance, bool avoidObstacles) {
    LogToFile("===== FollowThing Wrapper START =====");
    std::stringstream ss_log;

    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: FollowThing - one or more required game API functions are null!");
        LogToFile("===== FollowThing Wrapper END (Failure: API Missing) =====");
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();

    // --- Input Validation ---
    if (!pMe) {
        LogToFile("!!! ERROR: FollowThing - pMe is NULL!");
        return;
    }
    if (!pTargetThing) {
        LogToFile("!!! ERROR: FollowThing - pTargetThing is NULL!");
        return;
    }
    if (!pMe->pImp.Data) {
        LogToFile("!!! ERROR: FollowThing - pMe->pImp.Data is NULL!");
        return;
    }

    ss_log << "    Target: 0x" << std::hex << pTargetThing
        << ", distance: " << std::dec << distance
        << ", avoidObstacles: " << (avoidObstacles ? "true" : "false");
    LogToFile(ss_log.str());

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    LogToFile("    [FollowThing] STEP 1: Preparing script control handle (seh_me)...");
    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr;
    seh_me.pImp.Info = nullptr;

    LogToFile("    [FollowThing] STEP 2: Attempting to acquire script control...");
    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            LogToFile("    [FollowThing] ...Control acquired successfully.");
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            LogToFile("    [FollowThing] ...Thread is terminating during control acquisition. Aborting.");
            break;
        }
    }

    // --- If Control Acquired, Issue Command (No Wait - Action Queued) ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
            reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) {
                LogToFile("    [FollowThing] STEP 3: Clearing existing commands...");
                try {
                    pVTable->ClearCommands(pExpert);
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during ClearCommands call!");
                }
            }

            // --- Issue FollowThing Command ---
            if (pVTable->FollowThing) {
                LogToFile("    [FollowThing] STEP 4: Issuing FollowThing command...");
                const CScriptThing* pConstTargetThing = pTargetThing;

                ss_log.str("");
                ss_log << "  Parameters for API call:"
                    << "\n    this (pExpert): 0x" << std::hex << pExpert
                    << "\n    target: 0x" << std::hex << pConstTargetThing
                    << "\n    follow_range: " << std::dec << distance
                    << "\n    avoid_dynamic_obstacles: " << (avoidObstacles ? "true" : "false");
                LogToFile(ss_log.str());

                try {
                    // Call the FollowThing function - it queues the action and returns immediately
                    pVTable->FollowThing(pExpert, pConstTargetThing, distance, avoidObstacles);
                    LogToFile("    [FollowThing] ...FollowThing command issued successfully (action queued).");

                    // NOTE: Unlike MoveToThing, FollowThing doesn't wait - it's a continuous action
                    // that runs until explicitly stopped. We release control immediately.
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during FollowThing call!");
                }
            }
            else {
                LogToFile("!!! ERROR: FollowThing function pointer is null in derived VTable!");
            }
        }
        else {
            LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!");
        }

        // --- Cleanup (Immediate - No Wait) ---
        LogToFile("    [FollowThing] STEP 5: Releasing script control handle...");
        CSGROSTB_Destroy_API(&seh_me);
        LogToFile("    [FollowThing] ...Script control handle destroyed.");
    }
    else {
        LogToFile("!!! WARN: Control not acquired, calling destructor on unlinked handle...");
        CSGROSTB_Destroy_API(&seh_me);
    }

    LogToFile("===== FollowThing Wrapper END =====");
}

void LuaEntityAPI::StopFollowingThing(CScriptThing* pMe, CScriptThing* pTargetThing) {
    LogToFile("===== StopFollowingThing Wrapper (Correct Cleanup) START =====");
    std::stringstream ss_log;

    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    { /* Log Error */ return;
    }

    // --- Input Validation ---
    if (!pMe) { LogToFile("!!! ERROR: StopFollowingThing - pMe is NULL."); /* ... */ return; }
    if (!pTargetThing) { LogToFile("!!! ERROR: StopFollowingThing - pTargetThing is NULL."); /* ... */ return; } // Assuming target is required
    if (!pMe->pImp.Data) { LogToFile("!!! ERROR: StopFollowingThing - pMe->pImp.Data is NULL."); /* ... */ return; }

    // --- Initialize Handle FIRST ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    LogToFile("    [StopFollowingThing] STEP 1a: Constructing base handle (seh_me)...");
    CBaseObject_Construct_API(&seh_me);
    seh_me.pImp.Data = nullptr; seh_me.pImp.Info = nullptr;

    // --- Acquire Script Control ---
    bool controlAcquired = false;
    LogToFile("    [StopFollowingThing] STEP 1b: Attempting to acquire script control...");
    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true; LogToFile("    [StopFollowingThing] ...Control acquired."); break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            LogToFile("    [StopFollowingThing] ...Thread terminating during acquire."); goto cleanup; // Use goto
        }
    }

    // --- Issue Command ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // Optional: Clear Commands first? Might not be needed for Stop.
            // if (pVTable->ClearCommands) { LogToFile("    [StopFollowingThing] STEP 3: Clearing commands..."); pVTable->ClearCommands(pExpert); }

            // Call StopFollowingThing
            if (pVTable->StopFollowingThing) {
                LogToFile("    [StopFollowingThing] STEP 4: Issuing StopFollowingThing command...");
                const CScriptThing* pConstTargetThing = pTargetThing; // API expects const? Verify signature.

                ss_log.str("");
                ss_log << "  Parameters for API call:"
                    << "\n    this (pExpert): 0x" << std::hex << pExpert
                    << "\n    target: 0x" << std::hex << pConstTargetThing;
                LogToFile(ss_log.str());

                try {
                    pVTable->StopFollowingThing(pExpert, pConstTargetThing);
                    LogToFile("    [StopFollowingThing] ...Command issued.");
                }
                catch (const std::exception& e) {
                    ss_log.str(""); ss_log << "!!! C++ EXCEPTION during StopFollowingThing call: " << e.what(); LogToFile(ss_log.str());
                }
                catch (...) { LogToFile("!!! UNKNOWN C++ EXCEPTION during StopFollowingThing call!"); }
            }
            else { LogToFile("!!! ERROR: StopFollowingThing function pointer is null in derived VTable!"); }
        }
        else { LogToFile("!!! ERROR: Invalid pExpert or pVTable after acquiring control!"); }
    }
    else { LogToFile("!!! WARN: Control not acquired after loop exit."); }

cleanup:
    LogToFile("    [StopFollowingThing] STEP Cleanup: Releasing handle...");
    CSGROSTB_Destroy_API(&seh_me); // Use correct destructor
    LogToFile("    [StopFollowingThing] ...Handle destroyed.");

    LogToFile("===== StopFollowingThing Wrapper END =====");
}

bool LuaEntityAPI::IsFollowActionRunning(CScriptThing* pMe, CScriptThing* pTargetThing) {
    // LogToFile("===== IsFollowActionRunning Wrapper START =====");
    if (!pMe || !pTargetThing || !pMe->pImp.Data) { /* Log Error */ return false; }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pMe->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable && pVTable->IsFollowActionRunning) {
        try {
            const CScriptThing* pConstTargetThing = pTargetThing; // API expects const?
            return pVTable->IsFollowActionRunning(pExpert, pConstTargetThing);
        }
        catch (...) { /* Log Exception */ return false; }
    }
    else { /* Log Error: Invalid pointers or function pointer null */ return false; }
    // LogToFile("===== IsFollowActionRunning Wrapper END =====");
}

bool LuaEntityAPI::IsFollowingThing(CScriptThing* pMe) {
    // LogToFile("===== IsFollowingThing Wrapper START =====");
    if (!pMe || !pMe->pImp.Data) { /* Log Error */ return false; }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pMe->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable && pVTable->IsFollowingThing) {
        try {
            return pVTable->IsFollowingThing(pExpert);
        }
        catch (...) { /* Log Exception */ return false; }
    }
    // ELSE: Check Base VTable if necessary, as discussed before.
    else { /* Log Error: Invalid pointers or function pointer null */ return false; }
    // LogToFile("===== IsFollowingThing Wrapper END =====");
}