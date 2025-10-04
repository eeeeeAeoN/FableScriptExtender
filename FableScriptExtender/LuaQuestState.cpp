#include "LuaQuestState.h"
#include "LuaQuestHost.h"
#include "GameInterface.h"
#include "sol/sol.hpp" 

LuaQuestState::LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface)
    : m_pParentHost(parent), m_pGameInterface(gameInterface) {
    LogToFile("    LuaQuestState object created.");
}

void LuaQuestState::Log(const std::string& message) {
    if (m_pParentHost) {
        std::string full_message = "[" + m_pParentHost->GetScriptName() + "] " + message;
        LogToFile(full_message);
    }
}

void LuaQuestState::CreateThread(const std::string& luaFunctionName) {
    if (m_pParentHost) {
        m_pParentHost->CreateThread(luaFunctionName);
    }
}

// Reverted to its original, correct implementation
void LuaQuestState::Wait(float seconds) {
    if (m_pGameInterface && NewScriptFrame_API) {
        NewScriptFrame_API(m_pGameInterface);
    }
}

void* LuaQuestState::GetHero() {
    if (m_pGameInterface && GetHero_API) {
        return static_cast<void*>(GetHero_API(m_pGameInterface));
    }
    return nullptr;
}

void LuaQuestState::CreateEffectOnThing(const std::string& effectName, void* pTarget, const std::string& boneName) {
    if (!m_pGameInterface || !pTarget) return;
    CScriptThing* pRealTarget = static_cast<CScriptThing*>(pTarget);
    FableString fsEffect(effectName.c_str());
    FableString fsBone(boneName.c_str());
    FableString fsScript("");
    CScriptThing* pResultEffect = (CScriptThing*)Game_malloc(256);
    if (pResultEffect) {
        memset(pResultEffect, 0, 256);
        CreateEffect_OnThing_API(m_pGameInterface, pResultEffect, fsEffect, pRealTarget, fsBone, fsScript, false, false);
    }
}

void LuaQuestState::ShowMessage(const std::string& message, float duration) {
    if (m_pGameInterface && ShowMessageAndSuspend_API) {
        FableString fsMessage(message.c_str());
        ShowMessageAndSuspend_API(m_pGameInterface, fsMessage, duration);
    }
}

// --- QUEST API WRAPPERS (omitted for brevity) ---
void LuaQuestState::AddQuestRegion(const std::string& questName, const std::string& regionName) { if (m_pGameInterface && AddQuestRegion_API) { FableString fq(questName.c_str()), fr(regionName.c_str()); AddQuestRegion_API(m_pGameInterface, fq, fr); } }
bool LuaQuestState::IsRegionLoaded(const std::string& regionName) { if (m_pGameInterface && IsRegionLoaded_API) { FableString fr(regionName.c_str()); return IsRegionLoaded_API(m_pGameInterface, fr); } return false; }
void LuaQuestState::ActivateQuest(const std::string& questName) { if (m_pGameInterface && ActivateQuest_API) { FableString fq(questName.c_str()); ActivateQuest_API(m_pGameInterface, fq); } }
void LuaQuestState::AddQuestCard(const std::string& qn, const std::string& qd, bool b1, bool b2) { if (m_pGameInterface && AddQuestCard_API) { FableString fqn(qn.c_str()), fqd(qd.c_str()); AddQuestCard_API(m_pGameInterface, fqn, fqd, b1, b2); } }
void LuaQuestState::GiveQuestCardDirectly(const std::string& te, const std::string& qn, bool f) { if (m_pGameInterface && GiveHeroQuestCardDirectly_API) { FableString fte(te.c_str()), fqn(qn.c_str()); GiveHeroQuestCardDirectly_API(m_pGameInterface, fte, fqn, f); } }
void LuaQuestState::SetQuestGoldReward(const std::string& questName, int amount) { if (m_pGameInterface && SetQuestCardGoldReward_API) { FableString fq(questName.c_str()); SetQuestCardGoldReward_API(m_pGameInterface, fq, amount); } }
void LuaQuestState::SetQuestRenownReward(const std::string& questName, int amount) { if (m_pGameInterface && SetQuestCardRenownReward_API) { FableString fq(questName.c_str()); SetQuestCardRenownReward_API(m_pGameInterface, fq, amount); } }
void LuaQuestState::SetQuestCardObjective(const std::string& qn, const std::string& ot, const std::string& r1, const std::string& r2) { if (m_pGameInterface && SetQuestCardObjective_API) { FableString fqn(qn.c_str()), fot(ot.c_str()), fr1(r1.c_str()), fr2(r2.c_str()); SetQuestCardObjective_API(m_pGameInterface, fqn, fot, fr1, fr2); } }
void LuaQuestState::KickOffQuestStartScreen(const std::string& questName, bool isStory, bool isGold) { if (m_pGameInterface && KickOffQuestStartScreen_API) { FableString fq(questName.c_str()); KickOffQuestStartScreen_API(m_pGameInterface, fq, isStory, isGold); } }
std::string LuaQuestState::GetActiveQuestName() { if (m_pGameInterface && GetActiveQuestName_API) { CCharString r = { 0 }; GetActiveQuestName_API(m_pGameInterface, &r); if (r.pStringData) { char* t = *(char**)r.pStringData; if (t) { std::string n(t); CCharString_Destroy(&r); return n; } } } return ""; }


// --- CUTSCENE WRAPPERS ---

void LuaQuestState::Pause(float duration) {
    if (m_pGameInterface && Pause_API) {
        Pause_API(m_pGameInterface, duration);
    }
}

void LuaQuestState::PlayCutscene(const std::string& cutsceneName, sol::table actors) {
    if (!m_pGameInterface || !RunCutsceneMacro_Func || !StdMap_Construct_API ||
        !StdMap_OperatorBracket_API || !CBaseObject_Construct_API || !CBaseObject_Assign_API ||
        !GetThingAsScriptObject_API || !g_pMovieObjectVTable || !StdMap_Destroy_API || !Game_free) {
        Log("!!! ERROR: PlayCutscene failed - one or more required API functions are not initialized!");
        return;
    }

    Log("--- Playing Cutscene: " + cutsceneName + " ---");

    // 1. Allocate the map on the heap
    void* pMapBuffer = Game_malloc(0x24);
    if (!pMapBuffer) {
        Log("!!! ERROR: Failed to allocate map buffer!");
        return;
    }
    StdMap_Construct_API(pMapBuffer);

    // 2. Populate the actor map
    for (auto kvp : actors) {
        std::string actorName = kvp.first.as<std::string>();
        CScriptThing* actorThing = kvp.second.as<CScriptThing*>();

        char tempObjectBuffer[sizeof(CScriptGameResourceObjectScriptedThingBase)];
        auto* pTempObject = reinterpret_cast<CScriptGameResourceObjectScriptedThingBase*>(tempObjectBuffer);

        CBaseObject_Construct_API(pTempObject);
        GetThingAsScriptObject_API(m_pGameInterface, pTempObject, actorThing, 4);

        FableString fsActorName(actorName.c_str());
        CScriptGameResourceObjectScriptedThingBase* pMapEntry = StdMap_OperatorBracket_API(pMapBuffer, fsActorName);
        CBaseObject_Assign_API(pMapEntry, pTempObject);
    }

    // 3. Create the movie object on the stack
    char movieObjectBuffer[16];
    memset(movieObjectBuffer, 0, 16);
    auto* pMovieObject = reinterpret_cast<CScriptGameResourceObjectScriptedThingBase*>(movieObjectBuffer);
    CBaseObject_Construct_API(pMovieObject);
    pMovieObject->pVTable = g_pMovieObjectVTable;

    // 4. Start the sequence and run the cutscene (this is a blocking call)
    FableString classString("Class");
    StartMovieSequence_API(m_pGameInterface, classString, reinterpret_cast<CScriptGameResourceObjectMovieBase*>(pMovieObject));
    PauseAllNonScriptedEntities_API(m_pGameInterface, true);
    FableString cutsceneNameStr(cutsceneName.c_str());
    RunCutsceneMacro_Func(cutsceneNameStr, pMapBuffer, nullptr, nullptr, false, true);

    // ======================== START OF FIX ========================

    // 5. Cleanup starts immediately after the cutscene finishes
    PauseAllNonScriptedEntities_API(m_pGameInterface, false);

    // 6. --- CORRECTED CLEANUP ---
    // 6a. Call the specific destructor for the movie object via its VTable.
    // The destructor handles all internal cleanup AND tells the game to exit cinematic mode.
    // The virtual destructor is at index 0 of the VTable.
    typedef void(__thiscall* tMovieObject_Destructor)(void* This);
    tMovieObject_Destructor pfnMovieDtor = (tMovieObject_Destructor)pMovieObject->pVTable[0];
    pfnMovieDtor(pMovieObject);
    Log("    [DEBUG] Movie object destructed. Cinematic mode should now end.");

    // 6b. Destruct and free the actor map.
    Log("    [DEBUG] Destructing map object...");
    StdMap_Destroy_API(pMapBuffer);
    Log("    [DEBUG] Map object destructed.");

    // 6c. Free the raw memory for the map.
    Log("    [DEBUG] Freeing map heap allocation...");
    Game_free(pMapBuffer);
    Log("    [DEBUG] Map freed.");

    Log("--- Cutscene Finished ---");

    // ========================= END OF FIX =========================
}


void LuaQuestState::FixMovieSequenceCamera(bool isFixed) {
    if (m_pGameInterface && FixMovieSequenceCamera_API) {
        FixMovieSequenceCamera_API(m_pGameInterface, isFixed);
    }
}

void LuaQuestState::PauseAllNonScriptedEntities(bool isPaused) {
    if (m_pGameInterface && PauseAllNonScriptedEntities_API) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, isPaused);
    }
}


// --- STATE MANAGEMENT (omitted for brevity) ---
sol::object LuaQuestState::GetStateValue(const std::string& key, sol::this_state s) { sol::state_view lua(s); if (m_state.count(key)) { return m_state[key]; } return sol::make_object(lua, sol::nil); }
void LuaQuestState::SetStateValue(const std::string& key, sol::object value) { m_state[key] = value; }

