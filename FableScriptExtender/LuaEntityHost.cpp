#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h" 
#include "LuaEntityAPI.h"
#include "GameInterface.h"
#include <sstream> 

thread_local LuaEntityHost* g_pCurrentRunningEntityHost = nullptr;

void* __thiscall LuaEntityHost::Destructor(unsigned int flags) {
    LogVerboseToFile("    (Entity) LuaEntityHost::Destructor called (flags=" + std::to_string(flags) + ")");
    if (flags & 1) {
        delete this;
    }
    else {
        this->~LuaEntityHost();
    }
    return this;
}

void LuaEntityHost::Main() {
    if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(this)) {
        return;
    }
    if (m_pParentHost && IsActiveThreadTerminating_Quest_API && IsActiveThreadTerminating_Quest_API(&m_pParentHost->base)) {
        return;
    }
    if (pInterface && IsActiveThreadTerminating_API && IsActiveThreadTerminating_API(pInterface)) {
        return;
    }

    struct ScopedRunningEntity {
        ScopedRunningEntity(LuaEntityHost* pHost) { g_pCurrentRunningEntityHost = pHost; }
        ~ScopedRunningEntity() { g_pCurrentRunningEntityHost = nullptr; }
    } scopedHost(this);

    EntityScriptData* pData = nullptr;
    std::string scriptNameForLog = "UNKNOWN";

    try {
        pData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pData || !pData->pLuaState || !pData->threadState) {
            return;
        }

        scriptNameForLog = pData->scriptName;

        // Fetch Main() directly from the entity's own env (raw_get avoids inheriting parent quest's Main)
        sol::environment threadEnv(pData->threadState, pData->env);
        sol::optional<sol::protected_function> optMain = threadEnv.raw_get<sol::optional<sol::protected_function>>("Main");
        if (!optMain || !optMain->valid()) {
            return;
        }
        sol::protected_function luaMain = *optMain;

        sol::protected_function_result result = luaMain(pData->pQuestState, this->m_spMe);

        if (!result.valid()) {
            sol::error err = result;
            std::string errWhat = err.what();
            if (errWhat.find("SCRIPT_THREAD_TERMINATING") == std::string::npos) {
                if (!pData->errorLogged) {
                    LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + pData->scriptName + "': " + errWhat);
                    pData->errorLogged = true;
                }
            } else {
                LogVerboseToFile("    (Entity) '" + pData->scriptName + "': Gracefully terminated via script thread termination.");
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Main for '" + scriptNameForLog + "': " + std::string(e.what()));
    }
}

void LuaEntityHost::Init() {
    EntityScriptData* pScriptData = nullptr;
    try {
        pScriptData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pScriptData || !pScriptData->pLuaState || !pScriptData->threadState) {
            LogToFile("!!! ERROR: LuaEntityHost::Init - No script data, pLuaState, or threadState!");
            return;
        }

        std::string scriptPath = GetScriptPath(pScriptData->scriptName);
        LogVerboseToFile("    Loading entity script from: " + scriptPath);

        pScriptData->pLuaState->script_file(scriptPath, pScriptData->env);

        sol::environment threadEnv(pScriptData->threadState, pScriptData->env);
        sol::optional<sol::protected_function> optInit = threadEnv.raw_get<sol::optional<sol::protected_function>>("Init");

        if (optInit && optInit->valid()) {
            sol::protected_function_result result = (*optInit)(pScriptData->pQuestState, this->m_spMe);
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
    if (!pData || !pData->pLuaState) {
        LogVerboseToFile("--- Entity <Unknown>: C++ OnPersist triggered (Could not get script data). ---");
        return;
    }

    LogVerboseToFile("--- Entity '" + pData->scriptName + "': C++ OnPersist triggered. ---");

    try {
        // Synchronous callback executes on mainL (via pData->env) using raw_get so parent quest's OnPersist is not inherited
        sol::optional<sol::protected_function> optOnPersist = pData->env.raw_get<sol::optional<sol::protected_function>>("OnPersist");
        if (optOnPersist && optOnPersist->valid()) {
            sol::protected_function_result result = (*optOnPersist)(pData->pQuestState, this->m_spMe, pCtx);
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

    LogVerboseToFile("--- Entity '" + pData->scriptName + "': C++ OnPersist completed. ---");
}

LuaEntityHost::LuaEntityHost(CScriptDataBase* pMasterData, LuaQuestHost* pParentQuest, const CScriptThing* thing, const std::string& scriptName)
    : pInterface(pParentQuest ? pParentQuest->pInterface : nullptr), m_pParentHost(pParentQuest), pData(pMasterData), unknown_1C(0)
{
    this->pVTable = g_LuaEntityHostVTable;
    this->m_Me.pVTable = g_pCScriptThingVTable;
    this->m_Me.pImp.Data = thing ? thing->pImp.Data : nullptr;
    this->m_Me.pImp.Info = thing ? thing->pImp.Info : nullptr;
    if (this->m_Me.pImp.Info) {
        this->m_Me.pImp.Info->RefCount++;
    }

    CScriptThing* pOwnedMe = new CScriptThing();
    pOwnedMe->pVTable = g_pCScriptThingVTable;
    pOwnedMe->pImp.Data = this->m_Me.pImp.Data;
    pOwnedMe->pImp.Info = this->m_Me.pImp.Info;
    if (pOwnedMe->pImp.Info) {
        pOwnedMe->pImp.Info->RefCount++;
    }
    this->m_spMe = std::shared_ptr<CScriptThing>(pOwnedMe, [](CScriptThing* p) {
        if (!p) return;
        if (p->pImp.Info) {
            if (--p->pImp.Info->RefCount == 0) {
                if (p->pImp.Info->DeleteFunc) {
                    p->pImp.Info->DeleteFunc(p->pImp.Info->Data);
                }
                if (Game_free) {
                    Game_free(p->pImp.Info);
                }
            }
            p->pImp.Data = nullptr;
            p->pImp.Info = nullptr;
        }
        delete p;
    });

    LuaManager::GetInstance().RegisterEntityScriptData(this, scriptName, pParentQuest);
}

LuaEntityHost::~LuaEntityHost() {
    if (m_pParentHost && m_pParentHost->GetEntityAPI()) {
        m_pParentHost->GetEntityAPI()->ReleaseControl(&this->m_Me);
        if (this->m_spMe) {
            m_pParentHost->GetEntityAPI()->ReleaseControl(this->m_spMe.get());
        }
    }
    if (this->m_Me.pImp.Info) {
        if (--this->m_Me.pImp.Info->RefCount == 0) {
            if (this->m_Me.pImp.Info->DeleteFunc) {
                this->m_Me.pImp.Info->DeleteFunc(this->m_Me.pImp.Info->Data);
            }
            if (Game_free) {
                Game_free(this->m_Me.pImp.Info);
            }
        }
        this->m_Me.pImp.Data = nullptr;
        this->m_Me.pImp.Info = nullptr;
    }
    LuaManager::GetInstance().UnregisterEntityScriptData(this);
}

void LuaEntityHost::OnPredicateFail_Stub() {
    EntityScriptData* pData = LuaManager::GetInstance().GetEntityScriptData(this);
    if (!pData || !pData->pLuaState) {
        LogVerboseToFile("    [LuaEntityHost::OnPredicateFail] CALLED! (No script data)");
        return;
    }

    LogVerboseToFile("    [LuaEntityHost::OnPredicateFail] CALLED for '" + pData->scriptName + "'");

    try {
        // Synchronous callback executes on mainL (via pData->env) using raw_get so parent quest's callback is not inherited
        sol::optional<sol::protected_function> optOnPredicateFail = pData->env.raw_get<sol::optional<sol::protected_function>>("OnPredicateFail");
        if (optOnPredicateFail && optOnPredicateFail->valid()) {
            sol::protected_function_result result = (*optOnPredicateFail)(pData->pQuestState, this->m_spMe);
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in OnPredicateFail() of entity '" + pData->scriptName + "': " + std::string(err.what()));
                pData->errorLogged = true;
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::OnPredicateFail for entity '" + pData->scriptName + "': " + std::string(e.what()));
        pData->errorLogged = true;
    }
}

void LuaEntityHost::OnInterrupted_Stub() {
    LogVerboseToFile("    [LuaEntityHost::OnInterrupted] CALLED!");
}