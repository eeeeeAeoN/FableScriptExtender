#include "FableAPI.h"
#include "GameInterface.h"
#include "LuaManager.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include <Windows.h>
#include <vector>
#include <list> // For the string registry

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
        // This FableString is safe because it's local and the game functions
        // that use it (Construct, AddSpawnedFunction) copy its data immediately.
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

// --- Global Data for Script Registration ---
std::vector<QuestDefinition> g_questDefinitions;
std::vector<std::string> g_scriptFileNamesForAllocators;
std::vector<CScriptInfo> g_scriptInfos;
std::list<FableString> g_scriptStringRegistry; // SOLUTION: This list now owns the FableStrings, preventing their premature destruction.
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

// --- LuaQuestHost Member Function Implementations ---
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

// --- THE FIX ---
void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName, int scriptId, bool isMaster, tScriptAllocFunc allocFunc) {
    // Create the FableString objects directly inside our persistent list.
    // emplace_back constructs the object in-place and returns a reference to it.
    FableString& sectionStr = g_scriptStringRegistry.emplace_back(sectionName);
    FableString& scriptNameStr = g_scriptStringRegistry.emplace_back(scriptName);

    CheckSection(pScriptInfoManager, sectionStr);

    g_scriptInfos.emplace_back();
    CScriptInfo& newScriptInfo = g_scriptInfos.back();
    newScriptInfo.pAllocFunc = allocFunc;
    newScriptInfo.pAllocDataFunc = isMaster ? pSunnyvaleDataAlloc_func : (tScriptAllocFunc)pEmptyDataAlloc;
    newScriptInfo.ID = scriptId;
    newScriptInfo.MasterScript = isMaster;

    // This copy is correct. The script info gets its own copy of the name.
    CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);

    // This now passes a reference to a FableString that lives in our global list,
    // so its memory will not be freed when this function returns.
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);

    SetScriptActiveStatus_Func(&newScriptInfo.Name, ESAS_UNSTARTED);
}

void InjectCustomScripts() {
    void* pMan;
    __asm { mov pMan, esi }

    // This block now runs only once, the first time the hook is called.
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
        sol::state lua;
        lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::table);
        lua.script_file("C:/Temp/quests.lua");
        sol::table qTable = lua["Quests"];
        if (!qTable) {
            LogToFile("!!! ERROR: Could not find 'Quests' table in quests.lua");
            return;
        }

        // --- THE FIX ---
        // Clear all old data, including our string registry, before registering new scripts.
        g_scriptStringRegistry.clear();
        g_questDefinitions.clear();
        g_scriptFileNamesForAllocators.clear();
        g_scriptInfos.clear();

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

        for (auto& q : g_questDefinitions) {
            g_scriptFileNamesForAllocators.push_back(q.file);
            for (auto& es : q.entityScripts) {
                g_scriptFileNamesForAllocators.push_back(es.file);
            }
        }

        g_scriptInfos.reserve(g_scriptFileNamesForAllocators.size());

        size_t idx = 0;
        for (auto& q : g_questDefinitions) {
            if (idx >= MAX_TOTAL_SCRIPTS) break;
            RegisterNewScript(pMan, q.section.c_str(), q.name.c_str(), q.id, q.master, g_allocatorPool[idx++]);
            for (auto& es : q.entityScripts) {
                if (idx >= MAX_TOTAL_SCRIPTS) break;
                RegisterNewScript(pMan, q.section.c_str(), es.name.c_str(), es.id, false, g_allocatorPool[idx++]);
            }
        }
        LogToFile("--- Custom scripts registered with the game. ---");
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
        // All initialization is deferred until the hook is called.
        InstallHook();
    }
    return TRUE;
}
