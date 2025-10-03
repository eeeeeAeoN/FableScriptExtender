#include "FableAPI.h" 
#include "GameInterface.h"
#include "LuaManager.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include <Windows.h>
#include <vector>

// --- Global Flags ---
// g_bAPIReady is now the single source of truth. It's only set to true when
// ALL systems (FableAPI, GameInterface, and Lua) are ready.
bool g_bAPIReady = false;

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

LuaQuestHost::LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName) {
    CScriptBase_Construct(&this->base);
    this->pInterface = interface;
    this->pData = data;
    this->m_scriptName = scriptName;
    this->base.pVTable = g_LuaQuestHostVTable;
    this->m_threadCount = 0;
    this->m_pQuestState = std::make_unique<LuaQuestState>(this, interface);
}

LuaQuestHost::~LuaQuestHost() {}

void LuaQuestHost::Init() {
    // Lua is now guaranteed to be ready by the time this is called.
    LogToFile("--- Quest '" + m_scriptName + "': C++ Init() phase ---");
    try {
        sol::state& lua = LuaManager::GetInstance().GetLuaState();
        std::string scriptPath = "C:/Temp/" + this->m_scriptName + ".lua";
        lua.script_file(scriptPath, [this](lua_State*, sol::protected_function_result pfr) {
            if (!pfr.valid()) { sol::error err = pfr; LogToFile("!!! LUA LOAD ERROR in '" + this->m_scriptName + ".lua': " + std::string(err.what())); }
            return pfr;
            });
        sol::protected_function luaInit = lua["Init"];
        if (luaInit.valid()) {
            sol::protected_function_result result = luaInit(this->m_pQuestState.get());
            if (!result.valid()) { sol::error err = result; LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + m_scriptName + "': " + std::string(err.what())); }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Init for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

void LuaQuestHost::Main() {
    LogToFile("--- Quest '" + m_scriptName + "': C++ Main() phase ---");
    try {
        sol::state& lua = LuaManager::GetInstance().GetLuaState();
        sol::protected_function luaMain = lua["Main"];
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
            sol::state& lua = LuaManager::GetInstance().GetLuaState();
            sol::protected_function luaFunc = lua[funcName];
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
    FableString sectionStr(sectionName);
    FableString scriptNameStr(scriptName);
    CheckSection(pScriptInfoManager, sectionStr);
    g_scriptInfos.emplace_back();
    CScriptInfo& newScriptInfo = g_scriptInfos.back();
    newScriptInfo.pAllocFunc = allocFunc;
    newScriptInfo.pAllocDataFunc = isMaster ? pSunnyvaleDataAlloc_func : (tScriptAllocFunc)pEmptyDataAlloc;
    newScriptInfo.ID = scriptId;
    newScriptInfo.MasterScript = isMaster;
    CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);
    SetScriptActiveStatus_Func(&newScriptInfo.Name, ESAS_UNSTARTED);
}

void InjectCustomScripts() {
    // --- JUST-IN-TIME INITIALIZATION ---
    // This is now the gatekeeper. This code will only run ONCE, the very first
    // time the hook is triggered. By this point, the game is guaranteed to be stable.
    if (!g_bAPIReady) {
        // We can now safely initialize the Game Interface.
        if (g_pDSTGame && *g_pDSTGame) {
            InitializeGameInterface(*g_pDSTGame);
        }
        else {
            LogToFile("!!! CRITICAL: InjectCustomScripts called but g_pDSTGame is null!");
            return;
        }

        // And we can now safely initialize Lua.
        LuaManager::GetInstance().Initialize();

        // Finally, set the flag to prevent this from ever running again.
        g_bAPIReady = true;
        LogToFile("--- Just-In-Time Initialization Complete. All systems ready. ---");
    }
    // --- END JUST-IN-TIME INITIALIZATION ---


    void* pMan;
    __asm { mov pMan, esi }

    try {
        sol::state& lua = LuaManager::GetInstance().GetLuaState();
        lua.script_file("C:/Temp/quests.lua");
        sol::table qTable = lua["Quests"];
        if (!qTable) {
            LogToFile("!!! ERROR: Could not find 'Quests' table in quests.lua");
            return;
        }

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

// The SetupThread is now much simpler. Its only job is to get the addresses
// of functions that are NOT in the CGameScriptInterface VTable.
DWORD WINAPI SetupThread(LPVOID lp) {
    InitializeFableAPI();
    return 0;
}

void InstallHook() {
    DWORD b = (DWORD)GetModuleHandleA(NULL);
    if (!b) return;
    auto a = [&](DWORD ad) { return (ad - 0x400000) + b; };
    DWORD hA = a(0xCDB355);
    DWORD hFA = (DWORD)&MyHook;
    DWORD rO = hFA - hA - 5;
    BYTE p[5] = { 0, 0, 0, 0, 0 };
    p[0] = 0xE9;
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
        InstallHook();
        CreateThread(NULL, 0, SetupThread, NULL, 0, NULL);
    }
    return TRUE;
}

