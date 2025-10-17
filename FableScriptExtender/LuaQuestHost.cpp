#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h"

// Static definition of the thread runner pool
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
    // 1. Initialize the CScriptBase_Retail part of our structure.
    CScriptBase_Construct(&this->base);

    // 2. Set our custom vtable on the base part.
    this->base.pVTable = g_LuaQuestHostVTable;

    // 3. Initialize the members that come after the base structure.
    //    These are now at their correct retail offsets (0x40 and 0x44).
    this->pInterface = interface;
    this->m_pMasterData = static_cast<CQ_SunnyvaleMasterData*>(data);

    // 4. Initialize our internal script extender members.
    this->m_threadCount = 0;
    m_pQuestState = std::make_unique<LuaQuestState>(this, interface);
    LogToFile("    (Quest) LuaQuestHost for '" + scriptName + "' created, owning its state.");
}

LuaQuestHost::~LuaQuestHost() {}

void LuaQuestHost::SetMasterData(CScriptDataBase* pdata)
{
    m_pMasterData = static_cast<CQ_SunnyvaleMasterData*>(pdata);
}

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
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + m_scriptName + "': " + std::string(err.what()));
            }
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
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + m_scriptName + "': " + std::string(err.what()));
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::Main for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

// REPLACE THE OLD CreateThread function with this new implementation
void LuaQuestHost::CreateThread(const std::string& luaFunctionName, const std::string& regionName, sol::variadic_args args) {
    if (m_threadCount >= MAX_QUEST_THREADS) {
        LogToFile("!!! ERROR: Max threads reached for '" + m_scriptName + "'");
        return;
    }
    int threadIndex = m_threadCount++;
    m_threadFunctions[threadIndex] = luaFunctionName;

    // Store the arguments passed from Lua
    m_threadArgs[threadIndex] = std::vector<sol::object>(args.begin(), args.end());

    std::string logMessage = "    Thread '" + luaFunctionName + "' registered in slot #" + std::to_string(threadIndex) + " for region '" + regionName + "'";
    if (args.size() > 0) {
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
        LogToFile(logMessage);
    }
}

template<int N> void LuaQuestHost::ThreadRunner() {
    if (IsActiveThreadTerminating_Quest_API && IsActiveThreadTerminating_Quest_API(&this->base)) {
        return;
    }

    try {
        if (m_threadFunctions.count(N)) {
            const std::string& funcName = m_threadFunctions.at(N);
            sol::protected_function luaFunc = m_env[funcName];
            if (luaFunc.valid()) {
                sol::protected_function_result result;

                // Check if we have arguments stored for this thread
                if (m_threadArgs.count(N)) {
                    // Call the function with the Quest object AND the stored arguments
                    result = luaFunc(this->m_pQuestState.get(), sol::as_args(m_threadArgs.at(N)));
                }
                else {
                    // Call the function with just the Quest object
                    result = luaFunc(this->m_pQuestState.get());
                }

                if (!result.valid()) {
                    sol::error err = result;
                    LogToFile("!!! LUA RUNTIME ERROR in thread '" + funcName + "': " + std::string(err.what()));
                }
            }
        }
    }
    catch (const std::exception&) {
        // ...
    }
}

// Explicitly instantiate the template functions so the linker can find them.
template void LuaQuestHost::ThreadRunner<0>(); template void LuaQuestHost::ThreadRunner<1>(); template void LuaQuestHost::ThreadRunner<2>();
template void LuaQuestHost::ThreadRunner<3>(); template void LuaQuestHost::ThreadRunner<4>(); template void LuaQuestHost::ThreadRunner<5>();
template void LuaQuestHost::ThreadRunner<6>(); template void LuaQuestHost::ThreadRunner<7>(); template void LuaQuestHost::ThreadRunner<8>();
template void LuaQuestHost::ThreadRunner<9>(); template void LuaQuestHost::ThreadRunner<10>(); template void LuaQuestHost::ThreadRunner<11>();
template void LuaQuestHost::ThreadRunner<12>(); template void LuaQuestHost::ThreadRunner<13>(); template void LuaQuestHost::ThreadRunner<14>();
template void LuaQuestHost::ThreadRunner<15>(); template void LuaQuestHost::ThreadRunner<16>(); template void LuaQuestHost::ThreadRunner<17>();
template void LuaQuestHost::ThreadRunner<18>(); template void LuaQuestHost::ThreadRunner<19>();


void LuaQuestHost::Destructor(bool bDelete) {}

void LuaQuestHost::OnPersist(void* pCtx) {
    // ADD THIS LOG LINE
    LogToFile("--- Quest '" + m_scriptName + "': C++ OnPersist() triggered. ---");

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
            // Optional: Log if the Lua script doesn't have an OnPersist function
            // LogToFile("--- Quest '" + m_scriptName + "': No Lua OnPersist() function found. ---");
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaQuestHost::OnPersist for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

void LuaQuestHost::RegisterMain() { AutoRegisterMain(&this->base, GetMemberFunctionAddress(&LuaQuestHost::Main)); }