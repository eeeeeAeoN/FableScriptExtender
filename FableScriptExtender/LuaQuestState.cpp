#include "LuaQuestState.h"
#include "LuaQuestHost.h" 
#include "GameInterface.h"
#include <chrono>
#include <thread>

// Constructor implementation
LuaQuestState::LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface)
    : m_pParentHost(parent), m_pGameInterface(gameInterface)
{
    LogToFile("    LuaQuestState object created.");
}

// Log method implementation
void LuaQuestState::Log(const std::string& message) {
    std::string scriptName = m_pParentHost ? m_pParentHost->m_scriptName : "UNKNOWN";
    LogToFile("[" + scriptName + "] " + message);
}

// CreateThread method implementation
void LuaQuestState::CreateThread(const std::string& luaFunctionName) {
    if (m_pParentHost) {
        m_pParentHost->CreateThread(luaFunctionName);
    }
}

// ShowMessage method implementation
void LuaQuestState::ShowMessage(const std::string& message, float duration) {
    if (m_pGameInterface) {
        FableString fsMessage(message.c_str());
        ShowMessageAndSuspend_API(m_pGameInterface, fsMessage, duration);
    }
}

// Wait method implementation
void LuaQuestState::Wait(float seconds) {
    if (!m_pGameInterface || !NewScriptFrame_API) return;

    int framesToWait = static_cast<int>(seconds * 60.0f);
    if (framesToWait < 0) framesToWait = 0;

    for (int i = 0; i <= framesToWait; ++i) {
        NewScriptFrame_API(m_pGameInterface);
    }
}

// --- Restored and Refactored Game API Wrappers ---

sol::object LuaQuestState::GetHero(const sol::this_state& s) {
    if (!m_pGameInterface || !GetHero_API) {
        return sol::make_object(s, sol::nil);
    }
    // Return the CScriptThing pointer as a lightuserdata (void*)
    return sol::make_object(s, static_cast<void*>(GetHero_API(m_pGameInterface)));
}

void LuaQuestState::CreateEffectOnThing(const std::string& effectName, sol::object pTarget, const std::string& boneName) {
    if (!m_pGameInterface || !pTarget.is<void*>() || pTarget.as<void*>() == nullptr) {
        return;
    }

    CScriptThing* pRealTarget = static_cast<CScriptThing*>(pTarget.as<void*>());
    FableString fsEffect(effectName.c_str());
    FableString fsBone(boneName.c_str());
    FableString fsScript("");

    CScriptThing* pResultEffect = (CScriptThing*)Game_malloc(256);
    if (pResultEffect) {
        memset(pResultEffect, 0, 256);
        CreateEffect_OnThing_API(m_pGameInterface, pResultEffect, fsEffect, pRealTarget, fsBone, fsScript, false, false);
    }
}

// --- State Management Function Implementations ---
sol::object LuaQuestState::GetStateValue(const std::string& key, const sol::this_state& s) {
    if (m_state.count(key)) {
        return m_state.at(key);
    }
    return sol::make_object(s, sol::nil);
}

void LuaQuestState::SetStateValue(const std::string& key, const sol::object& value) {
    m_state[key] = value;
}

