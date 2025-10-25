#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h" 
#include "GameInterface.h"
#include <sstream> 

void LuaEntityHost::Destructor(bool bDelete) {
    if (bDelete) {
        // --- START FIX ---
        // REMOVED the RefCount-- block.
        // We no longer own a reference, so we don't decrement.
        // --- END FIX ---

        std::stringstream ss;
        ss << "    [LuaEntityHost::Destructor] Cleaning up host 0x" << std::hex << (DWORD)this;
        LogToFile(ss.str());

        LuaManager::GetInstance().UnregisterEntityScriptData(this);
        // 'delete this' is NOT called here. It's handled by CustomEntityHostDeleter.
        // We're just in the vtable destructor.
    }
}

void LuaEntityHost::Main() {
    if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(this)) {
        return;
    }

    // --- MODIFY THIS SECTION ---
    EntityScriptData* pData = nullptr;
    std::string scriptNameForLog = "UNKNOWN";

    try {
        pData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pData || !pData->luaMain.valid()) {
            return;
        }

        scriptNameForLog = pData->scriptName; // Get the name for logging
        LogToFile("    [LuaEntityHost::Main] >>>>> ENTERING LUA CALL for '" + scriptNameForLog + "' <<<<<");

        sol::protected_function_result result = pData->luaMain(pData->pQuestState, &this->m_Me);

        LogToFile("    [LuaEntityHost::Main] >>>>> EXITED LUA CALL for '" + scriptNameForLog + "' <<<<<");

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
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Main for '" + scriptNameForLog + "': " + std::string(e.what()));
    }

    LogToFile("    [DEBUG] LuaEntityHost::Main: FINAL EXIT POINT.");
}

void LuaEntityHost::Init() {
    EntityScriptData* pScriptData = nullptr; // Create the variable outside the 'try' block
    try {
        pScriptData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pScriptData) {
            return;
        }

        // MODIFIED: Use pScriptData instead of pData
        std::string scriptPath = GetScriptPath(pScriptData->scriptName);
        LogToFile("    Loading entity script from: " + scriptPath);

        LuaManager::GetInstance().GetLuaState().script_file(scriptPath, pScriptData->env);

        sol::protected_function luaInit = pScriptData->env["Init"];
        pScriptData->luaMain = pScriptData->env["Main"]; // MODIFIED: Use pScriptData

        if (luaInit.valid()) {
            sol::protected_function_result result = luaInit(pScriptData->pQuestState, &this->m_Me); // MODIFIED: Use pScriptData
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + pScriptData->scriptName + "': " + std::string(err.what())); // MODIFIED: Use pScriptData
            }
        }
    }
    catch (const std::exception& e) {
        std::string errorMsg = "!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Init for entity '";
        // MODIFIED: Use pScriptData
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
    memcpy(&this->m_Me, thing, sizeof(CScriptThing)); // This is the aliasing copy

    // --- THIS IS THE FIX ---
    // This stops the destructor from corrupting the game's handle.
    // Functions like IsTalkedToByHero will still work because they use pImp.Data.
    //this->m_Me.pImp.Info = nullptr;
    // --- END OF FIX ---

    LuaManager::GetInstance().RegisterEntityScriptData(this, scriptName, pParentQuest->GetQuestState());
}

LuaEntityHost::~LuaEntityHost() {}

void LuaEntityHost::OnPredicateFail_Stub() {}

void LuaEntityHost::OnInterrupted_Stub() {}