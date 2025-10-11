#pragma once
#include "FableAPI.h"
#include <list> 
#include <vector> 

// --- Forward Declarations for new game types ---
struct CScriptThing;
struct CScriptGameResourceObjectScriptedThingBase;  // Changed from 'class' to 'struct'
enum EScriptAIPriority;
enum EHeroAbility;
struct C3DVector;
struct C2DVector;
struct CRGBColour;
struct CScriptGameResourceObjectMovieBase;

struct CRGBColour {
    unsigned char R, G, B, A;
};


// --- CGameScriptInterface VTable Function Typedefs ---

// --- Batches 1-4 (Indices 0-99) ---
typedef void(__thiscall* tDestructor)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tError)(CGameScriptInterfaceBase* This, const CCharString* pErrorType, const CCharString* pMessage, const CCharString* pContext, unsigned int unknown);
typedef void(__thiscall* tTraceMessage)(CGameScriptInterfaceBase* This, const CCharString* pMessage);
typedef void(__thiscall* tValidate)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tSetDebugCameraType)(CGameScriptInterfaceBase* This, int cameraType);
typedef void(__thiscall* tDeactivateBoastUi)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsXbox)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tNewScriptFrame)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tStartScriptingEntity)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, CScriptGameResourceObjectScriptedThingBase* pScriptObject, EScriptAIPriority ePriority);
typedef bool(__thiscall* tIsEntityUnderScriptedControl)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tIsActiveThreadTerminating)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsLevelLoaded)(CGameScriptInterfaceBase* This, const CCharString* pLevelName);
typedef bool(__thiscall* tIsRegionLoaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tIsRegionLoadedAndPreloaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tIsRegionDefLoaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionDef);
typedef const CCharString* (__thiscall* tGetRegionName)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tMsgIsLevelLoaded)(CGameScriptInterfaceBase* This, const CCharString* pLevelName);
typedef bool(__thiscall* tMsgIsLevelUnloaded)(CGameScriptInterfaceBase* This, const CCharString* pLevelName);
typedef bool(__thiscall* tMsgOnLevelLoaded)(CGameScriptInterfaceBase* This, std::list<CCharString>* pOutLevelNames);
typedef bool(__thiscall* tMsgOnLevelUnloaded)(CGameScriptInterfaceBase* This, std::list<CCharString>* pOutLevelNames);
typedef bool(__thiscall* tMsgIsRegionLoaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tMsgIsRegionUnloaded)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef bool(__thiscall* tMsgOnRegionLoaded)(CGameScriptInterfaceBase* This, CCharString* pOutRegionName);
typedef bool(__thiscall* tMsgOnRegionUnloaded)(CGameScriptInterfaceBase* This, CCharString* pOutRegionName);
typedef bool(__thiscall* tMsgOnRegionPreunload)(CGameScriptInterfaceBase* This, CCharString* pOutRegionName);
typedef bool(__thiscall* tMsgOnQuestCompleted)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnAnyQuestCompleted)(CGameScriptInterfaceBase* This, CCharString* pOutQuestName);
typedef bool(__thiscall* tMsgOnQuestFailed)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnQuestCompletedBeforeScreenShown)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnQuestFailedBeforeScreenShown)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef bool(__thiscall* tMsgOnQuestAccepted)(CGameScriptInterfaceBase* This, CCharString* pOutQuestName);
typedef bool(__thiscall* tMsgOnFeatAccepted)(CGameScriptInterfaceBase* This, int* pOutFeatID);
typedef bool(__thiscall* tMsgIsBoastMade)(CGameScriptInterfaceBase* This, int boastID);
typedef bool(__thiscall* tMsgOnHeroCastSpell)(CGameScriptInterfaceBase* This, EHeroAbility* pAbility);
typedef bool(__thiscall* tMsgOnHeroPickedPocket)(CGameScriptInterfaceBase* This, CScriptThing* pTargetThing);
typedef bool(__thiscall* tMsgOnHeroPickedLock)(CGameScriptInterfaceBase* This, CScriptThing* pTargetThing);
typedef bool(__thiscall* tMsgOnFishingGameFinished)(CGameScriptInterfaceBase* This, CScriptThing* pFishingSpot);
typedef bool(__thiscall* tMsgOnTavernGameFinished)(CGameScriptInterfaceBase* This, const CScriptThing* pGame);
typedef bool(__thiscall* tMsgOnHeroRewardedWithItemsFrom)(CGameScriptInterfaceBase* This, CCharString* pOutContainerName);
typedef bool(__thiscall* tMsgOnChestOpeningCancelled)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tDontPopulateNextLoadedRegion)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tGetWanderingPopulationScriptDefNameInCurrentRegion)(CGameScriptInterfaceBase* This, CCharString* pOutDefName);
typedef void(__thiscall* tGetWanderingPopulationScriptDefNameInRegion)(CGameScriptInterfaceBase* This, const CCharString* pRegionName, CCharString* pOutDefName);
typedef bool(__thiscall* tIsHeroAllowedHenchmenInCurrentRegion)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroAllowedHenchmenInRegion)(CGameScriptInterfaceBase* This, const CCharString* pRegionName);
typedef void(__thiscall* tPostAddScriptedEntities)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingUnsheatheRangedWeaponButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingLockTargetButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingFireRangedWeaponButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsPlayerHoldingFirstPersonTargetingButton)(CGameScriptInterfaceBase* This);
typedef bool(__thiscall* tIsHeroInProjectileWeaponMode)(CGameScriptInterfaceBase* This);
typedef CScriptThing* (__thiscall* tGetHero)(CGameScriptInterfaceBase* This);
typedef CScriptThing* (__thiscall* tGetHeroTargetedThing)(CGameScriptInterfaceBase* This, CScriptThing* pResult);
typedef CScriptThing* (__thiscall* tGetThingWithScriptName1)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pName);
typedef CScriptThing* (__thiscall* tGetThingWithScriptName2)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pName, const CCharString* pRegionName);
typedef CScriptThing* (__thiscall* tGetRandomThingWithScriptName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pName);
typedef int(__thiscall* tGetAllThingsWithScriptName)(CGameScriptInterfaceBase* This, const CCharString* pName, std::vector<CScriptThing>* pOutThings);
typedef int(__thiscall* tGetAllCreaturesInAreaWithScriptName)(CGameScriptInterfaceBase* This, const CCharString* pName, const C3DVector* pPosition, float radius, std::vector<CScriptThing>* pOutThings);
typedef CScriptThing* (__thiscall* tGetNearestWithScriptName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pName);
typedef CScriptThing* (__thiscall* tGetFurthestWithScriptName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pName);
typedef int(__thiscall* tGetAllThingsWithDefNameByDistanceFrom)(CGameScriptInterfaceBase* This, const CScriptThing* pRelativeTo, const CCharString* pDefName, std::vector<CScriptThing>* pOutThings);
typedef int(__thiscall* tGetAllThingsWithDefName)(CGameScriptInterfaceBase* This, const CCharString* pDefName, std::vector<CScriptThing>* pOutThings);
typedef CScriptThing* (__thiscall* tGetNearestWithDefName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pDefName);
typedef CScriptThing* (__thiscall* tGetFurthestWithDefName)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pRelativeTo, const CCharString* pDefName);
typedef CScriptThing* (__thiscall* tGetThingWithUID)(CGameScriptInterfaceBase* This, CScriptThing* pResult, unsigned __int64 uid);
typedef int(__thiscall* tGetAllCreaturesExcludingHero)(CGameScriptInterfaceBase* This, std::vector<CScriptThing>* pOutThings);
typedef int(__thiscall* tGetAllThingsInLevel)(CGameScriptInterfaceBase* This, const CCharString* pLevelName, std::vector<CScriptThing>* pOutThings);
typedef bool(__thiscall* tIsThingWithThisUIDAlive)(CGameScriptInterfaceBase* This, unsigned __int64 uid);
typedef int(__thiscall* tRegisterTimer)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tDeregisterTimer)(CGameScriptInterfaceBase* This, int timerId);
typedef void(__thiscall* tSetTimer)(CGameScriptInterfaceBase* This, int timerId, int time);
typedef int(__thiscall* tGetTimer)(CGameScriptInterfaceBase* This, int timerId);
typedef CScriptThing* (__thiscall* tCreateCreature)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, const CCharString* pScriptName, bool unknown);
typedef CScriptThing* (__thiscall* tCreateCreatureNearby)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, float radius, const CCharString* pScriptName, bool unknown);
typedef CScriptThing* (__thiscall* tCreateCreatureOnEntity)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const CScriptThing* pOnThing, const CCharString* pScriptName);
typedef CScriptThing* (__thiscall* tTurnCreatureInto)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CScriptThing* pTarget, const CCharString* pNewDefName);
typedef void(__thiscall* tSetCreatureCreationDelayFrames)(CGameScriptInterfaceBase* This, int frames);
typedef void(__thiscall* tResetCreatureCreationDelayFrames)(CGameScriptInterfaceBase* This);
typedef CScriptThing* (__thiscall* tCreateObject1)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, float rotation, const CCharString* pScriptName);
typedef CScriptThing* (__thiscall* tCreateObject2)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, const CCharString* pScriptName);
typedef CScriptThing* (__thiscall* tCreateObjectOnEntity)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const CScriptThing* pOnThing, const CCharString* pScriptName);

// --- Batch 5 ---
typedef CScriptThing* (__thiscall* tCreateEffect1)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pEffectName, const C3DVector* pPosition, const CCharString* pScriptName, float lifetime, bool b1, bool b2);
typedef CScriptThing* (__thiscall* tCreateEffect2)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pEffectName, const CScriptThing* pOnThing, const CCharString* pBoneName, const CCharString* pScriptName, bool b1, bool b2);
typedef CScriptThing* (__thiscall* tCreateLight)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const C3DVector* pPosition, const CRGBColour* pColour, const CCharString* pScriptName, float f1, float f2, bool b1);
typedef CScriptThing* (__thiscall* tCreateExperienceOrb)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const C3DVector* pPosition, int amount);
typedef CScriptThing* (__thiscall* tCreateExplosion)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const CCharString* pDefName, const C3DVector* pPosition, const C3DVector* pDirection, CCharString scriptName);
typedef CScriptThing* (__thiscall* tCreatePhysicalBarrier)(CGameScriptInterfaceBase* This, CScriptThing* pResult, float size, const C3DVector* pPosition, const C3DVector* pDirection, CCharString scriptName);
typedef CScriptThing* (__thiscall* tCreateRumble)(CGameScriptInterfaceBase* This, CScriptThing* pResult, const C3DVector* pPosition, float f1, float f2, CCharString scriptName);
typedef void(__thiscall* tClearAllRumbles)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tRemoveThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool b1, bool b2);
typedef void(__thiscall* tShowOnScreenMessage1)(CGameScriptInterfaceBase* This, const C2DVector* pPosition, const CCharString* pMessage, const CRGBColour* pColour, const CCharString* pFontName);
typedef void(__thiscall* tShowOnScreenMessage2)(CGameScriptInterfaceBase* This, const CCharString* pMessage, const CCharString* pTexture, const CCharString* pSound, float duration);
typedef void(__thiscall* tShowOnScreenMessage3)(CGameScriptInterfaceBase* This, const CCharString* pMessage, float duration);

// [BINDING] The crucial final step for entity initialization
typedef void(__thiscall* tEntityAttachToScript)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pQuestName);


typedef void(__thiscall* tAddQuestRegion)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, const CCharString* pRegionName);
typedef void(__thiscall* tActivateQuest)(CGameScriptInterfaceBase* This, const CCharString* pQuestName);
typedef void(__thiscall* tAddQuestCard)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, const CCharString* pQuestDescription, bool b1, bool b2);
typedef void(__thiscall* tKickOffQuestStartScreen)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, bool isStory, bool isGold);
typedef CCharString* (__thiscall* tGetActiveQuestName)(CGameScriptInterfaceBase* This, CCharString* result);
typedef void(__thiscall* tSetQuestCardGoldReward)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, int amount);
typedef void(__thiscall* tSetQuestCardRenownReward)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, int amount);
typedef void(__thiscall* tGiveHeroQuestCardDirectly)(CGameScriptInterfaceBase* This, const CCharString* pTextDBEntry, const CCharString* pQuestName, bool bFlag);
typedef void(__thiscall* tSetQuestCardObjective)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, const CCharString* pObjectiveText, const CCharString* pRegion1, const CCharString* pRegion2);

typedef void(__thiscall* tPause)(CGameScriptInterfaceBase* This, float duration);
typedef void(__thiscall* tStartMovieSequence)(CGameScriptInterfaceBase* This, const CCharString* sequenceName, CScriptGameResourceObjectMovieBase* movieObject);
typedef void(__thiscall* tFixMovieSequenceCamera)(CGameScriptInterfaceBase* This, bool isFixed);
typedef void(__thiscall* tPauseAllNonScriptedEntities)(CGameScriptInterfaceBase* This, bool isPaused);
typedef void(__thiscall* tSetCreatureGeneratorsEnabled)(CGameScriptInterfaceBase* This, const CCharString* pRegionName, bool bEnabled);
typedef bool(__thiscall* tIsObjectInThingsPossession)(CGameScriptInterfaceBase* This, const CCharString* pObjectDefName, const CScriptThing* pThing);

// --- NEW TYPEDEFS FOR AI CONTROL ---
typedef void(__thiscall* tEntitySetStategroupEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pStateGroupName, bool bEnabled);
typedef void(__thiscall* tEntitySetAllStategroupsEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bEnabled);
typedef void(__thiscall* tEntitySetOpinionReactionsEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bEnabled);
typedef void(__thiscall* tEntitySetDeedReactionsEnabled)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bEnabled);
typedef void(__thiscall* tSetReadableObjectTextTag)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pTextTag);

// ADD ALL OF THESE NEW TYPEDEFS
typedef void(__thiscall* tEntitySetTargetable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bTargetable);
typedef void(__thiscall* tEntityTeleportToThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThingToMove, const CScriptThing* pTargetThing, bool bUnknown);
typedef float(__thiscall* tGetHealth)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef void(__thiscall* tEntitySetAsDrawable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bDrawable);
typedef void(__thiscall* tGiveHeroObject)(CGameScriptInterfaceBase* This, const CCharString* pObjectDefName, int iAmount, bool bUnknown);

typedef void(__thiscall* tDeactivateQuest)(CGameScriptInterfaceBase* This, const CCharString* pQuestName, unsigned int unknown);

// ADD ALL OF THESE NEW TYPEDEFS
typedef void(__thiscall* tEntitySetAsKillable)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bKillable, bool bUnknown);
typedef void(__thiscall* tEntitySetOpinionReactionMask)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CCharString* pMaskName);
typedef void(__thiscall* tSetThingHasInformation)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, bool bHasInfo, bool bUnknown1, bool bUnknown2);
typedef void(__thiscall* tEntitySetFacingAngleTowardsThing)(CGameScriptInterfaceBase* This, const CScriptThing* pThing, const CScriptThing* pTarget, bool bUnknown);
typedef void(__thiscall* tGiveHeroYesNoQuestion)(CGameScriptInterfaceBase* This, const CCharString* pQuestionText, const CCharString* pYesText, const CCharString* pNoText, const CCharString* pUnknown, bool bUnknown);
typedef int(__thiscall* tMsgIsQuestionAnsweredYesOrNo)(CGameScriptInterfaceBase* This);
typedef void(__thiscall* tTakeObjectFromHero)(CGameScriptInterfaceBase* This, const CCharString* pObjectDefName);
typedef void(__thiscall* tGiveHeroGold)(CGameScriptInterfaceBase* This, int amount);
typedef void(__thiscall* tGiveHeroMorality)(CGameScriptInterfaceBase* This, float amount);
typedef void(__thiscall* tGiveHeroExperience)(CGameScriptInterfaceBase* This, int amount);
typedef void(__thiscall* tClearThingHasInformation)(CGameScriptInterfaceBase* This, const CScriptThing* pThing);
typedef bool(__thiscall* tFadeScreenOut)(CGameScriptInterfaceBase* This, float fFadeTime, float fHoldTime, CRGBColour color);
typedef void(__thiscall* tFadeScreenIn)(CGameScriptInterfaceBase* This);

// --- Global Function Pointer Declarations (Extern) ---

// (Batches 1-4 are here)
extern tDestructor           Destructor_API;
extern tError                Error_API;
extern tTraceMessage         TraceMessage_API;
extern tValidate             Validate_API;
extern tSetDebugCameraType   SetDebugCameraType_API;
extern tDeactivateBoastUi    DeactivateBoastUi_API;
extern tIsXbox               IsXbox_API;
extern tNewScriptFrame       NewScriptFrame_API;
extern tStartScriptingEntity                 StartScriptingEntity_API;
extern tIsEntityUnderScriptedControl         IsEntityUnderScriptedControl_API;
extern tIsActiveThreadTerminating            IsActiveThreadTerminating_API;
extern tIsLevelLoaded                        IsLevelLoaded_API;
extern tIsRegionLoaded                       IsRegionLoaded_API;
extern tIsRegionLoadedAndPreloaded           IsRegionLoadedAndPreloaded_API;
extern tIsRegionDefLoaded                    IsRegionDefLoaded_API;
extern tGetRegionName                        GetRegionName_API;
extern tMsgIsLevelLoaded                     MsgIsLevelLoaded_API;
extern tMsgIsLevelUnloaded                   MsgIsLevelUnloaded_API;
extern tMsgOnLevelLoaded                     MsgOnLevelLoaded_API;
extern tMsgOnLevelUnloaded                   MsgOnLevelUnloaded_API;
extern tMsgIsRegionLoaded                    MsgIsRegionLoaded_API;
extern tMsgIsRegionUnloaded                  MsgIsRegionUnloaded_API;
extern tMsgOnRegionLoaded                    MsgOnRegionLoaded_API;
extern tMsgOnRegionUnloaded                  MsgOnRegionUnloaded_API;
extern tMsgOnRegionPreunload                 MsgOnRegionPreunload_API;
extern tMsgOnQuestCompleted                  MsgOnQuestCompleted_API;
extern tMsgOnAnyQuestCompleted               MsgOnAnyQuestCompleted_API;
extern tMsgOnQuestFailed                     MsgOnQuestFailed_API;
extern tMsgOnQuestCompletedBeforeScreenShown MsgOnQuestCompletedBeforeScreenShown_API;
extern tMsgOnQuestFailedBeforeScreenShown    MsgOnQuestFailedBeforeScreenShown_API;
extern tMsgOnQuestAccepted                   MsgOnQuestAccepted_API;
extern tMsgOnFeatAccepted                    MsgOnFeatAccepted_API;
extern tMsgIsBoastMade                       MsgIsBoastMade_API;
extern tMsgOnHeroCastSpell                       MsgOnHeroCastSpell_API;
extern tMsgOnHeroPickedPocket                    MsgOnHeroPickedPocket_API;
extern tMsgOnHeroPickedLock                      MsgOnHeroPickedLock_API;
extern tMsgOnFishingGameFinished                 MsgOnFishingGameFinished_API;
extern tMsgOnTavernGameFinished                  MsgOnTavernGameFinished_API;
extern tMsgOnHeroRewardedWithItemsFrom           MsgOnHeroRewardedWithItemsFrom_API;
extern tMsgOnChestOpeningCancelled               MsgOnChestOpeningCancelled_API;
extern tDontPopulateNextLoadedRegion             DontPopulateNextLoadedRegion_API;
extern tGetWanderingPopulationScriptDefNameInCurrentRegion GetWanderingPopulationScriptDefNameInCurrentRegion_API;
extern tGetWanderingPopulationScriptDefNameInRegion GetWanderingPopulationScriptDefNameInRegion_API;
extern tIsHeroAllowedHenchmenInCurrentRegion     IsHeroAllowedHenchmenInCurrentRegion_API;
extern tIsHeroAllowedHenchmenInRegion            IsHeroAllowedHenchmenInRegion_API;
extern tPostAddScriptedEntities                  PostAddScriptedEntities_API;
extern tIsPlayerHoldingUnsheatheRangedWeaponButton IsPlayerHoldingUnsheatheRangedWeaponButton_API;
extern tIsPlayerHoldingLockTargetButton          IsPlayerHoldingLockTargetButton_API;
extern tIsPlayerHoldingFireRangedWeaponButton    IsPlayerHoldingFireRangedWeaponButton_API;
extern tIsPlayerHoldingFirstPersonTargetingButton IsPlayerHoldingFirstPersonTargetingButton_API;
extern tIsHeroInProjectileWeaponMode             IsHeroInProjectileWeaponMode_API;
extern tGetHero                                  GetHero_API;
extern tGetHeroTargetedThing                     GetHeroTargetedThing_API;
extern tGetThingWithScriptName1                  GetThingWithScriptName_ByName_API;
extern tGetThingWithScriptName2                  GetThingWithScriptName_ByNameAndRegion_API;
extern tGetRandomThingWithScriptName             GetRandomThingWithScriptName_API;
extern tGetAllThingsWithScriptName               GetAllThingsWithScriptName_API;
extern tGetAllCreaturesInAreaWithScriptName      GetAllCreaturesInAreaWithScriptName_API;
extern tGetNearestWithScriptName                 GetNearestWithScriptName_API;
extern tGetFurthestWithScriptName                GetFurthestWithScriptName_API;
extern tGetAllThingsWithDefNameByDistanceFrom GetAllThingsWithDefNameByDistanceFrom_API;
extern tGetAllThingsWithDefName               GetAllThingsWithDefName_API;
extern tGetNearestWithDefName                 GetNearestWithDefName_API;
extern tGetFurthestWithDefName                GetFurthestWithDefName_API;
extern tGetThingWithUID                       GetThingWithUID_API;
extern tGetAllCreaturesExcludingHero          GetAllCreaturesExcludingHero_API;
extern tGetAllThingsInLevel                   GetAllThingsInLevel_API;
extern tIsThingWithThisUIDAlive               IsThingWithThisUIDAlive_API;
extern tRegisterTimer                         RegisterTimer_API;
extern tDeregisterTimer                       DeregisterTimer_API;
extern tSetTimer                              SetTimer_API;
extern tGetTimer                              GetTimer_API;
extern tCreateCreature                        CreateCreature_API;
extern tCreateCreatureNearby                  CreateCreatureNearby_API;
extern tCreateCreatureOnEntity                CreateCreatureOnEntity_API;
extern tTurnCreatureInto                      TurnCreatureInto_API;
extern tSetCreatureCreationDelayFrames        SetCreatureCreationDelayFrames_API;
extern tResetCreatureCreationDelayFrames      ResetCreatureCreationDelayFrames_API;
extern tCreateObject1                         CreateObject_WithRotation_API;
extern tCreateObject2                         CreateObject_NoRotation_API;
extern tCreateObjectOnEntity                  CreateObjectOnEntity_API;

// Batch 5
extern tCreateEffect1        CreateEffect_AtPosition_API;
extern tCreateEffect2        CreateEffect_OnThing_API;
extern tCreateLight          CreateLight_API;
extern tCreateExperienceOrb  CreateExperienceOrb_API;
extern tCreateExplosion      CreateExplosion_API;
extern tCreatePhysicalBarrier CreatePhysicalBarrier_API;
extern tCreateRumble         CreateRumble_API;
extern tClearAllRumbles      ClearAllRumbles_API;
extern tRemoveThing          RemoveThing_API;
extern tShowOnScreenMessage1 ShowOnScreenMessage_WithFont_API;
extern tShowOnScreenMessage2 ShowOnScreenMessage_WithTexture_API;
extern tShowOnScreenMessage3 ShowMessageAndSuspend_API;

// [BINDING]
extern tEntityAttachToScript EntityAttachToScript_API;

//quest batch
extern tAddQuestRegion       AddQuestRegion_API;
extern tActivateQuest        ActivateQuest_API;
extern tAddQuestCard         AddQuestCard_API;
extern tKickOffQuestStartScreen KickOffQuestStartScreen_API;
extern tGetActiveQuestName   GetActiveQuestName_API;
extern tSetQuestCardGoldReward SetQuestCardGoldReward_API;
extern tSetQuestCardRenownReward SetQuestCardRenownReward_API;
extern tGiveHeroQuestCardDirectly GiveHeroQuestCardDirectly_API;
extern tSetQuestCardObjective SetQuestCardObjective_API;

extern tPause                         Pause_API;
extern tStartMovieSequence            StartMovieSequence_API;
extern tFixMovieSequenceCamera        FixMovieSequenceCamera_API;
extern tPauseAllNonScriptedEntities   PauseAllNonScriptedEntities_API;
extern tSetCreatureGeneratorsEnabled  SetCreatureGeneratorsEnabled_API;
extern tIsObjectInThingsPossession    IsObjectInThingsPossession_API;
extern tSetReadableObjectTextTag          SetReadableObjectTextTag_API;

// ADD ALL OF THESE NEW EXTERNS
extern tEntitySetAsKillable           EntitySetAsKillable_API;
extern tEntitySetOpinionReactionMask  EntitySetOpinionReactionMask_API;
extern tSetThingHasInformation        SetThingHasInformation_API;
extern tEntitySetFacingAngleTowardsThing EntitySetFacingAngleTowardsThing_API;
extern tGiveHeroYesNoQuestion         GiveHeroYesNoQuestion_API;
extern tMsgIsQuestionAnsweredYesOrNo  MsgIsQuestionAnsweredYesOrNo_API;
extern tTakeObjectFromHero            TakeObjectFromHero_API;
extern tGiveHeroGold                  GiveHeroGold_API;
extern tGiveHeroMorality              GiveHeroMorality_API;
extern tGiveHeroExperience            GiveHeroExperience_API;
extern tClearThingHasInformation      ClearThingHasInformation_API;
extern tFadeScreenOut                 FadeScreenOut_API;
extern tFadeScreenIn                  FadeScreenIn_API;

// --- NEW EXTERN DECLARATIONS FOR AI CONTROL ---
extern tEntitySetStategroupEnabled        EntitySetStategroupEnabled_API;
extern tEntitySetAllStategroupsEnabled    EntitySetAllStategroupsEnabled_API;
extern tEntitySetOpinionReactionsEnabled  EntitySetOpinionReactionsEnabled_API;
extern tEntitySetDeedReactionsEnabled     EntitySetDeedReactionsEnabled_API;
extern tDeactivateQuest               DeactivateQuest_API;

extern tEntitySetTargetable           EntitySetTargetable_API;
extern tEntityTeleportToThing         EntityTeleportToThing_API;
extern tGetHealth                     GetHealth_API;
extern tEntitySetAsDrawable           EntitySetAsDrawable_API;
extern tGiveHeroObject                GiveHeroObject_API;

// --- API Initialization Function ---
void InitializeGameInterface(CGameScriptInterfaceBase* pInterface);