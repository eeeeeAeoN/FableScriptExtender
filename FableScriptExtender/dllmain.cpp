#include "FableAPI.h" 
#include "GameInterface.h"
#include "LuaManager.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include <Windows.h>
#include <vector>

// --- Global Flags ---
// This flag now tracks the one-time initialization of the entire hook system.
static bool g_bHookInitialized = false;

// --- Forward Declarations ---
void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName, int scriptId, bool isMaster, tScriptAllocFunc allocFunc);

template<typename T_Function>
inline void* GetMemberFunctionAddress(T_Function func) {
    union { T_Function func_ptr; void* void_ptr; } converter;
    converter.func_ptr = func;
    return converter.void_ptr;
}

inline void AutoRegisterMain(CScriptBase_Retail* pScriptBase, void* pMainFunction) {
    CSpawnedFunc* pSpawnedFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));
    if (pSpawnedFunc) {
        FableString mainStr("Main");
        CSpawnedFunc_Construct(pSpawnedFunc, mainStr, 0);
        pSpawnedFunc->pVTable = ASLR<void**>(0x12F5C24);
        pSpawnedFunc->pThunkToMain = pMainFunction;
        pSpawnedFunc->pOwnerScript = pScriptBase;
        FableString classStr("Class");
        AddSpawnedFunction_func(pScriptBase, pSpawnedFunc, classStr);
    }
}

constexpr int MAX_QUEST_THREADS = 20;
typedef void(LuaQuestHost::* tThreadRunner)();
tThreadRunner g_threadRunnerPool[MAX_QUEST_THREADS] = {
    &LuaQuestHost::ThreadRunner<0>,  &LuaQuestHost::ThreadRunner<1>,  &LuaQuestHost::ThreadRunner<2>,  &LuaQuestHost::ThreadRunner<3>,  &LuaQuestHost::ThreadRunner<4>,
    &LuaQuestHost::ThreadRunner<5>,  &LuaQuestHost::ThreadRunner<6>,  &LuaQuestHost::ThreadRunner<7>,  &LuaQuestHost::ThreadRunner<8>,  &LuaQuestHost::ThreadRunner<9>,
    &LuaQuestHost::ThreadRunner<10>, &LuaQuestHost::ThreadRunner<11>, &LuaQuestHost::ThreadRunner<12>, &LuaQuestHost::ThreadRunner<13>, &LuaQuestHost::ThreadRunner<14>,
    &LuaQuestHost::ThreadRunner<15>, &LuaQuestHost::ThreadRunner<16>, &LuaQuestHost::ThreadRunner<17>, &LuaQuestHost::ThreadRunner<18>, &LuaQuestHost::ThreadRunner<19>
};

struct EntityScriptDefinition { std::string name, file; int id; };
struct QuestDefinition { std::string name, file, section; int id; bool master; std::vector<EntityScriptDefinition> entityScripts; };
std::vector<QuestDefinition> g_questDefinitions;
std::vector<std::string> g_scriptFileNamesForAllocators;
std::vector<CScriptInfo> g_scriptInfos;
constexpr int MAX_TOTAL_SCRIPTS = 100;

template<int N>
CScriptBase_Retail* __fastcall QuestAllocator(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    if (N >= g_scriptFileNamesForAllocators.size()) return nullptr;
    const std::string& scriptName = g_scriptFileNamesForAllocators[N];
    return &(new LuaQuestHost(pData, pInterface, scriptName))->base;
}

tScriptAllocFunc g_allocatorPool[MAX_TOTAL_SCRIPTS] = { &QuestAllocator<0>, &QuestAllocator<1>, &QuestAllocator<2>, &QuestAllocator<3>, &QuestAllocator<4>, &QuestAllocator<5>, &QuestAllocator<6>, &QuestAllocator<7>, &QuestAllocator<8>, &QuestAllocator<9> };

void* g_LuaQuestHostVTable[] = {
    GetMemberFunctionAddress(&LuaQuestHost::Destructor),
    GetMemberFunctionAddress(&LuaQuestHost::RegisterMain),
    GetMemberFunctionAddress(&LuaQuestHost::Main),
    GetMemberFunctionAddress(&LuaQuestHost::Init),
    GetMemberFunctionAddress(&LuaQuestHost::OnPersist_Stub)
};

LuaQuestHost::LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName)
    : m_scriptName(scriptName),
    m_pQuestState(nullptr),
    m_env(LuaManager::GetInstance().GetLuaState(), sol::create, LuaManager::GetInstance().GetLuaState().globals())
{
    CScriptBase_Construct(&this->base);
    this->pInterface = interface;
    this->pData = data;
    this->base.pVTable = g_LuaQuestHostVTable;
    this->m_threadCount = 0;
    this->m_pQuestState = std::make_unique<LuaQuestState>(this, interface);
}

LuaQuestHost::~LuaQuestHost() {}

const std::string& LuaQuestHost::GetScriptName() const {
    return m_scriptName;
}

void LuaQuestHost::Init() {
    LogToFile("--- Quest '" + m_scriptName + "': C++ Init() phase ---");
    try {
        std::string scriptPath = "C:/Temp/" + this->m_scriptName + ".lua";
        LuaManager::GetInstance().GetLuaState().script_file(scriptPath, m_env);

        sol::protected_function luaInit = m_env["Init"];
        if (luaInit.valid()) {
            sol::protected_function_result result = luaInit(this->m_pQuestState.get());
            if (!result.valid()) { sol::error err = result; LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + m_scriptName + "': " + std::string(err.what())); }
        }
        else {
            LogToFile("    (Info) Lua script '" + m_scriptName + "' has no Init() function. Skipping.");
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Init for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

void LuaQuestHost::Main() {
    LogToFile("--- Quest '" + m_scriptName + "': C++ Main() phase ---");
    try {
        sol::protected_function luaMain = m_env["Main"];
        if (luaMain.valid()) {
            sol::protected_function_result result = luaMain(this->m_pQuestState.get());
            if (!result.valid()) { sol::error err = result; LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + m_scriptName + "': " + std::string(err.what())); }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Main for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

void LuaQuestHost::CreateThread(const std::string& luaFunctionName) {
    if (m_threadCount >= MAX_QUEST_THREADS) { LogToFile("!!! ERROR: Max threads reached for '" + m_scriptName + "'"); return; }
    int threadIndex = m_threadCount++;
    m_threadFunctions[threadIndex] = luaFunctionName;
    CSpawnedFunc* pFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));
    if (pFunc) {
        FableString name(luaFunctionName.c_str());
        CSpawnedFunc_Construct(pFunc, name, 0);
        pFunc->pVTable = ASLR<void**>(0x12F5C24);
        pFunc->pThunkToMain = GetMemberFunctionAddress(g_threadRunnerPool[threadIndex]);
        pFunc->pOwnerScript = &this->base;
        FableString section("Class");
        AddSpawnedFunction_func(&this->base, pFunc, section);
        LogToFile("    Thread '" + luaFunctionName + "' registered in slot #" + std::to_string(threadIndex));
    }
}

template<int N> void LuaQuestHost::ThreadRunner() {
    try {
        if (m_threadFunctions.count(N)) {
            const std::string& funcName = m_threadFunctions.at(N);
            sol::protected_function luaFunc = m_env[funcName];
            if (luaFunc.valid()) {
                sol::protected_function_result result = luaFunc(this->m_pQuestState.get());
                if (!result.valid()) { sol::error err = result; LogToFile("!!! LUA RUNTIME ERROR in thread '" + funcName + "': " + std::string(err.what())); }
            }
        }
    }
    catch (const std::exception& e) { LogToFile("!!!!!!!!!! C++ EXCEPTION in ThreadRunner !!!!!!!!!!"); }
}

void LuaQuestHost::Destructor(bool bDelete) {}
void LuaQuestHost::OnPersist_Stub(void* pCtx) {}
void LuaQuestHost::RegisterMain() { AutoRegisterMain(&this->base, GetMemberFunctionAddress(&LuaQuestHost::Main)); }

void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName, int scriptId, bool isMaster, tScriptAllocFunc allocFunc) {
    // --- DIAGNOSTIC MODIFICATION ---
    // Instead of creating FableStrings on the stack, we create them on the heap.
    // We will NOT delete them. This is an intentional memory leak for testing.
    // If the crashes stop, it proves the FableString destructor was the cause.
    FableString* pSectionStr = new FableString(sectionName);
    FableString* pScriptNameStr = new FableString(scriptName);

    CheckSection(pScriptInfoManager, *pSectionStr);

    g_scriptInfos.emplace_back();
    CScriptInfo& newScriptInfo = g_scriptInfos.back();
    newScriptInfo.pAllocFunc = allocFunc;
    newScriptInfo.pAllocDataFunc = isMaster ? pSunnyvaleDataAlloc_func : (tScriptAllocFunc)pEmptyDataAlloc;
    newScriptInfo.ID = scriptId;
    newScriptInfo.MasterScript = isMaster;

    // The copy here is good, it means the script name itself is likely safe.
    CCharString_Construct_Copy(&newScriptInfo.Name, pScriptNameStr->get());

    // AddScript is the most likely function to hold onto the section string pointer.
    AddScript(pScriptInfoManager, &newScriptInfo, *pSectionStr);

    SetScriptActiveStatus_Func(&newScriptInfo.Name, ESAS_UNSTARTED);

    // Notice there is no 'delete pSectionStr' or 'delete pScriptNameStr'.
    // We are leaking them on purpose.
}

void InjectCustomScripts() {
    void* pMan;
    __asm { mov pMan, esi }

    // --- ONE-TIME INITIALIZATION ---
    // This block now runs only once, the first time the hook is called,
    // ensuring all APIs are initialized synchronously and safely.
    if (!g_bHookInitialized) {
        LogToFile("--- Hook triggered for the first time. Initializing systems... ---");
        InitializeFableAPI();
        if (g_pDSTGame && *g_pDSTGame) {
            InitializeGameInterface(*g_pDSTGame);
            LuaManager::GetInstance().Initialize();
            g_bHookInitialized = true;
            LogToFile("--- All systems initialized successfully. ---");
        }
        else {
            LogToFile("!!! CRITICAL: Could not initialize systems. g_pDSTGame is null. !!!");
            return;
        }
    }

    try {
        LogToFile("[Diag] Top of try block."); // Canary #1
        sol::state lua;
        lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::table);

        LogToFile("[Diag] Lua state created. Loading file quests.lua..."); // Canary #2
        lua.script_file("C:/Temp/quests.lua");

        LogToFile("[Diag] quests.lua loaded. Accessing 'Quests' table..."); // Canary #3
        sol::table qTable = lua["Quests"];
        if (!qTable) {
            LogToFile("!!! ERROR: Could not find 'Quests' table in quests.lua");
            return;
        }

        LogToFile("[Diag] Clearing old definitions..."); // Canary #4
        g_questDefinitions.clear();
        g_scriptFileNamesForAllocators.clear();
        g_scriptInfos.clear();

        LogToFile("[Diag] Starting to parse Quests table..."); // Canary #5
        for (auto kvp : qTable) {
            // This loop is a prime suspect for memory issues.
            // Let's log each iteration.
            sol::table qd = kvp.second;
            std::string questName = qd["name"];
            LogToFile("[Diag]   - Parsing quest: " + questName);
        }
        LogToFile("[Diag] Finished parsing Quests table."); // Canary #6

        // Re-run the parsing to actually populate the vectors
        for (auto kvp : qTable) {
            sol::table qd = kvp.second;
            g_questDefinitions.emplace_back(QuestDefinition{ qd["name"], qd["file"], qd["section"], qd["id"], qd["master"] });
            sol::table es = qd["entity_scripts"];
            if (es) {
                for (auto es_kvp : es) {
                    sol::table ed = es_kvp.second;
                    g_questDefinitions.back().entityScripts.emplace_back(EntityScriptDefinition{ ed["name"], ed["file"], ed["id"] });
                }
            }
        }

        LogToFile("[Diag] Populating allocator filenames..."); // Canary #7
        for (auto& q : g_questDefinitions) {
            g_scriptFileNamesForAllocators.push_back(q.file);
            for (auto& es : q.entityScripts) {
                g_scriptFileNamesForAllocators.push_back(es.file);
            }
        }

        LogToFile("[Diag] Reserving script info memory..."); // Canary #8
        g_scriptInfos.reserve(g_scriptFileNamesForAllocators.size());

        LogToFile("[Diag] Starting script registration loop..."); // Canary #9
        size_t idx = 0;
        for (auto& q : g_questDefinitions) {
            if (idx >= MAX_TOTAL_SCRIPTS) break;
            LogToFile("[Diag]   - Registering quest script: " + q.name); // Canary #9a
            RegisterNewScript(pMan, q.section.c_str(), q.name.c_str(), q.id, q.master, g_allocatorPool[idx++]);
            for (auto& es : q.entityScripts) {
                if (idx >= MAX_TOTAL_SCRIPTS) break;
                LogToFile("[Diag]   - Registering entity script: " + es.name); // Canary #9b
                RegisterNewScript(pMan, q.section.c_str(), es.name.c_str(), es.id, false, g_allocatorPool[idx++]);
            }
        }
        LogToFile("--- Custom scripts registered with the game. ---"); // Final success message
    }
    catch (const std::exception& e) {
        LogToFile("C++ EXCEPTION in InjectCustomScripts: " + std::string(e.what()));
    }
}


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

void InstallHook() {
    // We must call this first to get the base address for ASLR calculations.
    InitializeFableAPI();
    DWORD hA = ASLR<DWORD>(0xCDB355);
    DWORD hFA = (DWORD)&MyHook;
    DWORD rO = hFA - hA - 5;
    BYTE p[5] = { 0xE9, 0, 0, 0, 0 };
    memcpy(p + 1, &rO, 4);
    DWORD oP;
    if (VirtualProtect((LPVOID)hA, 5, PAGE_EXECUTE_READWRITE, &oP)) {
        memcpy((void*)hA, p, 5);
        VirtualProtect((LPVOID)hA, 5, oP, &oP);
    }
}

BOOL APIENTRY DllMain(HMODULE h, DWORD r, LPVOID lp) {
    if (r == DLL_PROCESS_ATTACH) {
        std::ofstream("C:/Temp/FableQuestHook.log", std::ios::trunc);
        LogToFile("--- Fable Custom Quest DLL Attached ---");
        DisableThreadLibraryCalls(h);
        // DllMain is now safe: it only installs the hook.
        // All other initialization is deferred until the hook is called.
        InstallHook();
    }
    return TRUE;
}