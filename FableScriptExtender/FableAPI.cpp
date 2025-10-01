#include "FableAPI.h"

// --- 1. Global Variable Definition ---
DWORD g_fableBase = 0;


// --- 2. Global Function Pointer Definitions ---
t_malloc                         Game_malloc = nullptr;
tCCharString_Constructor_Literal CCharString_Construct_Literal = nullptr;
tCCharString_Constructor_Copy    CCharString_Construct_Copy = nullptr;
tCCharString_Destructor          CCharString_Destroy = nullptr;
tCheckSection                    CheckSection = nullptr;
tAddScript                       AddScript = nullptr;
tSetScriptActiveStatus           SetScriptActiveStatus_Func = nullptr;
tCScriptBase_Constructor         CScriptBase_Construct = nullptr;
tCSpawnedFunc_Constructor        CSpawnedFunc_Construct = nullptr;
tAddSpawnedFunction              AddSpawnedFunction_func = nullptr;
void* pEmptyDataAlloc = nullptr;
tScriptAllocFunc                 pSunnyvaleDataAlloc_func = nullptr;

// --- NEW: Definition for the global script interface pointer ---
CGameScriptInterfaceBase** g_pDSTGame = nullptr;


// --- 3. API Initialization Function ---
void InitializeFableAPI() {
    LogToFile("--- Initializing Fable API Pointers ---");
    g_fableBase = (DWORD)GetModuleHandleA(NULL);
    if (!g_fableBase) {
        LogToFile("!!! CRITICAL: GetModuleHandleA failed! Can't initialize API. !!!");
        return;
    }

    std::stringstream ss;
    ss << "Module Base Address (g_fableBase): 0x" << std::hex << g_fableBase;
    LogToFile(ss.str());

    // Initialize all our pointers using the ASLR helper.
    Game_malloc = ASLR<t_malloc>(0xBFEA0E);
    CCharString_Construct_Literal = ASLR<tCCharString_Constructor_Literal>(0x99EBF0);
    CCharString_Construct_Copy = ASLR<tCCharString_Constructor_Copy>(0x99EC30);
    CCharString_Destroy = ASLR<tCCharString_Destructor>(0x99EAE0);
    CheckSection = ASLR<tCheckSection>(0xCB5AC0);
    AddScript = ASLR<tAddScript>(0xCB5C90);
    SetScriptActiveStatus_Func = ASLR<tSetScriptActiveStatus>(0xCBFAB8);
    CScriptBase_Construct = ASLR<tCScriptBase_Constructor>(0xCB8110);
    CSpawnedFunc_Construct = ASLR<tCSpawnedFunc_Constructor>(0xCDD450);
    AddSpawnedFunction_func = ASLR<tAddSpawnedFunction>(0xCB7E50);
    pEmptyDataAlloc = ASLR<void*>(0xCD4AC0);
    pSunnyvaleDataAlloc_func = ASLR<tScriptAllocFunc>(0xCDD550);

    // --- NEW: Get the address of the global pDSTGame pointer ---
    g_pDSTGame = ASLR<CGameScriptInterfaceBase**>(0x143E8F8);

    LogToFile("--- Fable API Pointers Initialized ---");
}
