#pragma once
#include "FableAPI.h" 
#include <vector> // Required for MsgGetThingsKilled

// --- Forward Declarations for Game Types ---
struct CScriptThing;
struct CThing;
struct C3DVector;
enum EAIStateGroupType;
enum EScriptAIPriority;
enum EHeroAbility;
enum EXboxControllerButton;


// --- Typedefs for all CScriptThing Member Functions ---

typedef void* (__thiscall* tCScriptThing_Destructor)(CScriptThing* This, unsigned int flags);
typedef const CCharString* (__thiscall* tCScriptThing_GetName)(CScriptThing* This);
typedef CCharString* (__thiscall* tCScriptThing_GetDefName)(CScriptThing* This, CCharString* pResult);
typedef CCharString* (__thiscall* tCScriptThing_GetDataString)(CScriptThing* This, CCharString* pResult);
typedef void(__thiscall* tCScriptThing_SetDataString)(CScriptThing* This, const CCharString* pDataString);
typedef C3DVector* (__thiscall* tCScriptThing_GetFocalPos)(CScriptThing* This, C3DVector* pResult);
typedef const C3DVector* (__thiscall* tCScriptThing_GetPos)(CScriptThing* This);
typedef C3DVector* (__thiscall* tCScriptThing_GetHomePos)(CScriptThing* This, C3DVector* pResult);
typedef CCharString* (__thiscall* tCScriptThing_GetCurrentMapName)(CScriptThing* This, CCharString* pResult);
typedef CCharString* (__thiscall* tCScriptThing_GetHomeMapName)(CScriptThing* This, CCharString* pResult);
typedef float(__thiscall* tCScriptThing_GetAngleXY)(CScriptThing* This);
typedef CThing* (__thiscall* tCScriptThing_GetPThing)(CScriptThing* This);
typedef unsigned __int64(__thiscall* tCScriptThing_GetPThingUniqueID)(CScriptThing* This);
typedef EAIStateGroupType(__thiscall* tCScriptThing_GetCurrentStateGroupType)(CScriptThing* This);
typedef EScriptAIPriority(__thiscall* tCScriptThing_GetCurrentScriptPriority)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsSneaking)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsAwareOfHero)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgIsTriggeredBy)(CScriptThing* This, const CCharString* pTriggerName);
typedef bool(__thiscall* tCScriptThing_MsgIsKilledBy)(CScriptThing* This, const CCharString* pKillerName);
typedef CScriptThing* (__thiscall* tCScriptThing_MsgWhoKilledMe)(CScriptThing* This, CScriptThing* pResult);
typedef bool(__thiscall* tCScriptThing_MsgIsUsedBy)(CScriptThing* This, const CCharString* pUserName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitBy)(CScriptThing* This, const CCharString* pHitterName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitByWithFlourish)(CScriptThing* This, const CCharString* pHitterName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitByWithDecapitate)(CScriptThing* This, const CCharString* pHitterName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitByWithWeapon)(CScriptThing* This, const CCharString* pHitterName, const CCharString* pWeaponName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitByWithProjectileWeapon)(CScriptThing* This, const CCharString* pHitterName, float* pOutDamage);
typedef CScriptThing* (__thiscall* tCScriptThing_MsgWhoHitMe)(CScriptThing* This, CScriptThing* pResult);
typedef bool(__thiscall* tCScriptThing_MsgIsTalkedToBy)(CScriptThing* This, const CCharString* pTalkerName);
typedef CScriptThing* (__thiscall* tCScriptThing_MsgWhoTalkedToMe)(CScriptThing* This, CScriptThing* pResult);
typedef bool(__thiscall* tCScriptThing_MsgExpressionPerformedTo)(CScriptThing* This, CCharString* pOutExpressionName);
typedef CScriptThing* (__thiscall* tCScriptThing_MsgWhoExpressedToMe)(CScriptThing* This, CScriptThing* pResult);
typedef int(__thiscall* tCScriptThing_MsgHowLongWasExpressionPerformed)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgIsKnockedOutBy)(CScriptThing* This, const CCharString* pName);
typedef CScriptThing* (__thiscall* tCScriptThing_MsgWhoKnockedMeOut)(CScriptThing* This, CScriptThing* pResult);
typedef bool(__thiscall* tCScriptThing_MsgReceivedMoney)(CScriptThing* This, int* pOutAmount);
typedef bool(__thiscall* tCScriptThing_MsgIsPresentedWithItem)(CScriptThing* This, CCharString* pOutItemName);
typedef bool(__thiscall* tCScriptThing_MsgReceivedInventoryItem)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgPerformedSpecialAbility)(CScriptThing* This, EHeroAbility ability);
typedef bool(__thiscall* tCScriptThing_MsgPerformedAnySpecialAbility)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgPerformedAnyAggressiveSpecialAbility)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgPerformedAnyNonAggressiveSpecialAbility)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgIsHitBySpecialAbilityFrom)(CScriptThing* This, EHeroAbility ability, const CCharString* pSourceName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitByAnySpecialAbilityFrom)(CScriptThing* This, const CCharString* pSourceName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitByAnyAggressiveSpecialAbilityFrom)(CScriptThing* This, const CCharString* pSourceName);
typedef bool(__thiscall* tCScriptThing_MsgIsHitByAnyNonAggressiveSpecialAbilityFrom)(CScriptThing* This, const CCharString* pSourceName);
typedef bool(__thiscall* tCScriptThing_MsgOpenedChest)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgHitEnemyWithMeleeWeapon)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgHitFriendWithMeleeWeapon)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgHitEnemyWithRangedWeapon)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgHitFriendWithRangedWeapon)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgHitEnemyWithBareHands)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgHitFriendWithBareHands)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgAttackedWithMeleeWeaponWithoutHittingAnything)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgAttackedWithBareHandsWithoutHittingAnything)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgTalkedToAnyone)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgGetThingsKilled)(CScriptThing* This, std::vector<unsigned long>* pOutUIDs);
typedef bool(__thiscall* tCScriptThing_MsgPerformedFlourish)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgPerformedSuccessfulFlourish)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_MsgOnMoralityChanged)(CScriptThing* This, int* pOutNewMorality);
typedef bool(__thiscall* tCScriptThing_MsgOnCutSceneAnimEvent)(CScriptThing* This, CCharString* pOutEventName);
typedef bool(__thiscall* tCScriptThing_MsgIsKicked)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsUnconscious)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsUsable)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsBeingCarriedBy)(CScriptThing* This, const CCharString* pCarrierName);
typedef bool(__thiscall* tCScriptThing_IsOpenDoor)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsSummonedCreature)(CScriptThing* This);
typedef void(__thiscall* tCScriptThing_SetAsUsable)(CScriptThing* This, bool bIsUsable);
typedef void(__thiscall* tCScriptThing_SetFriendsWithEverythingFlag)(CScriptThing* This, bool bIsFriends);
typedef bool(__thiscall* tCScriptThing_GetActivationTriggerStatus)(CScriptThing* This);
typedef void(__thiscall* tCScriptThing_SetActivationTriggerStatus)(CScriptThing* This, bool bIsActive);
typedef void(__thiscall* tCScriptThing_SetToKillOnLevelUnload)(CScriptThing* This, bool bShouldKill);
typedef void(__thiscall* tCScriptThing_UpdateThingAttachment)(CScriptThing* This);
typedef void(__thiscall* tCScriptThing_IncrementScriptCounter)(CScriptThing* This);
typedef void(__thiscall* tCScriptThing_DecrementScriptCounter)(CScriptThing* This);
typedef int(__thiscall* tCScriptThing_GetScriptCounter)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsAlive)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsDead)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsNull)(CScriptThing* This);
typedef bool(__thiscall* tCScriptThing_IsInputTypeWithButton)(CScriptThing* This, EXboxControllerButton button);


// --- The full CScriptThing VTable structure ---
struct CScriptThingVTable
{
    tCScriptThing_Destructor                                    Destructor;                                             // 0x00 (Index 0)
    tCScriptThing_GetName                                       GetName;                                                // 0x04 (Index 1)
    tCScriptThing_GetDefName                                    GetDefName;                                             // 0x08 (Index 2)
    tCScriptThing_GetDataString                                 GetDataString;                                          // 0x0C (Index 3)
    tCScriptThing_SetDataString                                 SetDataString;                                          // 0x10 (Index 4)
    tCScriptThing_GetFocalPos                                   GetFocalPos;                                            // 0x14 (Index 5)
    tCScriptThing_GetPos                                        GetPos;                                                 // 0x18 (Index 6)
    tCScriptThing_GetHomePos                                    GetHomePos;                                             // 0x1C (Index 7)
    tCScriptThing_GetCurrentMapName                             GetCurrentMapName;                                      // 0x20 (Index 8)
    tCScriptThing_GetHomeMapName                                GetHomeMapName;                                         // 0x24 (Index 9)
    tCScriptThing_GetAngleXY                                    GetAngleXY;                                             // 0x28 (Index 10)
    tCScriptThing_GetPThing                                     GetPThing;                                              // 0x2C (Index 11)
    tCScriptThing_GetPThingUniqueID                             GetPThingUniqueID;                                      // 0x30 (Index 12)
    tCScriptThing_GetCurrentStateGroupType                      GetCurrentStateGroupType;                               // 0x34 (Index 13)
    tCScriptThing_GetCurrentScriptPriority                      GetCurrentScriptPriority;                               // 0x38 (Index 14)
    tCScriptThing_IsSneaking                                    IsSneaking;                                             // 0x3C (Index 15)
    tCScriptThing_IsAwareOfHero                                 IsAwareOfHero;                                          // 0x40 (Index 16)
    tCScriptThing_MsgIsTriggeredBy                              MsgIsTriggeredBy;                                       // 0x44 (Index 17)
    tCScriptThing_MsgIsKilledBy                                 MsgIsKilledBy;                                          // 0x48 (Index 18)
    tCScriptThing_MsgWhoKilledMe                                MsgWhoKilledMe;                                         // 0x4C (Index 19)
    tCScriptThing_MsgIsUsedBy                                   MsgIsUsedBy;                                            // 0x50 (Index 20)
    tCScriptThing_MsgIsHitBy                                    MsgIsHitBy;                                             // 0x54 (Index 21)
    tCScriptThing_MsgIsHitByWithFlourish                        MsgIsHitByWithFlourish;                                 // 0x58 (Index 22)
    tCScriptThing_MsgIsHitByWithDecapitate                      MsgIsHitByWithDecapitate;                               // 0x5C (Index 23)
    tCScriptThing_MsgIsHitByWithWeapon                          MsgIsHitByWithWeapon;                                   // 0x60 (Index 24)
    tCScriptThing_MsgIsHitByWithProjectileWeapon                MsgIsHitByWithProjectileWeapon;                         // 0x64 (Index 25)
    tCScriptThing_MsgWhoHitMe                                   MsgWhoHitMe;                                            // 0x68 (Index 26)
    tCScriptThing_MsgIsTalkedToBy                               MsgIsTalkedToBy;                                        // 0x6C (Index 27)
    tCScriptThing_MsgWhoTalkedToMe                              MsgWhoTalkedToMe;                                       // 0x70 (Index 28)
    tCScriptThing_MsgExpressionPerformedTo                      MsgExpressionPerformedTo;                               // 0x74 (Index 29)
    tCScriptThing_MsgWhoExpressedToMe                           MsgWhoExpressedToMe;                                    // 0x78 (Index 30)
    tCScriptThing_MsgHowLongWasExpressionPerformed              MsgHowLongWasExpressionPerformed;                       // 0x7C (Index 31)
    tCScriptThing_MsgIsKnockedOutBy                             MsgIsKnockedOutBy;                                      // 0x80 (Index 32)
    tCScriptThing_MsgWhoKnockedMeOut                            MsgWhoKnockedMeOut;                                     // 0x84 (Index 33)
    tCScriptThing_MsgReceivedMoney                              MsgReceivedMoney;                                       // 0x88 (Index 34)
    tCScriptThing_MsgIsPresentedWithItem                        MsgIsPresentedWithItem;                                 // 0x8C (Index 35)
    tCScriptThing_MsgReceivedInventoryItem                      MsgReceivedInventoryItem;                               // 0x90 (Index 36)
    tCScriptThing_MsgPerformedSpecialAbility                    MsgPerformedSpecialAbility;                             // 0x94 (Index 37)
    tCScriptThing_MsgPerformedAnySpecialAbility                 MsgPerformedAnySpecialAbility;                          // 0x98 (Index 38)
    tCScriptThing_MsgPerformedAnyAggressiveSpecialAbility       MsgPerformedAnyAggressiveSpecialAbility;                // 0x9C (Index 39)
    tCScriptThing_MsgPerformedAnyNonAggressiveSpecialAbility    MsgPerformedAnyNonAggressiveSpecialAbility;             // 0xA0 (Index 40)
    tCScriptThing_MsgIsHitBySpecialAbilityFrom                  MsgIsHitBySpecialAbilityFrom;                           // 0xA4 (Index 41)
    tCScriptThing_MsgIsHitByAnySpecialAbilityFrom               MsgIsHitByAnySpecialAbilityFrom;                        // 0xA8 (Index 42)
    tCScriptThing_MsgIsHitByAnyAggressiveSpecialAbilityFrom     MsgIsHitByAnyAggressiveSpecialAbilityFrom;              // 0xAC (Index 43)
    tCScriptThing_MsgIsHitByAnyNonAggressiveSpecialAbilityFrom  MsgIsHitByAnyNonAggressiveSpecialAbilityFrom;           // 0xB0 (Index 44)
    tCScriptThing_MsgOpenedChest                                MsgOpenedChest;                                         // 0xB4 (Index 45)
    tCScriptThing_MsgHitEnemyWithMeleeWeapon                    MsgHitEnemyWithMeleeWeapon;                             // 0xB8 (Index 46)
    tCScriptThing_MsgHitFriendWithMeleeWeapon                   MsgHitFriendWithMeleeWeapon;                            // 0xBC (Index 47)
    tCScriptThing_MsgHitEnemyWithRangedWeapon                   MsgHitEnemyWithRangedWeapon;                            // 0xC0 (Index 48)
    tCScriptThing_MsgHitFriendWithRangedWeapon                  MsgHitFriendWithRangedWeapon;                           // 0xC4 (Index 49)
    tCScriptThing_MsgHitEnemyWithBareHands                      MsgHitEnemyWithBareHands;                               // 0xC8 (Index 50)
    tCScriptThing_MsgHitFriendWithBareHands                     MsgHitFriendWithBareHands;                              // 0xCC (Index 51)
    tCScriptThing_MsgAttackedWithMeleeWeaponWithoutHittingAnything MsgAttackedWithMeleeWeaponWithoutHittingAnything;    // 0xD0 (Index 52)
    tCScriptThing_MsgAttackedWithBareHandsWithoutHittingAnything MsgAttackedWithBareHandsWithoutHittingAnything;        // 0xD4 (Index 53)
    tCScriptThing_MsgTalkedToAnyone                             MsgTalkedToAnyone;                                      // 0xD8 (Index 54)
    tCScriptThing_MsgGetThingsKilled                            MsgGetThingsKilled;                                     // 0xDC (Index 55)
    tCScriptThing_MsgPerformedFlourish                          MsgPerformedFlourish;                                   // 0xE0 (Index 56)
    tCScriptThing_MsgPerformedSuccessfulFlourish                MsgPerformedSuccessfulFlourish;                         // 0xE4 (Index 57)
    tCScriptThing_MsgOnMoralityChanged                          MsgOnMoralityChanged;                                   // 0xE8 (Index 58)
    tCScriptThing_MsgOnCutSceneAnimEvent                        MsgOnCutSceneAnimEvent;                                 // 0xEC (Index 59)
    tCScriptThing_MsgIsKicked                                   MsgIsKicked;                                            // 0xF0 (Index 60)
    tCScriptThing_IsUnconscious                                 IsUnconscious;                                          // 0xF4 (Index 61)
    tCScriptThing_IsUsable                                      IsUsable;                                               // 0xF8 (Index 62)
    tCScriptThing_IsBeingCarriedBy                              IsBeingCarriedBy;                                       // 0xFC (Index 63)
    tCScriptThing_IsOpenDoor                                    IsOpenDoor;                                             // 0x100 (Index 64)
    tCScriptThing_IsSummonedCreature                            IsSummonedCreature;                                     // 0x104 (Index 65)
    tCScriptThing_SetAsUsable                                   SetAsUsable;                                            // 0x108 (Index 66)
    tCScriptThing_SetFriendsWithEverythingFlag                  SetFriendsWithEverythingFlag;                           // 0x10C (Index 67)
    tCScriptThing_GetActivationTriggerStatus                    GetActivationTriggerStatus;                             // 0x110 (Index 68)
    tCScriptThing_SetActivationTriggerStatus                    SetActivationTriggerStatus;                             // 0x114 (Index 69)
    tCScriptThing_SetToKillOnLevelUnload                        SetToKillOnLevelUnload;                                 // 0x118 (Index 70)
    tCScriptThing_UpdateThingAttachment                         UpdateThingAttachment;                                  // 0x11C (Index 71)
    tCScriptThing_IncrementScriptCounter                        IncrementScriptCounter;                                 // 0x120 (Index 72)
    tCScriptThing_DecrementScriptCounter                        DecrementScriptCounter;                                 // 0x124 (Index 73)
    tCScriptThing_GetScriptCounter                              GetScriptCounter;                                       // 0x128 (Index 74)
    tCScriptThing_IsAlive                                       IsAlive;                                                // 0x12C (Index 75)
    tCScriptThing_IsDead                                        IsDead;                                                 // 0x130 (Index 76)
    tCScriptThing_IsNull                                        IsNull;                                                 // 0x134 (Index 77)
    tCScriptThing_IsInputTypeWithButton                         IsInputTypeWithButton;                                  // 0x138 (Index 78)
};

// Forward declarations
struct CScriptThing;
struct C3DVector;
struct CScriptGameResourceObjectScriptedThingBase;

enum ETextGroupSelectionMethod {
    GROUP_SELECT_FIRST = 0,
    GROUP_SELECT_RANDOM = 1,
    GROUP_SELECT_RANDOM_NO_REPEAT = 2,
    GROUP_SELECT_SEQUENTIAL = 3
};

enum EScriptEntityMoveType {
    SCRIPT_ENTITY_MOVE_WALK = 0,
    SCRIPT_ENTITY_MOVE_RUN = 1,
    SCRIPT_ENTITY_MOVE_SPRINT = 2
};

// The complete VTable for CScriptGameResourceObjectScriptedThingBase (sizeof=0x78 / 30 functions)
struct CScriptGameResourceObjectScriptedThingBaseVTable {
    void(__thiscall* Destructor)(CScriptGameResourceObjectScriptedThingBase* This);                                                                                           // 0x00 (Index 0)
    void(__thiscall* Validate)(CScriptGameResourceObjectScriptedThingBase* This);                                                                                             // 0x04 (Index 1)
    void(__thiscall* SummonerLightningOrbAttackTarget)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pTarget);                                       // 0x08 (Index 2)
    void(__thiscall* FireProjectileWeaponAtTarget)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pTarget);                                           // 0x0C (Index 3)
    void(__thiscall* MoveToPosition)(CScriptGameResourceObjectScriptedThingBase* This, const C3DVector* pPos, float radius, EScriptEntityMoveType moveType, bool b1, bool b2); // 0x10 (Index 4)
    void(__thiscall* MoveToThing)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pThing, float radius, EScriptEntityMoveType moveType, bool b1, bool b2, bool b3, bool b4); // 0x14 (Index 5)
    void(__thiscall* FollowPreCalculatedRoute)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pRoute, EScriptEntityMoveType moveType, bool b1, bool b2); // 0x18 (Index 6)
    void(__thiscall* FollowThing)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pThing, float distance, bool b1);                                    // 0x1C (Index 7)
    void(__thiscall* StopFollowingThing)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pThing);                                                      // 0x20 (Index 8)
    bool(__thiscall* IsFollowActionRunning)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pThing);                                                   // 0x24 (Index 9)
    void(__thiscall* ClearCommands)(CScriptGameResourceObjectScriptedThingBase* This);                                                                                       // 0x28 (Index 10)
    void(__thiscall* WaitWhilePerformingTasks)(CScriptGameResourceObjectScriptedThingBase* This);                                                                            // 0x2C (Index 11)
    CScriptThing* (__thiscall* GetScriptThing)(CScriptGameResourceObjectScriptedThingBase* This, CScriptThing* pResult);                                                      // 0x30 (Index 12)
    void(__thiscall* Speak)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pTarget, const char* dialogueKey, ETextGroupSelectionMethod method, bool b1, bool b2, bool b3); // 0x34 (Index 13)
    void(__thiscall* SpeakWithID)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pTarget, unsigned int dialogueID, ETextGroupSelectionMethod method, bool b1, bool b2, bool b3); // 0x38 (Index 14)
    void(__thiscall* AskHeroQuestion)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pHero, const char* questionKey, const CCharString* pOption1, const CCharString* pOption2, const CCharString* pOption3, bool b1, bool b2); // 0x3C (Index 15)
    void(__thiscall* Converse)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptGameResourceObjectScriptedThingBase* pOther, const char* dialogueKey);        // 0x40 (Index 16)
    void(__thiscall* PerformExpression)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptThing* pTarget, const CCharString* pExpressionName);                 // 0x44 (Index 17)
    void(__thiscall* PlayAnimation)(CScriptGameResourceObjectScriptedThingBase* This, const CCharString* pAnimName, bool b1, bool b2, bool b3, bool b4, bool b5, bool b6, bool b7); // 0x48 (Index 18)
    void(__thiscall* PlayCombatAnimation)(CScriptGameResourceObjectScriptedThingBase* This, const CCharString* pAnimName, bool b1, bool b2, bool b3, bool b4, bool b5, bool b6); // 0x4C (Index 19)
    void(__thiscall* PlayLoopingAnimation)(CScriptGameResourceObjectScriptedThingBase* This, const CCharString* pAnimName, int loopCount, bool b1, bool b2, bool b3, bool b4, bool b5, bool b6, bool b7); // 0x50 (Index 20)
    void(__thiscall* ClearAllActions)(CScriptGameResourceObjectScriptedThingBase* This);                                                                                     // 0x54 (Index 21)
    void(__thiscall* ClearAllActionsIncludingLoopingAnimations)(CScriptGameResourceObjectScriptedThingBase* This);                                                          // 0x58 (Index 22)
    void(__thiscall* MoveToAndPickUpGenericBox)(CScriptGameResourceObjectScriptedThingBase* This, CScriptThing* pBox, EScriptEntityMoveType moveType, bool b1);            // 0x5C (Index 23)
    void(__thiscall* DropGenericBox)(CScriptGameResourceObjectScriptedThingBase* This);                                                                                      // 0x60 (Index 24)
    void(__thiscall* UnsheatheWeapons)(CScriptGameResourceObjectScriptedThingBase* This);                                                                                    // 0x64 (Index 25)
    bool(__thiscall* IsPerformingScriptTask)(CScriptGameResourceObjectScriptedThingBase* This);                                                                             // 0x68 (Index 26)
    bool(__thiscall* IsFollowingThing)(CScriptGameResourceObjectScriptedThingBase* This);                                                                                    // 0x6C (Index 27)
    void(__thiscall* WaitForEntityToFinishPerformingTasks)(CScriptGameResourceObjectScriptedThingBase* This, const CScriptGameResourceObjectScriptedThingBase* pOther);    // 0x70 (Index 28)
    void(__thiscall* Wait)(CScriptGameResourceObjectScriptedThingBase* This, float seconds);                                                                                 // 0x74 (Index 29)
};