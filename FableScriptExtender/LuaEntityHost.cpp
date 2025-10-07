#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
// ** THE FIX **: Ensure we include the header, NOT the .cpp file.
#include "LuaManager.h" 
#include "GameInterface.h"
#include <sstream> // Required for hex logging

// --- Game's Virtual Destructor (VTable[0]) ---
void LuaEntityHost::Destructor(bool bDelete) {
    if (bDelete) {
        LuaManager::GetInstance().UnregisterEntityScriptData(this);
        delete this;
    }
}

// --- Game's Main Loop (VTable[1]) ---
void LuaEntityHost::Main() {
    if (IsActiveThreadTerminating_Entity_API && IsActiveThreadTerminating_Entity_API(this)) {
        return;
    }

    try {
        EntityScriptData* pData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pData) {
            return;
        }

        if (!pData->luaMain.valid()) {
            if (!pData->errorLogged) {
                LogToFile("!!! LUA ERROR in '" + pData->scriptName + "': Main function is not valid or not found!");
                pData->errorLogged = true;
            }
            return;
        }

        // Pass the QuestState and this entity's CScriptThing object to Lua
        sol::protected_function_result result = pData->luaMain(pData->pQuestState, &this->m_Me);
        if (!result.valid()) {
            if (!pData->errorLogged) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + pData->scriptName + "': " + std::string(err.what()));
                pData->errorLogged = true;
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Main: " + std::string(e.what()));
    }
}


// --- Game's Initialization (VTable[2]) ---
void LuaEntityHost::Init() {
    LogToFile("--- Entity Script '" + LuaManager::GetInstance().GetEntityScriptData(this)->scriptName + "': C++ Init() phase ---");
    try {
        EntityScriptData* pData = LuaManager::GetInstance().GetEntityScriptData(this);
        if (!pData) {
            LogToFile("!!! CRITICAL ERROR: Could not find EntityScriptData for host in Init()!");
            return;
        }

        std::string scriptPath = "C:/Temp/" + pData->scriptName + ".lua";
        LogToFile("    [DEBUG] Loading and executing Lua script '" + scriptPath + "'...");
        LuaManager::GetInstance().GetLuaState().script_file(scriptPath, pData->env);
        LogToFile("    [DEBUG] Executing Lua Init() function...");

        sol::protected_function luaInit = pData->env["Init"];
        pData->luaMain = pData->env["Main"]; // Cache the Main function

        if (luaInit.valid()) {
            // Pass the QuestState and this entity's CScriptThing object to Lua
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

void LuaEntityHost::OnPersist_Stub(void* pCtx) {}

LuaEntityHost::LuaEntityHost(CScriptDataBase* data, LuaQuestHost* parent, const CScriptThing* thing, const std::string& scriptName)
    : pInterface(parent->pInterface), m_pParentHost(parent), pData(data)
{
    this->pVTable = g_LuaEntityHostVTable;
    memcpy(&this->m_Me, thing, sizeof(CScriptThing));
    if (this->m_Me.pImp.Info) {
        this->m_Me.pImp.Info->RefCount++;
    }

    LuaManager::GetInstance().RegisterEntityScriptData(this, scriptName, parent->GetQuestState());

    std::stringstream ss;
    ss << "    (Entity) LuaEntityHost constructor END" << std::endl;
    ss << "        this = 0x" << std::hex << (DWORD)this << std::endl;
    ss << "        vtable = 0x" << std::hex << (DWORD)this->pVTable;
    LogToFile(ss.str());
}

LuaEntityHost::~LuaEntityHost() {
    std::stringstream ss;
    ss << "[EntityHost::~LuaEntityHost] destructor for host at 0x" << std::hex << (DWORD)this;
    LogToFile(ss.str());
}

void LuaEntityHost::OnPredicateFail_Stub() {}
void LuaEntityHost::OnInterrupted_Stub() {}

