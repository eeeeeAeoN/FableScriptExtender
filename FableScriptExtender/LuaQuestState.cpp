#include "LuaQuestState.h"
#include "LuaQuestHost.h"
#include "GameInterface.h"
#include "sol/sol.hpp" 
#include <vector>
#include "EntityScriptingAPI.h"
#include "FableAPI.h"
#include "MasterQuest.h"
#include "LuaManager.h"
#include <string>
#include <set>
#include <sstream>

void LuaQuestState::LogReceivedPointer(CScriptThing* pThing, const std::string& context) {
    LogToFile("===== LogReceivedPointer START =====");

    std::stringstream ss;
    ss << "    Context: " << context;
    ss << ", RECEIVED pThing address: 0x" << std::hex << reinterpret_cast<uintptr_t>(pThing);
    LogToFile(ss.str());

    LogToFile("===== LogReceivedPointer END =====");
}

sol::object LuaQuestState::CallParentFunction(const std::string& functionName, sol::variadic_args args, sol::this_state s) {
    sol::state_view lua(s);
    if (!m_pParentHost) {
        Log("!!! ERROR: CallParentFunction - Entity script has no parent host!");
        return sol::make_object(lua, sol::nil);
    }

    // Get the parent host's Lua environment
    sol::environment& parentEnv = m_pParentHost->GetEnvironment(); // Need to add GetEnvironment() to LuaQuestHost

    // Find the function in the parent environment
    sol::protected_function parentFunc = parentEnv[functionName];

    if (parentFunc.valid()) {
        Log("Calling parent function: " + functionName);

        // Prepare arguments: Pass the parent's QuestState object first, then the entity's arguments
        std::vector<sol::object> finalArgs;
        finalArgs.push_back(sol::make_object(lua, m_pParentHost->GetQuestState())); // Pass parent's Quest state object
        finalArgs.insert(finalArgs.end(), args.begin(), args.end()); // Append args passed from entity script

        sol::protected_function_result result = parentFunc(sol::as_args(finalArgs));

        if (!result.valid()) {
            sol::error err = result;
            Log("!!! LUA RUNTIME ERROR in parent function '" + functionName + "' called from entity: " + std::string(err.what()));
            return sol::make_object(lua, sol::nil); // Return nil on error
        }

        // Return the result(s) from the parent function call
        // Need to handle multiple return values if necessary
        if (result.return_count() == 0) {
            return sol::make_object(lua, sol::nil);
        }
        else if (result.return_count() == 1) {
            return result[0]; // Return the single result
        }
        else {
            // If multiple results, return them as a tuple or table
            return sol::make_object(lua, std::vector<sol::object>(result.begin(), result.end()));
        }
    }
    else {
        Log("!!! ERROR: CallParentFunction - Parent quest does not have function named '" + functionName + "'");
        return sol::make_object(lua, sol::nil);
    }
}

struct CWideStringData {
    std::wstring Data;
    int NoRefs;
};

struct CWideString {
    CWideStringData* PStringData;
};

static CRGBColour ParseColorTable(sol::table colorTable) {
    sol::optional<unsigned char> optR = colorTable["R"];
    sol::optional<unsigned char> optG = colorTable["G"];
    sol::optional<unsigned char> optB = colorTable["B"];
    sol::optional<unsigned char> optA = colorTable["A"];
    return {
        optR.value_or(255),
        optG.value_or(255),
        optB.value_or(255),
        optA.value_or(255)
    };
}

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

void LuaQuestState::CreateThread(const std::string& luaFunctionName, sol::table args) {
    if (!m_pParentHost) {
        return;
    }

    std::string regionName = "Class"; 
    std::vector<sol::object> threadArgsVec;

    if (args.valid() && args.get_type() == sol::type::table) {

        regionName = args.get_or("region", std::string("Class"));

        sol::object argsForThreadObj = args["args"];
        if (argsForThreadObj.valid() && argsForThreadObj.get_type() != sol::type::lua_nil) {
            if (argsForThreadObj.is<sol::table>()) {
                sol::table threadArgsTable = argsForThreadObj.as<sol::table>();
                for (size_t i = 1; i <= threadArgsTable.size(); ++i) {
                    threadArgsVec.push_back(threadArgsTable[i]);
                }
            }
            else {
                threadArgsVec.push_back(argsForThreadObj);
            }
        }
    }
    m_pParentHost->CreateThread(luaFunctionName, regionName, threadArgsVec);
}

void LuaQuestState::CreateEffectOnThing(const std::string& effectName, CScriptThing* pTarget, const std::string& boneName,
    sol::optional<bool> independent, sol::optional<bool> alwaysUpdate) {
    LogToFile("===== CreateEffectOnThing START =====");

    std::stringstream ss;
    ss << "    RECEIVED pTarget address: 0x" << std::hex << reinterpret_cast<uintptr_t>(pTarget);
    LogToFile(ss.str());
    // LogCScriptThingDetails("    pTarget Details", pTarget); // Keep if needed

    if (!m_pGameInterface || !CreateEffect_OnThing_API || !pTarget) {
        LogToFile("!!! ERROR: CreateEffectOnThing prerequisites failed (Interface, API, or pTarget is null).");
        LogToFile("===== CreateEffectOnThing END (Failure) =====");
        return;
    }

    FableString fsEffect(effectName.c_str());
    FableString fsBone(boneName.c_str());
    FableString fsScript(""); // Empty script name

    // Use provided values or defaults
    bool finalIndependent = independent.value_or(false); // Default independent false
    bool finalAlwaysUpdate = alwaysUpdate.value_or(false); // Default alwaysUpdate false

    CScriptThing* pResultEffect = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultEffect) {
        LogToFile("!!! ERROR: Failed to allocate memory for result effect buffer!");
        LogToFile("===== CreateEffectOnThing END (Failure) =====");
        return;
    }
    memset(pResultEffect, 0, sizeof(CScriptThing));

    LogToFile("    Calling CreateEffect_OnThing_API...");
    try {
        // Call API with all parameters
        CreateEffect_OnThing_API(m_pGameInterface, pResultEffect, fsEffect, pTarget, fsBone, fsScript,
            finalIndependent, finalAlwaysUpdate);
        LogToFile("    API call completed successfully.");
    }
    catch (...) {
        LogToFile("!!! CATASTROPHIC FAILURE: Exception caught during CreateEffect_OnThing_API call!");
    }

    // Clean up the temporary result buffer
    if (pResultEffect->pImp.Info && pResultEffect->pImp.Info->RefCount > 0) {
        pResultEffect->pImp.Info->RefCount--;
    }
    Game_free(pResultEffect);

    LogToFile("===== CreateEffectOnThing END (Success) =====");
}

void LuaQuestState::CreateEffectAtPos(const std::string& effectName, sol::table position,
    sol::optional<float> angle, sol::optional<bool> independent, sol::optional<bool> alwaysUpdate) {
    if (m_pGameInterface && CreateEffect_AtPosition_API) {
        FableString fsEffect(effectName.c_str());
        FableString fsScript(""); // Use empty script name for fire-and-forget
        C3DVector pos = { position["x"].get<float>(), position["y"].get<float>(), position["z"].get<float>() };

        // Use provided values or defaults
        float finalAngle = angle.value_or(0.0f); // Default angle 0
        bool finalIndependent = independent.value_or(false); // Default independent false
        bool finalAlwaysUpdate = alwaysUpdate.value_or(false); // Default alwaysUpdate false

        CScriptThing* pResultEffect = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
        if (pResultEffect) {
            memset(pResultEffect, 0, sizeof(CScriptThing));
            // Call API with all parameters
            CreateEffect_AtPosition_API(m_pGameInterface, pResultEffect, fsEffect, &pos, fsScript,
                finalAngle, finalIndependent, finalAlwaysUpdate);

            // Cleanup result buffer (assuming it's just temporary)
            if (pResultEffect->pImp.Info && pResultEffect->pImp.Info->RefCount > 0) {
                pResultEffect->pImp.Info->RefCount--;
            }
            Game_free(pResultEffect);
        }
        else {
            Log("!!! ERROR: CreateEffectAtPos - Failed to allocate memory for result CScriptThing!");
        }
    }
    else {
        Log("!!! ERROR: CreateEffectAtPos - API function not available!");
    }
}

void LuaQuestState::ShowMessage(const std::string& message, float duration) {
    if (m_pGameInterface && ShowMessageAndSuspend_API) {
        FableString fsMessage(message.c_str());
        ShowMessageAndSuspend_API(m_pGameInterface, fsMessage, duration);
    }
}

void LuaQuestState::AddQuestCard(const std::string& questCardObjectName, const std::string& questScriptName, bool replayable, bool skip_GM_message) {
    if (m_pGameInterface && AddQuestCard_API) {
        FableString fqn(questCardObjectName.c_str());
        FableString fqd(questScriptName.c_str());
        // Pass the correctly named parameters to the API function
        AddQuestCard_API(m_pGameInterface, fqn, fqd, replayable, skip_GM_message);
    }
}

void LuaQuestState::GiveQuestCardDirectly(const std::string& te, const std::string& qn, bool f) { 
    if (m_pGameInterface && GiveHeroQuestCardDirectly_API) { FableString fte(te.c_str()), fqn(qn.c_str()); 
    GiveHeroQuestCardDirectly_API(m_pGameInterface, fte, fqn, f); } }

void LuaQuestState::ShowMessageWithButtons(const std::string& message, const std::string& button1Response, const std::string& button2Response, float displayTime) {
    if (m_pGameInterface && ShowMessageWithButtons_API) {
        FableString fsMessage(message.c_str());
        FableString fsButton1(button1Response.c_str());
        FableString fsButton2(button2Response.c_str());

        // Add logging
        Log("Showing message with buttons: Msg='" + message + "', Btn1='" + button1Response + "', Btn2='" + button2Response + "', Time=" + std::to_string(displayTime));

        ShowMessageWithButtons_API(m_pGameInterface, fsMessage, fsButton1, fsButton2, displayTime);
    }
    else {
        Log("!!! ERROR: ShowMessageWithButtons - API function not available!");
    }
}

void LuaQuestState::DeactivateQuest(const std::string& questName, unsigned int delay) {
    if (m_pGameInterface && DeactivateQuest_API) {
        FableString fq(questName.c_str());
        DeactivateQuest_API(m_pGameInterface, fq, delay);
    }
}

std::shared_ptr<CScriptThing> LuaQuestState::GetHero() {
    LogToFile("===== GetHero START =====");

    if (!m_pGameInterface || !GetHero_API) {
        LogToFile("!!! ERROR: GetHero - API not available!");
        return nullptr;
    }

    // 1. Get the game's actual, internal hero handle pointer
    CScriptThing* pGameHero = GetHero_API(m_pGameInterface);
    if (!pGameHero) {
        LogToFile("!!! ERROR: GetHero - API returned null!");
        return nullptr;
    }

    LogCScriptThingDetails("    Game Hero Pointer", pGameHero);

    // --- START FIX ---
    // DO NOT MALLOC AND MEMCPY. We must use the exact pointer the game gave us.

    // 2. Increment the ref count on the game's handle,
    //    because our shared_ptr is now a new owner.
    if (pGameHero->pImp.Info) {
        LogToFile("    Current RefCount: " + std::to_string(pGameHero->pImp.Info->RefCount));
        pGameHero->pImp.Info->RefCount++;
        LogToFile("    Incremented RefCount to: " + std::to_string(pGameHero->pImp.Info->RefCount));
    }
    else {
        LogToFile("!!! WARNING: GetHero - pGameHero->pImp.Info is null! Cannot increment ref count.");
    }

    LogToFile("===== GetHero END (Success) =====");

    // 3. Return a shared_ptr that wraps the ORIGINAL pGameHero pointer.
    //    The custom deleter ONLY decrements the ref count.
    //    It MUST NOT call Game_free, as the game owns this handle.
    return std::shared_ptr<CScriptThing>(pGameHero, [](CScriptThing* p) {
        LogToFile("===== shared_ptr Deleter Called (Hero) =====");
        LogCScriptThingDetails("    Cleaning up Hero Handle", p);
        if (p && p->pImp.Info && p->pImp.Info->RefCount > 0) {
            LogToFile("    Decrementing Hero RefCount from " + std::to_string(p->pImp.Info->RefCount));
            p->pImp.Info->RefCount--;
            LogToFile("    New RefCount: " + std::to_string(p->pImp.Info->RefCount));
        }
        else if (p && p->pImp.Info) {
            LogToFile("    RefCount is already 0, not decrementing.");
        }

        // DO NOT FREE THE POINTER
        LogToFile("    (Skipping Game_free; handle is game-managed)");
        LogToFile("===== shared_ptr Deleter Complete (Hero) =====");
        });
    // --- END FIX ---
}

void LuaQuestState::AddQuestRegion(const std::string& questName, const std::string& regionName) { if (m_pGameInterface && AddQuestRegion_API) { FableString fq(questName.c_str()), fr(regionName.c_str()); AddQuestRegion_API(m_pGameInterface, fq, fr); } }

bool LuaQuestState::IsRegionLoaded(const std::string& regionName) { if (m_pGameInterface && IsRegionLoaded_API) { FableString fr(regionName.c_str()); return IsRegionLoaded_API(m_pGameInterface, fr); } return false; }

void LuaQuestState::ActivateQuest(const std::string& questName) { if (m_pGameInterface && ActivateQuest_API) { FableString fq(questName.c_str()); ActivateQuest_API(m_pGameInterface, fq); } }

void LuaQuestState::SetQuestGoldReward(const std::string& questName, int amount) { 
    if (m_pGameInterface && SetQuestCardGoldReward_API) { FableString fq(questName.c_str()); 
    SetQuestCardGoldReward_API(m_pGameInterface, fq, amount); } }

void LuaQuestState::SetQuestRenownReward(const std::string& questName, int amount) { 
    if (m_pGameInterface && SetQuestCardRenownReward_API) { FableString fq(questName.c_str()); 
    SetQuestCardRenownReward_API(m_pGameInterface, fq, amount); } }

void LuaQuestState::SetQuestCardObjective(const std::string& qn, const std::string& ot, const std::string& r1, const std::string& r2) { 
    if (m_pGameInterface && SetQuestCardObjective_API) { 
        FableString fqn(qn.c_str()), fot(ot.c_str()), fr1(r1.c_str()), fr2(r2.c_str()); 
        SetQuestCardObjective_API(m_pGameInterface, fqn, fot, fr1, fr2); } }

void LuaQuestState::SetQuestWorldMapOffset(const std::string& questName, int x, int y) {
    if (m_pGameInterface && SetQuestWorldMapOffset_API) {
        FableString fsQuest(questName.c_str());
        C2DCoordI offset = { x, y };
        SetQuestWorldMapOffset_API(m_pGameInterface, fsQuest.get(), &offset);
    }
    else {
        Log("!!! ERROR: SetQuestWorldMapOffset - API function not available!");
    }
}

void LuaQuestState::HeroReceiveMessageFromGuildMaster(const std::string& messageKey, const std::string& graphicName, bool highPriority, bool alwaysPlay) {
    if (m_pGameInterface && HeroReceiveMessageFromGuildMaster_API) {
        FableString fsMessage(messageKey.c_str());
        FableString fsGraphic(graphicName.c_str());
        HeroReceiveMessageFromGuildMaster_API(m_pGameInterface, fsMessage.get(), fsGraphic.get(), highPriority, alwaysPlay); // Pass bools directly
    }
    else {
        Log("!!! ERROR: HeroReceiveMessageFromGuildMaster - API function not available!");
    }
}

bool LuaQuestState::IsLevelLoaded(const std::string& levelName) {
    if (m_pGameInterface && IsLevelLoaded_API) {
        FableString fsLevel(levelName.c_str());
        return IsLevelLoaded_API(m_pGameInterface, fsLevel.get());
    }
    Log("!!! ERROR: IsLevelLoaded - API function not available!");
    return false;
}

void LuaQuestState::OverrideMusic(int musicSetType, bool isCutscene, bool forcePlay) {
    if (m_pGameInterface && OverrideMusic_API) {
        // It casts the integer to the enum type here in C++
        OverrideMusic_API(m_pGameInterface, static_cast<EMusicSetType>(musicSetType), isCutscene, forcePlay);
    }
    else {
        Log("!!! ERROR: OverrideMusic - API function not available!");
    }
}

int LuaQuestState::RegisterTimer() {
    if (m_pGameInterface && RegisterTimer_API) {
        int timerId = RegisterTimer_API(m_pGameInterface);
        Log("Registered game timer with ID: " + std::to_string(timerId));
        return timerId;
    }
    Log("!!! ERROR: RegisterTimer - API function not available!");
    return -1; // Return an invalid ID on error
}

void LuaQuestState::SetTimer(int timerId, int timeValue) {
    if (m_pGameInterface && SetTimer_API) {
        SetTimer_API(m_pGameInterface, timerId, timeValue);
        // Log("Set game timer ID " + std::to_string(timerId) + " to value: " + std::to_string(timeValue)); // Optional logging
    }
    else {
        Log("!!! ERROR: SetTimer - API function not available!");
    }
}

int LuaQuestState::GetTimer(int timerId) {
    if (m_pGameInterface && GetTimer_API) {
        int value = GetTimer_API(m_pGameInterface, timerId);
        // Log("Got game timer ID " + std::to_string(timerId) + " value: " + std::to_string(value)); // Optional logging
        return value;
    }
    Log("!!! ERROR: GetTimer - API function not available!");
    return -1; // Return an invalid value on error
}

void LuaQuestState::KickOffQuestStartScreen(const std::string& questName, bool isStory, bool isGold) { if (m_pGameInterface && KickOffQuestStartScreen_API) { FableString fq(questName.c_str()); KickOffQuestStartScreen_API(m_pGameInterface, fq, isStory, isGold); } }

std::string LuaQuestState::GetActiveQuestName() { if (m_pGameInterface && GetActiveQuestName_API) { CCharString r = { 0 }; GetActiveQuestName_API(m_pGameInterface, &r); if (r.pStringData) { char* t = *(char**)r.pStringData; if (t) { std::string n(t); CCharString_Destroy(&r); return n; } } } return ""; }

void LuaQuestState::Pause(float duration) {
    if (m_pGameInterface && Pause_API) {
        Pause_API(m_pGameInterface, duration);
    }
}

void LuaQuestState::SetQuestAsFailed(const std::string& questName, bool showScreen, const std::string& wideMessage, bool useWideMessage) {
    // wideMessage parameter is ignored for now as the C++ code used an empty string.
    if (m_pGameInterface && SetQuestAsFailed_API) {
        FableString fsQuest(questName.c_str());

        // Create a CWideString on the stack representing an empty string.
        // Initialize its pointer to nullptr, mimicking an empty default state.
        CWideString cwsEmptyMessage = { nullptr };

        // The C++ called SetQuestAsFailed(..., &v23, 1). v23 was empty string, 1 means use it.
        // We pass the address of our empty CWideString and the useWideMessage flag (true).
        SetQuestAsFailed_API(m_pGameInterface, fsQuest.get(), showScreen, &cwsEmptyMessage, true);

        // No explicit destruction needed for cwsEmptyMessage as it's stack-allocated
        // and doesn't manage heap memory directly in this simple case.
    }
    else {
        Log("!!! ERROR: SetQuestAsFailed - API function not available!");
    }
}

void LuaQuestState::StopOverrideMusic(bool isCutscene) {
    if (m_pGameInterface && StopOverrideMusic_API) {
        StopOverrideMusic_API(m_pGameInterface, isCutscene);
    }
    else {
        Log("!!! ERROR: StopOverrideMusic - API function not available!");
    }
}

void LuaQuestState::ResetPlayerCreatureCombatMultiplier() {
    if (m_pGameInterface && ResetPlayerCreatureCombatMultiplier_API) {
        ResetPlayerCreatureCombatMultiplier_API(m_pGameInterface);
    }
    else {
        Log("!!! ERROR: ResetPlayerCreatureCombatMultiplier - API function not available!");
    }
}

void LuaQuestState::AddRumourCategory(const std::string& categoryName) {
    if (m_pGameInterface && AddRumourCategory_API) {
        FableString fsCategory(categoryName.c_str());
        AddRumourCategory_API(m_pGameInterface, fsCategory.get());
    }
    else {
        Log("!!! ERROR: AddRumourCategory - API function not available!");
    }
}

void LuaQuestState::AddNewRumourToCategory(const std::string& categoryName, const std::string& rumourTextKey) {
    if (m_pGameInterface && AddNewRumourToCategory_API) {
        FableString fsCategory(categoryName.c_str());
        FableString fsRumour(rumourTextKey.c_str());
        AddNewRumourToCategory_API(m_pGameInterface, fsCategory.get(), fsRumour.get());
    }
    else {
        Log("!!! ERROR: AddNewRumourToCategory - API function not available!");
    }
}

void LuaQuestState::AddGossipFactionToCategory(const std::string& categoryName, const std::string& factionName) {
    if (m_pGameInterface && AddGossipFactionToCategory_API) {
        FableString fsCategory(categoryName.c_str());
        FableString fsFaction(factionName.c_str());
        AddGossipFactionToCategory_API(m_pGameInterface, fsCategory.get(), fsFaction.get());
    }
    else {
        Log("!!! ERROR: AddGossipFactionToCategory - API function not available!");
    }
}

void LuaQuestState::EntitySetCutsceneBehaviour(CScriptThing* pThing, int behaviour) {
    if (m_pGameInterface && EntitySetCutsceneBehaviour_API && pThing) {
        EntitySetCutsceneBehaviour_API(m_pGameInterface, pThing, static_cast<ECutsceneBehaviour>(behaviour));
    }
    else {
        if (!pThing) Log("!!! ERROR: EntitySetCutsceneBehaviour - pThing is null!");
        else Log("!!! ERROR: EntitySetCutsceneBehaviour - API function not available!");
    }
}

void LuaQuestState::CameraDefault() {
    if (m_pGameInterface && CameraDefault_API) {
        CameraDefault_API(m_pGameInterface);
    }
    else {
        Log("!!! ERROR: CameraDefault - API function not available!");
    }
}

std::shared_ptr<CScriptThing> LuaQuestState::GetNearestWithDefName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& defName) {
    if (!m_pGameInterface || !GetNearestWithDefName_API || !Game_malloc) {
        Log("!!! ERROR: GetNearestWithDefName - API or memory allocator not available!");
        return nullptr;
    }

    CScriptThing* pRelativeTo = spRelativeTo.get();
    if (!pRelativeTo) {
        Log("!!! ERROR: GetNearestWithDefName - pRelativeTo is null!");
        return nullptr;
    }

    FableString fsDefName(defName.c_str());

    // 1. Malloc buffer (Pattern from GetThingWithScriptName)
    CScriptThing* pHeapResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pHeapResult) {
        Log("!!! ERROR: GetNearestWithDefName - Failed to allocate heap buffer!");
        return nullptr;
    }
    memset(pHeapResult, 0, sizeof(CScriptThing));

    // 2. Call API (fills buffer)
    GetNearestWithDefName_API(m_pGameInterface, pHeapResult, pRelativeTo, fsDefName);

    // 3. Wrap, validate, and return the buffer (WrapScriptThingOutput handles frees on failure)
    return WrapScriptThingOutput(pHeapResult);
}

std::shared_ptr<CScriptThing> LuaQuestState::GetHeroTargetedThing() {
    if (!m_pGameInterface || !GetHeroTargetedThing_API || !Game_malloc) {
        Log("!!! ERROR: GetHeroTargetedThing - API or memory allocator not available!");
        return nullptr;
    }

    // 1. Malloc buffer
    CScriptThing* pHeapResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pHeapResult) {
        Log("!!! ERROR: GetHeroTargetedThing - Failed to allocate heap buffer!");
        return nullptr;
    }
    memset(pHeapResult, 0, sizeof(CScriptThing));

    // 2. Call API (fills buffer)
    GetHeroTargetedThing_API(m_pGameInterface, pHeapResult);

    // 3. Wrap, validate, and return the buffer
    return WrapScriptThingOutput(pHeapResult);
}

std::shared_ptr<CScriptThing> LuaQuestState::GetNearestWithScriptName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& scriptName) {
    if (!m_pGameInterface || !GetNearestWithScriptName_API || !Game_malloc) {
        Log("!!! ERROR: GetNearestWithScriptName - API or memory allocator not available!");
        return nullptr;
    }

    CScriptThing* pRelativeTo = spRelativeTo.get();
    if (!pRelativeTo) {
        Log("!!! ERROR: GetNearestWithScriptName - pRelativeTo is null!");
        return nullptr;
    }

    FableString fsName(scriptName.c_str());

    // 1. Malloc buffer
    CScriptThing* pHeapResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pHeapResult) {
        Log("!!! ERROR: GetNearestWithScriptName - Failed to allocate heap buffer!");
        return nullptr;
    }
    memset(pHeapResult, 0, sizeof(CScriptThing));

    // 2. Call API (fills buffer)
    GetNearestWithScriptName_API(m_pGameInterface, pHeapResult, pRelativeTo, fsName);

    // 3. Wrap, validate, and return
    return WrapScriptThingOutput(pHeapResult);
}

std::shared_ptr<CScriptThing> LuaQuestState::GetFurthestWithScriptName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& scriptName) {
    if (!m_pGameInterface || !GetFurthestWithScriptName_API || !Game_malloc) {
        Log("!!! ERROR: GetFurthestWithScriptName - API or memory allocator not available!");
        return nullptr;
    }

    CScriptThing* pRelativeTo = spRelativeTo.get();
    if (!pRelativeTo) {
        Log("!!! ERROR: GetFurthestWithScriptName - pRelativeTo is null!");
        return nullptr;
    }

    FableString fsName(scriptName.c_str());

    // 1. Malloc buffer
    CScriptThing* pHeapResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pHeapResult) {
        Log("!!! ERROR: GetFurthestWithScriptName - Failed to allocate heap buffer!");
        return nullptr;
    }
    memset(pHeapResult, 0, sizeof(CScriptThing));

    // 2. Call API (fills buffer)
    GetFurthestWithScriptName_API(m_pGameInterface, pHeapResult, pRelativeTo, fsName);

    // 3. Wrap, validate, and return
    return WrapScriptThingOutput(pHeapResult);
}

sol::table LuaQuestState::GetAllThingsWithDefName(const std::string& defName, sol::this_state s) {
    sol::state_view lua(s);
    sol::table resultTable = lua.create_table();

    if (!m_pGameInterface || !GetAllThingsWithDefName_API || !Game_malloc) {
        Log("!!! ERROR: GetAllThingsWithDefName - API or memory allocator not available!");
        return resultTable;
    }

    FableString fsName(defName.c_str());
    std::vector<CScriptThing> thingsVectorCopies;
    thingsVectorCopies.reserve(10); // Reserve some space

    // Call API - Fills the vector with COPIES
    int count = GetAllThingsWithDefName_API(m_pGameInterface, fsName, &thingsVectorCopies);

    if (count > 0) {
        int luaTableIndex = 1;
        for (const auto& thingCopy : thingsVectorCopies) {
            // 1. Malloc a new buffer for this copy
            CScriptThing* pHeapCopy = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
            if (!pHeapCopy) {
                Log("!!! ERROR: GetAllThingsWithDefName - Failed to allocate heap buffer for vector item!");
                continue; // Skip this one
            }
            // 2. Copy the data from the vector into our heap buffer
            memcpy(pHeapCopy, &thingCopy, sizeof(CScriptThing));

            // 3. Wrap the heap buffer in our smart pointer
            std::shared_ptr<CScriptThing> spThing = WrapScriptThingOutput(pHeapCopy);

            // 4. Add to table if valid
            if (spThing) {
                resultTable[luaTableIndex++] = spThing;
            }
            // (WrapScriptThingOutput handles freeing pHeapCopy if it's invalid)
        }
    }
    return resultTable;
}

sol::table LuaQuestState::GetAllThingsWithScriptName(const std::string& scriptName, sol::this_state s) {
    sol::state_view lua(s);
    sol::table resultTable = lua.create_table();

    // Check prerequisites
    if (!m_pGameInterface || !GetAllThingsWithScriptName_API || !Game_malloc) {
        Log("!!! ERROR: GetAllThingsWithScriptName prerequisites (API func or malloc) not available!");
        return resultTable;
    }

    FableString fsName(scriptName.c_str());
    std::vector<CScriptThing> thingsVectorCopies;
    thingsVectorCopies.reserve(10); // Reserve some space

    // Call game API - Fills thingsVectorCopies with COPIES
    int count = GetAllThingsWithScriptName_API(m_pGameInterface, fsName.get(), &thingsVectorCopies);
    Log("GetAllThingsWithScriptName: API returned " + std::to_string(count) + " copies for '" + scriptName + "'.");

    if (count > 0) {
        int luaTableIndex = 1;
        for (const auto& thingCopy : thingsVectorCopies) {
            // 1. Allocate a NEW stable copy on the heap
            CScriptThing* pHeapCopy = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
            if (!pHeapCopy) {
                Log("!!! ERROR: Failed to allocate heap memory for shared_ptr copy!");
                continue;
            }
            memcpy(pHeapCopy, &thingCopy, sizeof(CScriptThing)); // Copy the validated data

            // 2. Wrap, validate, and get shared_ptr (WrapScriptThingOutput handles frees on failure)
            std::shared_ptr<CScriptThing> spThing = WrapScriptThingOutput(pHeapCopy);

            // 3. Add to table if valid
            if (spThing) {
                resultTable[luaTableIndex++] = spThing;
            }
        }
    }
    return resultTable;
}

std::shared_ptr<CScriptThing> LuaQuestState::GetThingWithUID(const std::string& uid_str) { // Parameter changed
    if (!m_pGameInterface || !GetThingWithUID_API || !Game_malloc || !Game_free) {
        Log("!!! ERROR: GetThingWithUID - API function or memory allocator not available!");
        return nullptr;
    }

    // --- ADD THIS CONVERSION BLOCK ---
    unsigned __int64 uid = 0;
    try {
        // Convert the string to an unsigned long long (unsigned __int64)
        uid = std::stoull(uid_str);
    }
    catch (const std::exception& e) {
        Log("!!! ERROR: GetThingWithUID - Failed to convert UID string '" + uid_str + "' to number. " + e.what());
        return nullptr;
    }
    // --- END ADDITION ---


    // 1. Malloc buffer
    CScriptThing* pResultHeap = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultHeap) {
        Log("!!! ERROR: GetThingWithUID - Failed to allocate memory for result CScriptThing!");
        return nullptr;
    }
    memset(pResultHeap, 0, sizeof(CScriptThing));

    // Updated log to show both string and converted number
    Log("GetThingWithUID: Received UID string: \"" + uid_str + "\", converted to: " + std::to_string(uid) + ". Calling API...");

    // 2. Call the API function with the *converted* UID
    GetThingWithUID_API(m_pGameInterface, pResultHeap, uid);

    // 3. Wrap, validate, and return
    return WrapScriptThingOutput(pResultHeap);
}

std::shared_ptr<CScriptThing> LuaQuestState::GetThingWithScriptNameAtRegion(const std::string& scriptName, const std::string& regionName) {
    if (!m_pGameInterface || !GetThingWithScriptName_ByNameAndRegion_API || !Game_malloc) {
        Log("!!! ERROR: GetThingWithScriptNameAtRegion - API or memory allocator not available!");
        return nullptr;
    }

    FableString fsScript(scriptName.c_str());
    FableString fsRegion(regionName.c_str());

    // 1. Malloc buffer
    CScriptThing* pHeapResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pHeapResult) {
        Log("!!! ERROR: GetThingWithScriptNameAtRegion - Failed to allocate memory!");
        return nullptr;
    }
    memset(pHeapResult, 0, sizeof(CScriptThing));

    // 2. Call API (fills buffer)
    GetThingWithScriptName_ByNameAndRegion_API(m_pGameInterface, pHeapResult, fsRegion, fsScript);

    // 3. Wrap, validate, and return
    return WrapScriptThingOutput(pHeapResult);
}

std::shared_ptr<CScriptThing> LuaQuestState::GetFurthestWithDefName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& defName) {
    if (!m_pGameInterface || !GetFurthestWithDefName_API || !Game_malloc) {
        Log("!!! ERROR: GetFurthestWithDefName - API or memory allocator not available!");
        return nullptr;
    }

    CScriptThing* pRelativeTo = spRelativeTo.get();
    if (!pRelativeTo) {
        Log("!!! ERROR: GetFurthestWithDefName - pRelativeTo is null!");
        return nullptr;
    }

    FableString fsDefName(defName.c_str());

    // 1. Malloc buffer
    CScriptThing* pHeapResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pHeapResult) {
        Log("!!! ERROR: GetFurthestWithDefName - Failed to allocate heap buffer!");
        return nullptr;
    }
    memset(pHeapResult, 0, sizeof(CScriptThing));

    // 2. Call API (fills buffer)
    GetFurthestWithDefName_API(m_pGameInterface, pHeapResult, pRelativeTo, fsDefName);

    // 3. Wrap, validate, and return
    return WrapScriptThingOutput(pHeapResult);
}

void LuaQuestState::EntitySetInFaction(CScriptThing* pThing, const std::string& factionName) {
    if (!pThing) {
        Log("!!! ERROR: EntitySetInFaction - pThing is null!");
        return;
    }
    if (m_pGameInterface && EntitySetInFaction_API) {
        FableString fsFaction(factionName.c_str());
        EntitySetInFaction_API(m_pGameInterface, pThing, fsFaction.get());
    }
    else {
        Log("!!! ERROR: EntitySetInFaction - API function not available!");
    }
}

void LuaQuestState::SetQuestAsCompleted(const std::string& questName, bool showScreen, bool updateLogbook, bool showQuestCompleteScreen) {
    if (m_pGameInterface && SetQuestAsCompleted_API) {
        FableString fsQuest(questName.c_str());
        // C++ called with (..., 1, 0, 0)
        SetQuestAsCompleted_API(m_pGameInterface, fsQuest.get(), showScreen, updateLogbook, showQuestCompleteScreen);
    }
    else {
        Log("!!! ERROR: SetQuestAsCompleted - API function not available!");
    }
}

void LuaQuestState::DeactivateQuestLater(const std::string& questName, unsigned int delayFrames) {
    if (m_pGameInterface && DeactivateQuestLater_API) {
        FableString fsQuest(questName.c_str());
        DeactivateQuestLater_API(m_pGameInterface, fsQuest.get(), delayFrames); // C++ called with 0 delay
    }
    else {
        Log("!!! ERROR: DeactivateQuestLater - API function not available!");
    }
}

int LuaQuestState::EntityGetStockItemPrice(CScriptThing* pThing) {
    if (m_pGameInterface && EntityGetStockItemPrice_API && pThing) {
        return EntityGetStockItemPrice_API(m_pGameInterface, pThing);
    }
    if (!pThing) Log("!!! ERROR: EntityGetStockItemPrice - pThing is null!");
    else Log("!!! ERROR: EntityGetStockItemPrice - API function not available!");
    return -1; // Return an error indicator
}

void LuaQuestState::EntitySetStockItemPrice(CScriptThing* pThing, int price) {
    if (m_pGameInterface && EntitySetStockItemPrice_API && pThing) {
        EntitySetStockItemPrice_API(m_pGameInterface, pThing, price);
    }
    else {
        if (!pThing) Log("!!! ERROR: EntitySetStockItemPrice - pThing is null!");
        else Log("!!! ERROR: EntitySetStockItemPrice - API function not available!");
    }
}

void LuaQuestState::EntitySetAsForSale(CScriptThing* pThing, bool bForSale) {
    if (m_pGameInterface && EntitySetAsForSale_API && pThing) {
        EntitySetAsForSale_API(m_pGameInterface, pThing, bForSale);
    }
    else {
        if (!pThing) Log("!!! ERROR: EntitySetAsForSale - pThing is null!");
        else Log("!!! ERROR: EntitySetAsForSale - API function not available!");
    }
}

sol::object LuaQuestState::CreateObjectWithRotation(const std::string& defName, sol::table position, float rotation, const std::string& scriptName, sol::this_state s) {
    sol::state_view lua(s);
    if (m_pGameInterface && CreateObject_WithRotation_API) {
        FableString fsDef(defName.c_str());
        FableString fsScript(scriptName.c_str());

        // *** FIX 2: Use optional<float> and provide default manually ***
        sol::optional<float> optX = position["x"];
        sol::optional<float> optY = position["y"];
        sol::optional<float> optZ = position["z"];

        float x = optX ? *optX : 0.0f;
        float y = optY ? *optY : 0.0f;
        float z = optZ ? *optZ : 0.0f;
        // ***************************************************************

        C3DVector pos = { x, y, z };

        CScriptThing* pResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
        if (pResult) {
            memset(pResult, 0, sizeof(CScriptThing));
            CScriptThing* pCreatedThing = CreateObject_WithRotation_API(m_pGameInterface, pResult, fsDef, &pos, rotation, fsScript);

            // ... (rest of the function is the same as before) ...
            bool isNull = true;
            if (pCreatedThing && pCreatedThing->pVTable) {
                CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pCreatedThing->pVTable);
                if (pVTable->IsNull) {
                    isNull = pVTable->IsNull(pCreatedThing);
                }
            }

            if (!isNull) {
                Log("CreateObjectWithRotation successful for '" + defName + "'");
                return sol::make_object(lua, pCreatedThing);
            }
            else {
                Log("!!! ERROR: CreateObjectWithRotation failed for '" + defName + "' (API returned null/invalid or IsNull check failed)");
                Game_free(pResult);
                return sol::make_object(lua, sol::nil);
            }
        }
        else {
            Log("!!! ERROR: CreateObjectWithRotation - Failed to allocate memory for result CScriptThing!");
        }
    }
    else {
        Log("!!! ERROR: CreateObjectWithRotation - API function not available!");
    }
    return sol::make_object(lua, sol::nil);
}

sol::object LuaQuestState::CreateObject(const std::string& defName, sol::table position, const std::string& scriptName, sol::this_state s) {
    sol::state_view lua(s);
    if (m_pGameInterface && CreateObject_NoRotation_API) {
        FableString fsDef(defName.c_str());
        FableString fsScript(scriptName.c_str());

        // *** FIX 2: Use optional<float> and provide default manually ***
        sol::optional<float> optX = position["x"];
        sol::optional<float> optY = position["y"];
        sol::optional<float> optZ = position["z"];

        float x = optX ? *optX : 0.0f;
        float y = optY ? *optY : 0.0f;
        float z = optZ ? *optZ : 0.0f;
        // ***************************************************************

        C3DVector pos = { x, y, z };

        CScriptThing* pResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
        if (pResult) {
            memset(pResult, 0, sizeof(CScriptThing));
            CScriptThing* pCreatedThing = CreateObject_NoRotation_API(m_pGameInterface, pResult, fsDef, &pos, fsScript);

            // ... (rest of the function is the same as before) ...
            bool isNull = true;
            if (pCreatedThing && pCreatedThing->pVTable) {
                CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pCreatedThing->pVTable);
                if (pVTable->IsNull) {
                    isNull = pVTable->IsNull(pCreatedThing);
                }
            }

            if (!isNull) {
                Log("CreateObject successful for '" + defName + "'");
                return sol::make_object(lua, pCreatedThing);
            }
            else {
                Log("!!! ERROR: CreateObject failed for '" + defName + "' (API returned null/invalid or IsNull check failed)");
                Game_free(pResult);
                return sol::make_object(lua, sol::nil);
            }
        }
        else {
            Log("!!! ERROR: CreateObject - Failed to allocate memory for result CScriptThing!");
        }
    }
    else {
        Log("!!! ERROR: CreateObject - API function not available!");
    }
    return sol::make_object(lua, sol::nil);
}

unsigned int LuaQuestState::PlaySoundOnThing(std::shared_ptr<CScriptThing> pThing, const std::string& soundName) {
    // Use .get() to get the raw pointer from the shared_ptr
    CScriptThing* pRawThing = pThing.get();

    if (m_pGameInterface && PlaySoundOnThing_API && pRawThing) {
        FableString fsSound(soundName.c_str());
        // Basic null check for the thing
        bool isNull = true;
        if (pRawThing->pImp.Data && pRawThing->pImp.Data->pVTable) {
            CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pRawThing->pImp.Data->pVTable);
            if (pVTable->IsNull) {
                isNull = pVTable->IsNull(reinterpret_cast<CGameScriptThing*>(pRawThing->pImp.Data));
            }
        }
        Log("Attempting to call PlaySoundOnThing_API for sound: " + soundName);
        if (!isNull) {
            // Pass the raw pointer to the game's API
            return PlaySoundOnThing_API(m_pGameInterface, pRawThing, fsSound);
        }
        else {
            Log("!!! ERROR: PlaySoundOnThing - pThing is null or invalid!");
            return 0; // 0 is often an invalid sound handle ID
        }
    }
    else {
        if (!pRawThing) Log("!!! ERROR: PlaySoundOnThing - pThing is null!");
        else Log("!!! ERROR: PlaySoundOnThing - API function not available!");
        return 0; // Return an invalid sound handle ID
    }
}

unsigned int LuaQuestState::Play2DSound(const std::string& soundName) {
    if (m_pGameInterface && Play2DSound_API) {
        FableString fsSound(soundName.c_str());
        Log("Playing 2D sound: " + soundName);
        return Play2DSound_API(m_pGameInterface, fsSound);
    }
    else {
        Log("!!! ERROR: Play2DSound - API function not available!");
        return 0; // Return an invalid sound handle ID
    }
}

unsigned int LuaQuestState::PlaySoundAtPos(sol::table position, const std::string& soundName) {
    if (m_pGameInterface && PlaySoundAtPos_API) {
        FableString fsSound(soundName.c_str());

        // Extract position safely
        sol::optional<float> optX = position["x"];
        sol::optional<float> optY = position["y"];
        sol::optional<float> optZ = position["z"];
        C3DVector pos = {
            optX ? *optX : 0.0f,
            optY ? *optY : 0.0f,
            optZ ? *optZ : 0.0f
        };

        Log("Playing sound '" + soundName + "' at pos: " + std::to_string(pos.x) + ", " + std::to_string(pos.y) + ", " + std::to_string(pos.z));
        return PlaySoundAtPos_API(m_pGameInterface, &pos, fsSound);
    }
    else {
        Log("!!! ERROR: PlaySoundAtPos - API function not available!");
        return 0; // Return an invalid sound handle ID
    }
}

float LuaQuestState::GetHeroAge() {
    if (m_pGameInterface && GetHeroAge_API) {
        return GetHeroAge_API(m_pGameInterface);
    }
    else {
        Log("!!! ERROR: GetHeroAge - API function not available!");
        return -1.0f; // Return an error value
    }
}

void LuaQuestState::EntitySetAppearanceSeed(CScriptThing* pThing, unsigned int seed) {
    if (m_pGameInterface && EntitySetAppearanceSeed_API && pThing) {
        // Basic null check for the thing
        bool isNull = true;
        if (pThing->pImp.Data && pThing->pImp.Data->pVTable) {
            CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pThing->pImp.Data->pVTable);
            if (pVTable->IsNull) {
                isNull = pVTable->IsNull(reinterpret_cast<CGameScriptThing*>(pThing->pImp.Data));
            }
        }
        if (!isNull) {
            EntitySetAppearanceSeed_API(m_pGameInterface, pThing, seed);
        }
        else {
            Log("!!! ERROR: EntitySetAppearanceSeed - pThing is null or invalid!");
        }
    }
    else {
        if (!pThing) Log("!!! ERROR: EntitySetAppearanceSeed - pThing is null!");
        else Log("!!! ERROR: EntitySetAppearanceSeed - API function not available!");
    }
}

int LuaQuestState::GetWorldFrame() {
    if (m_pGameInterface && GetWorldFrame_API) {
        return GetWorldFrame_API(m_pGameInterface);
    }
    else {
        Log("!!! ERROR: GetWorldFrame - API function not available!");
        return -1; // Return an error value
    }
}

void LuaQuestState::ShowOnScreenMessageWithFont(sol::table position, const std::string& message, sol::table color, const std::string& fontName) {
    if (m_pGameInterface && ShowOnScreenMessage_WithFont_API) {
        FableString fsMessage(message.c_str());
        FableString fsFont(fontName.c_str());

        // Extract position safely
        sol::optional<float> optX = position["x"];
        sol::optional<float> optY = position["y"];
        C2DVector pos = { optX ? *optX : 0.0f, optY ? *optY : 0.0f };

        // Extract color safely (assuming R, G, B, A are 0-255)
        sol::optional<unsigned char> optR = color["R"];
        sol::optional<unsigned char> optG = color["G"];
        sol::optional<unsigned char> optB = color["B"];
        sol::optional<unsigned char> optA = color["A"];
        CRGBColour col = {
            optR ? *optR : (unsigned char)255,
            optG ? *optG : (unsigned char)255,
            optB ? *optB : (unsigned char)255,
            optA ? *optA : (unsigned char)255 // Default to opaque white
        };

        ShowOnScreenMessage_WithFont_API(m_pGameInterface, &pos, fsMessage, &col, fsFont);

    }
    else {
        Log("!!! ERROR: ShowOnScreenMessageWithFont - API function not available!");
    }
}

void LuaQuestState::GiveHeroItem(CScriptThing* pItemThing) {
    if (m_pGameInterface && GiveHeroItem_API && pItemThing) {
        // Check if the item is valid before giving
        bool isNull = true;
        CCharString defNameResult = { 0 };
        const char* defNameCStr = "UNKNOWN";

        // *** FIX: Cast to CGameScriptThingVTable* ***
        if (pItemThing->pImp.Data && pItemThing->pImp.Data->pVTable) { // Check implementation pointer and its vtable
            CGameScriptThingVTable* pVTable = reinterpret_cast<CGameScriptThingVTable*>(pItemThing->pImp.Data->pVTable);
            // ********************************************
            if (pVTable->IsNull) {
                isNull = pVTable->IsNull(reinterpret_cast<CGameScriptThing*>(pItemThing->pImp.Data)); // Call IsNull on the implementation object
            }

            if (!isNull && pVTable->GetDefName && CCharString_ToConstChar_API) {
                // Call GetDefName on the implementation object
                pVTable->GetDefName(reinterpret_cast<CGameScriptThing*>(pItemThing->pImp.Data), &defNameResult);
                if (defNameResult.pStringData) {
                    defNameCStr = CCharString_ToConstChar_API(&defNameResult);
                }
            }
        }
        else {
            Log("!!! WARNING: GiveHeroItem - pItemThing->pImp.Data or its VTable is null!");
            isNull = true; // Treat as null if implementation details are missing
        }


        if (!isNull) {
            Log("Giving hero item: (DefName: " + std::string(defNameCStr) + ")");
            GiveHeroItem_API(m_pGameInterface, pItemThing); // API still takes the CScriptThing* wrapper
        }
        else {
            Log("!!! ERROR: GiveHeroItem - Attempted to give a null or invalid CScriptThing* (implementation check failed)!");
        }

        if (defNameResult.pStringData && CCharString_Destroy) {
            CCharString_Destroy(&defNameResult);
        }

    }
    else {
        if (!pItemThing) Log("!!! ERROR: GiveHeroItem - pItemThing is null!");
        else Log("!!! ERROR: GiveHeroItem - API function not available!");
    }
}

void LuaQuestState::SetHeroGuideShowsQuestCards(bool show) {
    if (m_pGameInterface && SetHeroGuideToShowQuestCardsWhenSpokenTo_API) {
        SetHeroGuideToShowQuestCardsWhenSpokenTo_API(m_pGameInterface, show);
        Log("Set Hero Guide shows quest cards: " + std::string(show ? "true" : "false"));
    }
    else {
        Log("!!! ERROR: SetHeroGuideShowsQuestCards - API function not available!");
    }
}

int LuaQuestState::EntityGetBossPhase(CScriptThing* pThing) {
    if (m_pGameInterface && EntityGetBossPhase_API && pThing) {
        return EntityGetBossPhase_API(m_pGameInterface, pThing);
    }
    if (!pThing) Log("!!! ERROR: EntityGetBossPhase - pThing is null!");
    else Log("!!! ERROR: EntityGetBossPhase - API function not available!");
    return -1; // Return invalid phase on error
}

bool LuaQuestState::GiveHeroTutorial(int category) {
    if (m_pGameInterface && GiveHeroTutorial_API) {
        return GiveHeroTutorial_API(m_pGameInterface, static_cast<ETutorialCategory>(category));
    }
    Log("!!! ERROR: GiveHeroTutorial - API function not available!");
    return false;
}

void LuaQuestState::PlayCutscene(const std::string& cutsceneName, sol::table actors) {
    if (m_pParentHost && IsActiveThreadTerminating_Quest_API && IsActiveThreadTerminating_Quest_API(&m_pParentHost->base)) {
        Log("!!! PlayCutscene aborted - Thread is terminating.");
        return; 
    }

    if (!m_pGameInterface || !RunCutsceneMacro_Func || !StdMap_Construct_API ||
        !StdMap_OperatorBracket_API || !CBaseObject_Construct_API || !CBaseObject_Assign_API ||
        !g_pMovieObjectVTable || !StdMap_Destroy_API || !Game_free || !StartMovieSequence_API ||
        !PauseAllNonScriptedEntities_API || !CBaseObject_Destroy_API) {
        Log("!!! ERROR: PlayCutscene failed - one or more required API functions are not initialized!");
        return;
    }

    Log("--- Playing Cutscene: " + cutsceneName + " ---");

    void* pMapBuffer = Game_malloc(0x24);
    if (!pMapBuffer) {
        Log("!!! ERROR: Failed to allocate map buffer!");
        return;
    }
    StdMap_Construct_API(pMapBuffer);

    for (auto kvp : actors) {
        std::string actorName = kvp.first.as<std::string>();
        CScriptThing* actorThing = kvp.second.as<CScriptThing*>();

        if (!actorThing) {
            Log("!!! ERROR: PlayCutscene received a nil actor for name: " + actorName);
            continue;
        }

        FableString fsActorName(actorName.c_str());
        CScriptGameResourceObjectScriptedThingBase* pMapEntry = StdMap_OperatorBracket_API(pMapBuffer, fsActorName);
        CBaseObject_Assign_API(pMapEntry, actorThing);

        Log("    [PlayCutscene] Actor '" + actorName + "' assigned to map.");
    }

    char movieObjectBuffer[16];
    memset(movieObjectBuffer, 0, 16);
    auto* pMovieObject = reinterpret_cast<CScriptGameResourceObjectScriptedThingBase*>(movieObjectBuffer);
    CBaseObject_Construct_API(pMovieObject);
    pMovieObject->pVTable = g_pMovieObjectVTable;

    FableString classString("Class");
    Log("    Starting movie sequence...");
    StartMovieSequence_API(m_pGameInterface, classString, reinterpret_cast<CScriptGameResourceObjectMovieBase*>(pMovieObject)); // Start the sequence

    Log("    [PlayCutscene] Pausing all non-scripted entities...");
    PauseAllNonScriptedEntities_API(m_pGameInterface, true);

    Log("    [PlayCutscene] >>>>> ENTERING BLOCKING RunCutsceneMacro_Func for '" + cutsceneName + "' <<<<<");
    FableString cutsceneNameStr(cutsceneName.c_str());
    RunCutsceneMacro_Func(cutsceneNameStr, pMapBuffer, nullptr, nullptr, false, true);
    Log("    [PlayCutscene] >>>>> EXITED BLOCKING RunCutsceneMacro_Func <<<<<");

    Log("    [PlayCutscene] Unpausing all non-scripted entities...");
    PauseAllNonScriptedEntities_API(m_pGameInterface, false);

    typedef void(__thiscall* tMovieObject_Destructor)(void* This);
    tMovieObject_Destructor pfnMovieDtor = (tMovieObject_Destructor)pMovieObject->pVTable[0];
    Log("    Destructing movie object...");
    pfnMovieDtor(pMovieObject);

    Log("    Destructing map object...");
    StdMap_Destroy_API(pMapBuffer);
    Game_free(pMapBuffer);

    Log("--- Cutscene Finished ---");
}

void LuaQuestState::FixMovieSequenceCamera(bool isFixed) {
    if (m_pGameInterface && FixMovieSequenceCamera_API) {
        FixMovieSequenceCamera_API(m_pGameInterface, isFixed);
    }
}

void LuaQuestState::SetCreatureGeneratorsEnabled(const std::string& regionName, bool enabled) {
    if (m_pGameInterface && SetCreatureGeneratorsEnabled_API) {
        FableString fsRegion(regionName.c_str());
        SetCreatureGeneratorsEnabled_API(m_pGameInterface, fsRegion, enabled);
        Log("Set creature generators in '" + regionName + "' to " + (enabled ? "enabled" : "disabled") + ".");
    }
}

bool LuaQuestState::IsObjectInHeroPossession(const std::string& objectDefName) {
    if (m_pGameInterface && IsObjectInThingsPossession_API && GetHero_API) {
        FableString fsObject(objectDefName.c_str());
        CScriptThing* pHero = GetHero_API(m_pGameInterface);
        if (pHero) {
            return IsObjectInThingsPossession_API(m_pGameInterface, fsObject, pHero);
        }
    }
    return false;
}

std::string SafeGetDefName(CScriptThing* pThing) {
    if (!pThing || !pThing->pVTable || !CCharString_ToConstChar_API || !CCharString_Destroy) {
        return "INVALID_THING_PTR";
    }
    CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
    if (!pVTable->GetDefName) {
        return "NO_GETDEFNAME_FUNC";
    }
    CCharString defNameResult = { 0 };
    pVTable->GetDefName(pThing, &defNameResult);
    if (defNameResult.pStringData) {
        const char* nameCStr = CCharString_ToConstChar_API(&defNameResult);
        if (nameCStr) {
            std::string name(nameCStr);
            CCharString_Destroy(&defNameResult);
            return name;
        }
        CCharString_Destroy(&defNameResult); // Destroy even if ToConstChar fails
    }
    return "GETDEFNAME_FAILED";
}

std::shared_ptr<CScriptThing> LuaQuestState::GetThingWithScriptName(const std::string& scriptName) {
    LogToFile("===== GetThingWithScriptName START: '" + scriptName + "' =====");

    if (!m_pGameInterface || !GetThingWithScriptName_ByName_API || !Game_malloc || !Game_free) {
        Log("!!! ERROR: Prerequisites not available!");
        return nullptr;
    }
    if (!g_pCScriptThingVTable) {
        Log("!!! ERROR: g_pCScriptThingVTable is null!");
        return nullptr;
    }

    FableString fsScriptName(scriptName.c_str());

    CScriptThing* pHeapResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pHeapResult) {
        Log("!!! ERROR: Failed to allocate heap memory!");
        return nullptr;
    }
    memset(pHeapResult, 0, sizeof(CScriptThing));

    LogToFile("    Calling GetThingWithScriptName_ByName_API with heap buffer...");
    CScriptThing* pApiReturn = GetThingWithScriptName_ByName_API(m_pGameInterface, pHeapResult, fsScriptName);
    LogToFile("    API call returned.");

    LogCScriptThingDetails("    Heap Buffer After API", pHeapResult);

    bool isNull = true;
    if (pHeapResult->pVTable == g_pCScriptThingVTable) {
        CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pHeapResult->pVTable);
        if (pVTable->IsNull) {
            isNull = pVTable->IsNull(pHeapResult);
        }
    }

    if (!isNull && pHeapResult->pImp.Info) {
        LogToFile("    Object is valid. Incrementing RefCount...");
        pHeapResult->pImp.Info->RefCount++;
        LogToFile("    New RefCount: " + std::to_string(pHeapResult->pImp.Info->RefCount));
        LogToFile("===== GetThingWithScriptName END (Success) =====");

        // Return shared_ptr with custom deleter
        return std::shared_ptr<CScriptThing>(pHeapResult, [](CScriptThing* p) {
            LogToFile("===== shared_ptr Deleter Called =====");
            std::stringstream ss;
            ss << "    Cleaning up CScriptThing* = 0x" << std::hex << reinterpret_cast<uintptr_t>(p);
            LogToFile(ss.str());

            if (p && p->pImp.Info && p->pImp.Info->RefCount > 0) {
                LogToFile("    Current RefCount: " + std::to_string(p->pImp.Info->RefCount));
                p->pImp.Info->RefCount--;
                LogToFile("    Decremented to: " + std::to_string(p->pImp.Info->RefCount));
            }

            if (p && Game_free) {
                Game_free(p);
                LogToFile("    Freed heap allocation.");
            }
            LogToFile("===== shared_ptr Deleter Complete =====");
            });
    }
    else {
        LogToFile("    Object not found or is null.");
        Game_free(pHeapResult);
        LogToFile("===== GetThingWithScriptName END (Not Found) =====");
        return nullptr;
    }
}

sol::table LuaQuestState::GetThingDebugInfo(CScriptThing* pThing, sol::this_state s) {
    sol::state_view lua(s);
    sol::table info = lua.create_table();
    LogToFile("===== GetThingDebugInfo START =====");
    LogCScriptThingDetails("    Input Thing", pThing); // Reuse the detailed logger

    if (!pThing) {
        info["valid"] = false;
        info["error"] = "Input CScriptThing* is NULL";
        LogToFile("    Input Thing is NULL.");
        LogToFile("===== GetThingDebugInfo END =====");
        return info;
    }

    info["address"] = reinterpret_cast<uintptr_t>(pThing);
    info["vtable_address"] = reinterpret_cast<uintptr_t>(pThing->pVTable);
    info["imp_data_address"] = reinterpret_cast<uintptr_t>(pThing->pImp.Data);
    info["imp_info_address"] = reinterpret_cast<uintptr_t>(pThing->pImp.Info);
    info["vtable_matches_known"] = (pThing->pVTable == g_pCScriptThingVTable);

    if (pThing->pImp.Info) {
        info["ref_count"] = pThing->pImp.Info->RefCount;
        info["deleter_func_address"] = reinterpret_cast<uintptr_t>(pThing->pImp.Info->DeleteFunc);
        info["info_data_address"] = reinterpret_cast<uintptr_t>(pThing->pImp.Info->Data);
        info["info_data_matches_imp_data"] = (pThing->pImp.Info->Data == pThing->pImp.Data);
    }
    else {
        info["ref_count"] = "N/A (Info NULL)";
    }

    // Attempt IsNull check
    bool isNull = true;
    std::string isNullError = "OK";
    if (pThing->pVTable == g_pCScriptThingVTable) {
        CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
        if (pVTable->IsNull) {
            try {
                isNull = pVTable->IsNull(pThing);
            }
            catch (...) {
                isNull = true; // Assume null on exception
                isNullError = "Exception during IsNull call";
                LogToFile("!!! EXCEPTION during IsNull call in GetThingDebugInfo !!!");
            }
        }
        else {
            isNullError = "IsNull function pointer in VTable is NULL";
            isNull = true;
        }
    }
    else {
        isNullError = "VTable mismatch or NULL";
        isNull = true;
    }
    info["is_null_check"] = isNull;
    info["is_null_error"] = isNullError;


    // Attempt SafeGetDefName
    std::string defName = SafeGetDefName(pThing);
    info["def_name"] = defName;

    info["valid"] = !isNull && (pThing->pVTable == g_pCScriptThingVTable) && pThing->pImp.Info; // Basic validity check

    LogToFile("===== GetThingDebugInfo END =====");
    return info;
}

void LuaQuestState::ReleaseThing(CScriptThing* pThing) {
    LogToFile("===== ReleaseThing (Direct Pointer - No Free) START =====");
    LogCScriptThingDetails("    Input Handle", pThing);

    if (!pThing) {
        LogToFile("!!! WARNING: ReleaseThing called with NULL pointer!");
        LogToFile("===== ReleaseThing (Direct Pointer - No Free) END =====");
        return;
    }

    // Crucially, only decrement the reference count
    if (pThing->pImp.Info) {
        LogToFile("    Current RefCount: " + std::to_string(pThing->pImp.Info->RefCount));
        if (pThing->pImp.Info->RefCount > 0) {
            pThing->pImp.Info->RefCount--; // DECREMENT REF COUNT
            LogToFile("    Decremented RefCount. New RefCount: " + std::to_string(pThing->pImp.Info->RefCount));
        }
        else {
            LogToFile("!!! WARNING: ReleaseThing - RefCount was already 0 or negative!");
        }
    }
    else {
        LogToFile("!!! WARNING: ReleaseThing - pImp.Info is NULL! Cannot decrement RefCount.");
    }

    // DO NOT FREE pThing HERE - it points to game memory or a game-managed object
    LogToFile("    (Skipping Game_free as pointer is assumed to be game-managed)");
    LogToFile("===== ReleaseThing (Direct Pointer - No Free) END =====");
}

sol::object LuaQuestState::CreateCreature(const std::string& defName, sol::table position, const std::string& scriptName, sol::this_state s) {
    sol::state_view lua(s);
    if (m_pGameInterface && CreateCreature_API) {
        FableString fsDef(defName.c_str());
        FableString fsScript(scriptName.c_str());
        C3DVector pos = { position["x"].get<float>(), position["y"].get<float>(), position["z"].get<float>() };
        CScriptThing* pResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
        if (pResult) {
            memset(pResult, 0, sizeof(CScriptThing));
            CreateCreature_API(m_pGameInterface, pResult, fsDef, &pos, fsScript, false);
            return sol::make_object(lua, pResult);
        }
    }
    return sol::make_object(lua, sol::nil);
}

void LuaQuestState::EntitySetTargetable(CScriptThing* pThing, bool isTargetable) {
    if (m_pGameInterface && EntitySetTargetable_API && pThing) {
        EntitySetTargetable_API(m_pGameInterface, pThing, isTargetable);
    }
}

void LuaQuestState::EntityTeleportToThing(CScriptThing* pThingToMove, CScriptThing* pTargetThing) {
    if (m_pGameInterface && EntityTeleportToThing_API && pThingToMove && pTargetThing) {
        EntityTeleportToThing_API(m_pGameInterface, pThingToMove, pTargetThing, false);
    }
}

float LuaQuestState::GetHealth(CScriptThing* pThing) {
    if (m_pGameInterface && GetHealth_API && pThing) {
        return GetHealth_API(m_pGameInterface, pThing);
    }
    return 0.0f;
}

void LuaQuestState::EntitySetAsDrawable(CScriptThing* pThing, bool isDrawable) {
    if (m_pGameInterface && EntitySetAsDrawable_API && pThing) {
        EntitySetAsDrawable_API(m_pGameInterface, pThing, isDrawable);
    }
}

void LuaQuestState::GiveHeroObject(const std::string& objectDefName, int amount) {
    if (m_pGameInterface && GiveHeroObject_API) {
        FableString fsObject(objectDefName.c_str());
        GiveHeroObject_API(m_pGameInterface, fsObject, amount, false);
    }
}

bool LuaQuestState::IsDistanceBetweenThingsUnder(const std::shared_ptr<CScriptThing>& spThing1, const std::shared_ptr<CScriptThing>& spThing2, float distance) {
    // Check if the API function pointer is valid
    if (!IsDistanceBetweenThingsUnder_API) {
        return false;
    }

    // Get raw pointers from shared_ptrs
    CScriptThing* pThing1 = spThing1.get();
    CScriptThing* pThing2 = spThing2.get();

    // Check if the raw pointers are valid
    if (!pThing1 || !pThing2) {
        // Raw pointer is null even though shared_ptr might exist (shouldn't happen with valid shared_ptrs, but good check)
        return false;
    }

    // Call the game's API function directly using the raw pointers
    try {
        return IsDistanceBetweenThingsUnder_API(pThing1, pThing2, distance);
    }
    catch (...) {
        return false; // Return false if the API call throws an exception
    }
}

void LuaQuestState::RemoveThing(CScriptThing* pThing) {
    if (m_pGameInterface && RemoveThing_API && pThing) {
        RemoveThing_API(m_pGameInterface, pThing, false, true);
    }
}

void LuaQuestState::EntitySetAsKillable(CScriptThing* pThing, bool isKillable) {
    if (m_pGameInterface && EntitySetAsKillable_API && pThing) EntitySetAsKillable_API(m_pGameInterface, pThing, isKillable, true);
}

void LuaQuestState::EntitySetOpinionReactionMask(CScriptThing* pThing, const std::string& maskName) {
    if (m_pGameInterface && EntitySetOpinionReactionMask_API && pThing) {
        FableString fsMask(maskName.c_str());
        EntitySetOpinionReactionMask_API(m_pGameInterface, pThing, fsMask);
    }
}

void LuaQuestState::SetThingHasInformation(CScriptThing* pThing, bool hasInfo) {
    if (m_pGameInterface && SetThingHasInformation_API && pThing) SetThingHasInformation_API(m_pGameInterface, pThing, hasInfo, false, false);
}

void LuaQuestState::EntitySetFacingAngleTowardsThing(CScriptThing* pThing, CScriptThing* pTarget) {
    if (m_pGameInterface && EntitySetFacingAngleTowardsThing_API && pThing && pTarget) EntitySetFacingAngleTowardsThing_API(m_pGameInterface, pThing, pTarget, false);
}

int LuaQuestState::GiveHeroYesNoQuestion(const std::string& question, const std::string& button1, const std::string& button2, const std::string& button3) {
    Log("--- GiveHeroYesNoQuestion_Blocking START ---");
    Log("    Question: " + question);
    Log("    Button 1: " + button1);
    Log("    Button 2: " + button2);
    Log("    Button 3: " + button3);

    // 1. Check prerequisites - ***Ensure IsActiveThreadTerminating_API is checked***
    if (!m_pGameInterface || !GiveHeroYesNoQuestion_API || !MsgIsQuestionAnsweredYesOrNo_API || !NewScriptFrame_API || !IsActiveThreadTerminating_API) { // <--- Added check for IsActiveThreadTerminating_API
        Log("!!! ERROR: GiveHeroYesNoQuestion_Blocking - Prerequisites not met (API functions missing, including IsActiveThreadTerminating_API)!");
        Log("--- GiveHeroYesNoQuestion_Blocking END (Failure: API Missing) ---");
        return -1; // Return error code
    }

    // 2. Prepare FableStrings
    FableString fsQ(question.c_str());
    FableString fsB1(button1.c_str());
    FableString fsB2(button2.c_str());
    FableString fsB3(button3.c_str());

    // 3. Call the API to display the question
    Log("    Calling GiveHeroYesNoQuestion_API...");
    GiveHeroYesNoQuestion_API(m_pGameInterface, fsQ, fsB1, fsB2, fsB3, true);
    Log("    Question UI should now be displayed.");

    // 4. Enter the BLOCKING wait loop
    Log("    Entering blocking wait loop for player answer...");
    int result = -1;
    int waitFrames = 0;
    while (result < 0) {
        NewScriptFrame(); // Yield (calls NewScriptFrame_API internally)
        waitFrames++;

        // --- USE IsActiveThreadTerminating_API ---
        // Use the same termination check as Speak_Blocking and SpeakAndWait
        if (IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(m_pGameInterface)) { // <--- Corrected Check
            Log("!!! WARNING: GiveHeroYesNoQuestion_Blocking - Script thread terminated via IsActiveThreadTerminating_API during wait loop (waited " + std::to_string(waitFrames) + " frames).");
            // --- END CORRECTION ---
            result = -1;
            break;
        }

        result = MsgIsQuestionAnsweredYesOrNo_API(m_pGameInterface);
        // Loop continues while result is -1
    }

    // 5. Return the result
    if (result != -1) {
        Log("    Player answered: " + std::to_string(result) + " (0=Btn1, 1=Btn2, 2=Btn3) after " + std::to_string(waitFrames) + " frames.");
    }

    Log("--- GiveHeroYesNoQuestion_Blocking END ---");
    return result; // Returns 0, 1, 2, or -1 (Error/Terminated)
}

void LuaQuestState::TakeObjectFromHero(const std::string& objectDefName) {
    if (m_pGameInterface && TakeObjectFromHero_API) {
        FableString fsObj(objectDefName.c_str());
        TakeObjectFromHero_API(m_pGameInterface, fsObj);
    }
}

void LuaQuestState::GiveHeroGold(int amount) {
    if (m_pGameInterface && GiveHeroGold_API) GiveHeroGold_API(m_pGameInterface, amount);
}

void LuaQuestState::GiveHeroMorality(float amount) {
    if (m_pGameInterface && GiveHeroMorality_API) GiveHeroMorality_API(m_pGameInterface, amount);
}

void LuaQuestState::GiveHeroExperience(int amount) {
    if (m_pGameInterface && GiveHeroExperience_API) GiveHeroExperience_API(m_pGameInterface, amount);
}

void LuaQuestState::ClearThingHasInformation(CScriptThing* pThing) {
    if (m_pGameInterface && ClearThingHasInformation_API && pThing) ClearThingHasInformation_API(m_pGameInterface, pThing);
}

void LuaQuestState::FadeScreenOut(float fadeTime, float holdTime) {
    if (m_pGameInterface && FadeScreenOut_API) {
        CRGBColour black = { 0, 0, 0, 255 };
        FadeScreenOut_API(m_pGameInterface, fadeTime, holdTime, black);
    }
}

void LuaQuestState::FadeScreenIn() {
    if (m_pGameInterface && FadeScreenIn_API) FadeScreenIn_API(m_pGameInterface);
}

sol::object LuaQuestState::CreateCreatureNearby(const std::string& defName, sol::table position, float radius, const std::string& scriptName, sol::this_state s) {
    sol::state_view lua(s);
    if (m_pGameInterface && CreateCreatureNearby_API) {
        FableString fsDef(defName.c_str());
        FableString fsScript(scriptName.c_str());
        C3DVector pos = { position["x"].get<float>(), position["y"].get<float>(), position["z"].get<float>() };
        CScriptThing* pResult = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
        if (pResult) {
            memset(pResult, 0, sizeof(CScriptThing));
            CreateCreatureNearby_API(m_pGameInterface, pResult, fsDef, &pos, radius, fsScript, false);
            return sol::make_object(lua, pResult);
        }
    }
    return sol::make_object(lua, sol::nil);
}

void LuaQuestState::EntitySetAllStategroupsEnabled(CScriptThing* pThing, bool enabled) {
    if (m_pGameInterface && EntitySetAllStategroupsEnabled_API && pThing) {
        EntitySetAllStategroupsEnabled_API(m_pGameInterface, pThing, enabled);
    }
}

void LuaQuestState::PauseAllNonScriptedEntities(bool isPaused) {
    if (m_pGameInterface && PauseAllNonScriptedEntities_API) {
        PauseAllNonScriptedEntities_API(m_pGameInterface, isPaused);
    }
}

void LuaQuestState::AddEntityBinding(const std::string& entityScriptName, const std::string& scriptFileName)
{
    Log("Binding entity '" + entityScriptName + "' to script '" + scriptFileName + "'...");
    m_pendingBindings.push_back({ entityScriptName, scriptFileName });
}

void LuaQuestState::FinalizeEntityBindings()
{
    if (!m_pParentHost || !AddEntityScriptBinding_API || !PostAddScriptedEntities_CScriptBase_API || !PostAddScriptedEntities_API)
    {
        Log("!!! ERROR: FinalizeEntityBindings failed - required API functions are not initialized!");
        return;
    }

    Log("Finalizing all entity bindings...");

    for (const auto& bindingInfo : m_pendingBindings)
    {
        tEntityScriptAllocFunc pAllocFunc = GetEntityAllocatorForScript(bindingInfo.scriptFile);
        if (pAllocFunc)
        {
            void* pBindingBuffer = Game_malloc(sizeof(CEntityScriptBindingBase));
            if (pBindingBuffer)
            {
                memset(pBindingBuffer, 0, sizeof(CEntityScriptBindingBase));
                CEntityScriptBindingBase* pBinding = static_cast<CEntityScriptBindingBase*>(pBindingBuffer);

                pBinding->pVTable = g_pEntityScriptBindingVTable;
                CCharString_Construct_Literal(&pBinding->EntityScriptName, bindingInfo.entityName.c_str(), -1);
                pBinding->pParentScript = &m_pParentHost->base;
                pBinding->pAllocFunc = pAllocFunc;
                pBinding->bSomething = true;

                AddEntityScriptBinding_API(&m_pParentHost->base, pBinding);
                Log("    Binding successful.");
            }
        }
        else
        {
            Log("!!! ERROR: Could not find allocator for entity script '" + bindingInfo.scriptFile + "'");
        }
    }

    PostAddScriptedEntities_CScriptBase_API(&m_pParentHost->base);
    PostAddScriptedEntities_API(m_pGameInterface);
    Log("    Finalization complete.");

    m_pendingBindings.clear();
}

bool LuaQuestState::PersistTransferBool(void* pContext, const std::string& name, bool value)
{
    LogToFile("    [PERSIST] Transferring bool '" + name + "'...");
    CPersistContext* pRealContext = static_cast<CPersistContext*>(pContext);
    bool tempValue = value;
    const bool defaultValue = value;

    if (CPersistContext_Transfer_bool_API) {
        CPersistContext_Transfer_bool_API(pRealContext, name.c_str(), &tempValue, &defaultValue);
        LogToFile("    [PERSIST] ...Value is now: " + std::string(tempValue ? "true" : "false"));
    }
    else {
        LogToFile("    [PERSIST] ...ERROR: CPersistContext_Transfer_bool_API is null!");
    }
    return tempValue;
}

int LuaQuestState::PersistTransferInt(void* pContext, const std::string& name, int value)
{
    LogToFile("    [PERSIST] Transferring int '" + name + "'...");
    CPersistContext* pRealContext = static_cast<CPersistContext*>(pContext);
    int tempValue = value;
    const int defaultValue = value;

    if (CPersistContext_Transfer_int_API) {
        CPersistContext_Transfer_int_API(pRealContext, name.c_str(), &tempValue, &defaultValue);
        LogToFile("    [PERSIST] ...Value is now: " + std::to_string(tempValue));
    }
    else {
        LogToFile("    [PERSIST] ...ERROR: CPersistContext_Transfer_int_API is null!");
    }
    return tempValue;
}

std::string LuaQuestState::PersistTransferString(void* pContext, const std::string& name, const std::string& value)
{
    LogToFile("    [PERSIST] Transferring string '" + name + "'...");
    CPersistContext* pRealContext = static_cast<CPersistContext*>(pContext);

    FableString fsValue(value.c_str());
    FableString fsDefault(value.c_str()); 

    if (CPersistContext_Transfer_string_API) {
        CPersistContext_Transfer_string_API(pRealContext, name.c_str(), fsValue.get(), fsDefault);
        const char* resultText = CCharString_ToConstChar_API(fsValue.get());
        if (resultText) {
            std::string finalStr(resultText);
            LogToFile("    [PERSIST] ...Value is now: " + finalStr);
            return finalStr;
        }
    }
    else {
        LogToFile("    [PERSIST] ...ERROR: CPersistContext_Transfer_string_API is null!");
    }
    return value;
}

float LuaQuestState::PersistTransferFloat(void* pContext, const std::string& name, float value)
{
    LogToFile("    [PERSIST] Transferring float '" + name + "'...");
    CPersistContext* pRealContext = static_cast<CPersistContext*>(pContext);
    float tempValue = value;
    const float defaultValue = value;

    if (CPersistContext_Transfer_float_API) {
        CPersistContext_Transfer_float_API(pRealContext, name.c_str(), &tempValue, &defaultValue);
        LogToFile("    [PERSIST] ...Value is now: " + std::to_string(tempValue));
    }
    else {
        LogToFile("    [PERSIST] ...ERROR: CPersistContext_Transfer_float_API is null!");
    }
    return tempValue;
}

unsigned int LuaQuestState::PersistTransferUInt(void* pContext, const std::string& name, unsigned int value)
{
    LogToFile("    [PERSIST] Transferring uint '" + name + "'...");
    CPersistContext* pRealContext = static_cast<CPersistContext*>(pContext);
    unsigned int tempValue = value;
    const unsigned int defaultValue = value;

    if (CPersistContext_Transfer_uint_API) {
        CPersistContext_Transfer_uint_API(pRealContext, name.c_str(), &tempValue, &defaultValue);
        LogToFile("    [PERSIST] ...Value is now: " + std::to_string(tempValue));
    }
    else {
        LogToFile("    [PERSIST] ...ERROR: CPersistContext_Transfer_uint_API is null!");
    }
    return tempValue;
}

void LuaQuestState::SetStateBool(const std::string& key, bool value) {
    std::lock_guard<std::mutex> lock(m_stateMutex);
    m_state[key] = value;
}

void LuaQuestState::SetStateInt(const std::string& key, int value) {
    LogToFile("    [STATE_SET] ENTRY: Setting key '" + key + "' to int value: " + std::to_string(value));

    try {
        LogToFile("    [STATE_SET] About to acquire mutex lock...");
        std::lock_guard<std::mutex> lock(m_stateMutex);
        LogToFile("    [STATE_SET] Mutex locked. About to assign value...");

        m_state[key] = value;

        LogToFile("    [STATE_SET] Value assigned. About to release mutex...");
    }
    catch (const std::exception& e) {
        LogToFile("    [STATE_SET] EXCEPTION: " + std::string(e.what()));
    }

    LogToFile("    [STATE_SET] EXIT: Successfully set '" + key + "'");
}

void LuaQuestState::SetStateString(const std::string& key, const std::string& value) {
    std::lock_guard<std::mutex> lock(m_stateMutex);
    m_state[key] = value;
}

int LuaQuestState::GetStateInt(const std::string& key) {
    std::lock_guard<std::mutex> lock(m_stateMutex);
    auto it = m_state.find(key);
    if (it == m_state.end()) {
        return 0;
    }
    if (std::holds_alternative<int>(it->second)) {
        return std::get<int>(it->second);
    }
    return 0;
}

bool LuaQuestState::GetStateBool(const std::string& key) {
    std::lock_guard<std::mutex> lock(m_stateMutex);
    auto it = m_state.find(key);
    if (it == m_state.end()) {
        return false;
    }
    if (std::holds_alternative<bool>(it->second)) {
        return std::get<bool>(it->second);
    }
    return false;
}

std::string LuaQuestState::GetStateString(const std::string& key) {
    std::lock_guard<std::mutex> lock(m_stateMutex);
    auto it = m_state.find(key);
    if (it == m_state.end()) {
        return "";
    }
    if (std::holds_alternative<std::string>(it->second)) {
        return std::get<std::string>(it->second);
    }
    return "";
}

void LuaQuestState::SetGlobalBool(const std::string& key, bool value) {
    LuaManager::GetInstance().SetGlobalStateBool(key, value);
}

void LuaQuestState::SetGlobalInt(const std::string& key, int value) {
    LuaManager::GetInstance().SetGlobalStateInt(key, value);
}

void LuaQuestState::SetGlobalString(const std::string& key, const std::string& value) {
    LuaManager::GetInstance().SetGlobalStateString(key, value);
}

int LuaQuestState::GetGlobalInt(const std::string& key) {
    return LuaManager::GetInstance().GetGlobalStateInt(key);
}

bool LuaQuestState::GetGlobalBool(const std::string& key) {
    return LuaManager::GetInstance().GetGlobalStateBool(key);
}

std::string LuaQuestState::GetGlobalString(const std::string& key) {
    return LuaManager::GetInstance().GetGlobalStateString(key);
}

bool LuaQuestState::NewScriptFrame() {
    std::string scriptName = "UNKNOWN_SCRIPT";
    if (m_pParentHost) {
        scriptName = m_pParentHost->GetScriptName();
    }

    if (m_pGameInterface && NewScriptFrame_API) { 
        NewScriptFrame_API(m_pGameInterface);
    }

    if (IsActiveThreadTerminating_Quest_API) {
        // Check if the current quest thread is terminating
        return !IsActiveThreadTerminating_Quest_API(&m_pParentHost->base);
    }

    return true;
}

sol::object LuaQuestState::GetMasterGameState(const std::string& flagName, sol::this_state s) {
    sol::state_view lua(s);

    if (!m_pParentHost) { /* ... */ return sol::make_object(lua, sol::nil); }

    CQ_SunnyvaleMasterData* pMaster = m_pParentHost->GetMasterData();

    if (!pMaster) { /* ... */ return sol::make_object(lua, sol::nil); }

    // --- Boolean Flags ---
    if (flagName == "HenchmanSacrificedBodge") return sol::make_object(lua, pMaster->HenchmanSacrificedBodge);
    if (flagName == "HauntedBarrowFieldsCompleted") return sol::make_object(lua, pMaster->HauntedBarrowFieldsCompleted);
    if (flagName == "RandomEntitySheriffAlive") return sol::make_object(lua, pMaster->RandomEntitySheriffAlive);
    if (flagName == "RandomEntityLieutenantAlive") return sol::make_object(lua, pMaster->RandomEntityLieutenantAlive);
    if (flagName == "BanditCampTwinbladeKilled") return sol::make_object(lua, pMaster->BanditCampTwinbladeKilled);
    if (flagName == "FriendOfForeman") return sol::make_object(lua, pMaster->FriendOfForeman);
    if (flagName == "BridgeOpened") return sol::make_object(lua, pMaster->BridgeOpened);
    if (flagName == "GrannyMemoryReturned") return sol::make_object(lua, pMaster->GrannyMemoryReturned);
    if (flagName == "IsLunaHuman") return sol::make_object(lua, pMaster->IsLunaHuman);
    if (flagName == "CondemnedManDead") return sol::make_object(lua, pMaster->CondemnedManDead);
    if (flagName == "CondemnedManForgiven") return sol::make_object(lua, pMaster->CondemnedManForgiven);
    if (flagName == "CondemnedManMeetsBodyGuard") return sol::make_object(lua, pMaster->CondemnedManMeetsBodyGuard);
    if (flagName == "CondemnedManMeetsBodyGuardCutSceneStart") return sol::make_object(lua, pMaster->CondemnedManMeetsBodyGuardCutSceneStart);
    if (flagName == "CondemnedManMeetsBodyGuardCutSceneFinished") return sol::make_object(lua, pMaster->CondemnedManMeetsBodyGuardCutSceneFinished);
    if (flagName == "SeenAbbeyMotherAtGuild") return sol::make_object(lua, pMaster->SeenAbbeyMotherAtGuild);
    if (flagName == "DefeatedThunder") return sol::make_object(lua, pMaster->DefeatedThunder);
    if (flagName == "LostToThunder") return sol::make_object(lua, pMaster->LostToThunder);
    if (flagName == "KilledThunder") return sol::make_object(lua, pMaster->KilledThunder);
    if (flagName == "CollectedSoulFromArena") return sol::make_object(lua, pMaster->CollectedSoulFromArena);
    if (flagName == "KilledBriar") return sol::make_object(lua, pMaster->KilledBriar);
    if (flagName == "CollectedSoulFromMother") return sol::make_object(lua, pMaster->CollectedSoulFromMother);
    if (flagName == "KilledGM") return sol::make_object(lua, pMaster->KilledGM);
    if (flagName == "CollectedSoulFromNostro") return sol::make_object(lua, pMaster->CollectedSoulFromNostro);
    if (flagName == "WhisperKilledByHero") return sol::make_object(lua, pMaster->WhisperKilledByHero);
    if (flagName == "ArenaFinished") return sol::make_object(lua, pMaster->ArenaFinished);
    if (flagName == "GatesRequireClosing") return sol::make_object(lua, pMaster->GatesRequireClosing);
    if (flagName == "GatesRequireOpening") return sol::make_object(lua, pMaster->GatesRequireOpening);
    if (flagName == "TrophyDealerHeroSpokenToDemonDoors") return sol::make_object(lua, pMaster->TrophyDealerHeroSpokenToDemonDoors);
    if (flagName == "MotherDodgingKraken") return sol::make_object(lua, pMaster->MotherDodgingKraken);
    if (flagName == "JackBossBattleHeroGoodAtEnd") return sol::make_object(lua, pMaster->JackBossBattleHeroGoodAtEnd);
    if (flagName == "WifeLeavingYou") return sol::make_object(lua, pMaster->WifeLeavingYou);
    if (flagName == "WifeLeftYou") return sol::make_object(lua, pMaster->WifeLeftYou);
    if (flagName == "StartNextScene") return sol::make_object(lua, pMaster->StartNextScene);
    if (flagName == "ScorpionsDestroyed") return sol::make_object(lua, pMaster->ScorpionsDestroyed);
    if (flagName == "ScorpionsDestroyedCutscenePlayed") return sol::make_object(lua, pMaster->ScorpionsDestroyedCutscenePlayed);
    if (flagName == "SkillTrainingStarted") return sol::make_object(lua, pMaster->SkillTrainingStarted);
    if (flagName == "WillTrainingStarted") return sol::make_object(lua, pMaster->WillTrainingStarted);
    if (flagName == "MovingDummiesNeeded") return sol::make_object(lua, pMaster->MovingDummiesNeeded);
    if (flagName == "MeleeApprenticeNeededForCutscene") return sol::make_object(lua, pMaster->MeleeApprenticeNeededForCutscene);
    if (flagName == "GuildWarningOccuring") return sol::make_object(lua, pMaster->GuildWarningOccuring);
    if (flagName == "SkillTestOccuring") return sol::make_object(lua, pMaster->SkillTestOccuring);
    if (flagName == "WillTestOccuring") return sol::make_object(lua, pMaster->WillTestOccuring);
    if (flagName == "SkillRepeating") return sol::make_object(lua, pMaster->SkillRepeating);
    if (flagName == "SkillRepeatKnown") return sol::make_object(lua, pMaster->SkillRepeatKnown);
    if (flagName == "SkillDummyReset") return sol::make_object(lua, pMaster->SkillDummyReset);
    if (flagName == "HeroTakingGuildTest") return sol::make_object(lua, pMaster->HeroTakingGuildTest);
    if (flagName == "SwordInTheStoneComplete") return sol::make_object(lua, pMaster->SwordInTheStoneComplete);
    if (flagName == "AmbushTradersAllGuardsDead") return sol::make_object(lua, pMaster->AmbushTradersAllGuardsDead);
    if (flagName == "AmbushTradersAllTradersDead") return sol::make_object(lua, pMaster->AmbushTradersAllTradersDead);
    if (flagName == "AmbushTradersSpyDead") return sol::make_object(lua, pMaster->AmbushTradersSpyDead);
    if (flagName == "StruckDealWithLadyGrey") return sol::make_object(lua, pMaster->StruckDealWithLadyGrey);
    if (flagName == "HeroExposedLadyGrey") return sol::make_object(lua, pMaster->HeroExposedLadyGrey);
    if (flagName == "HeroMarriedLadyGrey") return sol::make_object(lua, pMaster->HeroMarriedLadyGrey);
    if (flagName == "BountyHuntWithinTimeLimit") return sol::make_object(lua, pMaster->BountyHuntWithinTimeLimit);
    if (flagName == "BountyHuntDecapitation") return sol::make_object(lua, pMaster->BountyHuntDecapitation);
    if (flagName == "BountyHuntTimeLimitExceeded") return sol::make_object(lua, pMaster->BountyHuntTimeLimitExceeded);
    if (flagName == "BreakSiegeFinished") return sol::make_object(lua, pMaster->BreakSiegeFinished);
    if (flagName == "WhiteBalverineFinished") return sol::make_object(lua, pMaster->WhiteBalverineFinished);
    if (flagName == "MadBomberFinished") return sol::make_object(lua, pMaster->MadBomberFinished);
    if (flagName == "BodyGuardsMustStandAndWait") return sol::make_object(lua, pMaster->BodyGuardsMustStandAndWait);
    if (flagName == "BodyGuardsInLimbo") return sol::make_object(lua, pMaster->BodyGuardsInLimbo);
    if (flagName == "WifeHeroFlirting") return sol::make_object(lua, pMaster->WifeHeroFlirting);
    if (flagName == "PrisonRaceWonByHero") return sol::make_object(lua, pMaster->PrisonRaceWonByHero);
    if (flagName == "WasPrisonRaceEverWonByHero") return sol::make_object(lua, pMaster->WasPrisonRaceEverWonByHero);
    if (flagName == "PrisonKeyStolenByHero") return sol::make_object(lua, pMaster->PrisonKeyStolenByHero);
    if (flagName == "BooksPreviouslyOpened1") return sol::make_object(lua, pMaster->BooksPreviouslyOpened[0]);
    if (flagName == "BooksPreviouslyOpened2") return sol::make_object(lua, pMaster->BooksPreviouslyOpened[1]);
    if (flagName == "BooksPreviouslyOpened3") return sol::make_object(lua, pMaster->BooksPreviouslyOpened[2]);
    if (flagName == "PrisonTorturedBefore") return sol::make_object(lua, pMaster->PrisonTorturedBefore);
    if (flagName == "PrisonGameDoneBefore") return sol::make_object(lua, pMaster->PrisonGameDoneBefore);
    if (flagName == "HeroDollsScriptUsingTeacher") return sol::make_object(lua, pMaster->HeroDollsScriptUsingTeacher);
    if (flagName == "TimeAdvancePointTriggered") return sol::make_object(lua, pMaster->TimeAdvancePointTriggered);
    if (flagName == "OFBRCratesStolen") return sol::make_object(lua, pMaster->OFBRCratesStolen);
    if (flagName == "OFBR_NoCratesWereStolen") return sol::make_object(lua, pMaster->OFBR_NoCratesWereStolen);
    if (flagName == "DarkwoodAllTradersAlive") return sol::make_object(lua, pMaster->DarkwoodAllTradersAlive);
    if (flagName == "MadBomberNoBombsExplode") return sol::make_object(lua, pMaster->MadBomberNoBombsExplode);
    if (flagName == "HobbeCavePerpertratorKilled") return sol::make_object(lua, pMaster->HobbeCavePerpertratorKilled);
    if (flagName == "HobbeCaveBoyUnharmed") return sol::make_object(lua, pMaster->HobbeCaveBoyUnharmed);
    if (flagName == "BanditCampKillNoBandits") return sol::make_object(lua, pMaster->BanditCampKillNoBandits);
    if (flagName == "BreakSiegeNoAssistance") return sol::make_object(lua, pMaster->BreakSiegeNoAssistance);
    if (flagName == "BreakSiegeKilledLeader") return sol::make_object(lua, pMaster->BreakSiegeKilledLeader);
    if (flagName == "OrchardFarmBanditKilled") return sol::make_object(lua, pMaster->OrchardFarmBanditKilled);
    if (flagName == "OrchardFarmGuardKilled") return sol::make_object(lua, pMaster->OrchardFarmGuardKilled);
    if (flagName == "BanditCampKillManyBandits") return sol::make_object(lua, pMaster->BanditCampKillManyBandits);
    if (flagName == "HobbeContestKillMoreHobbes") return sol::make_object(lua, pMaster->HobbeContestKillMoreHobbes);
    if (flagName == "GraveyardKillAllInnocents") return sol::make_object(lua, pMaster->GraveyardKillAllInnocents);
    if (flagName == "HangingTreeBanditKilled") return sol::make_object(lua, pMaster->HangingTreeBanditKilled);
    if (flagName == "HangingTreeGuardKilled") return sol::make_object(lua, pMaster->HangingTreeGuardKilled);
    if (flagName == "TCGKillNoBandits") return sol::make_object(lua, pMaster->TCGKillNoBandits);
    if (flagName == "TCGMadeTimeLimit") return sol::make_object(lua, pMaster->TCGMadeTimeLimit);
    if (flagName == "TCEKeepBanditFollowerAlive") return sol::make_object(lua, pMaster->TCEKeepBanditFollowerAlive);
    if (flagName == "TCEMadeTimeLimit") return sol::make_object(lua, pMaster->TCEMadeTimeLimit);
    if (flagName == "RansomVictimVictimNoDamage") return sol::make_object(lua, pMaster->RansomVictimVictimNoDamage);
    if (flagName == "RansomVictimKidnappersKilled") return sol::make_object(lua, pMaster->RansomVictimKidnappersKilled);
    if (flagName == "RansomVictimSaveVictim") return sol::make_object(lua, pMaster->RansomVictimSaveVictim);
    if (flagName == "RansomVictimHaveVictimKilled") return sol::make_object(lua, pMaster->RansomVictimHaveVictimKilled);
    if (flagName == "MinionCampBriarNoDamage") return sol::make_object(lua, pMaster->MinionCampBriarNoDamage);
    if (flagName == "FireHeartFreeAllPrisoners") return sol::make_object(lua, pMaster->FireHeartFreeAllPrisoners);
    if (flagName == "FireHeartKillAllPrisoners") return sol::make_object(lua, pMaster->FireHeartKillAllPrisoners);
    if (flagName == "TCETimeLimitBoastTaken") return sol::make_object(lua, pMaster->TCETimeLimitBoastTaken);
    if (flagName == "TCGTimeLimitBoastTaken") return sol::make_object(lua, pMaster->TCGTimeLimitBoastTaken);
    if (flagName == "HeroWoreMask") return sol::make_object(lua, pMaster->HeroWoreMask);
    if (flagName == "SingingStonesInSync") return sol::make_object(lua, pMaster->SingingStonesInSync);

    // --- Integer Flags ---
    if (flagName == "HenchmanCommentaryState") return sol::make_object(lua, pMaster->HenchmanCommentaryState);
    if (flagName == "HenchmanOverrideState") return sol::make_object(lua, pMaster->HenchmanOverrideState);
    if (flagName == "RandomEntityVillagerMax") return sol::make_object(lua, pMaster->RandomEntityVillagerMax);
    if (flagName == "RandomEntityGuardMax") return sol::make_object(lua, pMaster->RandomEntityGuardMax);
    if (flagName == "RandomEntityBanditMax") return sol::make_object(lua, pMaster->RandomEntityBanditMax);
    if (flagName == "RandomEntityVillagerCount") return sol::make_object(lua, pMaster->RandomEntityVillagerCount);
    if (flagName == "RandomEntityGuardCount") return sol::make_object(lua, pMaster->RandomEntityGuardCount);
    if (flagName == "RandomEntityBanditCount") return sol::make_object(lua, pMaster->RandomEntityBanditCount);
    if (flagName == "ArcheryStateCurrent") return sol::make_object(lua, pMaster->ArcheryStateCurrent);
    if (flagName == "ArcheryStateRequired") return sol::make_object(lua, pMaster->ArcheryStateRequired);
    if (flagName == "ArcheryHighScore") return sol::make_object(lua, pMaster->ArcheryHighScore);
    if (flagName == "OrchardFarmRaidLastCompleted") return sol::make_object(lua, pMaster->OrchardFarmRaidLastCompleted);
    if (flagName == "OrchardFarmTraderEscortCounter") return sol::make_object(lua, pMaster->OrchardFarmTraderEscortCounter);
    if (flagName == "DeliveredSoul") return sol::make_object(lua, pMaster->DeliveredSoul);
    if (flagName == "HeroDrunkness") return sol::make_object(lua, pMaster->HeroDrunkness);
    if (flagName == "JackBossBattleResult") return sol::make_object(lua, pMaster->JackBossBattleResult);
    if (flagName == "CurrentScene") return sol::make_object(lua, pMaster->CurrentScene);
    if (flagName == "CurrentChapter") return sol::make_object(lua, pMaster->CurrentChapter);
    if (flagName == "SkillScore") return sol::make_object(lua, pMaster->SkillScore);
    if (flagName == "HighestSkillScore") return sol::make_object(lua, pMaster->HighestSkillScore);
    if (flagName == "WillScore") return sol::make_object(lua, pMaster->WillScore);
    if (flagName == "GlobalMeleeGrade") return sol::make_object(lua, pMaster->GlobalMeleeGrade);
    if (flagName == "GlobalSkillGrade") return sol::make_object(lua, pMaster->GlobalSkillGrade);
    if (flagName == "GlobalWillGrade") return sol::make_object(lua, pMaster->GlobalWillGrade);
    if (flagName == "AmbushTradersKillCount") return sol::make_object(lua, pMaster->AmbushTradersKillCount);
    if (flagName == "AmbushTradersBanditHireCount") return sol::make_object(lua, pMaster->AmbushTradersBanditHireCount);
    if (flagName == "AchievementsWorthyOfSong") return sol::make_object(lua, pMaster->AchievementsWorthyOfSong);
    if (flagName == "PrisonRaceNumber") return sol::make_object(lua, pMaster->PrisonRaceNumber);
    if (flagName == "MaxChickenKickingScore") return sol::make_object(lua, pMaster->MaxChickenKickingScore);
    if (flagName == "StoryTellerSpecialStories") return sol::make_object(lua, pMaster->StoryTellerSpecialStories);
    if (flagName == "StoryTellerToldSpecialStories") return sol::make_object(lua, pMaster->StoryTellerToldSpecialStories);
    if (flagName == "HobbeCaveInnocentSacrificed") return sol::make_object(lua, pMaster->HobbeCaveInnocentSacrificed);
    if (flagName == "DarkwoodPickpocketedAllTraders") return sol::make_object(lua, pMaster->DarkwoodPickpocketedAllTraders);

    // --- Float Flags ---
    if (flagName == "RandomEntityVillagerPercentage") return sol::make_object(lua, pMaster->RandomEntityVillagerPercentage);
    if (flagName == "RandomEntityGuardPercentage") return sol::make_object(lua, pMaster->RandomEntityGuardPercentage);
    if (flagName == "RandomEntityBanditPercentage") return sol::make_object(lua, pMaster->RandomEntityBanditPercentage);
    if (flagName == "VillagerAngryRating") return sol::make_object(lua, pMaster->VillagerAngryRating);

    Log("! GetMasterGameState WARNING: Unknown flag requested: '" + flagName + "'");
    return sol::make_object(lua, sol::nil);
}

void LuaQuestState::SetThingPersistent(CScriptThing* pThing, bool isPersistent) {
    if (m_pGameInterface && SetThingPersistent_API && pThing) {
        bool isNull = true;
        if (pThing->pVTable) {
            CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
            if (pVTable->IsNull) isNull = pVTable->IsNull(pThing);
        }
        if (!isNull) {
            SetThingPersistent_API(m_pGameInterface, pThing, isPersistent);
        }
        else {
            Log("!!! ERROR: SetThingPersistent - pThing is null or invalid!");
        }
    }
    else {
        if (!pThing) Log("!!! ERROR: SetThingPersistent - pThing is null!");
        else Log("!!! ERROR: SetThingPersistent - API function not available!");
    }
}

void LuaQuestState::EntitySetAsDamageable(CScriptThing* pThing, bool isDamageable) {
    // Note: CScriptThing* is passed directly to the API
    if (m_pGameInterface && EntitySetAsDamageable_API && pThing) {
        bool isNull = true;
        if (pThing->pVTable) {
            CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
            if (pVTable->IsNull) isNull = pVTable->IsNull(pThing);
        }
        if (!isNull) {
            EntitySetAsDamageable_API(m_pGameInterface, pThing, isDamageable);
        }
        else {
            Log("!!! ERROR: EntitySetAsDamageable - pThing is null or invalid!");
        }
    }
    else {
        if (!pThing) Log("!!! ERROR: EntitySetAsDamageable - pThing is null!");
        else Log("!!! ERROR: EntitySetAsDamageable - API function not available!");
    }
}

void LuaQuestState::EntitySetAsToAddToComboMultiplierWhenHit(CScriptThing* pThing, bool doesAddToCombo) {
    // Note: CScriptThing* is passed directly to the API
    if (m_pGameInterface && EntitySetAsToAddToComboMultiplierWhenHit_API && pThing) {
        bool isNull = true;
        if (pThing->pVTable) {
            CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
            if (pVTable->IsNull) isNull = pVTable->IsNull(pThing);
        }
        if (!isNull) {
            EntitySetAsToAddToComboMultiplierWhenHit_API(m_pGameInterface, pThing, doesAddToCombo);
        }
        else {
            Log("!!! ERROR: EntitySetAsToAddToComboMultiplierWhenHit - pThing is null or invalid!");
        }
    }
    else {
        if (!pThing) Log("!!! ERROR: EntitySetAsToAddToComboMultiplierWhenHit - pThing is null!");
        else Log("!!! ERROR: EntitySetAsToAddToComboMultiplierWhenHit - API function not available!");
    }
}

void LuaQuestState::SetRegionExitAsActive(CScriptThing* pThing, bool isActive) {
    // Note: CScriptThing* is passed directly to the API
    if (m_pGameInterface && SetRegionExitAsActive_API && pThing) {
        bool isNull = true;
        if (pThing->pVTable) {
            CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
            if (pVTable->IsNull) isNull = pVTable->IsNull(pThing);
        }
        if (!isNull) {
            // Assuming pThing points to a valid Region Exit Thing
            SetRegionExitAsActive_API(m_pGameInterface, pThing, isActive);
        }
        else {
            Log("!!! ERROR: SetRegionExitAsActive - pThing is null or invalid!");
        }
    }
    else {
        if (!pThing) Log("!!! ERROR: SetRegionExitAsActive - pThing is null!");
        else Log("!!! ERROR: SetRegionExitAsActive - API function not available!");
    }
}

float LuaQuestState::GetHeroFatness() {
    if (m_pGameInterface && GetHeroFatness_API) {
        return GetHeroFatness_API(m_pGameInterface);
    }
    else {
        Log("!!! ERROR: GetHeroFatness - API function not available!");
        return 0.0f; // Return a default value
    }
}

void LuaQuestState::EntityFadeOut(CScriptThing* pThing, float duration) {
    // Note: CScriptThing* is passed directly to the API
    if (m_pGameInterface && EntityFadeOut_API && pThing) {
        bool isNull = true;
        if (pThing->pVTable) {
            CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
            if (pVTable->IsNull) isNull = pVTable->IsNull(pThing);
        }
        if (!isNull) {
            EntityFadeOut_API(m_pGameInterface, pThing, duration);
        }
        else {
            Log("!!! ERROR: EntityFadeOut - pThing is null or invalid!");
        }
    }
    else {
        if (!pThing) Log("!!! ERROR: EntityFadeOut - pThing is null!");
        else Log("!!! ERROR: EntityFadeOut - API function not available!");
    }
}

void LuaQuestState::OpenDoor(CScriptThing* pThing) {
    // Note: CScriptThing* is passed directly to the API
    if (m_pGameInterface && OpenDoor_API && pThing) {
        bool isNull = true;
        if (pThing->pVTable) {
            CScriptThingVTable* pVTable = reinterpret_cast<CScriptThingVTable*>(pThing->pVTable);
            if (pVTable->IsNull) isNull = pVTable->IsNull(pThing);
        }
        if (!isNull) {
            // Assuming pThing points to a valid Door Thing
            OpenDoor_API(m_pGameInterface, pThing);
        }
        else {
            Log("!!! ERROR: OpenDoor - pThing is null or invalid!");
        }
    }
    else {
        if (!pThing) Log("!!! ERROR: OpenDoor - pThing is null!");
        else Log("!!! ERROR: OpenDoor - API function not available!");
    }
}

int LuaQuestState::GetHeroGold() {
    if (m_pGameInterface && GetHeroGold_API) {
        return GetHeroGold_API(m_pGameInterface);
    }
    else {
        Log("!!! ERROR: GetHeroGold - API function not available!");
        return -1; // Return an error indicator
    }
}

void LuaQuestState::EntitySetThingAsEnemyOfThing(const std::shared_ptr<CScriptThing>& spThing1, const std::shared_ptr<CScriptThing>& spThing2) {

    CScriptThing* pThing1 = spThing1.get();
    CScriptThing* pThing2 = spThing2.get();

    if (m_pGameInterface && EntitySetThingAsEnemyOfThing_API && pThing1 && pThing2) {
        EntitySetThingAsEnemyOfThing_API(m_pGameInterface, pThing1, pThing2);
    }
    else {
        if (!pThing1 || !pThing2) Log("!!! ERROR: EntitySetThingAsEnemyOfThing - One or both input Things are null!");
        else Log("!!! ERROR: EntitySetThingAsEnemyOfThing - API function not available!");
    }
}

void LuaQuestState::ChangeHeroHealthBy(float amount, bool canKill, bool showChange) {
    if (m_pGameInterface && ChangeHeroHealthBy_API) {
        ChangeHeroHealthBy_API(m_pGameInterface, amount, canKill, showChange);
    }
    else {
        Log("!!! ERROR: ChangeHeroHealthBy - API not available!");
    }
}

void LuaQuestState::CameraShake(float intensity, float duration) {
    if (m_pGameInterface && CameraShake_API) {
        CameraShake_API(m_pGameInterface, intensity, duration);
    }
    else {
        Log("!!! ERROR: CameraShake - API not available!");
    }
}

bool LuaQuestState::GetHeroHasMarried() {
    if (m_pGameInterface && GetHeroHasMarried_API) {
        return GetHeroHasMarried_API(m_pGameInterface);
    }
    Log("!!! ERROR: GetHeroHasMarried - API not available!");
    return false;
}

bool LuaQuestState::GetHeroHasMurderedWife() {
    if (m_pGameInterface && GetHeroHasMurderedWife_API) {
        return GetHeroHasMurderedWife_API(m_pGameInterface);
    }
    Log("!!! ERROR: GetHeroHasMurderedWife - API not available!");
    return false;
}

int LuaQuestState::GetHeroRenownLevel() {
    if (m_pGameInterface && GetHeroRenownLevel_API) {
        return GetHeroRenownLevel_API(m_pGameInterface);
    }
    Log("!!! ERROR: GetHeroRenownLevel - API not available!");
    return -1; // Indicate error
}

int LuaQuestState::GetHeroTitle() {
    if (m_pGameInterface && GetHeroTitle_API) {
        // Cast the enum return value directly to int for Lua
        return static_cast<int>(GetHeroTitle_API(m_pGameInterface));
    }
    Log("!!! ERROR: GetHeroTitle - API not available!");
    return -1; // Indicate error (assuming -1 is not a valid title ID)
}

sol::object LuaQuestState::MsgOnHeroCastSpell(sol::this_state s) {
    sol::state_view lua(s);
    if (m_pGameInterface && MsgOnHeroCastSpell_API) {
        EHeroAbility abilityCasted = HERO_ABILITY_NULL; // Initialize output parameter
        bool messageTriggered = MsgOnHeroCastSpell_API(m_pGameInterface, &abilityCasted);
        if (messageTriggered) {
            // If the message is true, return the ability ID that was cast
            return sol::make_object(lua, static_cast<int>(abilityCasted));
        }
        else {
            // If the message is false, return nil
            return sol::make_object(lua, sol::nil);
        }
    }
    Log("!!! ERROR: MsgOnHeroCastSpell - API not available!");
    return sol::make_object(lua, sol::nil); // Return nil on error
}

void LuaQuestState::GiveHeroAbility(int abilityId, bool give) {
    if (m_pGameInterface && GiveHeroAbility_API) {
        // Cast the int from Lua back to the EHeroAbility enum
        EHeroAbility ability = static_cast<EHeroAbility>(abilityId);
        // Check if the casted value is within the valid range (optional but safer)
        if (ability >= HERO_ABILITY_NULL && ability < MAX_NUMBER_OF_HERO_ABILITIES) {
            GiveHeroAbility_API(m_pGameInterface, ability, give);
        }
        else {
            Log("!!! ERROR: GiveHeroAbility - Invalid Ability ID provided: " + std::to_string(abilityId));
        }
    }
    else {
        Log("!!! ERROR: GiveHeroAbility - API not available!");
    }
}

void LuaQuestState::StartMovieSequence() {
    Log("--- Starting Movie Sequence ---");

    // Check prerequisites
    if (!m_pGameInterface || !StartMovieSequence_API || !CBaseObject_Construct_API || !g_pMovieObjectVTable || !Game_malloc) {
        Log("!!! ERROR: StartMovieSequence - Prerequisites not met (API functions, VTable, or malloc missing)!");
        return;
    }

    // Check if a sequence is already running
    if (m_pCurrentMovieHandle) {
        Log("!!! WARNING: StartMovieSequence called while a sequence is already active. Ignoring.");
        return;
    }

    // 1. Allocate memory for the handle ON THE HEAP
    m_pCurrentMovieHandle = static_cast<CScriptGameResourceObjectMovieBase*>(Game_malloc(sizeof(CScriptGameResourceObjectMovieBase)));
    if (!m_pCurrentMovieHandle) {
        Log("!!! ERROR: StartMovieSequence - Failed to malloc movie handle!");
        return;
    }
    memset(m_pCurrentMovieHandle, 0, sizeof(CScriptGameResourceObjectMovieBase)); // Zero it out

    // 2. Construct the base object part
    CBaseObject_Construct_API(m_pCurrentMovieHandle);

    // 3. Set the VTable and initialize pImp (like in SpeakAndWait)
    m_pCurrentMovieHandle->pVTable = g_pMovieObjectVTable;
    m_pCurrentMovieHandle->pImp.Data = nullptr;
    m_pCurrentMovieHandle->pImp.Info = nullptr;

    // 4. Call the game API to start the sequence
    FableString classStr("Class"); // Or determine if another banner text is needed
    StartMovieSequence_API(m_pGameInterface, classStr, m_pCurrentMovieHandle);

    Log("--- Movie Sequence Started Successfully ---");
}

void LuaQuestState::EndMovieSequence() {
    Log("--- Ending Movie Sequence ---");

    // Check if a sequence is actually running
    if (!m_pCurrentMovieHandle) {
        Log("!!! WARNING: EndMovieSequence called but no sequence is active. Ignoring.");
        return;
    }

    // Check prerequisites for cleanup
    if (!CleanupMoviePImp_API || !CBaseObject_Destroy_API || !Game_free) {
        Log("!!! ERROR: EndMovieSequence - Cleanup prerequisites not met (API functions or free missing)!");
        // We might still try to free the memory, but cleanup will be incomplete.
        if (Game_free) Game_free(m_pCurrentMovieHandle);
        m_pCurrentMovieHandle = nullptr; // Nullify even if cleanup fails
        return;
    }

    // 1. Clean up the pImp part (releases game resources related to the movie)
    Log("    Cleaning up movie pImp...");
    CleanupMoviePImp_API(&m_pCurrentMovieHandle->pImp);

    // 2. Call the base object destructor
    Log("    Destroying movie base object...");
    CBaseObject_Destroy_API(m_pCurrentMovieHandle);

    // 3. Free the heap memory we allocated
    Log("    Freeing movie handle memory...");
    Game_free(m_pCurrentMovieHandle);

    // 4. Nullify the pointer
    m_pCurrentMovieHandle = nullptr;

    Log("--- Movie Sequence Ended Successfully ---");
}

int LuaQuestState::StartAmbientConversation(const std::shared_ptr<CScriptThing>& spSpeaker, const std::shared_ptr<CScriptThing>& spListener,
    sol::optional<bool> soundIn2D, sol::optional<bool> playDuringCutscene)
{
    Log("--- StartAmbientConversation START ---");

    // 1. Check prerequisites
    if (!m_pGameInterface || !AddNewConversation_API || !AddPersonToConversation_API) {
        Log("!!! ERROR: StartAmbientConversation - Prerequisites not met (API functions missing)!");
        Log("--- StartAmbientConversation END (Failure) ---");
        return -1; // Return invalid ID
    }

    // 2. Validate pointers
    CScriptThing* pSpeaker = spSpeaker.get();
    CScriptThing* pListener = spListener.get();
    if (!pSpeaker || !pListener) {
        Log("!!! ERROR: StartAmbientConversation - Speaker or Listener is NULL!");
        Log("--- StartAmbientConversation END (Failure) ---");
        return -1;
    }

    // 3. Set defaults (based on pseudocode)
    bool bSoundIn2D = soundIn2D.value_or(false);
    bool bPlayDuringCutscene = playDuringCutscene.value_or(false);

    // 4. Call AddNewConversation
    Log("    Calling AddNewConversation...");
    int convoID = AddNewConversation_API(m_pGameInterface, pSpeaker, bSoundIn2D, bPlayDuringCutscene);

    if (convoID == -1) { // Assuming -1 is the error/invalid ID
        Log("!!! ERROR: AddNewConversation_API failed, returned -1!");
        Log("--- StartAmbientConversation END (Failure) ---");
        return -1;
    }
    Log("    New conversation created with ID: " + std::to_string(convoID));

    // 5. Call AddPersonToConversation for the listener
    // (The speaker is already added by AddNewConversation)
    Log("    Adding Listener to conversation...");
    AddPersonToConversation_API(m_pGameInterface, convoID, pListener);

    // As seen in the Trader script, sometimes you add more people (like the Hero)
    // We'll assume for this simple function, speaker + listener is enough.
    // The Lua script can call AddPersonToConversation if it needs more.
    // *Correction*: Let's add the Hero automatically, as most conversations involve them.
    // *Correction 2*: No, the 'listener' IS the Hero. Your plan is better. speaker + listener.

    Log("--- StartAmbientConversation END (Success) ---");
    return convoID;
}

void LuaQuestState::AddLineToConversation(int conversationID, const std::string& textKey, const std::shared_ptr<CScriptThing>& spSpeaker,
    const std::shared_ptr<CScriptThing>& spListener, sol::optional<bool> showSubtitle)
{
    // 1. Check prerequisites
    if (!m_pGameInterface || !AddLineToConversation_API) {
        Log("!!! ERROR: AddLineToConversation - Prerequisites not met!");
        return;
    }

    // 2. Validate pointers
    CScriptThing* pSpeaker = spSpeaker.get();
    CScriptThing* pListener = spListener.get();
    if (!pSpeaker || !pListener) {
        Log("!!! ERROR: AddLineToConversation - Speaker or Listener is NULL!");
        return;
    }

    // 3. Set default for showSubtitle
    // You wanted control, but also a good default. Defaulting to 'true'
    bool bShowSubtitle = showSubtitle.value_or(true);

    // 4. Prepare FableString
    FableString fsKey(textKey.c_str());

    // 5. Call AddLineToConversation
    AddLineToConversation_API(m_pGameInterface, conversationID, fsKey, bShowSubtitle, pSpeaker, pListener);

    // Log("    Line '" + textKey + "' added to conversation " + std::to_string(conversationID)); // Too spammy
}

bool LuaQuestState::IsConversationActive(int conversationID)
{
    // 1. Check prerequisites
    if (!m_pGameInterface || !IsConversationActive_API) {
        Log("!!! ERROR: IsConversationActive - Prerequisites not met!");
        return false; // Return false on error
    }

    // 2. Call and return
    return IsConversationActive_API(m_pGameInterface, conversationID);
}

void LuaQuestState::RemoveConversation(int conversationID, sol::optional<bool> cutOffSpeech)
{
    Log("--- RemoveConversation START (Interrupt) ---");
    Log("    Removing conversation ID: " + std::to_string(conversationID));

    // 1. Check prerequisites
    if (!m_pGameInterface || !RemoveConversation_API) {
        Log("!!! ERROR: RemoveConversation - Prerequisites not met!");
        Log("--- RemoveConversation END (Failure) ---");
        return;
    }

    // 2. Set defaults
    // Pseudocode used 'false' for cut_off_speech
    bool bCutOffSpeech = cutOffSpeech.value_or(false);

    // 3. Call RemoveConversation
    RemoveConversation_API(m_pGameInterface, conversationID, bCutOffSpeech);
    Log("--- RemoveConversation END (Success) ---");
}

std::string LuaQuestState::GetRegionName() {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !GetRegionName_API) {
        Log("!!! ERROR: GetRegionName - API function not available!");
        return ""; // Return empty string on failure
    }

    // The API returns a const CCharString*
    const CCharString* pResult = GetRegionName_API(m_pGameInterface);

    // Pattern from existing string conversion
    if (pResult && pResult->pStringData && CCharString_ToConstChar_API) {
        const char* text = CCharString_ToConstChar_API(pResult);
        if (text) {
            // Do NOT destroy pResult, as it's const and game-owned
            return std::string(text);
        }
    }

    Log("!!! WARNING: GetRegionName - API returned null or invalid string.");
    return ""; // Return empty string on failure
}

bool LuaQuestState::MsgIsLevelLoaded(const std::string& levelName) {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !MsgIsLevelLoaded_API) {
        Log("!!! ERROR: MsgIsLevelLoaded - API function not available!");
        return false;
    }

    FableString fsLevel(levelName.c_str());
    return MsgIsLevelLoaded_API(m_pGameInterface, fsLevel);
}

bool LuaQuestState::MsgIsLevelUnloaded(const std::string& levelName) {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !MsgIsLevelUnloaded_API) {
        Log("!!! ERROR: MsgIsLevelUnloaded - API function not available!");
        return false;
    }

    FableString fsLevel(levelName.c_str());
    return MsgIsLevelUnloaded_API(m_pGameInterface, fsLevel);
}

bool LuaQuestState::MsgOnQuestCompleted(const std::string& questName) {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !MsgOnQuestCompleted_API) {
        Log("!!! ERROR: MsgOnQuestCompleted - API function not available!");
        return false;
    }

    FableString fsQuest(questName.c_str());
    return MsgOnQuestCompleted_API(m_pGameInterface, fsQuest);
}

bool LuaQuestState::MsgOnQuestFailed(const std::string& questName) {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !MsgOnQuestFailed_API) {
        Log("!!! ERROR: MsgOnQuestFailed - API function not available!");
        return false;
    }

    FableString fsQuest(questName.c_str());
    return MsgOnQuestFailed_API(m_pGameInterface, fsQuest);
}

sol::object LuaQuestState::MsgOnQuestAccepted(sol::this_state s) {
    sol::state_view lua(s);

    // Check if the API function pointer is available
    if (!m_pGameInterface || !MsgOnQuestAccepted_API) {
        Log("!!! ERROR: MsgOnQuestAccepted - API function not available!");
        return sol::make_object(lua, sol::nil);
    }

    CCharString result = { 0 }; // Output parameter
    bool wasAccepted = MsgOnQuestAccepted_API(m_pGameInterface, &result);

    if (wasAccepted) {
        // Pattern from GetActiveQuestName
        if (result.pStringData) {
            const char* text = CCharString_ToConstChar_API(&result);
            if (text) {
                std::string finalString(text);
                CCharString_Destroy(&result);
                return sol::make_object(lua, finalString);
            }
            CCharString_Destroy(&result); // Cleanup even if text is null
        }
        // It was accepted but the string was bad? Return true.
        return sol::make_object(lua, true); // Fallback in case string is empty but event fired
    }

    // No quest was accepted this frame
    return sol::make_object(lua, sol::nil);
}

sol::object LuaQuestState::MsgOnHeroPickedPocket(sol::this_state s) {
    sol::state_view lua(s);
    if (!m_pGameInterface || !MsgOnHeroPickedPocket_API || !Game_malloc) {
        Log("!!! ERROR: MsgOnHeroPickedPocket - API function not available!");
        return sol::make_object(lua, sol::nil);
    }

    CScriptThing* pResultBuffer = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultBuffer) return sol::make_object(lua, sol::nil);
    memset(pResultBuffer, 0, sizeof(CScriptThing));

    bool eventFired = MsgOnHeroPickedPocket_API(m_pGameInterface, pResultBuffer);

    if (eventFired) {
        // --- FIX ---
        // Wrap the shared_ptr in sol::make_object
        return sol::make_object(lua, WrapScriptThingOutput(pResultBuffer));
    }

    Game_free(pResultBuffer);
    return sol::make_object(lua, sol::nil);
}

sol::object LuaQuestState::MsgOnHeroPickedLock(sol::this_state s) {
    sol::state_view lua(s);
    if (!m_pGameInterface || !MsgOnHeroPickedLock_API || !Game_malloc) {
        Log("!!! ERROR: MsgOnHeroPickedLock - API function not available!");
        return sol::make_object(lua, sol::nil);
    }

    CScriptThing* pResultBuffer = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultBuffer) return sol::make_object(lua, sol::nil);
    memset(pResultBuffer, 0, sizeof(CScriptThing));

    bool eventFired = MsgOnHeroPickedLock_API(m_pGameInterface, pResultBuffer);

    if (eventFired) {
        // --- FIX ---
        return sol::make_object(lua, WrapScriptThingOutput(pResultBuffer));
    }

    Game_free(pResultBuffer);
    return sol::make_object(lua, sol::nil);
}

sol::object LuaQuestState::MsgOnFishingGameFinished(sol::this_state s) {
    sol::state_view lua(s);
    if (!m_pGameInterface || !MsgOnFishingGameFinished_API || !Game_malloc) {
        Log("!!! ERROR: MsgOnFishingGameFinished - API function not available!");
        return sol::make_object(lua, sol::nil);
    }

    CScriptThing* pResultBuffer = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultBuffer) return sol::make_object(lua, sol::nil);
    memset(pResultBuffer, 0, sizeof(CScriptThing));

    bool eventFired = MsgOnFishingGameFinished_API(m_pGameInterface, pResultBuffer);

    if (eventFired) {
        // --- FIX ---
        return sol::make_object(lua, WrapScriptThingOutput(pResultBuffer));
    }

    Game_free(pResultBuffer);
    return sol::make_object(lua, sol::nil);
}

sol::object LuaQuestState::MsgOnTavernGameFinished(sol::this_state s) {
    sol::state_view lua(s);
    if (!m_pGameInterface || !MsgOnTavernGameFinished_API || !Game_malloc) {
        Log("!!! ERROR: MsgOnTavernGameFinished - API function not available!");
        return sol::make_object(lua, sol::nil);
    }

    CScriptThing* pResultBuffer = static_cast<CScriptThing*>(Game_malloc(sizeof(CScriptThing)));
    if (!pResultBuffer) return sol::make_object(lua, sol::nil);
    memset(pResultBuffer, 0, sizeof(CScriptThing));

    bool eventFired = MsgOnTavernGameFinished_API(m_pGameInterface, (CScriptThing*)pResultBuffer);

    if (eventFired) {
        // --- FIX ---
        return sol::make_object(lua, WrapScriptThingOutput(pResultBuffer));
    }

    Game_free(pResultBuffer);
    return sol::make_object(lua, sol::nil);
}

sol::object LuaQuestState::MsgOnHeroRewardedWithItemsFrom(sol::this_state s) {
    sol::state_view lua(s);
    if (!m_pGameInterface || !MsgOnHeroRewardedWithItemsFrom_API) {
        Log("!!! ERROR: MsgOnHeroRewardedWithItemsFrom - API function not available!");
        return sol::make_object(lua, sol::nil);
    }

    CCharString result = { 0 }; // Output parameter
    bool eventFired = MsgOnHeroRewardedWithItemsFrom_API(m_pGameInterface, &result);

    if (eventFired) {
        // Pattern from MsgOnQuestAccepted
        if (result.pStringData) {
            const char* text = CCharString_ToConstChar_API(&result);
            if (text) {
                std::string finalString(text);
                CCharString_Destroy(&result);
                return sol::make_object(lua, finalString);
            }
            CCharString_Destroy(&result);
        }
        return sol::make_object(lua, true); // Event fired but string was empty
    }

    return sol::make_object(lua, sol::nil);
}

bool LuaQuestState::IsHeroAllowedHenchmenInCurrentRegion() {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !IsHeroAllowedHenchmenInCurrentRegion_API) {
        Log("!!! ERROR: IsHeroAllowedHenchmenInCurrentRegion - API function not available!");
        return false; // Default to false if API is missing
    }

    // Call and return the API result
    return IsHeroAllowedHenchmenInCurrentRegion_API(m_pGameInterface);
}

bool LuaQuestState::IsHeroAllowedHenchmenInRegion(const std::string& regionName) {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !IsHeroAllowedHenchmenInRegion_API) {
        Log("!!! ERROR: IsHeroAllowedHenchmenInRegion - API function not available!");
        return false;
    }

    FableString fsRegion(regionName.c_str());
    return IsHeroAllowedHenchmenInRegion_API(m_pGameInterface, fsRegion);
}

void LuaQuestState::DontPopulateNextLoadedRegion() {
    // Check if the API function pointer is available
    if (!m_pGameInterface || !DontPopulateNextLoadedRegion_API) {
        Log("!!! ERROR: DontPopulateNextLoadedRegion - API function not available!");
        return;
    }

    // Call the API
    DontPopulateNextLoadedRegion_API(m_pGameInterface);
}

void LuaQuestState::DisplayQuestInfo(bool bDisplay) {
    if (!m_pGameInterface || !DisplayQuestInfo_API) {
        Log("!!! ERROR: DisplayQuestInfo - API function not available!");
        return;
    }
    // Call API as defined in the typedef
    DisplayQuestInfo_API(m_pGameInterface, bDisplay);
}

void LuaQuestState::UpdateQuestInfoCounter(int elementID, int count, int max) {
    if (!m_pGameInterface || !UpdateQuestInfoCounter_API) {
        Log("!!! ERROR: UpdateQuestInfoCounter - API function not available!");
        return;
    }

    // Call the API
    UpdateQuestInfoCounter_API(m_pGameInterface, elementID, count, max);
}

void LuaQuestState::SetQuestInfoName(const std::string& name) {
    if (!m_pGameInterface || !SetQuestInfoName_API) {
        Log("!!! ERROR: SetQuestInfoName - API function not available!");
        return;
    }
    // The typedef specified const char*, so we use .c_str()
    SetQuestInfoName_API(m_pGameInterface, name.c_str());
}

void LuaQuestState::SetQuestInfoText(const std::string& text) {
    if (!m_pGameInterface || !SetQuestInfoText_API) {
        Log("!!! ERROR: SetQuestInfoText - API function not available!");
        return;
    }
    // The typedef specified const char*, so we use .c_str()
    SetQuestInfoText_API(m_pGameInterface, text.c_str());
}

int LuaQuestState::AddQuestInfoBar(float current, float max, sol::table color1, sol::table color2, const std::string& texture, const std::string& text, float scale) {
    if (!m_pGameInterface || !AddQuestInfoBar_API) {
        Log("!!! ERROR: AddQuestInfoBar - API function not available!");
        return -1; // Return invalid ID
    }

    // Prepare parameters
    CRGBColour c1 = ParseColorTable(color1);
    CRGBColour c2 = ParseColorTable(color2);
    FableString fsTexture(texture.c_str());
    FableString fsText(text.c_str());

    return AddQuestInfoBar_API(m_pGameInterface, current, max, &c1, &c2, fsTexture, fsText, scale);
}

int LuaQuestState::AddQuestInfoBarHealth(const std::shared_ptr<CScriptThing>& spThing, sol::table color, const std::string& texture, float scale) {
    if (!m_pGameInterface || !AddQuestInfoBarHealth_API) {
        Log("!!! ERROR: AddQuestInfoBarHealth - API function not available!");
        return -1; // Return invalid ID
    }

    // Get raw pointer from shared_ptr
    CScriptThing* pThing = spThing.get();
    if (!pThing) {
        Log("!!! ERROR: AddQuestInfoBarHealth - pThing is null!");
        return -1;
    }

    // Prepare parameters
    CRGBColour c = ParseColorTable(color);
    FableString fsTexture(texture.c_str());

    return AddQuestInfoBarHealth_API(m_pGameInterface, pThing, &c, fsTexture, scale);
}

int LuaQuestState::AddQuestInfoCounter(const std::string& text, int count, float scale) {
    if (!m_pGameInterface || !AddQuestInfoCounter_ByValue_API) {
        Log("!!! ERROR: AddQuestInfoCounter - API function not available!");
        return -1; // Return invalid ID
    }

    FableString fsText(text.c_str());
    return AddQuestInfoCounter_ByValue_API(m_pGameInterface, fsText, count, scale);
}