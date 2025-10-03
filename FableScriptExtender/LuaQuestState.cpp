#include "LuaQuestState.h"
#include "LuaQuestHost.h"
#include "GameInterface.h"

LuaQuestState::LuaQuestState(LuaQuestHost* parent, CGameScriptInterfaceBase* gameInterface)
    : m_pParentHost(parent), m_pGameInterface(gameInterface) {
    LogToFile("    LuaQuestState object created.");
}

void LuaQuestState::Log(const std::string& message) {
    if (m_pParentHost) {
        std::string full_message = "[" + m_pParentHost->GetScriptName() + "] " + message;
        LogToFile(full_message);
    }
}

void LuaQuestState::CreateThread(const std::string& luaFunctionName) {
    if (m_pParentHost) {
        m_pParentHost->CreateThread(luaFunctionName);
    }
}

// --- MODIFIED: Implemented a proper non-blocking yield ---
void LuaQuestState::Wait(float seconds) {
    // This function now yields control back to the game engine for one frame,
    // preventing the game from freezing.
    if (m_pGameInterface && NewScriptFrame_API) {
        NewScriptFrame_API(m_pGameInterface);
    }
    // Note: The 'seconds' parameter is currently ignored. For true timed waits,
    // a more complex timer system that counts frames would be needed. This
    // implementation provides the essential "yield" behavior.
}

void* LuaQuestState::GetHero() {
    if (m_pGameInterface) {
        return static_cast<void*>(GetHero_API(m_pGameInterface));
    }
    return nullptr;
}

void LuaQuestState::CreateEffectOnThing(const std::string& effectName, void* pTarget, const std::string& boneName) {
    if (!m_pGameInterface || !pTarget) return;

    CScriptThing* pRealTarget = static_cast<CScriptThing*>(pTarget);

    FableString fsEffect(effectName.c_str());
    FableString fsBone(boneName.c_str());
    FableString fsScript("");

    CScriptThing* pResultEffect = (CScriptThing*)Game_malloc(256);
    if (pResultEffect) {
        memset(pResultEffect, 0, 256);
        CreateEffect_OnThing_API(m_pGameInterface, pResultEffect, fsEffect, pRealTarget, fsBone, fsScript, false, false);
    }
}

void LuaQuestState::ShowMessage(const std::string& message, float duration) {
    if (m_pGameInterface) {
        FableString fsMessage(message.c_str());
        ShowMessageAndSuspend_API(m_pGameInterface, fsMessage, duration);
    }
}

sol::object LuaQuestState::GetStateValue(const std::string& key, sol::this_state s) {
    sol::state_view lua(s);
    if (m_state.count(key)) {
        return m_state[key];
    }
    return sol::make_object(lua, sol::nil);
}

void LuaQuestState::SetStateValue(const std::string& key, sol::object value) {
    m_state[key] = value;
}

