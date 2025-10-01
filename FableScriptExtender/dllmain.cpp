#include "FableAPI.h" 
#include "GameInterface.h"
#include <Windows.h>

// --- Global Flags ---
bool g_bAPIReady = false;

// --- Custom Quest Script Class ---
struct MyCustomQuestScript {
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    class CScriptDataBase* pData;

    MyCustomQuestScript(CScriptDataBase* data, CGameScriptInterfaceBase* interface);
    static void* operator new(size_t size) { return Game_malloc(size); }
    static void operator delete(void* p) {}

    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init_Stub();
    void OnPersist_Stub(void* pPersistContext);
};

// --- Helper to get member function addresses ---
template<typename T_Function>
inline void* GetMemberFunctionAddress(T_Function func) {
    union { T_Function func_ptr; void* void_ptr; } converter;
    converter.func_ptr = func;
    return converter.void_ptr;
}

// =================================================================================
// --- AUTOMATED RegisterMain Helper ---
// This function contains all the boilerplate for setting up a script's Main thread.
// Any quest script can call this from their RegisterMain() method.
// =================================================================================
inline void AutoRegisterMain(CScriptBase_Retail* pScriptBase, void* pMainFunction) {
    LogToFile("====================================");
    LogToFile("=== AutoRegisterMain CALLED ===");
    LogToFile("====================================");

    char buffer[256];
    sprintf_s(buffer, "pScriptBase = 0x%p", pScriptBase);
    LogToFile(buffer);
    sprintf_s(buffer, "pMainFunction = 0x%p", pMainFunction);
    LogToFile(buffer);

    try {
        LogToFile("Allocating CSpawnedFunc...");
        CSpawnedFunc* pSpawnedFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));

        sprintf_s(buffer, "pSpawnedFunc allocated at 0x%p", pSpawnedFunc);
        LogToFile(buffer);

        if (pSpawnedFunc) {
            LogToFile("Creating 'Main' FableString...");
            FableString mainStr("Main");

            LogToFile("Calling CSpawnedFunc_Construct...");
            CSpawnedFunc_Construct(pSpawnedFunc, mainStr, 0);
            LogToFile("CSpawnedFunc_Construct completed");

            // Get the base address for ASLR
            DWORD base = (DWORD)GetModuleHandleA(NULL);
            auto ASLR_local = [&](DWORD addr) { return (void**)((addr - 0x400000) + base); };

            LogToFile("Setting VTable and thunk...");
            pSpawnedFunc->pVTable = ASLR_local(0x12F5C24);
            pSpawnedFunc->pThunkToMain = pMainFunction;
            pSpawnedFunc->pOwnerScript = pScriptBase;

            sprintf_s(buffer, "pVTable = 0x%p, pThunkToMain = 0x%p, pOwnerScript = 0x%p",
                pSpawnedFunc->pVTable, pSpawnedFunc->pThunkToMain, pSpawnedFunc->pOwnerScript);
            LogToFile(buffer);

            LogToFile("Creating 'Class' FableString...");
            FableString classStr("Class");

            LogToFile("Calling AddSpawnedFunction_func...");
            AddSpawnedFunction_func(pScriptBase, pSpawnedFunc, classStr);
            LogToFile("AddSpawnedFunction_func completed");

            LogToFile("=== Successfully created and registered 'Main' thread ===");
        }
        else {
            LogToFile("!!! ERROR: pSpawnedFunc allocation failed (returned nullptr) !!!");
        }
        LogToFile("=== AutoRegisterMain finished successfully ===");
    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN AutoRegisterMain !!!!!!!!!!");
    }
}

// --- Main Quest Logic ---
void MyCustomQuestScript::Main() {
    LogToFile("====================================");
    LogToFile("=== MAIN CALLED ===");
    LogToFile("====================================");

    char buffer[256];

    try {
        if (!g_bAPIReady) {
            LogToFile("!!! ERROR: API not ready. Cannot run Main. !!!");
            return;
        }

        LogToFile("--- Showing message box ---");
        FableString messageStr("Hello from our new and improved API!");
        ShowMessageAndSuspend_API(*g_pDSTGame, messageStr, 5.0f);
        LogToFile("--- Message box shown successfully ---");

        LogToFile("--- Attempting to get Hero ---");
        CScriptThing* pHero = GetHero_API(*g_pDSTGame);

        sprintf_s(buffer, "pHero = 0x%p", pHero);
        LogToFile(buffer);

        if (pHero) {
            LogToFile("--- Hero found! Attempting to create effect ---");

            sprintf_s(buffer, "g_pDSTGame = 0x%p, *g_pDSTGame = 0x%p", g_pDSTGame, *g_pDSTGame);
            LogToFile(buffer);

            try {
                LogToFile("Creating FableString objects...");
                FableString effectName("LARGEFIRE");
                FableString boneName("HEAD");
                FableString scriptName("");
                LogToFile("FableString objects created");

                LogToFile("Allocating result buffer for effect...");
                // Allocate enough space for a CScriptThing pointer (the game will fill this in)
                CScriptThing* pResultEffect = (CScriptThing*)Game_malloc(256); // Allocate a reasonable buffer
                memset(pResultEffect, 0, 256);

                sprintf_s(buffer, "pResultEffect buffer at 0x%p", pResultEffect);
                LogToFile(buffer);

                LogToFile("Calling CreateEffect_OnThing_API...");
                CreateEffect_OnThing_API(*g_pDSTGame, pResultEffect, effectName, pHero, boneName, scriptName, false, false);

                sprintf_s(buffer, "pResultEffect after call = 0x%p", pResultEffect);
                LogToFile(buffer);

                LogToFile("--- LARGEFIRE effect created successfully on hero's head! ---");
            }
            catch (...) {
                LogToFile("!!!!!!!!!! EXCEPTION in CreateEffect_OnThing_API call !!!!!!!!!!");
            }
        }
        else {
            LogToFile("!!! WARNING: GetHero_API returned nullptr !!!");
        }

        LogToFile("=== Main completed successfully ===");
    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN MyQuest_Main (outer try block) !!!!!!!!!!");
    }
}

// --- RegisterMain creates the script thread ---
void MyCustomQuestScript::RegisterMain() {
    LogToFile("====================================");
    LogToFile("=== REGISTERMAIN CALLED ===");
    LogToFile("====================================");

    char buffer[256];
    sprintf_s(buffer, "this = 0x%p", this);
    LogToFile(buffer);

    try {
        LogToFile("Allocating CSpawnedFunc...");
        CSpawnedFunc* pSpawnedFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));

        sprintf_s(buffer, "pSpawnedFunc allocated at 0x%p", pSpawnedFunc);
        LogToFile(buffer);

        if (pSpawnedFunc) {
            LogToFile("Creating 'Main' FableString...");
            FableString mainStr("Main");

            LogToFile("Calling CSpawnedFunc_Construct...");
            CSpawnedFunc_Construct(pSpawnedFunc, mainStr, 0);
            LogToFile("CSpawnedFunc_Construct completed");

            // Get the base address for ASLR
            DWORD base = (DWORD)GetModuleHandleA(NULL);
            auto ASLR_local = [&](DWORD addr) { return (void**)((addr - 0x400000) + base); };

            LogToFile("Setting VTable and thunk...");
            pSpawnedFunc->pVTable = ASLR_local(0x12F5C24);
            pSpawnedFunc->pThunkToMain = (void*)((DWORD)ASLR_local(0xCDD440));
            pSpawnedFunc->pOwnerScript = &this->base;

            sprintf_s(buffer, "pVTable = 0x%p, pThunkToMain = 0x%p, pOwnerScript = 0x%p",
                pSpawnedFunc->pVTable, pSpawnedFunc->pThunkToMain, pSpawnedFunc->pOwnerScript);
            LogToFile(buffer);

            LogToFile("Creating 'Class' FableString...");
            FableString classStr("Class");

            LogToFile("Calling AddSpawnedFunction_func...");
            AddSpawnedFunction_func(&this->base, pSpawnedFunc, classStr);
            LogToFile("AddSpawnedFunction_func completed");

            LogToFile("=== Successfully created and registered 'Class' thread ===");
        }
        else {
            LogToFile("!!! ERROR: pSpawnedFunc allocation failed (returned nullptr) !!!");
        }
        LogToFile("=== RegisterMain finished successfully ===");
    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN MyQuest_RegisterMain !!!!!!!!!!");
    }
}

void MyCustomQuestScript::Destructor(bool bDelete) {
    LogToFile("====================================");
    LogToFile("=== DESTRUCTOR CALLED ===");
    LogToFile("====================================");
}

void MyCustomQuestScript::Init_Stub() {
    LogToFile("====================================");
    LogToFile("=== INIT_STUB CALLED ===");
    LogToFile("====================================");
}

void MyCustomQuestScript::OnPersist_Stub(void* pCtx) {
    LogToFile("====================================");
    LogToFile("=== ONPERSIST_STUB CALLED ===");
    LogToFile("====================================");
}

// --- VTable for Custom Quest ---
void* g_MyCustomQuestVTable[] = {
    GetMemberFunctionAddress(&MyCustomQuestScript::Destructor),
    GetMemberFunctionAddress(&MyCustomQuestScript::RegisterMain),
    GetMemberFunctionAddress(&MyCustomQuestScript::Main),
    GetMemberFunctionAddress(&MyCustomQuestScript::Init_Stub),
    GetMemberFunctionAddress(&MyCustomQuestScript::OnPersist_Stub)
};

// --- Constructor ---
MyCustomQuestScript::MyCustomQuestScript(CScriptDataBase* data, CGameScriptInterfaceBase* interface) {
    LogToFile("====================================");
    LogToFile("=== CONSTRUCTOR CALLED ===");
    LogToFile("====================================");

    char buffer[256];
    sprintf_s(buffer, "this = 0x%p", this);
    LogToFile(buffer);
    sprintf_s(buffer, "data = 0x%p, interface = 0x%p", data, interface);
    LogToFile(buffer);

    CScriptBase_Construct(&this->base);
    LogToFile("CScriptBase_Construct completed");

    this->pData = data;
    this->pInterface = interface;
    this->base.pVTable = g_MyCustomQuestVTable;

    sprintf_s(buffer, "VTable set to 0x%p", g_MyCustomQuestVTable);
    LogToFile(buffer);
    sprintf_s(buffer, "base.pVTable = 0x%p", this->base.pVTable);
    LogToFile(buffer);

    LogToFile("=== Constructor completed successfully ===");
}

// --- Generic Allocator Template ---
template<typename T_QuestScript>
CScriptBase_Retail* __fastcall GenericQuestAllocator(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    LogToFile("====================================");
    LogToFile("=== ALLOCATOR CALLED BY GAME ENGINE ===");
    LogToFile("====================================");

    char buffer[256];
    sprintf_s(buffer, "pData = 0x%p, pInterface = 0x%p", pData, pInterface);
    LogToFile(buffer);

    T_QuestScript* pScript = new T_QuestScript(pData, pInterface);

    sprintf_s(buffer, "Script object created at 0x%p", pScript);
    LogToFile(buffer);
    sprintf_s(buffer, "Returning base pointer at 0x%p", &pScript->base);
    LogToFile(buffer);

    return &pScript->base;
}

// --- Script Registration Helper ---
void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName,
    int scriptId, bool isMaster, tScriptAllocFunc allocFunc) {
    std::string logMsg = "--- Registering Script: ";
    logMsg += scriptName;
    LogToFile(logMsg);

    FableString sectionStr(sectionName);
    FableString scriptNameStr(scriptName);

    CheckSection(pScriptInfoManager, sectionStr);

    CScriptInfo newScriptInfo = { 0 };
    newScriptInfo.pAllocFunc = allocFunc;
    newScriptInfo.pAllocDataFunc = pSunnyvaleDataAlloc_func;
    newScriptInfo.ID = scriptId;
    newScriptInfo.MasterScript = isMaster;

    CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);

    // Use ESAS_UNSTARTED instead of hardcoded 1
    SetScriptActiveStatus_Func(scriptNameStr, ESAS_UNSTARTED);

    CCharString_Destroy(&newScriptInfo.Name);
    LogToFile("--- Script Registered Successfully ---");
}

// --- CRITICAL: This function is called FROM THE HOOK while esi is valid ---
void InjectCustomScripts() {
    LogToFile("====================================");
    LogToFile("=== InjectCustomScripts CALLED ===");
    LogToFile("====================================");

    // Get pScriptInfoManager from esi register (it's valid RIGHT NOW)
    void* pScriptInfoManager;
    __asm { mov pScriptInfoManager, esi }

    char buffer[256];
    sprintf_s(buffer, "pScriptInfoManager = 0x%p", pScriptInfoManager);
    LogToFile(buffer);

    // Register immediately while we're in the right context
    RegisterNewScript(pScriptInfoManager, "S_TTS2", "TonyTestScripts2_Custom",
        1, false, &GenericQuestAllocator<MyCustomQuestScript>);

    LogToFile("=== InjectCustomScripts FINISHED ===");
}

// --- The Naked Hook Function - MUST CALL InjectCustomScripts IMMEDIATELY ---
void __declspec(naked) MyHook() {
    __asm {
        pushad
        sub esp, 28h
        fstenv[esp]

        // Call our injection function while esi still contains pScriptInfoManager
        call InjectCustomScripts

        fldenv[esp]
        add esp, 28h
        popad

        // Original instructions we're replacing
        pop edi
        pop esi
        pop ebp
        pop ebx
        add esp, 18h
        retn
    }
}

// --- Setup Thread - Now only initializes the API ---
DWORD WINAPI SetupThread(LPVOID lpParam) {
    LogToFile("--- Setup Thread Started ---");
    InitializeFableAPI();

    LogToFile("--- Waiting for game to initialize pDSTGame... ---");
    int attempts = 0;
    while (attempts < 300) {
        if (g_pDSTGame && *g_pDSTGame) {
            LogToFile("--- pDSTGame found! Initializing Game Interface API. ---");
            InitializeGameInterface(*g_pDSTGame);
            g_bAPIReady = true;
            LogToFile("--- API is ready for script execution. ---");
            return 0;
        }
        Sleep(100);
        attempts++;
    }

    LogToFile("!!! CRITICAL: pDSTGame not found. API cannot be initialized. !!!");
    return 1;
}

// --- Hook Installation ---
void InstallHook() {
    LogToFile("--- InstallHook started ---");
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    if (!base) {
        LogToFile("!!! CRITICAL: GetModuleHandleA failed in InstallHook! Hook cannot be installed. !!!");
        return;
    }
    auto ASLR_local = [&](DWORD addr) { return (addr - 0x400000) + base; };

    DWORD hookAddress = ASLR_local(0xCDB355);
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

// --- DLL Entry Point ---
BOOL APIENTRY DllMain(HMODULE hModule, DWORD ul_reason_for_call, LPVOID lpReserved) {
    if (ul_reason_for_call == DLL_PROCESS_ATTACH) {
        std::ofstream logfile("C:/Temp/FableQuestHook.log", std::ofstream::out | std::ofstream::trunc);
        LogToFile("--- Fable Custom Quest DLL Attached ---");
        DisableThreadLibraryCalls(hModule);

        InstallHook();
        CreateThread(NULL, 0, SetupThread, NULL, 0, NULL);
    }
    return TRUE;
}