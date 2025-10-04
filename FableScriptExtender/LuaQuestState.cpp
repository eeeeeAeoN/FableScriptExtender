#include "LuaQuestState.h"
#include "LuaQuestHost.h"
#include "GameInterface.h"
#include "LuaManager.h" // [CONTEXT_FIX] Include for access to the singleton
#include "sol/sol.hpp" 

LuaQuestState::LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface)
    : m_pParentHost(parent), m_pGameInterface(gameInterface) {
    LogToFile("    LuaQuestState object created.");
}

LuaQuestState::~LuaQuestState() {
    if (Game_free) {
        for (void* binding : m_entityBindings) {
            // [CONTEXT_FIX] Need to destruct the CCharString inside the binding object before freeing
            char* pBindingBytes = static_cast<char*>(binding);
            CCharString_Destroy((CCharString*)(pBindingBytes + 4));
            Game_free(binding);
        }
    }
    m_entityBindings.clear();
    LogToFile("    LuaQuestState object destroyed, entity bindings cleaned up.");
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
    void* pMapBuffer = Game_malloc(0x24);
    if (!pMapBuffer) { Log("!!! ERROR: Failed to allocate map buffer!"); return; }
    StdMap_Construct_API(pMapBuffer);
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
    char movieObjectBuffer[16];
    memset(movieObjectBuffer, 0, 16);
    auto* pMovieObject = reinterpret_cast<CScriptGameResourceObjectScriptedThingBase*>(movieObjectBuffer);
    CBaseObject_Construct_API(pMovieObject);
    pMovieObject->pVTable = g_pMovieObjectVTable;
    FableString classString("Class");
    StartMovieSequence_API(m_pGameInterface, classString, reinterpret_cast<CScriptGameResourceObjectMovieBase*>(pMovieObject));
    PauseAllNonScriptedEntities_API(m_pGameInterface, true);
    FableString cutsceneNameStr(cutsceneName.c_str());
    RunCutsceneMacro_Func(cutsceneNameStr, pMapBuffer, nullptr, nullptr, false, true);
    PauseAllNonScriptedEntities_API(m_pGameInterface, false);
    typedef void(__thiscall* tMovieObject_Destructor)(void* This);
    tMovieObject_Destructor pfnMovieDtor = (tMovieObject_Destructor)pMovieObject->pVTable[0];
    pfnMovieDtor(pMovieObject);
    Log("    [DEBUG] Movie object destructed. Cinematic mode should now end.");
    Log("    [DEBUG] Destructing map object...");
    StdMap_Destroy_API(pMapBuffer);
    Log("    [DEBUG] Map object destructed.");
    Log("    [DEBUG] Freeing map heap allocation...");
    Game_free(pMapBuffer);
    Log("    [DEBUG] Map freed.");
    Log("--- Cutscene Finished ---");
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

// [BINDING] Implementation of AddEntityBinding
void LuaQuestState::AddEntityBinding(const std::string& entityDefName, const std::string& scriptName) {
    Log("Binding entity '" + entityDefName + "' to script '" + scriptName + "'...");

    if (!m_pParentHost || !Game_malloc || !g_pEntityScriptBindingVTable || !CCharString_Construct_Copy || !AddEntityScriptBinding_API) {
        Log("!!! ERROR: AddEntityBinding failed - required APIs not available.");
        return;
    }

    tScriptAllocFunc pAllocFunc = GetAllocatorForScript(scriptName);
    if (!pAllocFunc) {
        Log("!!! ERROR: Could not find an allocator for script '" + scriptName + "'. Is it defined in quests.lua?");
        return;
    }

    void* pBinding = Game_malloc(0x1C);
    if (!pBinding) {
        Log("!!! ERROR: Failed to allocate memory for CEntityScriptBinding object.");
        return;
    }
    memset(pBinding, 0, 0x1C);

    char* pBindingBytes = static_cast<char*>(pBinding);
    *(void***)pBindingBytes = g_pEntityScriptBindingVTable;
    FableString fsEntityName(entityDefName.c_str());
    CCharString_Construct_Copy((CCharString*)(pBindingBytes + 4), fsEntityName.get());
    *(CScriptBase_Retail**)(pBindingBytes + 8) = &m_pParentHost->base;
    *(tScriptAllocFunc*)(pBindingBytes + 16) = pAllocFunc;
    *(bool*)(pBindingBytes + 20) = true;
    *(int*)(pBindingBytes + 24) = 0;

    AddEntityScriptBinding_API(&m_pParentHost->base, (CEntityScriptBindingBase*)pBinding);
    m_entityBindings.push_back(pBinding);

    // [CONTEXT_FIX] Register this relationship so the child script can find its parent's state
    LuaManager::GetInstance().RegisterEntityParent(scriptName, this);

    Log("    Binding successful.");
}

// [BINDING] Implementation of FinalizeEntityBindings
void LuaQuestState::FinalizeEntityBindings() {
    Log("Finalizing all entity bindings...");
    if (m_pParentHost && m_pGameInterface && PostAddScriptedEntities_CScriptBase_API && PostAddScriptedEntities_CGameInterface_API) {
        PostAddScriptedEntities_CScriptBase_API(&m_pParentHost->base);
        PostAddScriptedEntities_CGameInterface_API(m_pGameInterface);
        Log("    Finalization complete.");
    }
    else {
        Log("!!! ERROR: FinalizeEntityBindings failed - required APIs not available.");
    }
}


// --- STATE MANAGEMENT (omitted for brevity) ---
sol::object LuaQuestState::GetStateValue(const std::string& key, sol::this_state s) { sol::state_view lua(s); if (m_state.count(key)) { return m_state[key]; } return sol::make_object(lua, sol::nil); }
void LuaQuestState::SetStateValue(const std::string& key, sol::object value) { m_state[key] = value; }

