#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <map>

// Forward declarations
class LuaQuestHost;

class LuaQuestState {
public:
    LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface);

    // --- Core Methods for Lua ---
    void Log(const std::string& message);
    void CreateThread(const std::string& luaFunctionName);
    void Wait(float seconds);

    // --- Game API Wrappers ---
    void* GetHero();
    void CreateEffectOnThing(const std::string& effectName, void* pTarget, const std::string& boneName);
    void ShowMessage(const std::string& message, float duration);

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

    // --- CUTSCENE WRAPPERS ---
    void Pause(float duration);
    // Reverted to a single, synchronous function
    void PlayCutscene(const std::string& cutsceneName, sol::table actors);
    void FixMovieSequenceCamera(bool isFixed);
    void PauseAllNonScriptedEntities(bool isPaused);


    // --- State Management ---
    sol::object GetStateValue(const std::string& key, sol::this_state s);
    void SetStateValue(const std::string& key, sol::object value);

private:
    LuaQuestHost* m_pParentHost;
    CGameScriptInterfaceBase* m_pGameInterface;
    std::map<std::string, sol::object> m_state;
};

