#include "LuaEntityHost.h"
#include "LuaQuestHost.h"
#include "LuaQuestState.h"
#include "LuaManager.h"
#include "GameInterface.h"

// [FIX] The constructor now manually initializes the corrected 28-byte layout.
LuaEntityHost::LuaEntityHost(CScriptDataBase* data, LuaQuestHost* parent, const CScriptThing* thing, const std::string& scriptName)
    : m_scriptName(scriptName),
    m_env(LuaManager::GetInstance().GetLuaState(), sol::create, LuaManager::GetInstance().GetLuaState().globals())
{
    // --- Manually initialize the game's 28-byte structure ---
    this->pVTable = g_LuaEntityHostVTable;
    this->pInterface = parent->pInterface;
    this->m_pParentHost = parent;
    this->pData = data;

    // Manually copy-construct the CScriptThing member
    // [FIX] Use the canonical CScriptThing VTable instead of copying the source's.
    this->m_Me.pVTable = g_pCScriptThingVTable;
    this->m_Me.pImp.Data = thing->pImp.Data;
    this->m_Me.pImp.Info = thing->pImp.Info;
    if (this->m_Me.pImp.Info) {
        this->m_Me.pImp.Info->RefCount++;
    }

    // --- Initialize our custom members ---
    m_pQuestState = m_pParentHost->GetQuestState();

    LogToFile("    (Entity) LuaEntityHost for '" + scriptName + "' created with corrected memory layout.");
}


LuaEntityHost::~LuaEntityHost() {}

const std::string& LuaEntityHost::GetScriptName() const {
    return m_scriptName;
}

void LuaEntityHost::Init() {
    LogToFile("--- Entity Script '" + m_scriptName + "': C++ Init() phase ---");
    try {
        // Expose the 'Me' object to the Lua environment.
        m_env["Me"] = &m_Me;

        std::string scriptPath = "C:/Temp/" + this->m_scriptName + ".lua";
        LuaManager::GetInstance().GetLuaState().script_file(scriptPath, m_env);

        sol::protected_function luaInit = m_env["Init"];
        if (luaInit.valid()) {
            LogToFile("    [DEBUG] Executing Lua Init() for '" + m_scriptName + "'...");
            sol::protected_function_result result = luaInit(this->m_pQuestState);
            if (!result.valid()) { sol::error err = result; LogToFile("!!! LUA RUNTIME ERROR in Init() of '" + m_scriptName + "': " + std::string(err.what())); }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Init for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

// [FIX] Removed the entire block that called EntityAttachToScript_API.
// The binding is already correctly handled by the parent quest before this function is ever called.
void LuaEntityHost::Main() {
    // This log is now inside the try-catch block to ensure it always appears if the function is called.
    try {
        LogToFile("--- Entity Script '" + m_scriptName + "': C++ Main() phase ---");
        sol::protected_function luaMain = m_env["Main"];
        if (luaMain.valid()) {
            LogToFile("    [DEBUG] Executing Lua Main() for '" + m_scriptName + "'...");
            sol::protected_function_result result = luaMain(this->m_pQuestState);
            if (!result.valid()) {
                sol::error err = result;
                LogToFile("!!! LUA RUNTIME ERROR in Main() of '" + m_scriptName + "': " + std::string(err.what()));
            }
            else {
                LogToFile("    [DEBUG] Lua Main() for '" + m_scriptName + "' finished successfully.");
            }
        }
    }
    catch (const std::exception& e) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION in LuaEntityHost::Main for '" + m_scriptName + "': " + std::string(e.what()));
    }
}

void LuaEntityHost::Destructor(bool bDelete) {}
void LuaEntityHost::OnPersist_Stub(void* pCtx) {}

// [FIX] Added stub for VTable compatibility.
CScriptBase_Retail* LuaEntityHost::GetParentScript_Stub() {
    return reinterpret_cast<CScriptBase_Retail*>(m_pParentHost);
}