#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h"
#include "LuaEntityAPI.h"
#include "GameInterface.h"
#include <algorithm>

typedef void(LuaQuestHost::* tThreadRunner)();

#define TR(n) &LuaQuestHost::ThreadRunner<n>
#define TR_8(b) TR(b+0), TR(b+1), TR(b+2), TR(b+3), TR(b+4), TR(b+5), TR(b+6), TR(b+7)
#define TR_64(b) TR_8(b+0), TR_8(b+8), TR_8(b+16), TR_8(b+24), TR_8(b+32), TR_8(b+40), TR_8(b+48), TR_8(b+56)

tThreadRunner g_threadRunnerPool[MAX_QUEST_THREADS] = {
    TR_64(0)
};

LuaQuestHost::LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName)
    : m_scriptName(scriptName),
    m_pQuestState(nullptr),
    m_pLuaState(std::make_unique<sol::state>()),
    m_pEntityAPI(nullptr),
    m_env(*m_pLuaState, sol::create, m_pLuaState->globals()),
    m_mainThreadState(nullptr),
    m_mainThreadRef(LUA_NOREF),
    m_activeSlots{ false }
{
    m_pLuaState->open_libraries(sol::lib::base, sol::lib::string, sol::lib::math, sol::lib::table, sol::lib::package);

    if (!g_fseBasePath.empty()) {
        std::string normalizedBase = g_fseBasePath;
        std::replace(normalizedBase.begin(), normalizedBase.end(), '\\', '/');
        (*m_pLuaState)["package"]["path"] = normalizedBase + "/?.lua;" + normalizedBase + "/?/init.lua";
    }

    m_pEntityAPI = LuaManager::GetInstance().RegisterBindingsInState(*m_pLuaState);

    lua_State* mainL = m_pLuaState->lua_state();
    m_mainThreadState = lua_newthread(mainL);
    m_mainThreadRef = luaL_ref(mainL, LUA_REGISTRYINDEX);

    CScriptBase_Construct(&this->base);

    this->base.pVTable = g_LuaQuestHostVTable;
    this->pInterface = interface;
    this->m_pMasterData = static_cast<CQ_SunnyvaleMasterData*>(data);
    m_pQuestState = std::make_unique<LuaQuestState>(this, interface);
    LogVerboseToFile("    (Quest) LuaQuestHost for '" + scriptName + "' created (Shared Quest VM enabled).");
}

void LuaQuestHost::CleanupThreads() {
    if (m_pLuaState) {
        lua_State* mainL = m_pLuaState->lua_state();
        for (auto& pair : m_threads) {
            if (pair.second.registryRef != LUA_NOREF) {
                luaL_unref(mainL, LUA_REGISTRYINDEX, pair.second.registryRef);
                pair.second.registryRef = LUA_NOREF;
            }
        }
        if (m_mainThreadRef != LUA_NOREF) {
            luaL_unref(mainL, LUA_REGISTRYINDEX, m_mainThreadRef);
            m_mainThreadRef = LUA_NOREF;
        }
    }
    m_threads.clear();
    for (int i = 0; i < MAX_QUEST_THREADS; ++i) {
        m_activeSlots[i] = false;
    }
}

LuaQuestHost::~LuaQuestHost() {
    // Run CScriptBase::~CScriptBase FIRST while m_pLuaState and m_pEntityAPI are still alive,
    // so child LuaEntityHost instances cleanly unref their Lua threads and release control handles.
    if (CScriptBase_Destruct) {
        CScriptBase_Destruct(&this->base);
    }
    LuaManager::GetInstance().UnregisterEntitiesForParent(this);
    CleanupThreads();
    if (m_pEntityAPI) {
        m_pEntityAPI->ReleaseControl(nullptr);
    }
    m_env = sol::environment();
    m_pQuestState.reset();
    m_pEntityAPI.reset();
    m_pLuaState.reset();
}

void LuaQuestHost::SetMasterData(CScriptDataBase* pdata)
{
    m_pMasterData = static_cast<CQ_SunnyvaleMasterData*>(pdata);
}

const std::string& LuaQuestHost::GetScriptName() const {
    return m_scriptName;
}

void LuaQuestHost::Init() {
    LogVerboseToFile("--- Quest '" + m_scriptName + "': C++ Init() phase ---");
    try {
        std::string scriptPath = GetScriptPath(m_scriptName);
        LogVerboseToFile("    Loading quest script from: " + scriptPath);
        m_pLuaState->script_file(scriptPath, m_env);

        sol::protected_function luaInit = m_env["Init"];
        if (luaInit.valid()) {
            sol::protected_function_result result = luaInit(this->m_pQuestState.get());
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + m_scriptName + "': " + std::string(err.what()));
            }
        }
    }
    catch (const std::exception& e) {
        std::string errorMsg = "!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Init for '";
        errorMsg += m_scriptName + "': " + e.what();
        LogToFile(errorMsg);
        MessageBoxA(NULL, errorMsg.c_str(), "FSE LUA ERROR", MB_OK | MB_ICONERROR);
    }
}

void LuaQuestHost::Main() {
    LogVerboseToFile("--- Quest '" + m_scriptName + "': C++ Main() phase ---");
    if (IsActiveThreadTerminating_Quest_API && IsActiveThreadTerminating_Quest_API(&this->base)) {
        return;
    }
    if (this->pInterface && IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(this->pInterface)) {
        return;
    }

    try {
        lua_State* threadL = m_mainThreadState ? m_mainThreadState : m_pLuaState->lua_state();
        sol::environment env(threadL, m_env);
        sol::protected_function luaMain = env["Main"];
        if (luaMain.valid()) {
            sol::protected_function_result result = luaMain(this->m_pQuestState.get());
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + m_scriptName + "': " + std::string(err.what()));
            }
        }
        else {
            LogVerboseToFile("--- Quest '" + m_scriptName + "': No Lua Main() function found. ---");
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Main for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

void LuaQuestHost::CreateThread(const std::string& luaFunctionName, const std::string& regionName, const std::vector<sol::object>& args) {
    int threadIndex = -1;
    for (int i = 0; i < MAX_QUEST_THREADS; ++i) {
        if (!m_activeSlots[i]) {
            threadIndex = i;
            break;
        }
    }

    if (threadIndex == -1) {
        LogToFile("!!! ERROR: Max concurrent threads reached (" + std::to_string(MAX_QUEST_THREADS) + ") for '" + m_scriptName + "'");
        return;
    }
    m_activeSlots[threadIndex] = true;

    lua_State* mainL = m_pLuaState->lua_state();
    lua_State* threadL = lua_newthread(mainL);
    int threadRef = luaL_ref(mainL, LUA_REGISTRYINDEX);

    QuestThreadInfo info;
    info.functionName = luaFunctionName;
    info.args = args;
    info.threadState = threadL;
    info.registryRef = threadRef;
    m_threads[threadIndex] = std::move(info);

    std::string logMessage = "    Thread '" + luaFunctionName + "' registered in slot #" + std::to_string(threadIndex) + " for region '" + regionName + "'";
    if (!args.empty()) {
        logMessage += " with " + std::to_string(args.size()) + " argument(s).";
    }

    CSpawnedFunc* pFunc = (CSpawnedFunc*)Game_malloc(sizeof(CSpawnedFunc));
    if (pFunc) {
        FableString name(luaFunctionName.c_str());
        CSpawnedFunc_Construct(pFunc, name, 0);
        pFunc->pVTable = ASLR<void**>(0x12F5C24);
        pFunc->pThunkToMain = GetMemberFunctionAddress(g_threadRunnerPool[threadIndex]);
        pFunc->pOwnerScript = &this->base;
        FableString section(regionName.c_str());
        AddSpawnedFunction_func(&this->base, pFunc, section);
        LogVerboseToFile(logMessage);
    }
    else {
        if (threadRef != LUA_NOREF) {
            luaL_unref(mainL, LUA_REGISTRYINDEX, threadRef);
        }
        m_threads.erase(threadIndex);
        m_activeSlots[threadIndex] = false;
        LogToFile("!!! ERROR: Failed to allocate CSpawnedFunc for thread '" + luaFunctionName + "' in '" + m_scriptName + "'");
    }
}

template<int N> void LuaQuestHost::ThreadRunner() {
    struct SlotCleanup {
        LuaQuestHost* pHost;
        int slot;
        ~SlotCleanup() {
            if (pHost) {
                if (pHost->m_pLuaState) {
                    lua_State* mainL = pHost->m_pLuaState->lua_state();
                    auto it = pHost->m_threads.find(slot);
                    if (it != pHost->m_threads.end()) {
                        if (it->second.registryRef != LUA_NOREF) {
                            luaL_unref(mainL, LUA_REGISTRYINDEX, it->second.registryRef);
                            it->second.registryRef = LUA_NOREF;
                        }
                        pHost->m_threads.erase(it);
                    }
                }
                if (slot >= 0 && slot < MAX_QUEST_THREADS) {
                    pHost->m_activeSlots[slot] = false;
                }
            }
        }
    } cleanup{ this, N };

    if (IsActiveThreadTerminating_Quest_API && IsActiveThreadTerminating_Quest_API(&this->base)) {
        return;
    }
    if (this->pInterface && IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(this->pInterface)) {
        return;
    }

    try {
        auto it = m_threads.find(N);
        if (it != m_threads.end()) {
            QuestThreadInfo& info = it->second;
            const std::string& funcName = info.functionName;
            lua_State* threadL = info.threadState;

            if (!threadL) {
                LogToFile("!!! ERROR: ThreadRunner<" + std::to_string(N) + "> has null threadState!");
                return;
            }

            sol::environment env(threadL, m_env);
            sol::protected_function luaFunc = env[funcName];
            if (luaFunc.valid()) {
                sol::protected_function_result result;

                if (!info.args.empty()) {
                    result = luaFunc(this->m_pQuestState.get(), sol::as_args(info.args));
                }
                else {
                    result = luaFunc(this->m_pQuestState.get());
                }

                if (!result.valid()) {
                    sol::error err = result;
                    LogToFile("!!! LUA RUNTIME ERROR in thread '" + funcName + "': " + std::string(err.what()));
                }
            }
            else {
                LogToFile("!!! ERROR: Function '" + funcName + "' not found in quest environment for thread slot #" + std::to_string(N));
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in ThreadRunner<" + std::to_string(N) + ">: " + std::string(e.what()));
    }
}

#define INST_TR(n) template void LuaQuestHost::ThreadRunner<n>();
#define INST_TR_8(b) INST_TR(b+0) INST_TR(b+1) INST_TR(b+2) INST_TR(b+3) INST_TR(b+4) INST_TR(b+5) INST_TR(b+6) INST_TR(b+7)
#define INST_TR_64(b) INST_TR_8(b+0) INST_TR_8(b+8) INST_TR_8(b+16) INST_TR_8(b+24) INST_TR_8(b+32) INST_TR_8(b+40) INST_TR_8(b+48) INST_TR_8(b+56)

INST_TR_64(0)

void* __thiscall LuaQuestHost::Destructor(unsigned int flags) {
    LogVerboseToFile("    (Quest) LuaQuestHost::Destructor called for '" + m_scriptName + "' (flags=" + std::to_string(flags) + ")");
    if (flags & 1) {
        delete this;
    }
    else {
        this->~LuaQuestHost();
    }
    return this;
}

void LuaQuestHost::OnPersist(void* pCtx) {
    LogVerboseToFile("--- Quest '" + m_scriptName + "': C++ OnPersist() triggered. ---");

    try {
        sol::protected_function luaOnPersist = m_env["OnPersist"];
        if (luaOnPersist.valid()) {
            sol::protected_function_result result = luaOnPersist(this->m_pQuestState.get(), pCtx);
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in OnPersist() of '" + m_scriptName + "': " + std::string(err.what()));
            }
        }
        else {
            LogVerboseToFile("--- Quest '" + m_scriptName + "': No Lua OnPersist() function found. ---");
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::OnPersist for '" + m_scriptName + "': " + std::string(e.what()));
    }

    LogVerboseToFile("--- Quest '" + m_scriptName + "': C++ OnPersist() completed. ---");
}

void LuaQuestHost::RegisterMain() { AutoRegisterMain(&this->base, GetMemberFunctionAddress(&LuaQuestHost::Main)); }