#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h" 
#include "GameInterface.h"
#include <sstream> 

void LuaEntityHost::Destructor(bool bDelete) {
    if (bDelete) {

        std::stringstream ss;
        ss << "    [LuaEntityHost::Destructor] Cleaning up host 0x" << std::hex << (DWORD)this;
        LogToFile(ss.str());

        LuaManager::GetInstance().UnregisterEntityScriptData(this);
    }
}

void LuaEntityHost::Main() {
    if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(this)) {
        return;
    }

    EntityScriptData* pData = nullptr;
    std::string scriptNameForLog = "UNKNOWN";

    try {
        pData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pData || !pData->luaMain.valid()) {
            return;
        }

        scriptNameForLog = pData->scriptName;
        sol::call_status status = pData->luaMain.status();

        // Check if coroutine is runnable (i.e., new or yielded)
        // sol::call_status::ok is for a *new* coroutine.
        // sol::call_status::yielded is for a *paused* coroutine.
        // If it's not one of these, it's finished or errored, so we don't run.
        if (status != sol::call_status::ok && status != sol::call_status::yielded) {
            return;
        }

        sol::protected_function_result result;
        if (status == sol::call_status::ok) {
            // This is the first run
            LogToFile("    [LuaEntityHost::Main] >>>>> STARTING LUA COROUTINE for '" + scriptNameForLog + "' <<<<<");
            result = pData->luaMain(pData->pQuestState, &this->m_Me);
        }
        else {
            // This is a subsequent run (it was yielded)
            LogToFile("    [LuaEntityHost::Main] >>>>> RESUMING LUA COROUTINE for '" + scriptNameForLog + "' <<<<<");
            result = pData->luaMain(); // Resume
        }

        // Log the new status after the run
        if (pData->luaMain.status() == sol::call_status::ok) {
            LogToFile("    [LuaEntityHost::Main] >>>>> LUA COROUTINE FINISHED for '" + scriptNameForLog + "' <<<<<");
        }
        else if (pData->luaMain.status() == sol::call_status::yielded) {
            LogToFile("    [LuaEntityHost::Main] >>>>> LUA COROUTINE YIELDED for '" + scriptNameForLog + "' <<<<<");
        }

        if (!result.valid()) {
            if (!pData->errorLogged) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + pData->scriptName + "': " + std::string(err.what()));
                pData->errorLogged = true;
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Main for '" + scriptNameForLog + "': " + std::string(e.what()));
        pData->errorLogged = true;
    }
    // The return from this C++ function *is* the yield to the entity scheduler.
}

void LuaEntityHost::Init() {
    EntityScriptData* pScriptData = nullptr;
    try {
        pScriptData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pScriptData) {
            return;
        }

        std::string scriptPath = GetScriptPath(pScriptData->scriptName);
        LogToFile("    Loading entity script from: " + scriptPath);

        LuaManager::GetInstance().GetLuaState().script_file(scriptPath, pScriptData->env);

        sol::protected_function luaInit = pScriptData->env["Init"];

        sol::protected_function mainFunc = pScriptData->env["Main"];
        if (mainFunc.valid()) {
            pScriptData->luaMain = mainFunc;
        }

        if (luaInit.valid()) {
            sol::protected_function_result result = luaInit(pScriptData->pQuestState, &this->m_Me);
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + pScriptData->scriptName + "': " + std::string(err.what()));
            }
        }
    }
    catch (const std::exception& e) {
        std::string errorMsg = "!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Init for entity '";
        errorMsg += (pScriptData ? pScriptData->scriptName : "UNKNOWN") + "': " + e.what();
        LogToFile(errorMsg);
        MessageBoxA(NULL, errorMsg.c_str(), "FSE LUA ERROR", MB_OK | MB_ICONERROR);
    }
}

CScriptBase_Retail* LuaEntityHost::GetParentScript_Stub() {
    return &this->m_pParentHost->base;
}

void LuaEntityHost::OnPersist(void* pCtx) {
    EntityScriptData* pData = LuaManager::GetInstance().GetEntityScriptData(this);
    if (!pData) {
        LogToFile("--- Entity <Unknown>: C++ OnPersist triggered (Could not get script data). ---");
        return;
    }

    LogToFile("--- Entity '" + pData->scriptName + "': C++ OnPersist triggered. ---");

    try {
        sol::protected_function luaOnPersist = pData->env["OnPersist"];
        if (luaOnPersist.valid()) {
            sol::protected_function_result result = luaOnPersist(pData->pQuestState, &this->m_Me, pCtx);
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in OnPersist() of entity '" + pData->scriptName + "': " + std::string(err.what()));
                pData->errorLogged = true;
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::OnPersist for entity '" + pData->scriptName + "': " + std::string(e.what()));
        pData->errorLogged = true;
    }
}

LuaEntityHost::LuaEntityHost(CScriptDataBase* pMasterData, LuaQuestHost* pParentQuest, const CScriptThing* thing, const std::string& scriptName)
    : pInterface(pParentQuest->pInterface), m_pParentHost(pParentQuest), pData(pMasterData), unknown_1C(0)
{
    this->pVTable = g_LuaEntityHostVTable;
    memcpy(&this->m_Me, thing, sizeof(CScriptThing));

    LuaManager::GetInstance().RegisterEntityScriptData(this, scriptName, pParentQuest->GetQuestState());
}

LuaEntityHost::~LuaEntityHost() {}

void LuaEntityHost::OnPredicateFail_Stub() {}

void LuaEntityHost::OnInterrupted_Stub() {}