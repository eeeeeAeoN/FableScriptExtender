#include "FableAPI.h" 
#include "GameInterface.h"
#include "LuaManager.h" // Include our new Lua system
#include <Windows.h>
#include <string>
#include <vector> // Needed for std::vector

// --- Global Flags ---
bool g_bAPIReady = false; // The ONLY flag we need now.

// =================================================================================
// --- AUTOMATED REGISTRATION INFRASTRUCTURE ---
// =================================================================================

// C++ struct to hold the data we'll read from quests.lua
struct QuestDefinition {
    std::string name;
    std::string file;
    int id;
    std::string section;
    bool master;
};

// Global vector to store all loaded quest definitions
std::vector<QuestDefinition> g_questDefinitions;
// --- DEFINITIVE FIX: ---
// Store CScriptInfo objects on the heap to prevent dangling pointers.
// The game engine stores a pointer to these structs, so they must have a persistent lifetime.
std::vector<CScriptInfo> g_scriptInfos;


// The generic Lua Quest Host remains unchanged.
struct LuaQuestHost {
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    class CScriptDataBase* pData;
    std::string m_scriptName;

    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    static void* operator new(size_t size) { return Game_malloc(size); }
    static void operator delete(void* p) {}

    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init_Stub();
    void OnPersist_Stub(void* pPersistContext);
};


// --- The Allocator Factory Template ---
template<int N>
CScriptBase_Retail* __fastcall QuestAllocator(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    if (N >= g_questDefinitions.size()) {
        LogToFile("!!! FATAL ERROR: QuestAllocator called with invalid index N !!!");
        return nullptr;
    }
    const std::string& scriptName = g_questDefinitions[N].file;
    char buffer[256];
    sprintf_s(buffer, "--- QuestAllocator<%d> CALLED: Creating LuaQuestHost for '%s.lua' ---", N, scriptName.c_str());
    LogToFile(buffer);
    return &(new LuaQuestHost(pData, pInterface, scriptName))->base;
}


// --- The Allocator Pool ---
constexpr int MAX_QUESTS = 100;
tScriptAllocFunc g_allocatorPool[MAX_QUESTS] = {
    &QuestAllocator<0>,   &QuestAllocator<1>,   &QuestAllocator<2>,   &QuestAllocator<3>,   &QuestAllocator<4>,
    &QuestAllocator<5>,   &QuestAllocator<6>,   &QuestAllocator<7>,   &QuestAllocator<8>,   &QuestAllocator<9>,
    &QuestAllocator<10>,  &QuestAllocator<11>,  &QuestAllocator<12>,  &QuestAllocator<13>,  &QuestAllocator<14>,
    &QuestAllocator<15>,  &QuestAllocator<16>,  &QuestAllocator<17>,  &QuestAllocator<18>,  &QuestAllocator<19>
};


// --- Helper to get member function addresses ---
template<typename T_Function>
inline void* GetMemberFunctionAddress(T_Function func) {
    union { T_Function func_ptr; void* void_ptr; } converter;
    converter.func_ptr = func;
    return converter.void_ptr;
}

// =================================================================================
// --- AUTOMATED RegisterMain Helper (Unchanged) ---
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
// --- LuaQuestHost Implementation (Largely Unchanged) ---
// =================================================================================
void LuaQuestHost::Main() {
    LogToFile("====================================");
    LogToFile("=== LuaQuestHost C++ MAIN CALLED ===");
    LogToFile("====================================");
    if (!g_bAPIReady) {
        LogToFile("!!! ERROR: API not ready. Cannot run Lua Main. !!!");
        return;
    }
    std::string scriptPath = "C:/Temp/" + this->m_scriptName + ".lua";
    char buffer[512];
    sprintf_s(buffer, "--- Attempting to load and execute script: %s ---", scriptPath.c_str());
    LogToFile(buffer);
    try {
        sol::state& lua = LuaManager::GetInstance().GetLuaState();
        auto load_result = lua.script_file(scriptPath, [](lua_State*, sol::protected_function_result pfr) {
            sol::error err = pfr;
            LogToFile("!!! LUA LOAD ERROR: " + std::string(err.what()));
            return pfr;
            });
        if (!load_result.valid()) {
            LogToFile("!!! CRITICAL: Script file could not be loaded. Check path and syntax.");
            return;
        }
        sol::protected_function luaMain = lua["Main"];
        if (luaMain.valid()) {
            LogToFile("--- Found 'Main' function in script. Executing now... ---");
            auto result = luaMain();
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

void LuaQuestHost::RegisterMain() {
    LogToFile("--- LuaQuestHost::RegisterMain CALLED ---");
    AutoRegisterMain(&this->base, GetMemberFunctionAddress(&LuaQuestHost::Main));
}

void LuaQuestHost::Destructor(bool bDelete) { LogToFile("--- LuaQuestHost::DESTRUCTOR CALLED ---"); }
void LuaQuestHost::Init_Stub() { LogToFile("--- LuaQuestHost::INIT_STUB CALLED ---"); }
void LuaQuestHost::OnPersist_Stub(void* pCtx) { LogToFile("--- LuaQuestHost::ONPERSIST_STUB CALLED ---"); }

void* g_LuaQuestHostVTable[] = {
    GetMemberFunctionAddress(&LuaQuestHost::Destructor),
    GetMemberFunctionAddress(&LuaQuestHost::RegisterMain),
    GetMemberFunctionAddress(&LuaQuestHost::Main),
    GetMemberFunctionAddress(&LuaQuestHost::Init_Stub),
    GetMemberFunctionAddress(&LuaQuestHost::OnPersist_Stub)
};

LuaQuestHost::LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName) {
    char buffer[256];
    sprintf_s(buffer, "--- LuaQuestHost::CONSTRUCTOR CALLED for script: %s ---", scriptName.c_str());
    LogToFile(buffer);
    CScriptBase_Construct(&this->base);
    this->pData = data;
    this->pInterface = interface;
    this->m_scriptName = scriptName;
    this->base.pVTable = g_LuaQuestHostVTable;
    sprintf_s(buffer, "--- VTable set to 0x%p ---", g_LuaQuestHostVTable);
    LogToFile(buffer);
}

// --- Script Registration Helper ---
void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName,
    int scriptId, bool isMaster, tScriptAllocFunc allocFunc) {

    char buffer[512];
    sprintf_s(buffer, "--- Registering Script: '%s' ---", scriptName);
    LogToFile(buffer);

    FableString sectionStr(sectionName);
    FableString scriptNameStr(scriptName);

    CheckSection(pScriptInfoManager, sectionStr);

    // Create a CScriptInfo struct that will live permanently in our global vector
    g_scriptInfos.emplace_back();
    CScriptInfo& newScriptInfo = g_scriptInfos.back();

    newScriptInfo.pAllocFunc = allocFunc;

    if (isMaster) {
        newScriptInfo.pAllocDataFunc = pSunnyvaleDataAlloc_func;
    }
    else {
        newScriptInfo.pAllocDataFunc = (tScriptAllocFunc)pEmptyDataAlloc;
    }

    newScriptInfo.ID = scriptId;
    newScriptInfo.MasterScript = isMaster;

    CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);

    // Pass the address of the persistent struct to the game
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);

    SetScriptActiveStatus_Func(scriptNameStr, ESAS_UNSTARTED);

    sprintf_s(buffer, "--- Script '%s' Registered Successfully ---", scriptName);
    LogToFile(buffer);
}

// =================================================================================
// --- AUTOMATED SCRIPT INJECTION LOGIC ---
// =================================================================================
void InjectCustomScripts() {
    LogToFile("====================================");
    LogToFile("=== InjectCustomScripts CALLED ===");
    LogToFile("====================================");

    // Save esi IMMEDIATELY.
    void* pScriptInfoManager;
    __asm { mov pScriptInfoManager, esi }

    char buffer[512];
    sprintf_s(buffer, "pScriptInfoManager captured: 0x%p", pScriptInfoManager);
    LogToFile(buffer);

    // Now, wait for the background thread to prepare the C++ API.
    while (!g_bAPIReady) {
        Sleep(10);
    }
    LogToFile("--- C++ API is ready, proceeding with injection. ---");

    // Initialize Lua on the main game thread.
    LogToFile("--- Initializing Lua Manager... ---");
    LuaManager::GetInstance().Initialize();

    try {
        // Load quest data from Lua.
        sol::state& lua = LuaManager::GetInstance().GetLuaState();
        std::string registryPath = "C:/Temp/quests.lua";
        auto load_result = lua.script_file(registryPath, [](lua_State*, sol::protected_function_result pfr) {
            sol::error err = pfr;
            LogToFile("!!! LUA LOAD ERROR in quests.lua: " + std::string(err.what()));
            return pfr;
            });

        if (!load_result.valid()) {
            LogToFile("!!! CRITICAL: Could not load quests.lua.");
            return;
        }

        sol::table questsTable = lua["Quests"];
        if (!questsTable.valid()) {
            LogToFile("!!! CRITICAL: Could not find 'Quests' table in quests.lua.");
            return;
        }

        LogToFile("--- Reading quest definitions from quests.lua... ---");
        for (const auto& key_value_pair : questsTable) {
            sol::table questData = key_value_pair.second.as<sol::table>();
            QuestDefinition def;
            def.name = questData.get_or<std::string>("name", "");
            def.file = questData.get_or<std::string>("file", "");
            def.id = questData.get_or("id", -1);
            def.section = questData.get_or<std::string>("section", "");
            def.master = questData.get_or("master", false);

            if (def.name.empty() || def.file.empty() || def.id == -1 || def.section.empty()) {
                LogToFile("!!! WARNING: Skipping invalid quest definition in quests.lua.");
                continue;
            }
            g_questDefinitions.push_back(def);
            sprintf_s(buffer, "--- Found Quest: '%s' (File: %s.lua, ID: %d) ---", def.name.c_str(), def.file.c_str(), def.id);
            LogToFile(buffer);
        }

        // Reserve memory in the script info vector to prevent reallocation
        g_scriptInfos.reserve(g_questDefinitions.size());

        // Register the scripts.
        LogToFile("--- Registering loaded quests with the game engine... ---");
        for (size_t i = 0; i < g_questDefinitions.size(); ++i) {
            if (i >= MAX_QUESTS) {
                LogToFile("!!! ERROR: Exceeded MAX_QUESTS limit.");
                break;
            }
            const auto& quest = g_questDefinitions[i];
            RegisterNewScript(pScriptInfoManager, quest.section.c_str(), quest.name.c_str(),
                quest.id, quest.master, g_allocatorPool[i]);
        }
    }
    catch (const std::exception& e) {
        sprintf_s(buffer, "!!!!!!!!!! C++ EXCEPTION in InjectCustomScripts: %s !!!!!!!!!!", e.what());
        LogToFile(buffer);
    }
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

// --- Setup Thread - Now simpler and safer ---
DWORD WINAPI SetupThread(LPVOID lpParam) {
    LogToFile("--- Setup Thread Started ---");
    InitializeFableAPI();
    LogToFile("--- Waiting for game to initialize pDSTGame... ---");
    while (true) { // Loop indefinitely until pDSTGame is found
        if (g_pDSTGame && *g_pDSTGame) {
            LogToFile("--- pDSTGame found! Initializing Game Interface API. ---");
            InitializeGameInterface(*g_pDSTGame);
            g_bAPIReady = true; // Signal that the C++ API is ready.
            LogToFile("--- C++ API is ready. Handing off to main thread. ---");
            return 0; // Terminate the thread
        }
        Sleep(100);
    }
    return 1; // Should never be reached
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

