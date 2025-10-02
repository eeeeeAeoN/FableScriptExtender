#include "LuaManager.h"
#include "FableAPI.h"
#include "GameInterface.h"

// --- Singleton Instance ---
LuaManager& LuaManager::GetInstance() {
    static LuaManager instance;
    return instance;
}

// --- Public Accessor ---
sol::state& LuaManager::GetLuaState() {
    return m_lua;
}

// --- Initialization and C++ Function Binding ---
void LuaManager::Initialize() {
    LogToFile("--- Initializing LuaManager ---");

    m_lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::math);

    // Bind C++ functions to be callable from Lua
    m_lua.set_function("Log", [](const std::string& message) {
        LogToFile("[LUA] " + message);
        });

    m_lua.set_function("ShowMessage", [](const std::string& message, float duration) {
        if (!g_pDSTGame || !*g_pDSTGame) return;
        FableString fsMessage(message.c_str());
        ShowMessageAndSuspend_API(*g_pDSTGame, fsMessage, duration);
        });

    // --- GetHero now returns a generic void* to hide the type from sol2 ---
    m_lua.set_function("GetHero", []() -> void* {
        if (!g_pDSTGame || !*g_pDSTGame) return nullptr;
        // Cast the specific CScriptThing pointer to a generic void pointer
        return static_cast<void*>(GetHero_API(*g_pDSTGame));
        });

    // --- CreateEffectOnThing now accepts a generic void* ---
    m_lua.set_function("CreateEffectOnThing",
        [](const std::string& effectName, void* pTarget, const std::string& boneName) {
            if (!g_pDSTGame || !*g_pDSTGame || !pTarget) return;

            // Cast the generic void pointer from Lua back to the specific type we need
            CScriptThing* pRealTarget = static_cast<CScriptThing*>(pTarget);

            FableString fsEffect(effectName.c_str());
            FableString fsBone(boneName.c_str());
            FableString fsScript("");

            CScriptThing* pResultEffect = (CScriptThing*)Game_malloc(256);
            if (pResultEffect) {
                memset(pResultEffect, 0, 256);
                // --- FIXED: The order of arguments is now correct ---
                CreateEffect_OnThing_API(*g_pDSTGame, pResultEffect, fsEffect, pRealTarget, fsBone, fsScript, false, false);
            }
        });

    LogToFile("--- LuaManager Initialized and C++ Functions Bound ---");
}

