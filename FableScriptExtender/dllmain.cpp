#include <windows.h>
#include <fstream>
#include <string>
#include <sstream>

// --- 0. Debugging Logger ---
void LogToFile(const std::string& message) {
    std::ofstream logfile("C:/Temp/FableQuestHook.log", std::ios_base::app);
    if (logfile.is_open()) {
        logfile << message << std::endl;
    }
}


// --- 1. Recreated Game Structures ---

// Forward-declare classes to resolve dependencies
class CGameScriptInterfaceBase;
struct MyCustomQuestScript;

// The interface to the game world. We only need its vtable pointer.
class CGameScriptInterfaceBase {
public:
    void** pVTable;
};

struct CScriptBase_Retail {
    void** pVTable;
    char unknown_padding[60];
};

// UPDATED CSpawnedFunc structure
struct CSpawnedFunc {
    void** pVTable;                    // Offset 0x00
    char unknown_padding1[48];         // Offset 0x04
    void* pThunkToMain;                // Offset 0x34 (52) - The "what to run" pointer
    MyCustomQuestScript* pOwnerScript; // Offset 0x38 (56)
}; // Total Size: 60 bytes (0x3C)

struct MyCustomQuestScript {
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    class CScriptDataBase* pData;

    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init_Stub();
    void OnPersist_Stub(void* pPersistContext);
};

struct CCharString {
    void* pStringData;
};

struct CScriptInfo {
    void* pAllocFunc;
    void* pAllocDataFunc;
    CCharString Name;
    int ID;
    bool MasterScript;
    char padding[3];
};

enum EScriptActiveStatus {
    ESAS_UNSTARTED = 0,
};


// --- 2. Typedefs for Game Functions ---
typedef void* (*t_malloc)(size_t size);
typedef void(__thiscall* tCCharString_Constructor_Literal)(CCharString* This, const char* string, int no_chars);
typedef void(__thiscall* tCCharString_Constructor_Copy)(CCharString* This, const CCharString* other);
typedef void(__thiscall* tCCharString_Destructor)(CCharString* This);
typedef void(__thiscall* tCheckSection)(void* This, CCharString name);
typedef void(__thiscall* tAddScript)(void* This, const CScriptInfo* script_info, CCharString section_name);
typedef void(__fastcall* tSetScriptActiveStatus)(const CCharString* script_name, EScriptActiveStatus new_status);
typedef void(__thiscall* tCScriptBase_Constructor)(CScriptBase_Retail* This);
typedef void(__thiscall* tCSpawnedFunc_Constructor)(CSpawnedFunc* This, const CCharString* name, int unknown_zero);
typedef void(__thiscall* tAddSpawnedFunction)(CScriptBase_Retail* This, CSpawnedFunc* pFunc, const CCharString* sectionName);
typedef void(__thiscall* tShowMessageAndSuspend)(CGameScriptInterfaceBase* This, const CCharString* pMessage, float duration);


// --- 3. Global Function Pointers & Variables ---
bool g_bInitialized = false;
DWORD g_fableBase = 0;
DWORD g_defaultFableBase = 0x400000;
DWORD jumpBackAddress = 0;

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


// --- 4. Helper Functions ---
template<typename T>
T ASLR(DWORD absoluteAddress) {
    return (T)(g_fableBase + (absoluteAddress - g_defaultFableBase));
}

template<typename T_Function>
inline void* GetMemberFunctionAddress(T_Function func) {
    union { T_Function func_ptr; void* void_ptr; } converter;
    converter.func_ptr = func;
    return converter.void_ptr;
}


// --- 5. Our Custom Quest Logic & VTable ---
void MyCustomQuestScript::Main() {
    LogToFile(">>> MyQuest_Main called! Displaying message in-game. <<<");
    try {
        if (!this->pInterface) {
            LogToFile("!!! ERROR: pInterface is null in MyQuest_Main. Cannot display message. !!!");
            return;
        }
        tShowMessageAndSuspend ShowMessage = (tShowMessageAndSuspend)this->pInterface->pVTable[111];
        CCharString messageStr = { 0 };
        CCharString_Construct_Literal(&messageStr, "No worrying the sheep!", -1);
        ShowMessage(this->pInterface, &messageStr, 10.0f);
        CCharString_Destroy(&messageStr);
        LogToFile("  - ShowMessageAndSuspend successfully called.");
    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN MyQuest_Main !!!!!!!!!!");
    }
}


void MyCustomQuestScript::RegisterMain() {
    LogToFile(">>> MyQuest_RegisterMain called! Setting up the main script thread. <<<");
    try {
        CSpawnedFunc* pSpawnedFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));
        if (pSpawnedFunc) {
            // Step 1: Call the game's constructor for the object.
            CCharString mainStr = { 0 };
            CCharString_Construct_Literal(&mainStr, "Main", -1);
            CSpawnedFunc_Construct(pSpawnedFunc, &mainStr, 0);
            CCharString_Destroy(&mainStr);

            // Step 2: THE FINAL FIX - Manually overwrite the vtable just like the game does.
            pSpawnedFunc->pVTable = (void**)ASLR<DWORD>(0x12F5C24);
            LogToFile("  - Manually set the CSpawnedFunc vtable.");

            // Step 3: Set the thunk that points to our Main function.
            pSpawnedFunc->pThunkToMain = (void*)ASLR<DWORD>(0xCDD440);
            LogToFile("  - Set the pThunkToMain pointer.");

            // Step 4: Set the owner and register the thread.
            pSpawnedFunc->pOwnerScript = this;
            CCharString classStr = { 0 };
            CCharString_Construct_Literal(&classStr, "Class", -1);
            AddSpawnedFunction_func(&this->base, pSpawnedFunc, &classStr);
            CCharString_Destroy(&classStr);
            LogToFile("  - Successfully created and registered 'Class' thread.");
        }
        LogToFile(">>> MyQuest_RegisterMain finished successfully. <<<");
    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN MyQuest_RegisterMain !!!!!!!!!!");
    }
}

void MyCustomQuestScript::Destructor(bool bDelete) { LogToFile(">>> MyQuest_Destructor called! <<<"); }
void MyCustomQuestScript::Init_Stub() { LogToFile(">>> MyQuest_Init_Stub called! <<<"); }
void MyCustomQuestScript::OnPersist_Stub(void* pCtx) { LogToFile(">>> MyQuest_OnPersist_Stub called! <<<"); }

void* g_MyCustomQuestVTable[] = {
    GetMemberFunctionAddress(&MyCustomQuestScript::Destructor),
    GetMemberFunctionAddress(&MyCustomQuestScript::RegisterMain),
    GetMemberFunctionAddress(&MyCustomQuestScript::Main),
    GetMemberFunctionAddress(&MyCustomQuestScript::Init_Stub),
    GetMemberFunctionAddress(&MyCustomQuestScript::OnPersist_Stub)
};


// --- 6. Initialization Function ---
MyCustomQuestScript* __fastcall MyCustomQuestAlloc(class CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface);

void InitializePointers() {
    LogToFile("--- Initializing Pointers ---");
    std::stringstream ss;
    ss << "Module Base Address (g_fableBase): 0x" << std::hex << g_fableBase;
    LogToFile(ss.str());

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
    jumpBackAddress = ASLR<DWORD>(0xCDB359);

    LogToFile("--- Pointers Initialized ---");
    g_bInitialized = true;
}


// --- 7. Custom Allocator & Script Registration ---
MyCustomQuestScript* __fastcall MyCustomQuestAlloc(class CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    LogToFile("--- MyCustomQuestAlloc called by the game engine! ---");
    MyCustomQuestScript* pQuestScript = (MyCustomQuestScript*)Game_malloc(sizeof(MyCustomQuestScript));
    if (!pQuestScript) {
        LogToFile("!!! CRITICAL: Game's malloc returned nullptr! !!!");
        return nullptr;
    }
    LogToFile(std::string("  1. Memory allocated via game's malloc at: 0x") + std::to_string((uintptr_t)pQuestScript));
    CScriptBase_Construct(&pQuestScript->base);
    LogToFile("  2. Original CScriptBase constructor called.");
    pQuestScript->pData = pData;
    pQuestScript->pInterface = pInterface;
    LogToFile("  3. Stored pData and pInterface.");
    pQuestScript->base.pVTable = g_MyCustomQuestVTable;
    LogToFile("  4. V-TABLE HIJACKED!");
    LogToFile("--- Custom script object created successfully. ---");
    return pQuestScript;
}

void RegisterMyNewScript() {
    if (!g_bInitialized) InitializePointers();
    LogToFile("--- RegisterMyNewScript started ---");
    void* pScriptInfoManager;
    __asm { mov pScriptInfoManager, esi }
    const char* newScriptName = "AeonScript";
    CCharString sectionStr = { 0 }, scriptNameStr = { 0 };
    CScriptInfo newScriptInfo = { 0 };
    CCharString_Construct_Literal(&sectionStr, "S_TTS2", -1);
    CheckSection(pScriptInfoManager, sectionStr);
    CCharString_Construct_Literal(&scriptNameStr, newScriptName, -1);
    CCharString_Construct_Copy(&newScriptInfo.Name, &scriptNameStr);
    newScriptInfo.ID = 1;
    newScriptInfo.MasterScript = false;
    newScriptInfo.pAllocFunc = &MyCustomQuestAlloc;
    newScriptInfo.pAllocDataFunc = pEmptyDataAlloc;
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);
    LogToFile("  - AddScript called.");
    CCharString_Destroy(&newScriptInfo.Name);
    CCharString_Destroy(&scriptNameStr);
    CCharString_Destroy(&sectionStr);
    CCharString scriptNameToSet = { 0 };
    CCharString_Construct_Literal(&scriptNameToSet, newScriptName, -1);
    SetScriptActiveStatus_Func(&scriptNameToSet, ESAS_UNSTARTED);
    LogToFile("  - SetScriptActiveStatus called.");
    CCharString_Destroy(&scriptNameToSet);
    LogToFile("--- RegisterMyNewScript finished ---");
}


// --- 8. The Naked Hook Function ---
void __declspec(naked) MyHook() {
    __asm {
        pushad
        sub esp, 28
        fstenv[esp]
        call RegisterMyNewScript
        fldenv[esp]
        add esp, 28
        popad
        pop edi
        pop esi
        pop ebp
        pop ebx
        add esp, 18h
        retn
    }
}


// --- 9. DLL Entry Point ---
void InstallHook() {
    LogToFile("--- InstallHook started ---");
    g_fableBase = (DWORD)GetModuleHandleA(NULL);
    if (!g_fableBase) {
        LogToFile("!!! CRITICAL: GetModuleHandleA failed! Can't install hook. !!!");
        return;
    }
    DWORD hookAddress = ASLR<DWORD>(0xCDB355);
    DWORD hookFunctionAddress = (DWORD)&MyHook;
    DWORD relativeOffset = hookFunctionAddress - hookAddress - 5;
    BYTE patch[5] = { 0xE9, 0x00, 0x00, 0x00, 0x00 };
    memcpy(patch + 1, &relativeOffset, 4);
    DWORD oldProtect;
    if (VirtualProtect((LPVOID)hookAddress, 5, PAGE_EXECUTE_READWRITE, &oldProtect)) {
        memcpy((void*)hookAddress, patch, 5);
        VirtualProtect((LPVOID)hookAddress, 5, oldProtect, &oldProtect);
        LogToFile("--- Hook installed successfully! ---");
    }
    else {
        LogToFile("--- VirtualProtect FAILED! Hook not installed. ---");
    }
}


BOOL APIENTRY DllMain(HMODULE hModule, DWORD ul_reason_for_call, LPVOID lpReserved) {
    if (ul_reason_for_call == DLL_PROCESS_ATTACH) {
        std::ofstream("C:/Temp/FableQuestHook.log", std::ofstream::out | std::ofstream::trunc);
        LogToFile("--- Fable Custom Quest DLL Attached ---");
        DisableThreadLibraryCalls(hModule);
        InstallHook();
    }
    return TRUE;
}

