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

        // Using our new FableString wrapper makes this much cleaner!
        FableString messageStr("Hello from my automated custom quest!");
        ShowMessage(this->pInterface, messageStr, 5.0f);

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
            FableString mainStr("Main");
            CSpawnedFunc_Construct(pSpawnedFunc, mainStr, 0);

            pSpawnedFunc->pVTable = (void**)ASLR<DWORD>(0x12F5C24);
            pSpawnedFunc->pThunkToMain = (void*)ASLR<DWORD>(0xCDD440);
            pSpawnedFunc->pOwnerScript = this;

            FableString classStr("Class");
            AddSpawnedFunction_func(&this->base, pSpawnedFunc, classStr);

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
CScriptBase_Retail* __fastcall MyCustomQuestAlloc(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    LogToFile("--- MyCustomQuestAlloc called by the game engine! ---");
    MyCustomQuestScript* pQuestScript = (MyCustomQuestScript*)Game_malloc(sizeof(MyCustomQuestScript));
    if (!pQuestScript) { return nullptr; }
    CScriptBase_Construct(&pQuestScript->base);
    pQuestScript->pData = pData;
    pQuestScript->pInterface = pInterface;
    pQuestScript->base.pVTable = g_MyCustomQuestVTable;
    LogToFile("--- Custom script object created successfully. ---");
    return &pQuestScript->base; // Return the base class pointer
}

// --- NEW: Automated Script Registration Helper ---
// This function handles all the boilerplate for registering a new script.
void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName,
    int scriptId, bool isMaster, tScriptAllocFunc allocFunc) {

    std::string logMsg = "--- Registering Script: ";
    logMsg += scriptName;
    LogToFile(logMsg);

    // 1. Use our FableString RAII wrapper. No more manual cleanup!
    FableString sectionStr(sectionName);
    FableString scriptNameStr(scriptName);

    // 2. Check the section.
    CheckSection(pScriptInfoManager, sectionStr);

    // 3. Populate the CScriptInfo struct.
    CScriptInfo newScriptInfo = { 0 };
    newScriptInfo.pAllocFunc = allocFunc;
    // Use the Sunnyvale Master Script's data allocator like native quests.
    newScriptInfo.pAllocDataFunc = pSunnyvaleDataAlloc_func;
    newScriptInfo.ID = scriptId;
    newScriptInfo.MasterScript = isMaster;

    // We still need to manually copy the name string for the struct.
    CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);

    // 4. Add the script and set its status.
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);
    SetScriptActiveStatus_Func(scriptNameStr, ESAS_UNSTARTED);

    // 5. Clean up the copied name string. The FableString objects clean themselves up.
    CCharString_Destroy(&newScriptInfo.Name);

    LogToFile("--- Script Registered Successfully ---");
}


// This is the function called by our hook. It's now much cleaner.
void InjectCustomScripts() {
    if (!g_bInitialized) {
        InitializeFableAPI(); // Initialize all our game pointers from FableAPI.cpp
        jumpBackAddress = ASLR<DWORD>(0xCDB359); // This is hook-specific
        g_bInitialized = true;
    }

    LogToFile("--- InjectCustomScripts started ---");
    void* pScriptInfoManager;
    __asm { mov pScriptInfoManager, esi }

    // This one line replaces the entire old function body.
    RegisterNewScript(pScriptInfoManager, "S_TTS2", "TonyTestScripts2_Custom", 1, false, &MyCustomQuestAlloc);

    // To add a second quest, we would just add another line here.
    // RegisterNewScript(pScriptInfoManager, "S_AQ2", "AnotherQuest2", 2, false, &MyOtherQuestAlloc);

    LogToFile("--- InjectCustomScripts finished ---");
}


// --- The Naked Hook Function ---
void __declspec(naked) MyHook() {
    __asm {
        pushad
        sub esp, 28
        fstenv[esp]

        call InjectCustomScripts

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

    // Initialize the API to get g_fableBase for ASLR.
    InitializeFableAPI();

    if (!g_fableBase) {
        LogToFile("!!! CRITICAL: Failed to get g_fableBase! Hook cannot be installed. !!!");
        return;
    }

    DWORD hookAddress = ASLR<DWORD>(0xCDB355);
    DWORD hookFunctionAddress = (DWORD)&MyHook;
    DWORD relativeOffset = hookFunctionAddress - hookAddress - 5;
    BYTE patch[5] = { 0xE9, 0x00, 0x00, 0x00, 0x00 }; // JMP instruction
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

