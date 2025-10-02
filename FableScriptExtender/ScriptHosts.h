#pragma once
#include "FableAPI.h"
#include "LuaManager.h"

// --- Helper to get member function addresses ---
// This needs to be in a header so multiple files can use it.
template<typename T_Function>
inline void* GetMemberFunctionAddress(T_Function func) {
    union { T_Function func_ptr; void* void_ptr; } converter;
    converter.func_ptr = func;
    return converter.void_ptr;
}


// =================================================================================
// --- Lua Thread Host ---
// This small class is the key to our spawned function system.
// Each instance represents ONE spawned thread.
// =================================================================================
struct LuaThreadHost {
    CSpawnedFunc base; // The structure the game engine understands
    std::string luaFunctionName; // The name of the Lua function this thread will run

    // This is the function the game engine will call to start our thread.
    void Thunk() {
        char buffer[256];
        sprintf_s(buffer, "--- LuaThreadHost::Thunk CALLED for Lua function: '%s' ---", this->luaFunctionName.c_str());
        LogToFile(buffer);

        try {
            sol::state& lua = LuaManager::GetInstance().GetLuaState();
            sol::protected_function targetFunc = lua[this->luaFunctionName];

            if (targetFunc.valid()) {
                auto result = targetFunc();
                if (!result.valid()) {
                    sol::error err = result;
                    LogToFile("!!! LUA RUNTIME ERROR in spawned thread '" + this->luaFunctionName + "': " + std::string(err.what()));
                }
            }
            else {
                LogToFile("!!! ERROR: Could not find spawned function '" + this->luaFunctionName + "' in Lua context.");
            }
        }
        catch (const std::exception& e) {
            LogToFile("!!! C++ EXCEPTION in LuaThreadHost::Thunk: " + std::string(e.what()));
        }
    }
};

// =================================================================================
// --- LuaQuestHost (Main Quest Object) ---
// =================================================================================
struct LuaQuestHost {
    CScriptBase_Retail base;
    CGameScriptInterfaceBase* pInterface;
    class CScriptDataBase* pData;
    std::string m_scriptName;

    LuaQuestHost(CScriptDataBase* data, CGameScriptInterfaceBase* interface, const std::string& scriptName);
    static void* operator new(size_t size) { return Game_malloc(size); }
    static void operator delete(void* p) {}

    void Destructor(bool bDelete);
    void RegisterMain();
    void Main();
    void Init_Stub();
    void OnPersist_Stub(void* pPersistContext);
};

