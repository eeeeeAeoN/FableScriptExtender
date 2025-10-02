#include "FableAPI.h" 
#include "GameInterface.h"
#include "LuaManager.h" // Include our new Lua system
#include <Windows.h>
#include <string>

// --- Global Flags ---
bool g_bAPIReady = false;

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
// It is unchanged and remains a crucial helper.
// =================================================================================
inline void AutoRegisterMain(CScriptBase_Retail* pScriptBase, void* pMainFunction) {
    LogToFile("--- AutoRegisterMain CALLED ---");
    try {
        CSpawnedFunc* pSpawnedFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));
        if (pSpawnedFunc) {
            FableString mainStr("Main");
            CSpawnedFunc_Construct(pSpawnedFunc, mainStr, 0);

            DWORD base = (DWORD)GetModuleHandleA(NULL);
            auto ASLR_local = [&](DWORD addr) { return (void**)((addr - 0x400000) + base); };

            pSpawnedFunc->pVTable = ASLR_local(0x12F5C24);
            pSpawnedFunc->pThunkToMain = pMainFunction;
            pSpawnedFunc->pOwnerScript = pScriptBase;

            FableString classStr("Class");
            AddSpawnedFunction_func(pScriptBase, pSpawnedFunc, classStr);
            LogToFile("--- 'Main' thread registered successfully via AutoRegisterMain ---");
        }
        else {
            LogToFile("!!! ERROR: pSpawnedFunc allocation failed in AutoRegisterMain !!!");
        }
    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN AutoRegisterMain !!!!!!!!!!");
    }
}

// =================================================================================
// --- STEP 1: The Reusable Lua Quest Host ---
// This single class can run ANY Lua quest script.
// =================================================================================
struct LuaQuestHost {
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    class CScriptDataBase* pData;
    std::string m_scriptName; // Stores the name of the script to run, e.g., "MyFirstQuest"

    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    static void* operator new(size_t size) { return Game_malloc(size); }
    static void operator delete(void* p) {}

    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init_Stub();
    void OnPersist_Stub(void* pPersistContext);
};

// --- Main now dynamically loads and runs the correct Lua script ---
void LuaQuestHost::Main() {
    LogToFile("====================================");
    LogToFile("=== LuaQuestHost C++ MAIN CALLED ===");
    LogToFile("====================================");

    if (!g_bAPIReady) {
        LogToFile("!!! ERROR: API not ready. Cannot run Lua Main. !!!");
        return;
    }

    // Dynamically build the path from the stored script name
    std::string scriptPath = "C:/Temp/" + this->m_scriptName + ".lua";

    char buffer[512];
    sprintf_s(buffer, "--- Attempting to load and execute script: %s ---", scriptPath.c_str());
    LogToFile(buffer);

    try {
        sol::state& lua = LuaManager::GetInstance().GetLuaState();

        // Load the script file with a proper error handler
        auto load_result = lua.script_file(scriptPath, [](lua_State*, sol::protected_function_result pfr) {
            sol::error err = pfr;
            LogToFile("!!! LUA LOAD ERROR: " + std::string(err.what()));
            return pfr;
            });

        if (!load_result.valid()) {
            LogToFile("!!! CRITICAL: Script file could not be loaded. Check path and syntax.");
            return;
        }

        // Get the 'Main' function from the loaded script
        sol::protected_function luaMain = lua["Main"];

        if (luaMain.valid()) {
            LogToFile("--- Found 'Main' function in script. Executing now... ---");
            auto result = luaMain(); // Execute the Lua function

            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main(): " + std::string(err.what()));
            }
            else {
                LogToFile("--- Lua 'Main' executed successfully. ---");
            }
        }
        else {
            LogToFile("!!! ERROR: Could not find global function 'Main' in " + scriptPath);
        }

    }
    catch (const std::exception& e) {
        sprintf_s(buffer, "!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Main for script %s: %s !!!!!!!!!!", m_scriptName.c_str(), e.what());
        LogToFile(buffer);
    }
    LogToFile("=== LuaQuestHost C++ MAIN finished. ===");
}

// --- RegisterMain now uses our clean helper function ---
void LuaQuestHost::RegisterMain() {
    LogToFile("--- LuaQuestHost::RegisterMain CALLED ---");
    AutoRegisterMain(&this->base, GetMemberFunctionAddress(&LuaQuestHost::Main));
}

// --- Stubs and Destructor for logging ---
void LuaQuestHost::Destructor(bool bDelete) { LogToFile("--- LuaQuestHost::DESTRUCTOR CALLED ---"); }
void LuaQuestHost::Init_Stub() { LogToFile("--- LuaQuestHost::INIT_STUB CALLED ---"); }
void LuaQuestHost::OnPersist_Stub(void* pCtx) { LogToFile("--- LuaQuestHost::ONPERSIST_STUB CALLED ---"); }

// --- VTable now points to LuaQuestHost members ---
void* g_LuaQuestHostVTable[] = {
    GetMemberFunctionAddress(&LuaQuestHost::Destructor),
    GetMemberFunctionAddress(&LuaQuestHost::RegisterMain),
    GetMemberFunctionAddress(&LuaQuestHost::Main),
    GetMemberFunctionAddress(&LuaQuestHost::Init_Stub),
    GetMemberFunctionAddress(&LuaQuestHost::OnPersist_Stub)
};

// --- Constructor now accepts and stores the script name ---
LuaQuestHost::LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName) {
    char buffer[256];
    sprintf_s(buffer, "--- LuaQuestHost::CONSTRUCTOR CALLED for script: %s ---", scriptName.c_str());
    LogToFile(buffer);

    CScriptBase_Construct(&this->base);
    this->pData = data;
    this->pInterface = interface;
    this->m_scriptName = scriptName; // Save the script name for later use in Main()
    this->base.pVTable = g_LuaQuestHostVTable;

    sprintf_s(buffer, "--- VTable set to 0x%p ---", g_LuaQuestHostVTable);
    LogToFile(buffer);
}

// --- Generic Allocator Template (TEMPORARY) ---
// This is a placeholder that we will replace in the next step.
template<typename T_QuestScript>
CScriptBase_Retail* __fastcall GenericQuestAllocator(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    LogToFile("--- GenericQuestAllocator CALLED (Temporary Version) ---");
    // We hardcode the script name here for testing purposes.
    T_QuestScript* pScript = new T_QuestScript(pData, pInterface, "MyFirstQuest");

    char buffer[256];
    sprintf_s(buffer, "--- Script object created at 0x%p for MyFirstQuest ---", pScript);
    LogToFile(buffer);

    return &pScript->base;
}

// --- Script Registration Helper ---
// Unchanged. It's generic enough to work with our new system.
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
    SetScriptActiveStatus_Func(scriptNameStr, ESAS_UNSTARTED);

    CCharString_Destroy(&newScriptInfo.Name);
    LogToFile("--- Script Registered Successfully ---");
}

// --- CRITICAL: This function is called FROM THE HOOK while esi is valid ---
void InjectCustomScripts() {
    LogToFile("====================================");
    LogToFile("=== InjectCustomScripts CALLED ===");
    LogToFile("====================================");

    void* pScriptInfoManager;
    __asm { mov pScriptInfoManager, esi }

    char buffer[256];
    sprintf_s(buffer, "pScriptInfoManager = 0x%p", pScriptInfoManager);
    LogToFile(buffer);

    // Register our new LuaQuestHost using the temporary allocator.
    // The in-game script name is "TutorialQuest", but it will load "MyFirstQuest.lua".
    RegisterNewScript(pScriptInfoManager, "S_QUEST_TUTORIAL", "TutorialQuest",
        1, false, &GenericQuestAllocator<LuaQuestHost>);

    LogToFile("=== InjectCustomScripts FINISHED ===");
}

// --- The Naked Hook Function (UNCHANGED) ---
void __declspec(naked) MyHook() {
    __asm {
        pushad
        sub esp, 28h
        fstenv[esp]
        call InjectCustomScripts
        fldenv[esp]
        add esp, 28h
        popad
        pop edi
        pop esi
        pop ebp
        pop ebx
        add esp, 18h
        retn
    }
}

// --- Setup Thread - Initializes the API and LuaManager ---
DWORD WINAPI SetupThread(LPVOID lpParam) {
    LogToFile("--- Setup Thread Started ---");
    InitializeFableAPI();

    LogToFile("--- Waiting for game to initialize pDSTGame... ---");
    int attempts = 0;
    while (attempts < 300) {
        if (g_pDSTGame && *g_pDSTGame) {
            LogToFile("--- pDSTGame found! Initializing Game Interface API. ---");
            InitializeGameInterface(*g_pDSTGame);

            LogToFile("--- Game API ready. Initializing Lua Manager... ---");
            LuaManager::GetInstance().Initialize(); // Initialize Lua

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

// --- Hook Installation (UNCHANGED) ---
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

// --- DLL Entry Point (UNCHANGED) ---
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
