#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <map>
#include <vector>
#include <variant>
#include <mutex>

// Forward declarations
class LuaQuestHost;


class LuaQuestState {
public:
    LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface);

    // --- Core Methods for Lua ---
    void Log(const std::string& message);
    //void CreateThread(const std::string& luaFunctionName);
    void CreateThread(const std::string& luaFunctionName, sol::table args);
    bool Wait(float seconds);

    // --- Game API Wrappers ---
    void* GetHero();
    void CreateEffectOnThing(const std::string& effectName, void* pTarget, const std::string& boneName);
    void ShowMessage(const std::string& message, float duration);
    CGameScriptInterfaceBase* GetGameInterface() { return m_pGameInterface; }
    sol::object GetMasterGameState(const std::string& flagName, sol::this_state s);

    // --- QUEST API WRAPPERS ---
    void AddQuestRegion(const std::string& questName, const std::string& regionName);
    bool IsRegionLoaded(const std::string& regionName);
    void ActivateQuest(const std::string& questName);
    void AddQuestCard(const std::string& questName, const std::string& questDescription, bool b1, bool b2);
    void GiveQuestCardDirectly(const std::string& textDBEntry, const std::string& questName, bool flag);
    void SetQuestGoldReward(const std::string& questName, int amount);
    void SetQuestRenownReward(const std::string& questName, int amount);
    void SetQuestCardObjective(const std::string& questName, const std::string& objectiveText, const std::string& region1, const std::string& region2);
    void KickOffQuestStartScreen(const std::string& questName, bool isStory, bool isGold);
    std::string GetActiveQuestName();
    void DeactivateQuest(const std::string& questName, unsigned int delay);

    // --- CUTSCENE WRAPPERS ---
    void Pause(float duration);
    void PlayCutscene(const std::string& cutsceneName, sol::table actors);
    void FixMovieSequenceCamera(bool isFixed);
    void PauseAllNonScriptedEntities(bool isPaused);

    // [BINDING] New functions for entity script management
    void AddEntityBinding(const std::string& entityScriptName, const std::string& scriptFileName);
    void FinalizeEntityBindings();

    // REMOVED: This is now automated in the C++ backend.
    // void EntityAttachToActiveQuest(void* pThing);
    void SetCreatureGeneratorsEnabled(const std::string& regionName, bool enabled);
    bool IsObjectInHeroPossession(const std::string& objectDefName);
    // ADD THESE TWO NEW FUNCTION DECLARATIONS
    sol::object GetThing(const std::string& scriptName, sol::this_state s);
    sol::object CreateCreature(const std::string& defName, sol::table position, const std::string& scriptName, sol::this_state s);

    void EntitySetTargetable(CScriptThing* pThing, bool isTargetable);
    void EntityTeleportToThing(CScriptThing* pThingToMove, CScriptThing* pTargetThing);
    float GetHealth(CScriptThing* pThing);
    void EntitySetAsDrawable(CScriptThing* pThing, bool isDrawable);
    void GiveHeroObject(const std::string& objectDefName, int amount);
    bool IsDistanceBetweenThingsUnder(CScriptThing* pThing1, CScriptThing* pThing2, float distance);
    void RemoveThing(CScriptThing* pThing);
    sol::object CreateCreatureNearby(const std::string& defName, sol::table position, float radius, const std::string& scriptName, sol::this_state s);
    void EntitySetAllStategroupsEnabled(CScriptThing* pThing, bool enabled);
    void CreateEffectAtPos(const std::string& effectName, sol::table position);

    void EntitySetAsKillable(CScriptThing* pThing, bool isKillable);
    void EntitySetOpinionReactionMask(CScriptThing* pThing, const std::string& maskName);
    void SetThingHasInformation(CScriptThing* pThing, bool hasInfo);
    void EntitySetFacingAngleTowardsThing(CScriptThing* pThing, CScriptThing* pTarget);
    void GiveHeroYesNoQuestion(const std::string& question, const std::string& yes, const std::string& no);
    int  MsgIsQuestionAnsweredYesOrNo();
    void TakeObjectFromHero(const std::string& objectDefName);
    void GiveHeroGold(int amount);
    void GiveHeroMorality(float amount);
    void GiveHeroExperience(int amount);
    void ClearThingHasInformation(CScriptThing* pThing);
    void FadeScreenOut(float fadeTime, float holdTime);
    void FadeScreenIn();

    // --- State Management ---
        // --- State Management (REPLACE OLD FUNCTIONS) ---
    void SetStateBool(const std::string& key, bool value);
    void SetStateInt(const std::string& key, int value);
    void SetStateString(const std::string& key, const std::string& value);
    // NEW: Separate getters for each type
    int GetStateInt(const std::string& key);
    bool GetStateBool(const std::string& key);
    std::string GetStateString(const std::string& key);

    // SAVE and LOAD
    bool PersistTransferBool(void* pContext, const std::string& name, bool value);
    int PersistTransferInt(void* pContext, const std::string& name, int value);
    std::string PersistTransferString(void* pContext, const std::string& name, const std::string& value);
    float PersistTransferFloat(void* pContext, const std::string& name, float value);
    unsigned int PersistTransferUInt(void* pContext, const std::string& name, unsigned int value);

private:
    LuaQuestHost* m_pParentHost;
    CGameScriptInterfaceBase* m_pGameInterface;
    // The new, safe state map using std::variant
    std::map<std::string, std::variant<bool, int, std::string>> m_state;
    std::mutex m_stateMutex;  // Thread safety for state access

    struct BindingInfo {
        std::string entityName;
        std::string scriptFile;
    };
    std::vector<BindingInfo> m_pendingBindings;
};