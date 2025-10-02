#include "FableAPI.h" 
#include "GameInterface.h"
#include "LuaManager.h"
#include "LuaQuestHost.h" // NEW: Include the new header
#include <Windows.h>
#include <vector>

// --- Global Flags ---
bool g_bAPIReady = false;

// The global pointer to the currently executing quest host.
LuaQuestHost* g_pCurrentQuestHost = nullptr;

// =================================================================================
// --- AUTOMATED REGISTRATION INFRASTRUCTURE ---
// =================================================================================

// C++ struct for component scripts
struct EntityScriptDefinition {
    std::string name;
    std::string file;
    int id;
};

// C++ struct to hold the data we'll read from quests.lua
struct QuestDefinition {
    std::string name;
    std::string file;
    int id;
    std::string section;
    bool master;
    std::vector<EntityScriptDefinition> entityScripts;
};

// Global vector to store all loaded quest definitions (in their nested structure)
std::vector<QuestDefinition> g_questDefinitions;

// A flattened list of all script filenames for the allocator template
std::vector<std::string> g_scriptFileNamesForAllocators;

// Store CScriptInfo objects on the heap to prevent dangling pointers.
std::vector<CScriptInfo> g_scriptInfos;

// --- Helper to get member function addresses ---
template<typename T_Function>
inline void* GetMemberFunctionAddress(T_Function func) {
    union { T_Function func_ptr; void* void_ptr; } converter;
    converter.func_ptr = func;
    return converter.void_ptr;
}


// =================================================================================
// --- NEW: Thread Runner Pool ---
// =================================================================================
constexpr int MAX_QUEST_THREADS = 20; // Max concurrent threads per quest instance
typedef void(LuaQuestHost::* tThreadRunner)();
tThreadRunner g_threadRunnerPool[MAX_QUEST_THREADS] = {
    &LuaQuestHost::ThreadRunner<0>,  &LuaQuestHost::ThreadRunner<1>,  &LuaQuestHost::ThreadRunner<2>,  &LuaQuestHost::ThreadRunner<3>,  &LuaQuestHost::ThreadRunner<4>,
    &LuaQuestHost::ThreadRunner<5>,  &LuaQuestHost::ThreadRunner<6>,  &LuaQuestHost::ThreadRunner<7>,  &LuaQuestHost::ThreadRunner<8>,  &LuaQuestHost::ThreadRunner<9>,
    &LuaQuestHost::ThreadRunner<10>, &LuaQuestHost::ThreadRunner<11>, &LuaQuestHost::ThreadRunner<12>, &LuaQuestHost::ThreadRunner<13>, &LuaQuestHost::ThreadRunner<14>,
    &LuaQuestHost::ThreadRunner<15>, &LuaQuestHost::ThreadRunner<16>, &LuaQuestHost::ThreadRunner<17>, &LuaQuestHost::ThreadRunner<18>, &LuaQuestHost::ThreadRunner<19>
};


// The Allocator Factory Template
template<int N>
CScriptBase_Retail* __fastcall QuestAllocator(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    if (N >= g_scriptFileNamesForAllocators.size()) {
        LogToFile("!!! FATAL ERROR: QuestAllocator called with invalid index N !!!");
        return nullptr;
    }
    const std::string& scriptName = g_scriptFileNamesForAllocators[N];
    char buffer[256];
    sprintf_s(buffer, "--- QuestAllocator<%d> CALLED: Creating LuaQuestHost for '%s.lua' ---", N, scriptName.c_str());
    LogToFile(buffer);
    return &(new LuaQuestHost(pData, pInterface, scriptName))->base;
}


// The Allocator Pool
constexpr int MAX_TOTAL_SCRIPTS = 100;
tScriptAllocFunc g_allocatorPool[MAX_TOTAL_SCRIPTS] = {
    &QuestAllocator<0>,   &QuestAllocator<1>,   &QuestAllocator<2>,   &QuestAllocator<3>,   &QuestAllocator<4>,
    &QuestAllocator<5>,   &QuestAllocator<6>,   &QuestAllocator<7>,   &QuestAllocator<8>,   &QuestAllocator<9>,
    &QuestAllocator<10>,  &QuestAllocator<11>,  &QuestAllocator<12>,  &QuestAllocator<13>,  &QuestAllocator<14>,
    &QuestAllocator<15>,  &QuestAllocator<16>,  &QuestAllocator<17>,  &QuestAllocator<18>,  &QuestAllocator<19>
    // Add more as needed, up to MAX_TOTAL_SCRIPTS
};

// =================================================================================
// --- AUTOMATED RegisterMain Helper (Unchanged) ---
// =================================================================================
inline void AutoRegisterMain(CScriptBase_Retail* pScriptBase, void* pMainFunction) {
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
        }
    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN AutoRegisterMain !!!!!!!!!!");
    }
}

// =================================================================================
// --- LuaQuestHost Implementation ---
// =================================================================================
void LuaQuestHost::Main() {
    if (!g_bAPIReady) return;

    // NEW: Set the global pointer to this instance for the duration of Main's execution
    g_pCurrentQuestHost = this;

    std::string scriptPath = "C:/Temp/" + this->m_scriptName + ".lua";
    try {
        sol::state& lua = LuaManager::GetInstance().GetLuaState();
        lua.script_file(scriptPath, [](lua_State*, sol::protected_function_result pfr) {
            sol::error err = pfr;
            LogToFile("!!! LUA LOAD ERROR: " + std::string(err.what()));
            return pfr;
            });

        sol::protected_function luaMain = lua["Main"];
        if (luaMain.valid()) {
            auto result = luaMain();
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + m_scriptName + "': " + std::string(err.what()));
            }
        }
        else {
            LogToFile("!!! LUA WARNING: Main() function not found in '" + m_scriptName + ".lua'");
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Main for '" + m_scriptName + "': " + std::string(e.what()) + " !!!!!!!!!!");
    }

    // NEW: Clear the global pointer when Main is finished
    g_pCurrentQuestHost = nullptr;
}

void LuaQuestHost::RegisterMain() {
    AutoRegisterMain(&this->base, GetMemberFunctionAddress(&LuaQuestHost::Main));
}

void LuaQuestHost::Destructor(bool bDelete) {}
void LuaQuestHost::Init_Stub() {}
void LuaQuestHost::OnPersist_Stub(void* pCtx) {}

// --- ThreadRunner implementation ---
template<int N>
void LuaQuestHost::ThreadRunner() {
    char buffer[256];
    sprintf_s(buffer, "--- ThreadRunner<%d> triggered for quest '%s' ---", N, m_scriptName.c_str());
    LogToFile(buffer);

    // Ensure the global pointer is set for this thread's execution context
    g_pCurrentQuestHost = this;

    try {
        if (m_threadFunctions.count(N)) {
            const std::string& funcName = m_threadFunctions.at(N);
            sol::state& lua = LuaManager::GetInstance().GetLuaState();
            sol::protected_function luaThreadFunc = lua[funcName];

            sprintf_s(buffer, "    Attempting to run Lua function '%s'...", funcName.c_str());
            LogToFile(buffer);

            if (luaThreadFunc.valid()) {
                auto result = luaThreadFunc();
                if (!result.valid()) {
                    sol::error err = result;
                    LogToFile("!!! LUA RUNTIME ERROR in thread '" + funcName + "': " + std::string(err.what()));
                }
                else {
                    LogToFile("    Lua thread function '" + funcName + "' finished execution.");
                }
            }
            else {
                LogToFile("!!! LUA ERROR: Could not find thread function '" + funcName + "' in Lua state.");
            }
        }
        else {
            sprintf_s(buffer, "!!! C++ ERROR: ThreadRunner<%d> triggered but no Lua function was mapped!", N);
            LogToFile(buffer);
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::ThreadRunner !!!!!!!!!!");
    }

    // Clear the pointer when the thread is finished.
    g_pCurrentQuestHost = nullptr;
}


// --- CreateThread implementation ---
void LuaQuestHost::CreateThread(const std::string& luaFunctionName) {
    char buffer[512];
    sprintf_s(buffer, "--- Quest '%s' is creating a thread for Lua function '%s' ---", m_scriptName.c_str(), luaFunctionName.c_str());
    LogToFile(buffer);

    if (m_threadCount >= MAX_QUEST_THREADS) {
        LogToFile("!!! ERROR: Maximum number of threads (" + std::to_string(MAX_QUEST_THREADS) + ") reached for this quest. Cannot create more. !!!");
        return;
    }

    int threadIndex = m_threadCount++;
    m_threadFunctions[threadIndex] = luaFunctionName;

    sprintf_s(buffer, "    1. Assigning to thread slot #%d.", threadIndex);
    LogToFile(buffer);

    CSpawnedFunc* pSpawnedFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));
    if (pSpawnedFunc) {
        LogToFile("    2. CSpawnedFunc memory allocated.");
        FableString threadNameStr(luaFunctionName.c_str());
        CSpawnedFunc_Construct(pSpawnedFunc, threadNameStr, 0);
        LogToFile("    3. CSpawnedFunc constructed.");

        DWORD base = (DWORD)GetModuleHandleA(NULL);
        auto ASLR_local = [&](DWORD addr) { return (void**)((addr - 0x400000) + base); };

        pSpawnedFunc->pVTable = ASLR_local(0x12F5C24);
        pSpawnedFunc->pThunkToMain = GetMemberFunctionAddress(g_threadRunnerPool[threadIndex]);
        pSpawnedFunc->pOwnerScript = &this->base;

        sprintf_s(buffer, "    4. VTable, Owner, and Thunk (to ThreadRunner<%d>) assigned.", threadIndex);
        LogToFile(buffer);

        FableString classStr("Class");
        AddSpawnedFunction_func(&this->base, pSpawnedFunc, classStr);
        LogToFile("    5. Thread successfully registered with game engine.");
    }
    else {
        LogToFile("!!! C++ ERROR: Game_malloc failed for CSpawnedFunc in CreateThread!");
    }
}


void* g_LuaQuestHostVTable[] = {
    GetMemberFunctionAddress(&LuaQuestHost::Destructor),
    GetMemberFunctionAddress(&LuaQuestHost::RegisterMain),
    GetMemberFunctionAddress(&LuaQuestHost::Main),
    GetMemberFunctionAddress(&LuaQuestHost::Init_Stub),
    GetMemberFunctionAddress(&LuaQuestHost::OnPersist_Stub)
};

LuaQuestHost::LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName) {
    CScriptBase_Construct(&this->base);
    this->pData = data;
    this->pInterface = interface;
    this->m_scriptName = scriptName;
    this->base.pVTable = g_LuaQuestHostVTable;
    this->m_threadCount = 0;
}

// --- Script Registration Helper ---
void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName,
    int scriptId, bool isMaster, tScriptAllocFunc allocFunc) {

    char buffer[512];
    sprintf_s(buffer, "--- Registering Script: '%s' ---", scriptName);
    LogToFile(buffer);

    FableString sectionStr(sectionName);
    FableString scriptNameStr(scriptName);

    LogToFile("    1. Calling CheckSection...");
    CheckSection(pScriptInfoManager, sectionStr);
    LogToFile("    1. CheckSection returned.");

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

    LogToFile("    2. Copying script name...");
    CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);
    LogToFile("    2. Script name copied.");

    LogToFile("    3. Calling AddScript...");
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);
    LogToFile("    3. AddScript returned.");

    LogToFile("    4. Calling SetScriptActiveStatus_Func...");
    SetScriptActiveStatus_Func(&newScriptInfo.Name, ESAS_UNSTARTED);
    LogToFile("    4. SetScriptActiveStatus_Func returned.");

    sprintf_s(buffer, "--- Script '%s' Registered Successfully ---", scriptName);
    LogToFile(buffer);
}

// =================================================================================
// --- AUTOMATED SCRIPT INJECTION LOGIC ---
// =================================================================================
void InjectCustomScripts() {
    void* pScriptInfoManager;
    __asm { mov pScriptInfoManager, esi }

    char buffer[512];
    sprintf_s(buffer, "pScriptInfoManager captured: 0x%p", pScriptInfoManager);
    LogToFile(buffer);

    while (!g_bAPIReady) {
        Sleep(10);
    }

    LogToFile("--- Initializing Lua Manager...");
    LuaManager::GetInstance().Initialize();

    try {
        sol::state& lua = LuaManager::GetInstance().GetLuaState();
        lua.script_file("C:/Temp/quests.lua", [](lua_State*, sol::protected_function_result pfr) {
            sol::error err = pfr;
            LogToFile("!!! LUA LOAD ERROR in quests.lua: " + std::string(err.what()));
            return pfr;
            });

        sol::table questsTable = lua["Quests"];
        if (!questsTable.valid()) return;

        LogToFile("--- Reading quest definitions from quests.lua... ---");
        for (const auto& key_value_pair : questsTable) {
            sol::table questData = key_value_pair.second.as<sol::table>();

            QuestDefinition questDef;
            questDef.name = questData.get_or<std::string>("name", "");
            questDef.file = questData.get_or<std::string>("file", "");
            questDef.id = questData.get_or("id", -1);
            questDef.section = questData.get_or<std::string>("section", "");
            questDef.master = questData.get_or("master", false);

            if (questDef.name.empty()) continue;

            sol::table entityScriptsTable = questData["entity_scripts"];
            if (entityScriptsTable.valid()) {
                for (const auto& entity_kvp : entityScriptsTable) {
                    sol::table entityData = entity_kvp.second.as<sol::table>();
                    EntityScriptDefinition entityDef;
                    entityDef.name = entityData.get_or<std::string>("name", "");
                    entityDef.file = entityData.get_or<std::string>("file", "");
                    entityDef.id = entityData.get_or("id", -1);
                    if (!entityDef.name.empty()) {
                        questDef.entityScripts.push_back(entityDef);
                    }
                }
            }
            g_questDefinitions.push_back(questDef);
        }

        LogToFile("--- Populating flattened script list for allocators... ---");
        for (const auto& quest : g_questDefinitions) {
            g_scriptFileNamesForAllocators.push_back(quest.file);
            sprintf_s(buffer, "    Added '%s' to allocator list.", quest.file.c_str());
            LogToFile(buffer);
            for (const auto& entityScript : quest.entityScripts) {
                g_scriptFileNamesForAllocators.push_back(entityScript.file);
                sprintf_s(buffer, "    Added '%s' to allocator list.", entityScript.file.c_str());
                LogToFile(buffer);
            }
        }

        g_scriptInfos.reserve(g_scriptFileNamesForAllocators.size());
        LogToFile("--- Global script info vector reserved.");

        LogToFile("--- Starting registration loop... ---");
        size_t allocatorIndex = 0;
        for (const auto& quest : g_questDefinitions) {
            if (allocatorIndex >= MAX_TOTAL_SCRIPTS) break;

            sprintf_s(buffer, "Registering Master Quest: '%s' with Allocator #%zu", quest.name.c_str(), allocatorIndex);
            LogToFile(buffer);
            RegisterNewScript(pScriptInfoManager, quest.section.c_str(), quest.name.c_str(), quest.id, quest.master, g_allocatorPool[allocatorIndex++]);

            for (const auto& entityScript : quest.entityScripts) {
                if (allocatorIndex >= MAX_TOTAL_SCRIPTS) break;

                sprintf_s(buffer, "    Registering Entity Script: '%s' with Allocator #%zu", entityScript.name.c_str(), allocatorIndex);
                LogToFile(buffer);
                RegisterNewScript(pScriptInfoManager, quest.section.c_str(), entityScript.name.c_str(), entityScript.id, false, g_allocatorPool[allocatorIndex++]);
            }
        }

    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in InjectCustomScripts !!!!!!!!!!");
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

// --- Setup Thread (UNCHANGED) ---
DWORD WINAPI SetupThread(LPVOID lpParam) {
    InitializeFableAPI();
    while (true) {
        if (g_pDSTGame && *g_pDSTGame) {
            InitializeGameInterface(*g_pDSTGame);
            g_bAPIReady = true;
            return 0;
        }
        Sleep(100);
    }
    return 1;
}

// --- Hook Installation (UNCHANGED) ---
void InstallHook() {
    DWORD base = (DWORD)GetModuleHandleA(NULL);
    if (!base) return;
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

