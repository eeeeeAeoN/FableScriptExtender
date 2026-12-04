#include "LuaEntityAPI.h"
#include "EntityScriptingAPI.h" 
#include "GameInterface.h"
#include "FableAPI.h"
#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include <windows.h>
#include <sstream>
#include <algorithm>

std::vector<LuaEntityAPI*> LuaEntityAPI::s_instances;

LuaEntityAPI::LuaEntityAPI() {
    s_instances.push_back(this);
}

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

LuaEntityAPI::~LuaEntityAPI() {
    ReleaseControl(nullptr);
    s_instances.erase(std::remove(s_instances.begin(), s_instances.end(), this), s_instances.end());
}

CScriptGameResourceObjectScriptedThingBase* LuaEntityAPI::FindExistingControlHandle(CScriptThing* pMe) {
    if (!pMe) return nullptr;
    for (LuaEntityAPI* inst : s_instances) {
        if (!inst) continue;
        for (const auto& kv : inst->m_controlHandles) {
            if (kv.second && kv.second->pImp.Data != nullptr) {
                if (kv.first == pMe || (kv.first && pMe->pImp.Info && kv.first->pImp.Info == pMe->pImp.Info)) {
                    return kv.second;
                }
            }
        }
    }
    return nullptr;
}

void LuaEntityAPI::SetGameInterface(CGameScriptInterfaceBase* pInterface)
{
    m_pGameInterface = pInterface;
}

CScriptGameResourceObjectScriptedThingBase* LuaEntityAPI::GetControlHandle(CScriptThing* pMe) {
    if (pMe) {
        auto it = m_controlHandles.find(pMe);
        if (it != m_controlHandles.end()) {
            return it->second;
        }
        return FindExistingControlHandle(pMe);
    }
    if (m_pControlHandle) return m_pControlHandle;
    if (!m_controlHandles.empty()) return m_controlHandles.begin()->second;
    return nullptr;
}

bool LuaEntityAPI::AcquireControl(CScriptThing* pMe, sol::optional<int> priority) {
    if (pMe) {
        auto it = m_controlHandles.find(pMe);
        if (it != m_controlHandles.end() && it->second && it->second->pImp.Data) {
            return true;
        }
        if (FindExistingControlHandle(pMe) != nullptr) {
            return true;
        }
    } else if (m_pControlHandle && m_pControlHandle->pImp.Data) {
        return true;
    }

    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API ||
        !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API || !Game_malloc ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable ||
        !InitScriptObjectHelper1_API || !InitScriptObjectHelper2_API)
    {
        LogToFile("!!! ERROR: AcquireControl - one or more required game API functions are null!");
        return false;
    }

    if (IsActiveThreadTerminating_API(m_pGameInterface)) {
        LogToFile("    [LuaEntityAPI] AcquireControl: Thread is terminating before acquisition. Aborting.");
        return false;
    }

    EScriptAIPriority aiPriority = SCRIPT_AI_PRIORITY_HIGHEST;
    if (priority.has_value()) {
        aiPriority = static_cast<EScriptAIPriority>(priority.value());
    }

    CScriptGameResourceObjectScriptedThingBase* pNewHandle = static_cast<CScriptGameResourceObjectScriptedThingBase*>(Game_malloc(sizeof(CScriptGameResourceObjectScriptedThingBase)));
    if (!pNewHandle) {
        LogToFile("!!! ERROR: AcquireControl - Failed to malloc handle!");
        return false;
    }

    CBaseObject_Construct_API(pNewHandle);
    pNewHandle->pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    pNewHandle->pImp.Data = nullptr;
    pNewHandle->pImp.Info = nullptr;

    if (InitScriptObjectHelper1_API(pNewHandle)) {
        InitScriptObjectHelper2_API(pNewHandle);
    }

    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, pNewHandle, aiPriority)) {
            if (pMe) {
                m_controlHandles[pMe] = pNewHandle;
            }
            m_pControlHandle = pNewHandle;
            return true;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API(m_pGameInterface)) {
            if (InitScriptObjectHelper2_API) InitScriptObjectHelper2_API(pNewHandle);
            CSGROSTB_Destroy_API(pNewHandle);
            Game_free(pNewHandle);
            return false;
        }
    }
}

void LuaEntityAPI::ReleaseControl(CScriptThing* pMe) {
    if (pMe) {
        auto it = m_controlHandles.find(pMe);
        if (it != m_controlHandles.end()) {
            CScriptGameResourceObjectScriptedThingBase* pHandle = it->second;
            m_controlHandles.erase(it);
            if (pHandle) {
                if (InitScriptObjectHelper2_API) InitScriptObjectHelper2_API(pHandle);
                if (CSGROSTB_Destroy_API) CSGROSTB_Destroy_API(pHandle);
                if (Game_free) Game_free(pHandle);
            }
            if (m_pControlHandle == pHandle) m_pControlHandle = nullptr;
        }
        return;
    }

    // Clean up all handles only when pMe is null (teardown)
    for (auto& pair : m_controlHandles) {
        if (pair.second) {
            if (InitScriptObjectHelper2_API) InitScriptObjectHelper2_API(pair.second);
            if (CSGROSTB_Destroy_API) CSGROSTB_Destroy_API(pair.second);
            if (Game_free) Game_free(pair.second);
        }
    }
    m_controlHandles.clear();

    if (m_pControlHandle) {
        if (InitScriptObjectHelper2_API) InitScriptObjectHelper2_API(m_pControlHandle);
        if (CSGROSTB_Destroy_API) CSGROSTB_Destroy_API(m_pControlHandle);
        if (Game_free) Game_free(m_pControlHandle);
        m_pControlHandle = nullptr;
    }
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
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;
    if (!pVTable->MsgIsTalkedToBy) return false;
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsTalkedToBy(pMe, heroName.get());
}

bool LuaEntityAPI::MsgIsTalkedToBy(CScriptThing* pMe, const std::string& talkerName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;
    if (!pVTable->MsgIsTalkedToBy) return false;
    FableString fsTalker(talkerName.c_str());
    return pVTable->MsgIsTalkedToBy(pMe, fsTalker.get());
}

void LuaEntityAPI::SpeakAndWait(CScriptThing* pMe, const std::string& dialogueKey, int selectionMethod) {
    if (!m_pGameInterface || !StartMovieSequence_API || !PauseAllNonScriptedEntities_API || !GetHero_API ||
        !CBaseObject_Construct_API || !CBaseObject_Destroy_API || !CleanupMoviePImp_API || !g_pMovieObjectVTable ||
        !NewScriptFrame_API || !IsActiveThreadTerminating_API) {
        LogToFile("!!! ERROR: SpeakAndWait - one or more required game API functions are null!");
        return;
    }

    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        LogToFile("!!! ERROR: SpeakAndWait - No control handle! Did you call AcquireControl()?");
        return;
    }

    CScriptGameResourceObjectMovieBase speech_movie;
    bool movieStarted = false;
    bool worldPaused = false;

    do
    {
        if (g_ActiveMovieSequenceCount == 0) {
            CBaseObject_Construct_API(&speech_movie);
            speech_movie.pVTable = g_pMovieObjectVTable;
            speech_movie.pImp.Data = nullptr;
            speech_movie.pImp.Info = nullptr;
            movieStarted = true;

            FableString classStr("Class");
            StartMovieSequence_API(m_pGameInterface, classStr, &speech_movie);
            ++g_ActiveMovieSequenceCount;
            PauseAllNonScriptedEntities_API(m_pGameInterface, true);
            worldPaused = true;
        }

        CScriptGameResourceObjectScriptedThing* pExpert = (CScriptGameResourceObjectScriptedThing*)pHandle->pImp.Data;
        if (!pExpert || !pExpert->pVTable) {
            LogToFile("!!! ERROR: SpeakAndWait - Expert script object (pExpert) or its VTable is null!");
            break;
        }

        CScriptGameResourceObjectScriptedThingVTable* pVTable = (CScriptGameResourceObjectScriptedThingVTable*)pExpert->pVTable;

        if (pVTable->ClearCommands) {
            try {
                pVTable->ClearCommands(pExpert);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during ClearCommands in SpeakAndWait!");
            }
        }
        else {
            LogToFile("!!! WARNING: ClearCommands function pointer is null!");
        }

        CScriptThing* pHero = GetHero_API(m_pGameInterface);
        if (!pHero) {
            LogToFile("!!! WARNING: SpeakAndWait - GetHero_API returned null!");
        }

        if (!pVTable->Speak) {
            LogToFile("!!! ERROR: SpeakAndWait - Speak function pointer is null!");
            break;
        }

        try {
            pVTable->Speak(pExpert, pHero, dialogueKey.c_str(),
                static_cast<ETextGroupSelectionMethod>(selectionMethod),
                false, true, false);
        }
        catch (...) {
            LogToFile("!!! EXCEPTION during Speak call in SpeakAndWait!");
            break;
        }

        if (!pVTable->IsPerformingScriptTask) {
            LogToFile("!!! ERROR: SpeakAndWait - IsPerformingScriptTask function pointer is null!");
            break;
        }

        while (pExpert && pVTable->IsPerformingScriptTask(pExpert)) {
            NewScriptFrame_API(m_pGameInterface);

            if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                break;
            }
        }

    } while (false);

    if (worldPaused) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, false);
    }
    if (movieStarted) {
        if (CleanupMoviePImp_API) {
            CleanupMoviePImp_API(&speech_movie.pImp);
            if (g_ActiveMovieSequenceCount > 0) --g_ActiveMovieSequenceCount;
        }
        else {
            LogToFile("!!! WARNING: CleanupMoviePImp_API is null during SpeakAndWait cleanup!");
        }
        if (CBaseObject_Destroy_API) {
            CBaseObject_Destroy_API(&speech_movie);
        }
        else {
            LogToFile("!!! WARNING: CBaseObject_Destroy_API is null during SpeakAndWait cleanup!");
        }
    }
}

void LuaEntityAPI::GainControlAndSpeak(CScriptThing* pMe, const std::string& dialogueKey, int selectionMethod) {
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
        CBaseObject_Construct_API(&seh_me);
        seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
        seh_me.pImp.Data = nullptr;
        seh_me.pImp.Info = nullptr;

        if (InitScriptObjectHelper1_API(&seh_me)) {
            InitScriptObjectHelper2_API(&seh_me);
        }

        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
        }
        else {
            while (true) {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                    break;
                }
                if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
                    controlAcquired = true;
                    break;
                }
            }
        }

        if (!controlAcquired) {
            LogToFile("!!! ERROR: SpeakAndWait - Failed to acquire script control of entity. Aborting function.");
            break;
        }

        if (g_ActiveMovieSequenceCount == 0) {
            CBaseObject_Construct_API(&speech_movie);
            speech_movie.pVTable = g_pMovieObjectVTable;
            speech_movie.pImp.Data = nullptr;
            speech_movie.pImp.Info = nullptr;
            movieStarted = true;
            FableString classStr("Class");
            StartMovieSequence_API(m_pGameInterface, classStr, &speech_movie);
            ++g_ActiveMovieSequenceCount;
            PauseAllNonScriptedEntities_API(m_pGameInterface, true);
            worldPaused = true;
        }

        CScriptGameResourceObjectScriptedThing* pExpert = (CScriptGameResourceObjectScriptedThing*)seh_me.pImp.Data;
        if (pExpert && pExpert->pVTable) {
            CScriptGameResourceObjectScriptedThingVTable* pVTable = (CScriptGameResourceObjectScriptedThingVTable*)pExpert->pVTable;
            CScriptThing* pHero = GetHero_API(m_pGameInterface);
            pVTable->Speak(pExpert, pHero, dialogueKey.c_str(), static_cast<ETextGroupSelectionMethod>(selectionMethod), false, true, false);
            while (pExpert && pVTable->IsPerformingScriptTask(pExpert)) {
                NewScriptFrame_API(m_pGameInterface);
                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
            }
        }
        else {
            LogToFile("!!! ERROR: SpeakAndWait - Expert script object (pExpert) or its VTable is null!");
        }

    } while (false);

    if (worldPaused) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, false);
    }
    if (movieStarted) {
        if (CleanupMoviePImp_API) {
            CleanupMoviePImp_API(&speech_movie.pImp);
            if (g_ActiveMovieSequenceCount > 0) --g_ActiveMovieSequenceCount;
        }
        CBaseObject_Destroy_API(&speech_movie);
    }

    if (controlAcquired) {
        if (InitScriptObjectHelper2_API) {
            InitScriptObjectHelper2_API(&seh_me);
        }
        if (CSGROSTB_Destroy_API) {
            CSGROSTB_Destroy_API(&seh_me);
        } else if (CBaseObject_Destroy_API) {
            CBaseObject_Destroy_API(&seh_me);
        }
    }
}

bool LuaEntityAPI::IsNull(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable || !pMe->pImp.Data) return true;
    if (pMe->pImp.Info && pMe->pImp.Info->RefCount <= 0) return true;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsNull) return true;
    return pVTable->IsNull(pMe);
}

sol::table LuaEntityAPI::GetPos(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    sol::table pos_table = lua.create_table();

    if (!pMe || !pMe->pVTable) return pos_table;

    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->GetPos) return pos_table;

    const C3DVector* pPos = pVTable->GetPos(pMe);

    if (pPos) {
        pos_table["x"] = pPos->x;
        pos_table["y"] = pPos->y;
        pos_table["z"] = pPos->z;
        pos_table["X"] = pPos->x;
        pos_table["Y"] = pPos->y;
        pos_table["Z"] = pPos->z;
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

    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsKilledBy) return false;

    FableString heroName("SCRIPT_NAME_HERO");
    bool result = pVTable->MsgIsKilledBy(pMe, heroName.get());

    if (result) {
        LogToFile("    [ENTITY_API] IsKilledByHero check returned TRUE for entity '" + GetDataString(pMe) + "'.");
    }

    return result;
}

bool LuaEntityAPI::MsgIsPresentedWithItem(CScriptThing* pMe, sol::this_state s) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsPresentedWithItem) return false;

    CCharString result = { 0 };
    bool wasPresented = pVTable->MsgIsPresentedWithItem(pMe, &result);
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
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsKilledBy) {
        LogToFile("!!! ERROR: MsgIsKilledBy - function pointer is null in CScriptThing VTable!");
        return false;
    }
    FableString fsKillerName(killerName.c_str());
    bool result = pVTable->MsgIsKilledBy(pMe, fsKillerName.get());
    if (result) {
        LogToFile("    [ENTITY_API] MsgIsKilledBy check returned TRUE for entity '" + GetDataString(pMe) + "' and killer '" + killerName + "'.");
    }
    return result;
}

bool LuaEntityAPI::MsgIsHitByHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitBy) return false;
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitBy(pMe, heroName.get());
}

bool LuaEntityAPI::MsgIsHitByAnySpecialAbilityFromHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByAnySpecialAbilityFrom) return false;
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitByAnySpecialAbilityFrom(pMe, heroName.get());
}

bool LuaEntityAPI::MsgIsHitByHealLifeFromHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitBySpecialAbilityFrom) return false;
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitBySpecialAbilityFrom(pMe, HERO_ABILITY_HEAL_LIFE_SPELL, heroName.get());
}

bool LuaEntityAPI::MsgIsHitBy(CScriptThing* pMe, const std::string& hitterName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitBy) return false;
    FableString fsHitterName(hitterName.c_str());
    return pVTable->MsgIsHitBy(pMe, fsHitterName.get());
}

bool LuaEntityAPI::MsgIsHitByAnySpecialAbilityFrom(CScriptThing* pMe, const std::string& sourceName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByAnySpecialAbilityFrom) return false;
    FableString fsSourceName(sourceName.c_str());
    return pVTable->MsgIsHitByAnySpecialAbilityFrom(pMe, fsSourceName.get());
}

bool LuaEntityAPI::MsgIsHitByAnyAggressiveSpecialAbilityFrom(CScriptThing* pMe, const std::string& sourceName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByAnyAggressiveSpecialAbilityFrom) return false;
    FableString fsSourceName(sourceName.c_str());
    return pVTable->MsgIsHitByAnyAggressiveSpecialAbilityFrom(pMe, fsSourceName.get());
}

bool LuaEntityAPI::MsgIsHitByAnyAggressiveSpecialAbilityFromHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByAnyAggressiveSpecialAbilityFrom) return false;
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitByAnyAggressiveSpecialAbilityFrom(pMe, heroName.get());
}

bool LuaEntityAPI::MsgIsHitBySpecialAbilityFrom(CScriptThing* pMe, int abilityEnum, const std::string& sourceName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitBySpecialAbilityFrom) return false;
    FableString fsSourceName(sourceName.c_str());
    return pVTable->MsgIsHitBySpecialAbilityFrom(pMe, static_cast<EHeroAbility>(abilityEnum), fsSourceName.get());
}

bool LuaEntityAPI::MsgHitFriendWithBareHands(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgHitFriendWithBareHands) return false;
    return pVTable->MsgHitFriendWithBareHands(pMe);
}

bool LuaEntityAPI::MsgHitFriendWithMeleeWeapon(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgHitFriendWithMeleeWeapon) return false;
    return pVTable->MsgHitFriendWithMeleeWeapon(pMe);
}

bool LuaEntityAPI::MsgHitFriendWithRangedWeapon(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgHitFriendWithRangedWeapon) return false;
    return pVTable->MsgHitFriendWithRangedWeapon(pMe);
}

int LuaEntityAPI::GetCurrentStateGroupType(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return 0;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->GetCurrentStateGroupType) return 0;
    return static_cast<int>(pVTable->GetCurrentStateGroupType(pMe));
}

bool LuaEntityAPI::IsAwareOfHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsAwareOfHero) return false;
    return pVTable->IsAwareOfHero(pMe);
}

bool LuaEntityAPI::IsPerformingScriptTask(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return false;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (!pVTable || !pVTable->IsPerformingScriptTask) {
        LogToFile("!!! ERROR: IsPerformingScriptTask function pointer invalid!");
        return false;
    }

    try {
        return pVTable->IsPerformingScriptTask(pExpert);
    }
    catch (...) {
        LogToFile("!!! EXCEPTION during IsPerformingScriptTask call!");
        return false;
    }
}

sol::object LuaEntityAPI::MsgExpressionPerformedTo(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    if (!pMe || !pMe->pVTable) return sol::make_object(lua, sol::nil);
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);

    if (!pVTable->MsgExpressionPerformedTo || !CCharString_ToConstChar_API || !CCharString_Destroy) {
        return sol::make_object(lua, sol::nil);
    }

    CCharString expressionNameResult = { 0 }; // Output parameter
    bool messageTriggered = pVTable->MsgExpressionPerformedTo(pMe, &expressionNameResult);

    if (messageTriggered && expressionNameResult.pStringData) {
        const char* text = CCharString_ToConstChar_API(&expressionNameResult);
        if (text) {
            std::string name(text);
            LogToFile("[MsgExpressionPerformedTo] Triggered: " + name);
            CCharString_Destroy(&expressionNameResult);
            return sol::make_object(lua, name); // Return expression name string
        }
        LogToFile("[MsgExpressionPerformedTo] WARNING: messageTriggered=true but CCharString_ToConstChar returned null!");
        CCharString_Destroy(&expressionNameResult); // Destroy even if conversion failed
    }
    else if (messageTriggered) {
        LogToFile("[MsgExpressionPerformedTo] WARNING: messageTriggered=true but pStringData is null!");
    }

    // Message not triggered or string conversion failed
    if (expressionNameResult.pStringData) CCharString_Destroy(&expressionNameResult); // Ensure cleanup if message was false but string was allocated
    return sol::make_object(lua, sol::nil); // Return nil
}

int LuaEntityAPI::MsgHowLongWasExpressionPerformed(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return 0;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);

    if (!pVTable->MsgHowLongWasExpressionPerformed) {
        return 0;
    }
    return pVTable->MsgHowLongWasExpressionPerformed(pMe);
}

sol::object LuaEntityAPI::MsgReceivedMoney(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    if (!pMe || !pMe->pVTable) return sol::make_object(lua, sol::nil);
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);

    if (!pVTable->MsgReceivedMoney) {
        return sol::make_object(lua, sol::nil);
    }

    int amountReceived = 0; // Output parameter
    bool messageTriggered = pVTable->MsgReceivedMoney(pMe, &amountReceived);

    if (messageTriggered) {
        return sol::make_object(lua, amountReceived); // Return the amount
    }
    else {
        return sol::make_object(lua, sol::nil); // Return nil if message not triggered
    }
}

void LuaEntityAPI::MoveToPosition(CScriptThing* pMe, sol::table position, float radius, int moveType, sol::optional<bool> avoidDynamicObstacles, sol::optional<bool> wait) {
    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: MoveToPosition - one or more required game API functions are null!");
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
    if (!optX) optX = position["X"];
    sol::optional<float> optY = position["y"];
    if (!optY) optY = position["Y"];
    sol::optional<float> optZ = position["z"];
    if (!optZ) optZ = position["Z"];
    C3DVector pos = {
        optX ? *optX : 0.0f,
        optY ? *optY : 0.0f,
        optZ ? *optZ : 0.0f
    };

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr;
    seh_me.pImp.Info = nullptr;

    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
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
                EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);

                CTCScriptedControl* pWait = nullptr;
                bool bAvoidDynamicObstacles = avoidDynamicObstacles.value_or(true);
                bool bWait = wait.value_or(true);

                try {
                    pVTable->MoveToPosition(pExpert, &pos, radius, eMoveType, pWait, bAvoidDynamicObstacles);

                    // *** CRITICAL: Wait for the action to complete ***
                    if (bWait) {
                        if (pVTable->IsPerformingScriptTask) {
                            int waitFrames = 0;
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface);
                                waitFrames++;

                                // Check for thread termination
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                                    break;
                                }
                            }
                        }
                        else {
                            LogToFile("!!! WARNING: IsPerformingScriptTask not available - cannot wait for completion!");
                        }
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
        CSGROSTB_Destroy_API(&seh_me);
    }
    else {
        LogToFile("!!! WARN: Control not acquired, calling destructor on unlinked handle...");
        CSGROSTB_Destroy_API(&seh_me);
    }
}

void LuaEntityAPI::MoveToThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float radius, int moveType /*EScriptEntityMoveType*/, sol::optional<bool> avoidDynamicObstacles, sol::optional<bool> ignorePathPreferability, sol::optional<bool> faceMovement, sol::optional<bool> wait) {
    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: MoveToThing - one or more required game API functions are null!");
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

    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr;
    seh_me.pImp.Info = nullptr;

    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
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
                try {
                    pVTable->ClearCommands(pExpert);
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during ClearCommands call!");
                }
            }

            // --- Issue MoveToThing Command ---
            if (pVTable->MoveToThing) {
                EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);
                const CScriptThing* pConstTargetThing = pTargetThing;
                float proximity = radius;
                CTCScriptedControl* pWait = nullptr;
                bool bAvoidObstacles = avoidDynamicObstacles.value_or(true);
                bool bIgnorePathPref = ignorePathPreferability.value_or(false);
                bool bFaceMovement = faceMovement.value_or(true);
                bool bWait = wait.value_or(true);

                try {
                    pVTable->MoveToThing(pExpert, pConstTargetThing, proximity, eMoveType,
                        pWait, bAvoidObstacles, bIgnorePathPref, bFaceMovement);

                    // *** CRITICAL: Wait for the action to complete ***
                    if (bWait) {
                        if (pVTable->IsPerformingScriptTask) {
                            int waitFrames = 0;
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface);
                                waitFrames++;

                                // Check for thread termination
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                                    break;
                                }
                            }
                        }
                        else {
                            LogToFile("!!! WARNING: IsPerformingScriptTask not available - cannot wait for completion!");
                        }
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
        CSGROSTB_Destroy_API(&seh_me);
    }
    else {
        LogToFile("!!! WARN: Control not acquired, calling destructor on unlinked handle...");
        CSGROSTB_Destroy_API(&seh_me);
    }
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
    sol::optional<bool> waitForFinish, sol::optional<bool> stayOnLastFrame, sol::optional<bool> allowLooking,
    sol::optional<bool> overwriteExistingActions, sol::optional<bool> addAsQueuedAction, sol::optional<bool> usePhysics, sol::optional<bool> updateCameraInSpeakAndWait)
{
    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: PlayAnimation - one or more required game API functions, VTables, or the CSGROSTB_Destroy_API pointer are null!");
        return;
    }

    // --- Input Validation ---
    if (!pMe) {
        LogToFile("!!! ERROR: PlayAnimation - pMe is NULL.");
        return;
    }
    if (!pMe->pImp.Data) {
        LogToFile("!!! ERROR: PlayAnimation - pMe->pImp.Data is NULL.");
        return;
    }

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr; seh_me.pImp.Info = nullptr;

    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            break;
        }

        NewScriptFrame_API(m_pGameInterface);

        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            break;
        }
    }

    // --- If Control Acquired, Issue Command ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) {
                try { pVTable->ClearCommands(pExpert); }
                catch (...) { LogToFile("!!! EXCEPTION during ClearCommands call!"); }
            }

            // --- Prepare Parameters and Call PlayAnimation ---
            if (pVTable->PlayAnimation) {
                FableString fsAnim(animName.c_str());

                bool bWaitForFinish = waitForFinish.value_or(true);
                bool bStayOnLastFrame = stayOnLastFrame.value_or(false);
                bool bAllowLooking = allowLooking.value_or(false);
                CTCScriptedControl* overwrite_actions = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(overwriteExistingActions.value_or(true) ? 1 : 0));
                bool add_as_queued = addAsQueuedAction.value_or(false);
                bool use_physics = usePhysics.value_or(true);
                bool camera_update = updateCameraInSpeakAndWait.value_or(false);

                try {
                    pVTable->PlayAnimation(
                        pExpert,
                        fsAnim,
                        bStayOnLastFrame,
                        overwrite_actions,
                        add_as_queued,
                        bWaitForFinish,
                        use_physics,
                        camera_update,
                        bAllowLooking
                    );

                    // --- Conditional Wait Loop (If blocking was requested) ---
                    if (bWaitForFinish) {
                        if (pVTable->IsPerformingScriptTask) {
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface);
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
                                    break;
                                }
                            }
                        }
                        else {
                            LogToFile("!!! WARNING: IsPerformingScriptTask function pointer is null! Cannot block properly.");
                        }
                    }
                }
                catch (const std::exception& e) {
                    LogToFile("!!! C++ EXCEPTION during PlayAnimation call or wait loop: " + std::string(e.what()));
                }
                catch (...) {
                    LogToFile("!!! UNKNOWN C++ EXCEPTION during PlayAnimation call or wait loop!");
                }
            }
            else { LogToFile("!!! ERROR: PlayAnimation function pointer is null in derived VTable!"); }
        }
        else { LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!"); }

        CSGROSTB_Destroy_API(&seh_me);
    }
    else {
        LogToFile("!!! WARN: Control not acquired, calling CSGROSTB_Destroy_API on potentially unlinked handle...");
        CSGROSTB_Destroy_API(&seh_me);
    }
}

void LuaEntityAPI::PlayCombatAnimation(CScriptThing* pMe, const std::string& animName,
    sol::optional<bool> waitForFinish, sol::optional<bool> allowLooking,
    sol::optional<bool> usePhysics, sol::optional<bool> overwriteExistingActions, sol::optional<bool> addAsQueuedAction, sol::optional<bool> updateCameraInSpeakAndWait)
{
    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: PlayCombatAnimation - one or more required game API functions are null!");
        return;
    }

    // --- Input Validation ---
    if (!pMe) {
        LogToFile("!!! ERROR: PlayCombatAnimation - pMe is NULL.");
        return;
    }
    if (!pMe->pImp.Data) {
        LogToFile("!!! ERROR: PlayCombatAnimation - pMe->pImp.Data is NULL.");
        return;
    }

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr; seh_me.pImp.Info = nullptr;

    while (true) { // Loop to acquire control
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            break;
        }
    }

    // --- If Control Acquired, Issue Command ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) {
                try { pVTable->ClearCommands(pExpert); }
                catch (...) { LogToFile("!!! EXCEPTION during ClearCommands call!"); }
            }

            // --- Prepare Parameters and Call PlayCombatAnimation ---
            if (pVTable->PlayCombatAnimation) {
                FableString fsAnim(animName.c_str());

                bool bWaitForFinish = waitForFinish.value_or(true);
                bool bAllowLooking = allowLooking.value_or(true);
                bool use_physics = usePhysics.value_or(true);
                CTCScriptedControl* overwrite_actions = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(overwriteExistingActions.value_or(true) ? 1 : 0));
                bool add_as_queued = addAsQueuedAction.value_or(true);
                bool camera_update = updateCameraInSpeakAndWait.value_or(true);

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

                    // --- Conditional Wait Loop (If blocking was requested) ---
                    if (bWaitForFinish) {
                        if (pVTable->IsPerformingScriptTask) {
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface); // Yield
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
                            }
                        }
                        else {
                            LogToFile("!!! WARNING: IsPerformingScriptTask function pointer is null! Cannot block properly.");
                        }
                    } // --- End Wait Loop ---

                }
                catch (const std::exception& e) {
                    LogToFile("!!! C++ EXCEPTION during PlayCombatAnimation call or wait loop: " + std::string(e.what()));
                }
                catch (...) {
                    LogToFile("!!! UNKNOWN C++ EXCEPTION during PlayCombatAnimation call or wait loop!");
                }

            }
            else { LogToFile("!!! ERROR: PlayCombatAnimation function pointer is null in derived VTable!"); }
        }
        else {
            LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!");
        }

        CSGROSTB_Destroy_API(&seh_me);
    }
    else {
        CSGROSTB_Destroy_API(&seh_me);
    }
}

void LuaEntityAPI::PlayLoopingAnimation(CScriptThing* pMe, const std::string& animName, int loopCount,
    sol::optional<bool> waitForFinish, sol::optional<bool> useMovement, sol::optional<bool> allowLooking,
    sol::optional<bool> overwriteExistingActions, sol::optional<bool> addAsQueuedAction, sol::optional<bool> usePhysics, sol::optional<bool> updateCameraInSpeakAndWait)
{
    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: PlayLoopingAnimation - one or more required game API functions are null!");
        return;
    }

    // --- Input Validation ---
    if (!pMe) {
        LogToFile("!!! ERROR: PlayLoopingAnimation - pMe is NULL.");
        return;
    }
    if (!pMe->pImp.Data) {
        LogToFile("!!! ERROR: PlayLoopingAnimation - pMe->pImp.Data is NULL.");
        return;
    }

    // --- Acquire Script Control ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr; seh_me.pImp.Info = nullptr;

    while (true) { // Loop to acquire control
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            break;
        }
    }

    // --- If Control Acquired, Issue Command ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            // --- Clear Existing Commands ---
            if (pVTable->ClearCommands) {
                try { pVTable->ClearCommands(pExpert); }
                catch (...) { LogToFile("!!! EXCEPTION during ClearCommands call!"); }
            }

            // --- Prepare Parameters and Call PlayLoopingAnimation ---
            if (pVTable->PlayLoopingAnimation) { // Check function pointer
                FableString fsAnim(animName.c_str());

                bool bWaitForFinish = waitForFinish.value_or(false); // Default non-blocking for loops
                bool bUseMovement = useMovement.value_or(false);     // Default no root motion for loops
                bool bAllowLooking = allowLooking.value_or(true);
                int num_loops = loopCount; // Direct from Lua

                CTCScriptedControl* overwrite_actions = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(overwriteExistingActions.value_or(true) ? 1 : 0));
                bool add_as_queued = addAsQueuedAction.value_or(true);
                bool use_physics = usePhysics.value_or(true);
                bool camera_update = updateCameraInSpeakAndWait.value_or(true);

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

                    // --- Conditional Wait Loop (If blocking was requested) ---
                    if (bWaitForFinish) {
                        if (pVTable->IsPerformingScriptTask) {
                            while (pVTable->IsPerformingScriptTask(pExpert)) {
                                NewScriptFrame_API(m_pGameInterface); // Yield
                                if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) break;
                            }
                        }
                        else {
                            LogToFile("!!! WARNING: IsPerformingScriptTask function pointer is null! Cannot block properly.");
                        }
                    } // --- End Wait Loop ---

                }
                catch (const std::exception& e) {
                    LogToFile("!!! C++ EXCEPTION during PlayLoopingAnimation call or wait loop: " + std::string(e.what()));
                }
                catch (...) {
                    LogToFile("!!! UNKNOWN C++ EXCEPTION during PlayLoopingAnimation call or wait loop!");
                }

            }
            else { LogToFile("!!! ERROR: PlayLoopingAnimation function pointer is null in derived VTable!"); }
        }
        else {
            LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!");
        }

        CSGROSTB_Destroy_API(&seh_me);
    }
    else {
        CSGROSTB_Destroy_API(&seh_me);
    }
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
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsAlive) return false;
    return pVTable->IsAlive(pMe);
}

bool LuaEntityAPI::IsDead(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return true;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsDead) return true;
    return pVTable->IsDead(pMe);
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

void LuaEntityAPI::FollowThing(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float distance, sol::optional<bool> avoidDynamicObstacles) {
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: FollowThing - one or more required game API functions are null!");
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();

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

    CScriptGameResourceObjectScriptedThingBase seh_me;
    bool controlAcquired = false;

    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr;
    seh_me.pImp.Info = nullptr;

    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            break;
        }
    }

    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
            reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            if (pVTable->ClearCommands) {
                try {
                    pVTable->ClearCommands(pExpert);
                }
                catch (...) {
                    LogToFile("!!! EXCEPTION during ClearCommands call!");
                }
            }

            if (pVTable->FollowThing) {
                const CScriptThing* pConstTargetThing = pTargetThing;
                try {
                    pVTable->FollowThing(pExpert, pConstTargetThing, distance, avoidDynamicObstacles.value_or(true));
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

        CSGROSTB_Destroy_API(&seh_me);
    }
    else {
        CSGROSTB_Destroy_API(&seh_me);
    }
}

void LuaEntityAPI::StopFollowingThing(CScriptThing* pMe, CScriptThing* pTargetThing) {
    // --- Prerequisite Checks ---
    if (!m_pGameInterface || !StartScriptingEntity_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API ||
        !CBaseObject_Construct_API || !CSGROSTB_Destroy_API ||
        !g_pCScriptGameResourceObjectScriptedThingBaseVTable)
    {
        LogToFile("!!! ERROR: StopFollowingThing - one or more required game API functions are null!");
        return;
    }

    // --- Input Validation ---
    if (!pMe) { LogToFile("!!! ERROR: StopFollowingThing - pMe is NULL."); return; }
    if (!pTargetThing) { LogToFile("!!! ERROR: StopFollowingThing - pTargetThing is NULL."); return; }
    if (!pMe->pImp.Data) { LogToFile("!!! ERROR: StopFollowingThing - pMe->pImp.Data is NULL."); return; }

    // --- Initialize Handle FIRST ---
    CScriptGameResourceObjectScriptedThingBase seh_me;
    CBaseObject_Construct_API(&seh_me);
    seh_me.pVTable = g_pCScriptGameResourceObjectScriptedThingBaseVTable;
    seh_me.pImp.Data = nullptr;
    seh_me.pImp.Info = nullptr;

    // --- Acquire Script Control ---
    bool controlAcquired = false;
    while (true) {
        if (StartScriptingEntity_API(m_pGameInterface, pMe, &seh_me, SCRIPT_AI_PRIORITY_HIGHEST)) {
            controlAcquired = true;
            break;
        }
        NewScriptFrame_API(m_pGameInterface);
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) {
            goto cleanup;
        }
    }

    // --- Issue Command ---
    if (controlAcquired) {
        CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(seh_me.pImp.Data);
        CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

        if (pExpert && pVTable) {
            if (pVTable->StopFollowingThing) {
                const CScriptThing* pConstTargetThing = pTargetThing;
                try {
                    pVTable->StopFollowingThing(pExpert, pConstTargetThing);
                }
                catch (const std::exception& e) {
                    LogToFile("!!! C++ EXCEPTION during StopFollowingThing call: " + std::string(e.what()));
                }
                catch (...) {
                    LogToFile("!!! UNKNOWN C++ EXCEPTION during StopFollowingThing call!");
                }
            }
            else {
                LogToFile("!!! ERROR: StopFollowingThing function pointer is null in derived VTable!");
            }
        }
        else {
            LogToFile("!!! ERROR: Invalid pExpert or pVTable after acquiring control!");
        }
    }

cleanup:
    CSGROSTB_Destroy_API(&seh_me);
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

void LuaEntityAPI::MoveToThing_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float radius, int moveType /*EScriptEntityMoveType*/, sol::optional<bool> avoidDynamicObstacles, sol::optional<bool> ignorePathPreferability, sol::optional<bool> faceMovement, sol::optional<bool> wait) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();
    if (!pTargetThing) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearCommands) {
            pVTable->ClearCommands(pExpert);
        }

        if (pVTable->MoveToThing) {
            EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);
            const CScriptThing* pConstTargetThing = pTargetThing;
            float proximity = radius;
            CTCScriptedControl* pWait = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(wait.value_or(false) ? 1 : 0));
            bool bAvoidObstacles = avoidDynamicObstacles.value_or(true);
            bool bIgnorePathPref = ignorePathPreferability.value_or(false);
            bool bFaceMovement = faceMovement.value_or(true);

            try {
                pVTable->MoveToThing(pExpert, pConstTargetThing, proximity, eMoveType,
                    pWait, bAvoidObstacles, bIgnorePathPref, bFaceMovement);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during MoveToThing_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: MoveToThing function pointer is null in derived VTable!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!");
    }
}

void LuaEntityAPI::PlayAnimation_NonBlocking(CScriptThing* pMe, const std::string& animName,
    sol::optional<bool> stayOnLastFrame, sol::optional<bool> allowLooking, sol::optional<bool> waitForFinish,
    sol::optional<bool> overwriteExistingActions, sol::optional<bool> addAsQueuedAction, sol::optional<bool> usePhysics, sol::optional<bool> updateCameraInSpeakAndWait)
{
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        bool bOverwrite = overwriteExistingActions.value_or(true);
        bool bAddAsQueued = addAsQueuedAction.value_or(false);
        if (bOverwrite && !bAddAsQueued && pVTable->ClearCommands) {
            pVTable->ClearCommands(pExpert);
        }

        if (pVTable->PlayAnimation) {
            FableString fsAnim(animName.c_str());

            bool bStayOnLastFrame = stayOnLastFrame.value_or(false);
            bool bAllowLooking = allowLooking.value_or(false);
            bool bWaitForFinish = waitForFinish.value_or(true);

            CTCScriptedControl* overwrite_actions = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(bOverwrite ? 1 : 0));
            bool add_as_queued = bAddAsQueued;
            bool use_physics = usePhysics.value_or(true);
            bool camera_update = updateCameraInSpeakAndWait.value_or(false);

            try {
                pVTable->PlayAnimation(
                    pExpert,
                    fsAnim,
                    bStayOnLastFrame,
                    overwrite_actions,
                    add_as_queued,
                    bWaitForFinish,
                    use_physics,
                    camera_update,
                    bAllowLooking
                );
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during PlayAnimation_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: PlayAnimation function pointer is null in derived VTable!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable from handle!");
    }
}

void LuaEntityAPI::PlayLoopingAnimation_NonBlocking(CScriptThing* pMe, const std::string& animName, int loopCount,
    sol::optional<bool> useMovement, sol::optional<bool> allowLooking,
    sol::optional<bool> overwriteExistingActions, sol::optional<bool> addAsQueuedAction, sol::optional<bool> waitForFinish, sol::optional<bool> usePhysics, sol::optional<bool> updateCameraInSpeakAndWait)
{
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) { return; }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        bool bOverwrite = overwriteExistingActions.value_or(true);
        bool bAddAsQueued = addAsQueuedAction.value_or(true);
        if (bOverwrite && !bAddAsQueued && pVTable->ClearCommands) {
            pVTable->ClearCommands(pExpert);
        }

        if (pVTable->PlayLoopingAnimation) {
            FableString fsAnim(animName.c_str());
            bool bUseMovement = useMovement.value_or(false);
            bool bAllowLooking = allowLooking.value_or(true);
            CTCScriptedControl* overwrite_actions = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(bOverwrite ? 1 : 0));
            bool add_as_queued = bAddAsQueued;
            bool bWaitForFinish = waitForFinish.value_or(false);
            bool use_physics = usePhysics.value_or(true);
            bool camera_update = updateCameraInSpeakAndWait.value_or(true);

            try {
                pVTable->PlayLoopingAnimation(
                    pExpert, fsAnim, loopCount, bUseMovement,
                    overwrite_actions, add_as_queued, bWaitForFinish,
                    use_physics, camera_update, bAllowLooking
                );
            }
            catch (...) { /* Log Exception */ }
        }
    }
}

void LuaEntityAPI::PlayCombatAnimation_NonBlocking(CScriptThing* pMe, const std::string& animName,
    sol::optional<bool> allowLooking,
    sol::optional<bool> usePhysics, sol::optional<bool> overwriteExistingActions, sol::optional<bool> addAsQueuedAction, sol::optional<bool> waitForFinish, sol::optional<bool> updateCameraInSpeakAndWait)
{
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) { return; }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearCommands) pVTable->ClearCommands(pExpert);

        if (pVTable->PlayCombatAnimation) {
            FableString fsAnim(animName.c_str());
            bool bAllowLooking = allowLooking.value_or(true);
            CTCScriptedControl* overwrite_actions = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(overwriteExistingActions.value_or(true) ? 1 : 0));
            bool add_as_queued = addAsQueuedAction.value_or(true);
            bool bWaitForFinish = waitForFinish.value_or(false);
            bool use_physics = usePhysics.value_or(true);
            bool camera_update = updateCameraInSpeakAndWait.value_or(true);

            try {
                pVTable->PlayCombatAnimation(
                    pExpert, fsAnim, use_physics,
                    overwrite_actions, add_as_queued, bWaitForFinish,
                    camera_update, bAllowLooking
                );
            }
            catch (...) { /* Log Exception */ }
        }
    }
}

void LuaEntityAPI::MoveToPosition_NonBlocking(CScriptThing* pMe, sol::table position, float radius, int moveType, sol::optional<bool> avoidDynamicObstacles, sol::optional<bool> wait) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) { return; }

    // Extract position safely
    sol::optional<float> optX = position["x"];
    if (!optX) optX = position["X"];
    sol::optional<float> optY = position["y"];
    if (!optY) optY = position["Y"];
    sol::optional<float> optZ = position["z"];
    if (!optZ) optZ = position["Z"];
    C3DVector pos = { optX.value_or(0.0f), optY.value_or(0.0f), optZ.value_or(0.0f) };

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearCommands) pVTable->ClearCommands(pExpert);

        if (pVTable->MoveToPosition) {
            EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);
            CTCScriptedControl* pArg4 = reinterpret_cast<CTCScriptedControl*>(static_cast<uintptr_t>(avoidDynamicObstacles.value_or(false) ? 1 : 0));
            bool bArg5 = wait.value_or(true);

            try {
                pVTable->MoveToPosition(pExpert, &pos, radius, eMoveType, pArg4, bArg5);
            }
            catch (...) { /* Log Exception */ }
        }
    }
}

void LuaEntityAPI::FollowThing_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, float distance, sol::optional<bool> avoidDynamicObstacles) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) { return; }

    CScriptThing* pTargetThing = spTargetThing.get();
    if (!pTargetThing) { return; }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearCommands) pVTable->ClearCommands(pExpert);

        if (pVTable->FollowThing) {
            const CScriptThing* pConstTargetThing = pTargetThing;
            try {
                pVTable->FollowThing(pExpert, pConstTargetThing, distance, avoidDynamicObstacles.value_or(true));
            }
            catch (...) { /* Log Exception */ }
        }
    }
}

void LuaEntityAPI::ClearCommands_NonBlocking(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) { return; }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ? reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable && pVTable->ClearCommands) {
        try {
            pVTable->ClearCommands(pExpert);
        }
        catch (...) { /* Log Exception */ }
    }
}

void LuaEntityAPI::StopFollowingThing_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();
    if (!pTargetThing) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->StopFollowingThing) {
            const CScriptThing* pConstTargetThing = pTargetThing;

            try {
                pVTable->StopFollowingThing(pExpert, pConstTargetThing);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during StopFollowingThing_NonBlocking call!");
            }
        }

        if (pVTable->ClearCommands) {
            try {
                pVTable->ClearCommands(pExpert);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during ClearCommands in StopFollowingThing_NonBlocking!");
            }
        }
    }
}

void LuaEntityAPI::MoveToAndPickUpGenericBox_NonBlocking(CScriptThing* pMe, CScriptThing* pBox, int moveType, sol::optional<bool> avoidObstacles) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    if (!pBox) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearCommands) {
            pVTable->ClearCommands(pExpert);
        }

        if (pVTable->MoveToAndPickUpGenericBox) {
            EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);
            BOOL bAvoidObstacles = avoidObstacles.value_or(true);

            try {
                pVTable->MoveToAndPickUpGenericBox(pExpert, pBox, eMoveType, bAvoidObstacles);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during MoveToAndPickUpGenericBox_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: MoveToAndPickUpGenericBox function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::DropGenericBox_NonBlocking(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->DropGenericBox) {
            try {
                pVTable->DropGenericBox(pExpert);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during DropGenericBox_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: DropGenericBox function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::FollowPreCalculatedRoute_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spRoute,
    int moveType, sol::optional<bool> avoidObstacles,
    sol::optional<bool> ignorePathPreferability) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptThing* pRoute = spRoute.get();
    if (!pRoute) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearCommands) {
            pVTable->ClearCommands(pExpert);
        }

        if (pVTable->FollowPreCalculatedRoute) {
            EScriptEntityMoveType eMoveType = static_cast<EScriptEntityMoveType>(moveType);
            const CScriptThing* pConstRoute = pRoute;
            CTCScriptedControl* pWait = nullptr;
            bool bAvoidDynamicObstacles = avoidObstacles.value_or(true);

            try {
                pVTable->FollowPreCalculatedRoute(pExpert, pConstRoute, eMoveType, pWait, bAvoidDynamicObstacles);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during FollowPreCalculatedRoute_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: FollowPreCalculatedRoute function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

bool LuaEntityAPI::IsFollowActionRunning_NonBlocking(CScriptThing* pMe, sol::object target_obj) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return false;
    }

    CScriptThing* rawTarget = nullptr;
    if (target_obj.is<std::shared_ptr<CScriptThing>>()) {
        rawTarget = target_obj.as<std::shared_ptr<CScriptThing>>().get();
    }
    else if (target_obj.is<CScriptThing*>()) {
        rawTarget = target_obj.as<CScriptThing*>();
    }

    if (!rawTarget) {
        return false;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable && pVTable->IsFollowActionRunning) {
        try {
            const CScriptThing* pConstTarget = rawTarget;
            return pVTable->IsFollowActionRunning(pExpert, pConstTarget);
        }
        catch (...) {
            return false;
        }
    }

    return false;
}

void LuaEntityAPI::Wait_NonBlocking(CScriptThing* pMe, float seconds) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->Wait) {
            try {
                pVTable->Wait(pExpert, seconds);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during Wait_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: Wait function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::WaitForEntityToFinishPerformingTasks_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetEntity) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptThing* pTargetEntity = spTargetEntity.get();
    if (!pTargetEntity || !pTargetEntity->pImp.Data) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->WaitForEntityToFinishPerformingTasks) {
            auto* pTargetHandle = reinterpret_cast<CScriptGameResourceObjectScriptedThingBase*>(pTargetEntity->pImp.Data);
            try {
                pVTable->WaitForEntityToFinishPerformingTasks(pExpert, pTargetHandle);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during WaitForEntityToFinishPerformingTasks_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: WaitForEntityToFinishPerformingTasks function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::ClearAllActions_NonBlocking(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearAllActions) {
            try {
                pVTable->ClearAllActions(pExpert);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during ClearAllActions_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: ClearAllActions function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::ClearAllActionsIncludingLoopingAnimations_NonBlocking(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearAllActionsIncludingLoopingAnimations) {
            try {
                pVTable->ClearAllActionsIncludingLoopingAnimations(pExpert);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during ClearAllActionsIncludingLoopingAnimations_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: ClearAllActionsIncludingLoopingAnimations function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::UnsheatheWeapons_NonBlocking(CScriptThing* pMe) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->UnsheatheWeapons) {
            try {
                pVTable->UnsheatheWeapons(pExpert);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during UnsheatheWeapons_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: UnsheatheWeapons function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::SummonerLightningOrbAttackTarget_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        LogToFile("!!! ERROR: SummonerLightningOrbAttackTarget_NonBlocking - No control handle! Did you call AcquireControl()?");
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();
    if (!pTargetThing) {
        LogToFile("!!! ERROR: SummonerLightningOrbAttackTarget_NonBlocking - pTargetThing is NULL!");
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->SummonerLightningOrbAttackTarget) {
            try {
                pVTable->SummonerLightningOrbAttackTarget(pExpert, pTargetThing);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during SummonerLightningOrbAttackTarget_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: SummonerLightningOrbAttackTarget function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

void LuaEntityAPI::FireProjectileWeaponAtTarget_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();
    if (!pTargetThing) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->FireProjectileWeaponAtTarget) {
            try {
                pVTable->FireProjectileWeaponAtTarget(pExpert, pTargetThing);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during FireProjectileWeaponAtTarget_NonBlocking call!");
            }
        }
        else {
            LogToFile("!!! ERROR: FireProjectileWeaponAtTarget function pointer is null!");
        }
    }
    else {
        LogToFile("!!! ERROR: Failed to get valid Expert object or derived VTable!");
    }
}

namespace {
    // Opens a temporary movie sequence around standalone Speak / SpeakWithID calls when no outer movie is active,
    // so CleanupMoviePImp_API runs and resets the dialogue camera instead of leaving the player stuck.
    struct ScopedAutoMovieSequence {
        CScriptGameResourceObjectMovieBase movie;
        bool started = false;

        explicit ScopedAutoMovieSequence(CGameScriptInterfaceBase* pInterface) {
            memset(&movie, 0, sizeof(movie));
            if (g_ActiveMovieSequenceCount == 0 && pInterface &&
                StartMovieSequence_API && CleanupMoviePImp_API &&
                CBaseObject_Construct_API && CBaseObject_Destroy_API && g_pMovieObjectVTable) {
                CBaseObject_Construct_API(&movie);
                movie.pVTable = g_pMovieObjectVTable;
                movie.pImp.Data = nullptr;
                movie.pImp.Info = nullptr;
                FableString classStr("Class");
                StartMovieSequence_API(pInterface, classStr, &movie);
                ++g_ActiveMovieSequenceCount;
                started = true;
            }
        }

        ~ScopedAutoMovieSequence() {
            if (started) {
                if (CleanupMoviePImp_API) {
                    CleanupMoviePImp_API(&movie.pImp);
                }
                if (g_ActiveMovieSequenceCount > 0) {
                    --g_ActiveMovieSequenceCount;
                }
                if (CBaseObject_Destroy_API) {
                    CBaseObject_Destroy_API(&movie);
                }
            }
        }
    };

    void WaitForEntitySpeechCompletion(CScriptGameResourceObjectScriptedThing* pExpert,
        CScriptGameResourceObjectScriptedThingVTable* pVTable,
        CGameScriptInterfaceBase* pActualInterface,
        const char* callerName)
    {
        if (pVTable->IsPerformingScriptTask) {
            while (pExpert && pVTable->IsPerformingScriptTask(pExpert)) {
                if (NewScriptFrame_API && pActualInterface) {
                    NewScriptFrame_API(pActualInterface);
                }
                if (IsActiveThreadTerminating_API && pActualInterface && IsActiveThreadTerminating_API(pActualInterface)) {
                    break;
                }
            }
        }
        else {
            LogToFile(std::string("!!! WARNING: ") + callerName + " - IsPerformingScriptTask function pointer is null! Cannot block.");
        }
    }
}

void LuaEntityAPI::Speak_Blocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& dialogueKey,
    int selectionMethod, bool makeTargetListen, bool soundIn2D, bool overScreenFade)
{
    // 1. Check if we have the persistent handle
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        LogToFile("!!! ERROR: Speak_Blocking - No control handle! Did you call AcquireControl()?");
        return;
    }

    // 2. Check prerequisites for the blocking wait
    if (!NewScriptFrame_API || !IsActiveThreadTerminating_API) {
        LogToFile("!!! ERROR: Speak_Blocking - Wait prerequisites not met (NewScriptFrame or IsActiveThreadTerminating_API missing)!");
        return;
    }

    // 3. Input Validation for Target
    CScriptThing* pTargetThing = spTargetThing.get();

    // 4. Get Expert and VTable from our existing handle
    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->Speak) {
            ETextGroupSelectionMethod eSelectMethod = static_cast<ETextGroupSelectionMethod>(selectionMethod);
            CGameScriptInterfaceBase* pActualInterface = (g_pCurrentRunningEntityHost && g_pCurrentRunningEntityHost->pInterface)
                ? g_pCurrentRunningEntityHost->pInterface
                : m_pGameInterface;

            ScopedAutoMovieSequence autoMovie(pActualInterface);
            try {
                pVTable->Speak(pExpert, pTargetThing, dialogueKey.c_str(), eSelectMethod,
                    makeTargetListen, soundIn2D, overScreenFade);
                WaitForEntitySpeechCompletion(pExpert, pVTable, pActualInterface, "Speak_Blocking");
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during Speak_Blocking call or wait loop!");
            }
        }
        else {
            LogToFile("!!! ERROR: Speak_Blocking - Speak function pointer is null in derived VTable!");
        }
    }
    else {
        LogToFile("!!! ERROR: Speak_Blocking - Failed to get valid Expert object or derived VTable from handle!");
    }
}

void LuaEntityAPI::SpeakWithID_Blocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, unsigned int dialogueID,
    int selectionMethod, bool makeTargetListen, bool soundIn2D, bool overScreenFade)
{
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        LogToFile("!!! ERROR: SpeakWithID_Blocking - No control handle! Did you call AcquireControl()?");
        return;
    }

    if (!NewScriptFrame_API || !IsActiveThreadTerminating_API) {
        LogToFile("!!! ERROR: SpeakWithID_Blocking - Wait prerequisites not met (NewScriptFrame or IsActiveThreadTerminating_API missing)!");
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();
    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->SpeakWithID) {
            ETextGroupSelectionMethod eSelectMethod = static_cast<ETextGroupSelectionMethod>(selectionMethod);
            CGameScriptInterfaceBase* pActualInterface = (g_pCurrentRunningEntityHost && g_pCurrentRunningEntityHost->pInterface)
                ? g_pCurrentRunningEntityHost->pInterface
                : m_pGameInterface;

            ScopedAutoMovieSequence autoMovie(pActualInterface);
            try {
                pVTable->SpeakWithID(pExpert, pTargetThing, dialogueID, eSelectMethod,
                    makeTargetListen, soundIn2D, overScreenFade);
                WaitForEntitySpeechCompletion(pExpert, pVTable, pActualInterface, "SpeakWithID_Blocking");
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during SpeakWithID_Blocking call or wait loop!");
            }
        }
        else {
            LogToFile("!!! ERROR: SpeakWithID_Blocking - SpeakWithID function pointer is null in derived VTable!");
        }
    }
    else {
        LogToFile("!!! ERROR: SpeakWithID_Blocking - Failed to get valid Expert object or derived VTable from handle!");
    }
}

void LuaEntityAPI::PerformExpression_WithControl(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& expressionName) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        LogToFile("!!! ERROR: PerformExpression_WithControl - No control handle! Did you call AcquireControl()?");
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable && pVTable->PerformExpression) {
        FableString fsExpr(expressionName.c_str());
        pVTable->PerformExpression(pExpert, spTargetThing.get(), fsExpr);
    }
    else {
        LogToFile("!!! ERROR: PerformExpression_WithControl - Invalid Expert object, VTable, or PerformExpression pointer!");
    }
}

void LuaEntityAPI::Converse_NonBlocking(CScriptThing* pMe, const std::shared_ptr<CScriptThing>& spTargetThing, const std::string& dialogueKey) {
    CScriptGameResourceObjectScriptedThingBase* pHandle = GetControlHandle(pMe);
    if (!pHandle || !pHandle->pImp.Data) {
        return;
    }

    CScriptThing* pTargetThing = spTargetThing.get();
    if (!pTargetThing) {
        return;
    }

    bool targetIsNull = true;
    if (pTargetThing->pVTable) {
        CScriptThingVTable* pTargetVTable = reinterpret_cast<CScriptThingVTable*>(pTargetThing->pVTable);
        if (pTargetVTable->IsNull) {
            try { targetIsNull = pTargetVTable->IsNull(pTargetThing); }
            catch (...) { targetIsNull = true; }
        }
        else { targetIsNull = true; }
    }
    else { targetIsNull = true; }

    if (targetIsNull) {
        return;
    }

    CScriptGameResourceObjectScriptedThing* pExpert = reinterpret_cast<CScriptGameResourceObjectScriptedThing*>(pHandle->pImp.Data);
    CScriptGameResourceObjectScriptedThingVTable* pVTable = pExpert ?
        reinterpret_cast<CScriptGameResourceObjectScriptedThingVTable*>(pExpert->pVTable) : nullptr;

    if (pExpert && pVTable) {
        if (pVTable->ClearCommands) {
            try { pVTable->ClearCommands(pExpert); }
            catch (...) { LogToFile("!!! EXCEPTION during ClearCommands in Converse_NonBlocking!"); }
        }

        if (pVTable->Speak) {
            FableString fsKey(dialogueKey.c_str());
            ETextGroupSelectionMethod eSelectMethod = GROUP_SELECT_RANDOM_NO_REPEAT;
            bool makeTargetListen = false;
            bool soundIn2D = true;
            bool overScreenFade = false;

            try {
                pVTable->Speak(pExpert, pTargetThing, CCharString_ToConstChar_API(fsKey.get()), eSelectMethod,
                    makeTargetListen, soundIn2D, overScreenFade);
            }
            catch (...) {
                LogToFile("!!! EXCEPTION during Speak call (within Converse_NonBlocking)!");
            }
        }
        else {
            LogToFile("!!! ERROR: Converse_NonBlocking - Speak function pointer is null in VTable! Cannot mimic Converse.");
        }
    }
    else {
        LogToFile("!!! ERROR: Converse_NonBlocking - Failed to get valid Expert object or derived VTable from our handle!");
    }
}

std::string LuaEntityAPI::GetDefName(CScriptThing* pMe) {
    // Pattern from GetDataString
    if (!pMe || !pMe->pVTable) return "";
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    if (!pVTable->GetDefName) return ""; // Check if function pointer is valid

    CCharString result = { 0 };
    pVTable->GetDefName(pMe, &result);

    // Pattern from GetDataString
    if (result.pStringData) {
        const char* text = CCharString_ToConstChar_API(&result);
        if (text) {
            std::string finalString(text);
            CCharString_Destroy(&result);
            return finalString;
        }
        CCharString_Destroy(&result); // Ensure cleanup even if text is null
    }
    return "";
}

sol::table LuaEntityAPI::GetHomePos(CScriptThing* pMe, sol::this_state s) {
    // Pattern from GetPos
    sol::state_view lua(s);
    sol::table pos_table = lua.create_table();

    if (!pMe || !pMe->pVTable) return pos_table;
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    if (!pVTable->GetHomePos) return pos_table; // Check if function pointer is valid

    C3DVector resultPos = { 0 };
    // Call the function
    pVTable->GetHomePos(pMe, &resultPos);

    // Populate table
    pos_table["x"] = resultPos.x;
    pos_table["y"] = resultPos.y;
    pos_table["z"] = resultPos.z;
    pos_table["X"] = resultPos.x;
    pos_table["Y"] = resultPos.y;
    pos_table["Z"] = resultPos.z;

    return pos_table;
}

float LuaEntityAPI::GetAngleXY(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return 0.0f;
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    if (!pVTable->GetAngleXY) return 0.0f;

    return pVTable->GetAngleXY(pMe);
}

std::string LuaEntityAPI::GetCurrentMapName(CScriptThing* pMe) {
    // Pattern from GetDataString
    if (!pMe || !pMe->pVTable) return "";
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    if (!pVTable->GetCurrentMapName) return ""; // Check if function pointer is valid

    CCharString result = { 0 };
    pVTable->GetCurrentMapName(pMe, &result);

    if (result.pStringData) {
        const char* text = CCharString_ToConstChar_API(&result);
        if (text) {
            std::string finalString(text);
            CCharString_Destroy(&result);
            return finalString;
        }
        CCharString_Destroy(&result);
    }
    return "";
}

std::string LuaEntityAPI::GetHomeMapName(CScriptThing* pMe) {
    // Pattern from GetDataString
    if (!pMe || !pMe->pVTable) return "";
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    if (!pVTable->GetHomeMapName) return ""; // Check if function pointer is valid

    CCharString result = { 0 };
    pVTable->GetHomeMapName(pMe, &result);

    if (result.pStringData) {
        const char* text = CCharString_ToConstChar_API(&result);
        if (text) {
            std::string finalString(text);
            CCharString_Destroy(&result);
            return finalString;
        }
        CCharString_Destroy(&result);
    }
    return "";
}

bool LuaEntityAPI::IsSneaking(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = (CScriptThingVTable*)pMe->pVTable;

    if (!pVTable->IsSneaking) return false; // Check if function pointer is valid

    return pVTable->IsSneaking(pMe);
}

std::shared_ptr<CScriptThing> LuaEntityAPI::MsgWhoKilledMe(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return nullptr;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgWhoKilledMe) return nullptr;

    CScriptThing* pResultBuffer = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultBuffer) return nullptr;
    memset(pResultBuffer, 0, sizeof(CScriptThing));

    pVTable->MsgWhoKilledMe(pMe, pResultBuffer);

    return WrapScriptThingOutput(pResultBuffer);
}

std::shared_ptr<CScriptThing> LuaEntityAPI::MsgWhoHitMe(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return nullptr;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgWhoHitMe) return nullptr;

    CScriptThing* pResultBuffer = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultBuffer) return nullptr;
    memset(pResultBuffer, 0, sizeof(CScriptThing));

    pVTable->MsgWhoHitMe(pMe, pResultBuffer);

    return WrapScriptThingOutput(pResultBuffer);
}

sol::table LuaEntityAPI::MsgGetThingsKilled(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    sol::table result = lua.create_table();
    if (!pMe || !pMe->pVTable) return result;

    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgGetThingsKilled) return result;

    struct FableVectorULong {
        unsigned long* _Myfirst = nullptr;
        unsigned long* _Mylast  = nullptr;
        unsigned long* _Myend   = nullptr;
    };

    FableVectorULong fableVec;
    bool ok = pVTable->MsgGetThingsKilled(pMe, reinterpret_cast<std::vector<unsigned long>*>(&fableVec));
    if (ok && fableVec._Myfirst && fableVec._Mylast) {
        int idx = 1;
        for (unsigned long* pCur = fableVec._Myfirst; pCur < fableVec._Mylast; ++pCur) {
            result[idx++] = static_cast<unsigned int>(*pCur);
        }
    }
    if (fableVec._Myfirst && Game_free) {
        Game_free(fableVec._Myfirst);
    }
    return result;
}

bool LuaEntityAPI::MsgIsHitByHeroWithFlourish(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByWithFlourish) return false;

    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitByWithFlourish(pMe, heroName.get());
}

bool LuaEntityAPI::MsgIsHitByHeroWithDecapitate(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByWithDecapitate) return false;

    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitByWithDecapitate(pMe, heroName.get());
}

bool LuaEntityAPI::MsgIsHitByHeroWithWeapon(CScriptThing* pMe, const std::string& weaponName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByWithWeapon) return false;

    FableString heroName("SCRIPT_NAME_HERO");
    FableString fsWeapon(weaponName.c_str());
    return pVTable->MsgIsHitByWithWeapon(pMe, heroName.get(), fsWeapon.get());
}

bool LuaEntityAPI::MsgIsHitByWithWeapon(CScriptThing* pMe, const std::string& attackerName, const std::string& weaponName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByWithWeapon) return false;

    FableString fsAttacker(attackerName.c_str());
    FableString fsWeapon(weaponName.c_str());
    return pVTable->MsgIsHitByWithWeapon(pMe, fsAttacker.get(), fsWeapon.get());
}

sol::object LuaEntityAPI::MsgIsHitByHeroWithProjectileWeapon(CScriptThing* pMe, sol::this_state s) {
    sol::state_view lua(s);
    if (!pMe || !pMe->pVTable) return sol::make_object(lua, sol::nil);
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByWithProjectileWeapon) return sol::make_object(lua, sol::nil);

    FableString heroName("SCRIPT_NAME_HERO");
    float damageDealt = 0.0f; // Output parameter

    bool result = pVTable->MsgIsHitByWithProjectileWeapon(pMe, heroName.get(), &damageDealt);

    if (result) {
        return sol::make_object(lua, damageDealt);
    }

    return sol::make_object(lua, sol::nil);
}

sol::object LuaEntityAPI::MsgIsHitByWithProjectileWeapon(CScriptThing* pMe, const std::string& hitterName, sol::this_state s) {
    sol::state_view lua(s);
    if (!pMe || !pMe->pVTable) return sol::make_object(lua, sol::nil);
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByWithProjectileWeapon) return sol::make_object(lua, sol::nil);

    FableString fsHitter(hitterName.c_str());
    float damageDealt = 0.0f;

    bool result = pVTable->MsgIsHitByWithProjectileWeapon(pMe, fsHitter.get(), &damageDealt);

    if (result) {
        return sol::make_object(lua, damageDealt);
    }

    return sol::make_object(lua, sol::nil);
}

bool LuaEntityAPI::MsgIsUsedByHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsUsedBy) return false;

    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsUsedBy(pMe, heroName.get());
}

bool LuaEntityAPI::MsgHitEnemyWithMeleeWeapon(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgHitEnemyWithMeleeWeapon) return false;

    return pVTable->MsgHitEnemyWithMeleeWeapon(pMe);
}

bool LuaEntityAPI::MsgIsTriggeredByHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsTriggeredBy) return false;

    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsTriggeredBy(pMe, heroName.get());
}

bool LuaEntityAPI::MsgIsKnockedOutByHero(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsKnockedOutBy) return false;

    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsKnockedOutBy(pMe, heroName.get());
}

bool LuaEntityAPI::MsgPerformedSpecialAbility(CScriptThing* pMe, int abilityEnum) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgPerformedSpecialAbility) return false;

    EHeroAbility eAbility = static_cast<EHeroAbility>(abilityEnum);
    return pVTable->MsgPerformedSpecialAbility(pMe, eAbility);
}

bool LuaEntityAPI::MsgPerformedAnySpecialAbility(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgPerformedAnySpecialAbility) return false;

    return pVTable->MsgPerformedAnySpecialAbility(pMe);
}

bool LuaEntityAPI::MsgPerformedAnyAggressiveSpecialAbility(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgPerformedAnyAggressiveSpecialAbility) return false;

    return pVTable->MsgPerformedAnyAggressiveSpecialAbility(pMe);
}

bool LuaEntityAPI::MsgPerformedAnyNonAggressiveSpecialAbility(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgPerformedAnyNonAggressiveSpecialAbility) return false;

    return pVTable->MsgPerformedAnyNonAggressiveSpecialAbility(pMe);
}

bool LuaEntityAPI::MsgReceivedInventoryItem(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgReceivedInventoryItem) return false;

    return pVTable->MsgReceivedInventoryItem(pMe);
}

bool LuaEntityAPI::MsgIsHitByHeroSpecialAbility(CScriptThing* pMe, int abilityEnum) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitBySpecialAbilityFrom) return false;

    EHeroAbility eAbility = static_cast<EHeroAbility>(abilityEnum);
    FableString heroName("SCRIPT_NAME_HERO");
    return pVTable->MsgIsHitBySpecialAbilityFrom(pMe, eAbility, heroName.get());
}

bool LuaEntityAPI::MsgOpenedChest(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgOpenedChest) return false;

    return pVTable->MsgOpenedChest(pMe);
}

bool LuaEntityAPI::MsgIsKicked(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsKicked) return false;

    return pVTable->MsgIsKicked(pMe);
}

bool LuaEntityAPI::IsUnconscious(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsUnconscious) return false;

    return pVTable->IsUnconscious(pMe);
}

bool LuaEntityAPI::IsOpenDoor(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsOpenDoor) return false;

    return pVTable->IsOpenDoor(pMe);
}

bool LuaEntityAPI::IsSummonedCreature(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsSummonedCreature) return false;

    return pVTable->IsSummonedCreature(pMe);
}

void LuaEntityAPI::SetAsUsable(CScriptThing* pMe, bool isUsable) {
    if (!pMe || !pMe->pVTable) return;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->SetAsUsable) return;

    pVTable->SetAsUsable(pMe, isUsable);
}

void LuaEntityAPI::SetFriendsWithEverythingFlag(CScriptThing* pMe, bool isFriends) {
    if (!pMe || !pMe->pVTable) return;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->SetFriendsWithEverythingFlag) return;

    pVTable->SetFriendsWithEverythingFlag(pMe, isFriends);
}

void LuaEntityAPI::SetActivationTriggerStatus(CScriptThing* pMe, bool isActive) {
    if (!pMe || !pMe->pVTable) return;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->SetActivationTriggerStatus) return;

    pVTable->SetActivationTriggerStatus(pMe, isActive);
}

void LuaEntityAPI::SetToKillOnLevelUnload(CScriptThing* pMe, bool shouldKill) {
    if (!pMe || !pMe->pVTable) return;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->SetToKillOnLevelUnload) return;

    pVTable->SetToKillOnLevelUnload(pMe, shouldKill);
}

std::string LuaEntityAPI::GetName(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return "";
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->GetName) return "";

    const CCharString* pResult = pVTable->GetName(pMe);
    if (pResult && pResult->pStringData && CCharString_ToConstChar_API) {
        const char* text = CCharString_ToConstChar_API(pResult);
        if (text) {
            return std::string(text);
        }
    }
    return "";
}

void LuaEntityAPI::SetDataString(CScriptThing* pMe, const std::string& dataString) {
    if (!pMe || !pMe->pVTable) return;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->SetDataString) return;

    FableString fsData(dataString.c_str());
    pVTable->SetDataString(pMe, fsData.get());
}

bool LuaEntityAPI::IsBeingCarriedBy(CScriptThing* pMe, const std::string& carrierName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->IsBeingCarriedBy) return false;

    FableString fsCarrier(carrierName.c_str());
    return pVTable->IsBeingCarriedBy(pMe, fsCarrier.get());
}

bool LuaEntityAPI::MsgIsHitByWithFlourish(CScriptThing* pMe, const std::string& hitterName) {
    if (!pMe || !pMe->pVTable) return false;
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->MsgIsHitByWithFlourish) return false;

    FableString fsHitter(hitterName.c_str());
    return pVTable->MsgIsHitByWithFlourish(pMe, fsHitter.get());
}

std::string LuaEntityAPI::GetUniqueID(CScriptThing* pMe) {
    if (!pMe || !pMe->pVTable) return "";
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    if (!pVTable->GetPThingUniqueID) return "";

    unsigned __int64 uid = pVTable->GetPThingUniqueID(pMe);
    if (uid == 0) return "";
    return std::to_string(uid);
}

bool LuaEntityAPI::IsEqualTo(CScriptThing* pMe, CScriptThing* pOther) {
    if (!pMe || !pOther) return false;
    if (pMe == pOther) return true;
    if (!pMe->pVTable || !pOther->pVTable) return false;

    CScriptThingVTable* pVTable1 = reinterpret_cast<CScriptThingVTable*>(pMe->pVTable);
    CScriptThingVTable* pVTable2 = reinterpret_cast<CScriptThingVTable*>(pOther->pVTable);
    if (!pVTable1->GetPThingUniqueID || !pVTable2->GetPThingUniqueID) return false;

    unsigned __int64 uid1 = pVTable1->GetPThingUniqueID(pMe);
    unsigned __int64 uid2 = pVTable2->GetPThingUniqueID(pOther);
    return uid1 != 0 && uid1 == uid2;
}