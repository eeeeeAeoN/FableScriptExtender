#include "GameInterface.h"

// --- Global Function Pointer Definitions ---

// (Batches 1-4 are here)
tDestructor           Destructor_API = nullptr;
tError                Error_API = nullptr;
tTraceMessage         TraceMessage_API = nullptr;
tValidate             Validate_API = nullptr;
tSetDebugCameraType   SetDebugCameraType_API = nullptr;
tDeactivateBoastUi    DeactivateBoastUi_API = nullptr;
tIsXbox               IsXbox_API = nullptr;
tNewScriptFrame       NewScriptFrame_API = nullptr;
tStartScriptingEntity                 StartScriptingEntity_API = nullptr;
tIsEntityUnderScriptedControl         IsEntityUnderScriptedControl_API = nullptr;
tIsActiveThreadTerminating            IsActiveThreadTerminating_API = nullptr;
tIsLevelLoaded                        IsLevelLoaded_API = nullptr;
tIsRegionLoaded                       IsRegionLoaded_API = nullptr;
tIsRegionLoadedAndPreloaded           IsRegionLoadedAndPreloaded_API = nullptr;
tIsRegionDefLoaded                    IsRegionDefLoaded_API = nullptr;
tGetRegionName                        GetRegionName_API = nullptr;
tMsgIsLevelLoaded                     MsgIsLevelLoaded_API = nullptr;
tMsgIsLevelUnloaded                   MsgIsLevelUnloaded_API = nullptr;
tMsgOnLevelLoaded                     MsgOnLevelLoaded_API = nullptr;
tMsgOnLevelUnloaded                   MsgOnLevelUnloaded_API = nullptr;
tMsgIsRegionLoaded                    MsgIsRegionLoaded_API = nullptr;
tMsgIsRegionUnloaded                  MsgIsRegionUnloaded_API = nullptr;
tMsgOnRegionLoaded                    MsgOnRegionLoaded_API = nullptr;
tMsgOnRegionUnloaded                  MsgOnRegionUnloaded_API = nullptr;
tMsgOnRegionPreunload                 MsgOnRegionPreunload_API = nullptr;
tMsgOnQuestCompleted                  MsgOnQuestCompleted_API = nullptr;
tMsgOnAnyQuestCompleted               MsgOnAnyQuestCompleted_API = nullptr;
tMsgOnQuestFailed                     MsgOnQuestFailed_API = nullptr;
tMsgOnQuestCompletedBeforeScreenShown MsgOnQuestCompletedBeforeScreenShown_API = nullptr;
tMsgOnQuestFailedBeforeScreenShown    MsgOnQuestFailedBeforeScreenShown_API = nullptr;
tMsgOnQuestAccepted                   MsgOnQuestAccepted_API = nullptr;
tMsgOnFeatAccepted                    MsgOnFeatAccepted_API = nullptr;
tMsgIsBoastMade                       MsgIsBoastMade_API = nullptr;
tMsgOnHeroCastSpell                       MsgOnHeroCastSpell_API = nullptr;
tMsgOnHeroPickedPocket                    MsgOnHeroPickedPocket_API = nullptr;
tMsgOnHeroPickedLock                      MsgOnHeroPickedLock_API = nullptr;
tMsgOnFishingGameFinished                 MsgOnFishingGameFinished_API = nullptr;
tMsgOnTavernGameFinished                  MsgOnTavernGameFinished_API = nullptr;
tMsgOnHeroRewardedWithItemsFrom           MsgOnHeroRewardedWithItemsFrom_API = nullptr;
tMsgOnChestOpeningCancelled               MsgOnChestOpeningCancelled_API = nullptr;
tDontPopulateNextLoadedRegion             DontPopulateNextLoadedRegion_API = nullptr;
tGetWanderingPopulationScriptDefNameInCurrentRegion GetWanderingPopulationScriptDefNameInCurrentRegion_API = nullptr;
tGetWanderingPopulationScriptDefNameInRegion GetWanderingPopulationScriptDefNameInRegion_API = nullptr;
tIsHeroAllowedHenchmenInCurrentRegion     IsHeroAllowedHenchmenInCurrentRegion_API = nullptr;
tIsHeroAllowedHenchmenInRegion            IsHeroAllowedHenchmenInRegion_API = nullptr;
tPostAddScriptedEntities                  PostAddScriptedEntities_API = nullptr;
tIsPlayerHoldingUnsheatheRangedWeaponButton IsPlayerHoldingUnsheatheRangedWeaponButton_API = nullptr;
tIsPlayerHoldingLockTargetButton          IsPlayerHoldingLockTargetButton_API = nullptr;
tIsPlayerHoldingFireRangedWeaponButton    IsPlayerHoldingFireRangedWeaponButton_API = nullptr;
tIsPlayerHoldingFirstPersonTargetingButton IsPlayerHoldingFirstPersonTargetingButton_API = nullptr;
tIsHeroInProjectileWeaponMode             IsHeroInProjectileWeaponMode_API = nullptr;
tGetHero                                  GetHero_API = nullptr;
tGetHeroTargetedThing                     GetHeroTargetedThing_API = nullptr;
tGetThingWithScriptName1                  GetThingWithScriptName_ByName_API = nullptr;
tGetThingWithScriptName2                  GetThingWithScriptName_ByNameAndRegion_API = nullptr;
tGetRandomThingWithScriptName             GetRandomThingWithScriptName_API = nullptr;
tGetAllThingsWithScriptName               GetAllThingsWithScriptName_API = nullptr;
tGetAllCreaturesInAreaWithScriptName      GetAllCreaturesInAreaWithScriptName_API = nullptr;
tGetNearestWithScriptName                 GetNearestWithScriptName_API = nullptr;
tGetFurthestWithScriptName                GetFurthestWithScriptName_API = nullptr;
tGetAllThingsWithDefNameByDistanceFrom GetAllThingsWithDefNameByDistanceFrom_API = nullptr;
tGetAllThingsWithDefName               GetAllThingsWithDefName_API = nullptr;
tGetNearestWithDefName                 GetNearestWithDefName_API = nullptr;
tGetFurthestWithDefName                GetFurthestWithDefName_API = nullptr;
tGetThingWithUID                       GetThingWithUID_API = nullptr;
tGetAllCreaturesExcludingHero          GetAllCreaturesExcludingHero_API = nullptr;
tGetAllThingsInLevel                   GetAllThingsInLevel_API = nullptr;
tIsThingWithThisUIDAlive               IsThingWithThisUIDAlive_API = nullptr;
tRegisterTimer                         RegisterTimer_API = nullptr;
tDeregisterTimer                       DeregisterTimer_API = nullptr;
tSetTimer                              SetTimer_API = nullptr;
tGetTimer                              GetTimer_API = nullptr;
tCreateCreature                        CreateCreature_API = nullptr;
tCreateCreatureNearby                  CreateCreatureNearby_API = nullptr;
tCreateCreatureOnEntity                CreateCreatureOnEntity_API = nullptr;
tTurnCreatureInto                      TurnCreatureInto_API = nullptr;
tSetCreatureCreationDelayFrames        SetCreatureCreationDelayFrames_API = nullptr;
tResetCreatureCreationDelayFrames      ResetCreatureCreationDelayFrames_API = nullptr;
tCreateObject1                         CreateObject_WithRotation_API = nullptr;
tCreateObject2                         CreateObject_NoRotation_API = nullptr;
tCreateObjectOnEntity                  CreateObjectOnEntity_API = nullptr;

// Batch 5
tCreateEffect1        CreateEffect_AtPosition_API = nullptr;
tCreateEffect2        CreateEffect_OnThing_API = nullptr;
tCreateLight          CreateLight_API = nullptr;
tCreateExperienceOrb  CreateExperienceOrb_API = nullptr;
tCreateExplosion      CreateExplosion_API = nullptr;
tCreatePhysicalBarrier CreatePhysicalBarrier_API = nullptr;
tCreateRumble         CreateRumble_API = nullptr;
tClearAllRumbles      ClearAllRumbles_API = nullptr;
tRemoveThing          RemoveThing_API = nullptr;
tShowOnScreenMessage1 ShowOnScreenMessage_WithFont_API = nullptr;
tShowOnScreenMessage2 ShowOnScreenMessage_WithTexture_API = nullptr;
tShowOnScreenMessage3 ShowMessageAndSuspend_API = nullptr;

// [BINDING]
tEntityAttachToScript EntityAttachToScript_API = nullptr;


//questbatch
tAddQuestRegion       AddQuestRegion_API = nullptr;
tActivateQuest        ActivateQuest_API = nullptr;
tAddQuestCard         AddQuestCard_API = nullptr;
tKickOffQuestStartScreen KickOffQuestStartScreen_API = nullptr;
tGetActiveQuestName      GetActiveQuestName_API = nullptr;
tSetQuestCardGoldReward     SetQuestCardGoldReward_API = nullptr;
tSetQuestCardRenownReward   SetQuestCardRenownReward_API = nullptr;
tGiveHeroQuestCardDirectly  GiveHeroQuestCardDirectly_API = nullptr;
tSetQuestCardObjective      SetQuestCardObjective_API = nullptr;

tPause Pause_API = nullptr;
tStartMovieSequence StartMovieSequence_API = nullptr;
tFixMovieSequenceCamera FixMovieSequenceCamera_API = nullptr;
tPauseAllNonScriptedEntities PauseAllNonScriptedEntities_API = nullptr;
tSetReadableObjectTextTag          SetReadableObjectTextTag_API = nullptr;

tEntitySetTargetable           EntitySetTargetable_API = nullptr;
tEntityTeleportToThing         EntityTeleportToThing_API = nullptr;
tGetHealth                     GetHealth_API = nullptr;
tEntitySetAsDrawable           EntitySetAsDrawable_API = nullptr;
tGiveHeroObject                GiveHeroObject_API = nullptr;

// ADD THESE NEW DEFINITIONS
tEntitySetAsKillable           EntitySetAsKillable_API = nullptr;
tEntitySetOpinionReactionMask  EntitySetOpinionReactionMask_API = nullptr;
tSetThingHasInformation        SetThingHasInformation_API = nullptr;
tEntitySetFacingAngleTowardsThing EntitySetFacingAngleTowardsThing_API = nullptr;
tGiveHeroYesNoQuestion         GiveHeroYesNoQuestion_API = nullptr;
tMsgIsQuestionAnsweredYesOrNo  MsgIsQuestionAnsweredYesOrNo_API = nullptr;
tTakeObjectFromHero            TakeObjectFromHero_API = nullptr;
tGiveHeroGold                  GiveHeroGold_API = nullptr;
tGiveHeroMorality              GiveHeroMorality_API = nullptr;
tGiveHeroExperience            GiveHeroExperience_API = nullptr;
tClearThingHasInformation      ClearThingHasInformation_API = nullptr;
tFadeScreenOut                 FadeScreenOut_API = nullptr;
tFadeScreenIn                  FadeScreenIn_API = nullptr;

// --- NEW AI CONTROL API DEFINITIONS ---
tEntitySetStategroupEnabled        EntitySetStategroupEnabled_API = nullptr;
tEntitySetAllStategroupsEnabled    EntitySetAllStategroupsEnabled_API = nullptr;
tEntitySetOpinionReactionsEnabled  EntitySetOpinionReactionsEnabled_API = nullptr;
tEntitySetDeedReactionsEnabled     EntitySetDeedReactionsEnabled_API = nullptr;
tDeactivateQuest               DeactivateQuest_API = nullptr;

tSetCreatureGeneratorsEnabled  SetCreatureGeneratorsEnabled_API = nullptr;
tIsObjectInThingsPossession    IsObjectInThingsPossession_API = nullptr;

// --- API Initialization Function Definition ---
void InitializeGameInterface(CGameScriptInterfaceBase* pInterface) {
    LogToFile("--- Initializing Game Interface API from VTable ---");
    if (!pInterface || !pInterface->pVTable) {
        LogToFile("!!! CRITICAL: CGameScriptInterface pointer or VTable is null! API not initialized. !!!");
        return;
    }

    void** pVTable = pInterface->pVTable;

    // --- Batches 1-4 ---
    Destructor_API = (tDestructor)pVTable[0];
    Error_API = (tError)pVTable[1];
    TraceMessage_API = (tTraceMessage)pVTable[2];
    Validate_API = (tValidate)pVTable[3];
    SetDebugCameraType_API = (tSetDebugCameraType)pVTable[4];
    DeactivateBoastUi_API = (tDeactivateBoastUi)pVTable[5];
    IsXbox_API = (tIsXbox)pVTable[6];
    NewScriptFrame_API = (tNewScriptFrame)pVTable[7];
    StartScriptingEntity_API = (tStartScriptingEntity)pVTable[8];
    IsEntityUnderScriptedControl_API = (tIsEntityUnderScriptedControl)pVTable[9];
    IsActiveThreadTerminating_API = (tIsActiveThreadTerminating)pVTable[10];
    IsLevelLoaded_API = (tIsLevelLoaded)pVTable[11];
    IsRegionLoaded_API = (tIsRegionLoaded)pVTable[12];
    IsRegionLoadedAndPreloaded_API = (tIsRegionLoadedAndPreloaded)pVTable[13];
    IsRegionDefLoaded_API = (tIsRegionDefLoaded)pVTable[14];
    GetRegionName_API = (tGetRegionName)pVTable[15];
    MsgIsLevelLoaded_API = (tMsgIsLevelLoaded)pVTable[16];
    MsgIsLevelUnloaded_API = (tMsgIsLevelUnloaded)pVTable[17];
    MsgOnLevelLoaded_API = (tMsgOnLevelLoaded)pVTable[18];
    MsgOnLevelUnloaded_API = (tMsgOnLevelUnloaded)pVTable[19];
    MsgIsRegionLoaded_API = (tMsgIsRegionLoaded)pVTable[20];
    MsgIsRegionUnloaded_API = (tMsgIsRegionUnloaded)pVTable[21];
    MsgOnRegionLoaded_API = (tMsgOnRegionLoaded)pVTable[22];
    MsgOnRegionUnloaded_API = (tMsgOnRegionUnloaded)pVTable[23];
    MsgOnRegionPreunload_API = (tMsgOnRegionPreunload)pVTable[24];
    MsgOnQuestCompleted_API = (tMsgOnQuestCompleted)pVTable[25];
    MsgOnAnyQuestCompleted_API = (tMsgOnAnyQuestCompleted)pVTable[26];
    MsgOnQuestFailed_API = (tMsgOnQuestFailed)pVTable[27];
    MsgOnQuestCompletedBeforeScreenShown_API = (tMsgOnQuestCompletedBeforeScreenShown)pVTable[28];
    MsgOnQuestFailedBeforeScreenShown_API = (tMsgOnQuestFailedBeforeScreenShown)pVTable[29];
    MsgOnQuestAccepted_API = (tMsgOnQuestAccepted)pVTable[30];
    MsgOnFeatAccepted_API = (tMsgOnFeatAccepted)pVTable[31];
    MsgIsBoastMade_API = (tMsgIsBoastMade)pVTable[32];
    MsgOnHeroCastSpell_API = (tMsgOnHeroCastSpell)pVTable[52];
    MsgOnHeroPickedPocket_API = (tMsgOnHeroPickedPocket)pVTable[53];
    MsgOnHeroPickedLock_API = (tMsgOnHeroPickedLock)pVTable[54];
    MsgOnFishingGameFinished_API = (tMsgOnFishingGameFinished)pVTable[55];
    MsgOnTavernGameFinished_API = (tMsgOnTavernGameFinished)pVTable[56];
    MsgOnHeroRewardedWithItemsFrom_API = (tMsgOnHeroRewardedWithItemsFrom)pVTable[57];
    MsgOnChestOpeningCancelled_API = (tMsgOnChestOpeningCancelled)pVTable[58];
    DontPopulateNextLoadedRegion_API = (tDontPopulateNextLoadedRegion)pVTable[59];
    GetWanderingPopulationScriptDefNameInCurrentRegion_API = (tGetWanderingPopulationScriptDefNameInCurrentRegion)pVTable[60];
    GetWanderingPopulationScriptDefNameInRegion_API = (tGetWanderingPopulationScriptDefNameInRegion)pVTable[61];
    IsHeroAllowedHenchmenInCurrentRegion_API = (tIsHeroAllowedHenchmenInCurrentRegion)pVTable[62];
    IsHeroAllowedHenchmenInRegion_API = (tIsHeroAllowedHenchmenInRegion)pVTable[63];
    PostAddScriptedEntities_API = (tPostAddScriptedEntities)pVTable[64];
    IsPlayerHoldingUnsheatheRangedWeaponButton_API = (tIsPlayerHoldingUnsheatheRangedWeaponButton)pVTable[65];
    IsPlayerHoldingLockTargetButton_API = (tIsPlayerHoldingLockTargetButton)pVTable[66];
    IsPlayerHoldingFireRangedWeaponButton_API = (tIsPlayerHoldingFireRangedWeaponButton)pVTable[67];
    IsPlayerHoldingFirstPersonTargetingButton_API = (tIsPlayerHoldingFirstPersonTargetingButton)pVTable[68];
    IsHeroInProjectileWeaponMode_API = (tIsHeroInProjectileWeaponMode)pVTable[69];
    GetHero_API = (tGetHero)pVTable[70];
    GetHeroTargetedThing_API = (tGetHeroTargetedThing)pVTable[71];
    GetThingWithScriptName_ByName_API = (tGetThingWithScriptName1)pVTable[72];
    GetThingWithScriptName_ByNameAndRegion_API = (tGetThingWithScriptName2)pVTable[73];
    GetRandomThingWithScriptName_API = (tGetRandomThingWithScriptName)pVTable[74];
    GetAllThingsWithScriptName_API = (tGetAllThingsWithScriptName)pVTable[75];
    GetAllCreaturesInAreaWithScriptName_API = (tGetAllCreaturesInAreaWithScriptName)pVTable[76];
    GetNearestWithScriptName_API = (tGetNearestWithScriptName)pVTable[77];
    GetFurthestWithScriptName_API = (tGetFurthestWithScriptName)pVTable[78];
    GetAllThingsWithDefNameByDistanceFrom_API = (tGetAllThingsWithDefNameByDistanceFrom)pVTable[79];
    GetAllThingsWithDefName_API = (tGetAllThingsWithDefName)pVTable[80];
    GetNearestWithDefName_API = (tGetNearestWithDefName)pVTable[81];
    GetFurthestWithDefName_API = (tGetFurthestWithDefName)pVTable[82];
    GetThingWithUID_API = (tGetThingWithUID)pVTable[83];
    GetAllCreaturesExcludingHero_API = (tGetAllCreaturesExcludingHero)pVTable[84];
    GetAllThingsInLevel_API = (tGetAllThingsInLevel)pVTable[85];
    IsThingWithThisUIDAlive_API = (tIsThingWithThisUIDAlive)pVTable[86];
    RegisterTimer_API = (tRegisterTimer)pVTable[87];
    DeregisterTimer_API = (tDeregisterTimer)pVTable[88];
    SetTimer_API = (tSetTimer)pVTable[89];
    GetTimer_API = (tGetTimer)pVTable[90];
    CreateCreature_API = (tCreateCreature)pVTable[91];
    CreateCreatureNearby_API = (tCreateCreatureNearby)pVTable[92];
    CreateCreatureOnEntity_API = (tCreateCreatureOnEntity)pVTable[93];
    TurnCreatureInto_API = (tTurnCreatureInto)pVTable[94];
    SetCreatureCreationDelayFrames_API = (tSetCreatureCreationDelayFrames)pVTable[95];
    ResetCreatureCreationDelayFrames_API = (tResetCreatureCreationDelayFrames)pVTable[96];
    CreateObject_WithRotation_API = (tCreateObject1)pVTable[97];
    CreateObject_NoRotation_API = (tCreateObject2)pVTable[98];
    CreateObjectOnEntity_API = (tCreateObjectOnEntity)pVTable[99];

    // --- Batch 5 ---
    CreateEffect_AtPosition_API = (tCreateEffect1)pVTable[100]; // 0x190
    CreateEffect_OnThing_API = (tCreateEffect2)pVTable[101]; // 0x194
    CreateLight_API = (tCreateLight)pVTable[102]; // 0x198
    CreateExperienceOrb_API = (tCreateExperienceOrb)pVTable[103]; // 0x19C
    CreateExplosion_API = (tCreateExplosion)pVTable[104]; // 0x1A0
    CreatePhysicalBarrier_API = (tCreatePhysicalBarrier)pVTable[105]; // 0x1A4
    CreateRumble_API = (tCreateRumble)pVTable[106]; // 0x1A8
    ClearAllRumbles_API = (tClearAllRumbles)pVTable[107]; // 0x1AC
    RemoveThing_API = (tRemoveThing)pVTable[108]; // 0x1B0
    ShowOnScreenMessage_WithFont_API = (tShowOnScreenMessage1)pVTable[109]; // 0x1B4
    ShowOnScreenMessage_WithTexture_API = (tShowOnScreenMessage2)pVTable[110]; // 0x1B8
    ShowMessageAndSuspend_API = (tShowOnScreenMessage3)pVTable[111]; // 0x1BC

    GiveHeroObject_API = (tGiveHeroObject)pVTable[121];
    IsObjectInThingsPossession_API = (tIsObjectInThingsPossession)pVTable[184]; // 0x2E0

    GetHealth_API = (tGetHealth)pVTable[264];
    AddQuestRegion_API = (tAddQuestRegion)pVTable[271]; // 0x43C
    ActivateQuest_API = (tActivateQuest)pVTable[276];   // 0x450
    DeactivateQuest_API = (tDeactivateQuest)pVTable[280]; // 0x460
    AddQuestCard_API = (tAddQuestCard)pVTable[292];     // 0x490
    GiveHeroQuestCardDirectly_API = (tGiveHeroQuestCardDirectly)pVTable[295]; // 0x49C
    SetQuestCardObjective_API = (tSetQuestCardObjective)pVTable[296];   // 0x4A0
    SetQuestCardGoldReward_API = (tSetQuestCardGoldReward)pVTable[297]; // 0x4A4
    SetQuestCardRenownReward_API = (tSetQuestCardRenownReward)pVTable[298]; // 0x4A8
    KickOffQuestStartScreen_API = (tKickOffQuestStartScreen)pVTable[309]; // 0x4D4

    // ** THE FIX **
    // The function at vtable index 321 (offset 0x504) is the one we need.
    // Based on the assembly, its name is likely 'CompleteQuest' or similar. We've
    // named it 'CompleteQuest_API' for clarity.
    CompleteQuest_API = (tCompleteQuest)pVTable[321]; // 0x504

    StartMovieSequence_API = (tStartMovieSequence)pVTable[370];         // 0x5C8
    FixMovieSequenceCamera_API = (tFixMovieSequenceCamera)pVTable[371]; // 0x5CC
    Pause_API = (tPause)pVTable[376];                                   // 0x5E0
    PauseAllNonScriptedEntities_API = (tPauseAllNonScriptedEntities)pVTable[379]; // 0x5EC

    EntityAttachToScript_API = (tEntityAttachToScript)pVTable[465]; // 0x744
    EntitySetTargetable_API = (tEntitySetTargetable)pVTable[469];
    EntityTeleportToThing_API = (tEntityTeleportToThing)pVTable[472];   // 0x760
    EntitySetAsDrawable_API = (tEntitySetAsDrawable)pVTable[511];       // 0x7FC

    SetCreatureGeneratorsEnabled_API = (tSetCreatureGeneratorsEnabled)pVTable[558]; // 0x8B8
    // Offsets are calculated from the start of the VTable (Address / 4)
    EntitySetStategroupEnabled_API = (tEntitySetStategroupEnabled)pVTable[590];          // Offset 0x938
    EntitySetAllStategroupsEnabled_API = (tEntitySetAllStategroupsEnabled)pVTable[591];    // Offset 0x93C
    EntitySetOpinionReactionsEnabled_API = (tEntitySetOpinionReactionsEnabled)pVTable[594];// Offset 0x948
    EntitySetDeedReactionsEnabled_API = (tEntitySetDeedReactionsEnabled)pVTable[595];      // Offset 0x94C

    GetActiveQuestName_API = (tGetActiveQuestName)pVTable[655];   // 0xA3C

    SetReadableObjectTextTag_API = (tSetReadableObjectTextTag)pVTable[714]; // Offset 0xB28


    MsgIsQuestionAnsweredYesOrNo_API = (tMsgIsQuestionAnsweredYesOrNo)pVTable[39]; // 0x9C
    GiveHeroYesNoQuestion_API = (tGiveHeroYesNoQuestion)pVTable[114]; // 0x1C8
    GiveHeroObject_API = (tGiveHeroObject)pVTable[121]; // 0x1E4
    TakeObjectFromHero_API = (tTakeObjectFromHero)pVTable[125]; // 0x1F4
    GiveHeroGold_API = (tGiveHeroGold)pVTable[126]; // 0x1F8
    GiveHeroExperience_API = (tGiveHeroExperience)pVTable[128]; // 0x200
    GiveHeroMorality_API = (tGiveHeroMorality)pVTable[156]; // 0x270
    GetHealth_API = (tGetHealth)pVTable[264]; // 0x420
    SetThingHasInformation_API = (tSetThingHasInformation)pVTable[360]; // 0x5A0
    ClearThingHasInformation_API = (tClearThingHasInformation)pVTable[361]; // 0x5A4
    FadeScreenOut_API = (tFadeScreenOut)pVTable[373]; // 0x5D4
    FadeScreenIn_API = (tFadeScreenIn)pVTable[374]; // 0x5D8
    EntitySetTargetable_API = (tEntitySetTargetable)pVTable[469]; // 0x754
    EntityTeleportToThing_API = (tEntityTeleportToThing)pVTable[472]; // 0x760
    EntitySetFacingAngleTowardsThing_API = (tEntitySetFacingAngleTowardsThing)pVTable[475]; // 0x76C
    EntitySetAsKillable_API = (tEntitySetAsKillable)pVTable[517]; // 0x814
    EntitySetAsDrawable_API = (tEntitySetAsDrawable)pVTable[511]; // 0x7FC
    EntitySetOpinionReactionMask_API = (tEntitySetOpinionReactionMask)pVTable[611]; // 0x98C

    LogToFile("--- Game Interface API (All Batches) Initialized Successfully ---");
}