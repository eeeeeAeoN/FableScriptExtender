#include "FableAPI.h" 

// --- Global Variables for this file ---
bool g_bInitialized = false;
DWORD jumpBackAddress = 0; // This is specific to the hook, so it stays here.

// Helper template to safely get the address of a member function.
template<typename T_Function>
inline void* GetMemberFunctionAddress(T_Function func) {
    union { T_Function func_ptr; void* void_ptr; } converter;
    converter.func_ptr = func;
    return converter.void_ptr;
}

// Our custom script class now lives in the main file.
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

// --- Our Custom Quest Logic & VTable ---
void MyCustomQuestScript::Main() {
    LogToFile(">>> MyQuest_Main called! Displaying message in-game. <<<");
    try {
        if (!this->pInterface) {
            LogToFile("!!! ERROR: pInterface is null in MyQuest_Main. !!!");
            return;
        }
        tShowMessageAndSuspend ShowMessage = (tShowMessageAndSuspend)this->pInterface->pVTable[111];
        CCharString messageStr = { 0 };
        CCharString_Construct_Literal(&messageStr, "Hello from my custom quest!", -1);
        ShowMessage(this->pInterface, &messageStr, 5.0f);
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
            CCharString mainStr = { 0 };
            CCharString_Construct_Literal(&mainStr, "Main", -1);
            CSpawnedFunc_Construct(pSpawnedFunc, &mainStr, 0);
            CCharString_Destroy(&mainStr);
            pSpawnedFunc->pVTable = (void**)ASLR<DWORD>(0x12F5C24);
            pSpawnedFunc->pThunkToMain = (void*)ASLR<DWORD>(0xCDD440);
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


// --- Custom Allocator & Script Registration ---
MyCustomQuestScript* __fastcall MyCustomQuestAlloc(class CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    LogToFile("--- MyCustomQuestAlloc called by the game engine! ---");
    MyCustomQuestScript* pQuestScript = (MyCustomQuestScript*)Game_malloc(sizeof(MyCustomQuestScript));
    if (!pQuestScript) { return nullptr; }
    CScriptBase_Construct(&pQuestScript->base);
    pQuestScript->pData = pData;
    pQuestScript->pInterface = pInterface;
    pQuestScript->base.pVTable = g_MyCustomQuestVTable;
    LogToFile("--- Custom script object created successfully. ---");
    return pQuestScript;
}

void RegisterMyNewScript() {
    if (!g_bInitialized) {
        InitializeFableAPI(); // Initialize all our game pointers from FableAPI.cpp
        jumpBackAddress = ASLR<DWORD>(0xCDB359); // This is hook-specific
        g_bInitialized = true;
    }

    LogToFile("--- RegisterMyNewScript started ---");
    void* pScriptInfoManager;
    __asm { mov pScriptInfoManager, esi }
    const char* newScriptName = "TonyTestScripts2_Custom";
    CScriptInfo newScriptInfo = { 0 };
    CCharString sectionStr = { 0 }, scriptNameStr = { 0 };
    CCharString_Construct_Literal(&sectionStr, "S_TTS2", -1);
    CheckSection(pScriptInfoManager, sectionStr);
    CCharString_Construct_Literal(&scriptNameStr, newScriptName, -1);
    CCharString_Construct_Copy(&newScriptInfo.Name, &scriptNameStr);
    newScriptInfo.ID = 1;
    newScriptInfo.MasterScript = false;
    newScriptInfo.pAllocFunc = &MyCustomQuestAlloc;
    newScriptInfo.pAllocDataFunc = pEmptyDataAlloc;
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);
    CCharString_Destroy(&newScriptInfo.Name);
    CCharString_Destroy(&scriptNameStr);
    CCharString_Destroy(&sectionStr);
    CCharString scriptNameToSet = { 0 };
    CCharString_Construct_Literal(&scriptNameToSet, newScriptName, -1);
    SetScriptActiveStatus_Func(&scriptNameToSet, ESAS_UNSTARTED);
    CCharString_Destroy(&scriptNameToSet);
    LogToFile("--- RegisterMyNewScript finished ---");
}


// --- The Naked Hook Function ---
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


// --- DLL Entry Point ---
void InstallHook() {
    LogToFile("--- InstallHook started ---");
    // This needs to be called here so the ASLR helper works for the hook address itself.
    InitializeFableAPI(); // We need g_fableBase to be set
    if (!g_fableBase) {
        LogToFile("!!! CRITICAL: Failed to get g_fableBase! Hook cannot be installed. !!!");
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
        std::ofstream logfile("C:/Temp/FableQuestHook.log", std::ofstream::out | std::ofstream::trunc);
        LogToFile("--- Fable Custom Quest DLL Attached ---");
        DisableThreadLibraryCalls(hModule);
        InstallHook();
    }
    return TRUE;
}

