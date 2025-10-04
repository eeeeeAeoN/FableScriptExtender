#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h"

// [COMPILER_FIX] Moved threading definitions here from the header.
// This is the correct place for them as they are implementation details of this class.
constexpr int MAX_QUEST_THREADS = 20;
typedef void(LuaQuestHost::* tThreadRunner)();
tThreadRunner g_threadRunnerPool[MAX_QUEST_THREADS] = {
    &LuaQuestHost::ThreadRunner<0>,  &LuaQuestHost::ThreadRunner<1>,  &LuaQuestHost::ThreadRunner<2>,  &LuaQuestHost::ThreadRunner<3>,  &LuaQuestHost::ThreadRunner<4>,
    &LuaQuestHost::ThreadRunner<5>,  &LuaQuestHost::ThreadRunner<6>,  &LuaQuestHost::ThreadRunner<7>,  &LuaQuestHost::ThreadRunner<8>,  &LuaQuestHost::ThreadRunner<9>,
    &LuaQuestHost::ThreadRunner<10>, &LuaQuestHost::ThreadRunner<11>, &LuaQuestHost::ThreadRunner<12>, &LuaQuestHost::ThreadRunner<13>, &LuaQuestHost::ThreadRunner<14>,
    &LuaQuestHost::ThreadRunner<15>, &LuaQuestHost::ThreadRunner<16>, &LuaQuestHost::ThreadRunner<17>, &LuaQuestHost::ThreadRunner<18>, &LuaQuestHost::ThreadRunner<19>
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

    // This is a parent/master quest script, so it creates and owns its own LuaQuestState.
    m_pQuestState = std::make_unique<LuaQuestState>(this, interface);
    LogToFile("    (Quest) LuaQuestHost for '" + scriptName + "' created, owning its state.");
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

