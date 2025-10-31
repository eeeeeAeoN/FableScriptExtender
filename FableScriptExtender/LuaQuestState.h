#pragma once
#include "FableAPI.h"
#include "sol/sol.hpp"
#include <string>
#include <map>
#include <vector>
#include <variant>
#include <mutex>

class LuaQuestHost;

class LuaQuestState {
public:
    LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface);

    void Log(const std::string& message);
    void CreateThread(const std::string& luaFunctionName, sol::table args);


    bool NewScriptFrame();

    void CreateEffectAtPos(const std::string& effectName, sol::table position,
        sol::optional<float> angle, sol::optional<bool> independent, sol::optional<bool> alwaysUpdate);
    void CreateEffectOnThing(const std::string& effectName, CScriptThing* pTarget, const std::string& boneName,
        sol::optional<bool> independent, sol::optional<bool> alwaysUpdate);
    void ShowMessage(const std::string& message, float duration);
    CGameScriptInterfaceBase* GetGameInterface() { return m_pGameInterface; }
    sol::object GetMasterGameState(const std::string& flagName, sol::this_state s);
    void AddQuestRegion(const std::string& questName, const std::string& regionName);
    bool IsRegionLoaded(const std::string& regionName);
    void ActivateQuest(const std::string& questName);
    void AddQuestCard(const std::string& questCardObjectName, const std::string& questScriptName, bool replayable, bool skip_GM_message);
    void SetHeroGuideShowsQuestCards(bool show);
    void GiveQuestCardDirectly(const std::string& textDBEntry, const std::string& questName, bool flag);
    void SetQuestGoldReward(const std::string& questName, int amount);
    void SetQuestRenownReward(const std::string& questName, int amount);
    void SetQuestCardObjective(const std::string& questName, const std::string& objectiveText, const std::string& region1, const std::string& region2);
    void KickOffQuestStartScreen(const std::string& questName, bool isStory, bool isGold);
    std::string GetActiveQuestName();
    void DeactivateQuest(const std::string& questName, unsigned int delay);
    void Pause(float duration);
    void PlayCutscene(const std::string& cutsceneName, sol::table actors);
    void FixMovieSequenceCamera(bool isFixed);
    void PauseAllNonScriptedEntities(bool isPaused);
    void AddEntityBinding(const std::string& entityScriptName, const std::string& scriptFileName);
    void FinalizeEntityBindings();
    void SetCreatureGeneratorsEnabled(const std::string& regionName, bool enabled);
    bool IsObjectInHeroPossession(const std::string& objectDefName);
    int EntityGetStockItemPrice(CScriptThing* pThing);
    void EntitySetStockItemPrice(CScriptThing* pThing, int price);
    void EntitySetAsForSale(CScriptThing* pThing, bool bForSale);
    sol::object CreateCreature(const std::string& defName, sol::table position, const std::string& scriptName, sol::this_state s);
    sol::object CreateObjectWithRotation(const std::string& defName, sol::table position, float rotation, const std::string& scriptName, sol::this_state s);
    sol::object CreateObject(const std::string& defName, sol::table position, const std::string& scriptName, sol::this_state s);
    void GiveHeroItem(CScriptThing* pItemThing);
    unsigned int PlaySoundOnThing(std::shared_ptr<CScriptThing> pThing, const std::string& soundName);
    float GetHeroAge();
    void EntitySetAppearanceSeed(CScriptThing* pThing, unsigned int seed);
    int GetWorldFrame();
    void ShowOnScreenMessageWithFont(sol::table position, const std::string& message, sol::table color, const std::string& fontName);
    unsigned int Play2DSound(const std::string& soundName);
    unsigned int PlaySoundAtPos(sol::table position, const std::string& soundName);
    void ShowMessageWithButtons(const std::string& message, const std::string& button1Response, const std::string& button2Response, float displayTime);

    void EntitySetTargetable(CScriptThing* pThing, bool isTargetable);
    void EntityTeleportToThing(CScriptThing* pThingToMove, CScriptThing* pTargetThing);
    float GetHealth(CScriptThing* pThing);
    void EntitySetAsDrawable(CScriptThing* pThing, bool isDrawable);
    void GiveHeroObject(const std::string& objectDefName, int amount);
    bool IsDistanceBetweenThingsUnder(const std::shared_ptr<CScriptThing>& spThing1, const std::shared_ptr<CScriptThing>& spThing2, float distance);
    void RemoveThing(CScriptThing* pThing);
    sol::object CreateCreatureNearby(const std::string& defName, sol::table position, float radius, const std::string& scriptName, sol::this_state s);
    void EntitySetAllStategroupsEnabled(CScriptThing* pThing, bool enabled);
    void SetQuestWorldMapOffset(const std::string& questName, int x, int y);
    void EntitySetAsKillable(CScriptThing* pThing, bool isKillable);
    void EntitySetOpinionReactionMask(CScriptThing* pThing, const std::string& maskName);
    void SetThingHasInformation(CScriptThing* pThing, bool hasInfo);
    void EntitySetFacingAngleTowardsThing(CScriptThing* pThing, CScriptThing* pTarget);
    int GiveHeroYesNoQuestion(const std::string& question, const std::string& button1, const std::string& button2, const std::string& button3);
    void TakeObjectFromHero(const std::string& objectDefName);
    void GiveHeroGold(int amount);
    void GiveHeroMorality(float amount);
    void GiveHeroExperience(int amount);
    void ClearThingHasInformation(CScriptThing* pThing);
    void FadeScreenOut(float fadeTime, float holdTime);
    void FadeScreenIn();
    void HeroReceiveMessageFromGuildMaster(const std::string& messageKey, const std::string& graphicName, bool highPriority, bool alwaysPlay);
    bool IsLevelLoaded(const std::string& levelName);
    void OverrideMusic(int musicSetType, bool isCutscene, bool forcePlay);
    int RegisterTimer();         
    void SetTimer(int timerId, int timeValue);
    int GetTimer(int timerId); 
    bool GiveHeroTutorial(int category);
    void SetQuestAsFailed(const std::string& questName, bool showScreen, const std::string& wideMessage, bool useWideMessage);
    void StopOverrideMusic(bool isCutscene);
    void ResetPlayerCreatureCombatMultiplier();
    void SetQuestAsCompleted(const std::string& questName, bool showScreen, bool updateLogbook, bool showQuestCompleteScreen);
    void DeactivateQuestLater(const std::string& questName, unsigned int delayFrames);
    int EntityGetBossPhase(CScriptThing* pThing);
    void AddRumourCategory(const std::string& categoryName);
    void AddNewRumourToCategory(const std::string& categoryName, const std::string& rumourTextKey);
    void AddGossipFactionToCategory(const std::string& categoryName, const std::string& factionName);
    void EntitySetCutsceneBehaviour(CScriptThing* pThing, int behaviour); 
    void CameraDefault();
    void EntitySetInFaction(CScriptThing* pThing, const std::string& factionName);

    void SetThingPersistent(CScriptThing* pThing, bool isPersistent);
    void EntitySetAsDamageable(CScriptThing* pThing, bool isDamageable);
    void EntitySetAsToAddToComboMultiplierWhenHit(CScriptThing* pThing, bool doesAddToCombo);
    void SetRegionExitAsActive(CScriptThing* pThing, bool isActive);
    float GetHeroFatness();
    void EntityFadeOut(CScriptThing* pThing, float duration);
    void OpenDoor(CScriptThing* pThing);
    int GetHeroGold();
    void EntitySetThingAsEnemyOfThing(const std::shared_ptr<CScriptThing>& spThing1, const std::shared_ptr<CScriptThing>& spThing2);
    void ChangeHeroHealthBy(float amount, bool canKill, bool showChange);
    void CameraShake(float intensity, float duration);
    bool GetHeroHasMarried();
    bool GetHeroHasMurderedWife();
    int GetHeroRenownLevel();
    int GetHeroTitle();
    sol::object MsgOnHeroCastSpell(sol::this_state s); 
    void GiveHeroAbility(int abilityId, bool give); 

    std::shared_ptr<CScriptThing> GetHero();
    std::shared_ptr<CScriptThing> GetThingWithScriptName(const std::string& scriptName);
    std::shared_ptr<CScriptThing> GetThingWithUID(const std::string& uid_str);
    std::shared_ptr<CScriptThing> GetThingWithScriptNameAtRegion(const std::string& scriptName, const std::string& regionName);
    std::shared_ptr<CScriptThing> GetNearestWithDefName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& defName);
    std::shared_ptr<CScriptThing> GetHeroTargetedThing();
    std::shared_ptr<CScriptThing> GetNearestWithScriptName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& scriptName);
    std::shared_ptr<CScriptThing> GetFurthestWithScriptName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& scriptName);
    std::shared_ptr<CScriptThing> GetFurthestWithDefName(const std::shared_ptr<CScriptThing>& spRelativeTo, const std::string& defName);
    sol::table GetAllThingsWithDefName(const std::string& defName, sol::this_state s);
    sol::table GetAllThingsWithScriptName(const std::string& scriptName, sol::this_state s);

    void SetStateBool(const std::string& key, bool value);
    void SetStateInt(const std::string& key, int value);
    void SetStateString(const std::string& key, const std::string& value);
    int GetStateInt(const std::string& key);
    bool GetStateBool(const std::string& key);
    std::string GetStateString(const std::string& key);

    void SetGlobalBool(const std::string& key, bool value);
    void SetGlobalInt(const std::string& key, int value);
    void SetGlobalString(const std::string& key, const std::string& value);
    int GetGlobalInt(const std::string& key);
    bool GetGlobalBool(const std::string& key);
    std::string GetGlobalString(const std::string& key);

    bool PersistTransferBool(void* pContext, const std::string& name, bool value);
    int PersistTransferInt(void* pContext, const std::string& name, int value);
    std::string PersistTransferString(void* pContext, const std::string& name, const std::string& value);
    float PersistTransferFloat(void* pContext, const std::string& name, float value);
    unsigned int PersistTransferUInt(void* pContext, const std::string& name, unsigned int value);

    sol::table GetThingDebugInfo(CScriptThing* pThing, sol::this_state s);
    void ReleaseThing(CScriptThing* pThing);
    void LogReceivedPointer(CScriptThing* pThing, const std::string& context);
    sol::object CallParentFunction(const std::string& functionName, sol::variadic_args args, sol::this_state s);

    void StartMovieSequence();
    void EndMovieSequence();

    int StartAmbientConversation(const std::shared_ptr<CScriptThing>& spSpeaker, const std::shared_ptr<CScriptThing>& spListener,
        sol::optional<bool> soundIn2D, sol::optional<bool> playDuringCutscene);
    void AddLineToConversation(int conversationID, const std::string& textKey, const std::shared_ptr<CScriptThing>& spSpeaker,
        const std::shared_ptr<CScriptThing>& spListener, sol::optional<bool> showSubtitle);
    bool IsConversationActive(int conversationID);
    void RemoveConversation(int conversationID, sol::optional<bool> cutOffSpeech);


    //To test
    std::string GetRegionName();
    bool MsgIsLevelLoaded(const std::string& levelName);
    bool MsgIsLevelUnloaded(const std::string& levelName);
    bool MsgOnQuestCompleted(const std::string& questName);
    bool MsgOnQuestFailed(const std::string& questName);
    sol::object MsgOnQuestAccepted(sol::this_state s);
    sol::object MsgOnHeroPickedPocket(sol::this_state s);
    sol::object MsgOnHeroPickedLock(sol::this_state s);
    sol::object MsgOnFishingGameFinished(sol::this_state s);
    sol::object MsgOnTavernGameFinished(sol::this_state s);
    sol::object MsgOnHeroRewardedWithItemsFrom(sol::this_state s);
    void DontPopulateNextLoadedRegion();
    bool IsHeroAllowedHenchmenInCurrentRegion();
    bool IsHeroAllowedHenchmenInRegion(const std::string& regionName);
    void DisplayQuestInfo(bool bDisplay);
    void SetQuestInfoName(const std::string& name);
    void SetQuestInfoText(const std::string& text);
    int AddQuestInfoBar(float current, float max, sol::table color1, sol::table color2, const std::string& texture, const std::string& text, float scale);
    int AddQuestInfoBarHealth(const std::shared_ptr<CScriptThing>& spThing, sol::table color, const std::string& texture, float scale);
    int AddQuestInfoCounter(const std::string& text, int count, float scale);
    void UpdateQuestInfoCounter(int elementID, int count, int max);


private:
    LuaQuestHost* m_pParentHost;
    CGameScriptInterfaceBase* m_pGameInterface;
    std::map<std::string, std::variant<bool, int, std::string>> m_state;
    std::mutex m_stateMutex; 
    CScriptGameResourceObjectMovieBase* m_pCurrentMovieHandle = nullptr;

    struct BindingInfo {
        std::string entityName;
        std::string scriptFile;
    };
    std::vector<BindingInfo> m_pendingBindings;
};