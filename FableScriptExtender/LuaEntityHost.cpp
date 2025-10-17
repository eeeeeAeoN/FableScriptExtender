#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h" 
#include "GameInterface.h"
#include <sstream> 

// --- Game's Virtual Destructor (VTable[0]) ---
void LuaEntityHost::Destructor(bool bDelete) {
    if (bDelete) {
        LuaManager::GetInstance().UnregisterEntityScriptData(this);
        delete this;
    }
}

// --- Game's Main Loop (VTable[1]) ---
// This backend Main is now universal and contains no logic specific to AI entities.
void LuaEntityHost::Main() {
    // Universal safety check
    if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(this)) {
        return;
    }

    // Call the script-specific Lua Main function.
    try {
        EntityScriptData* pData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pData || !pData->luaMain.valid()) {
            return;
        }

        LogToFile("    [DEBUG] LuaEntityHost::Main: ENTERING call to Lua script '" + pData->scriptName + "'.");

        sol::protected_function_result result = pData->luaMain(pData->pQuestState, &this->m_Me);

        LogToFile("    [DEBUG] LuaEntityHost::Main: EXITED call to Lua script '" + pData->scriptName + "'.");

        if (!result.valid()) {
            if (!pData->errorLogged) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + pData->scriptName + "': " + std::string(err.what()));
                pData->errorLogged = true;
            }
        }

        LogToFile("    [DEBUG] LuaEntityHost::Main: About to return from C++ Main function.");
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Main: " + std::string(e.what()));
    }

    LogToFile("    [DEBUG] LuaEntityHost::Main: FINAL EXIT POINT.");
}


// --- Game's Initialization (VTable[2]) ---
void LuaEntityHost::Init() {
    try {
        EntityScriptData* pData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pData) {
            return;
        }

        std::string scriptPath = "C:/Temp/" + pData->scriptName + ".lua";
        LuaManager::GetInstance().GetLuaState().script_file(scriptPath, pData->env);

        sol::protected_function luaInit = pData->env["Init"];
        pData->luaMain = pData->env["Main"];

        if (luaInit.valid()) {
            sol::protected_function_result result = luaInit(pData->pQuestState, &this->m_Me);
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + pData->scriptName + "': " + std::string(err.what()));
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Init: " + std::string(e.what()));
    }
}

CScriptBase_Retail* LuaEntityHost::GetParentScript_Stub() {
    return &this->m_pParentHost->base;
}

void LuaEntityHost::OnPersist(void* pCtx) {      // NEW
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
    if (this->m_Me.pImp.Info) {
        this->m_Me.pImp.Info->RefCount++;
    }

    // Now we register with the LuaManager, passing the correct parent quest state.
    // The quest state itself can get the master data from its parent host.
    LuaManager::GetInstance().RegisterEntityScriptData(this, scriptName, pParentQuest->GetQuestState());
}

LuaEntityHost::~LuaEntityHost() {}
void LuaEntityHost::OnPredicateFail_Stub() {}
void LuaEntityHost::OnInterrupted_Stub() {}