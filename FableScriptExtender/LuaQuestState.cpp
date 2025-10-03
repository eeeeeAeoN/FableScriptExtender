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

void LuaQuestState::Wait(float seconds) {
    if (m_pGameInterface && NewScriptFrame_API) {
        NewScriptFrame_API(m_pGameInterface);
    }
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

// --- QUEST API WRAPPERS ---

void LuaQuestState::AddQuestRegion(const std::string& questName, const std::string& regionName) {
    if (m_pGameInterface && AddQuestRegion_API) {
        FableString fsQuest(questName.c_str());
        FableString fsRegion(regionName.c_str());
        AddQuestRegion_API(m_pGameInterface, fsQuest, fsRegion);
    }
}

bool LuaQuestState::IsRegionLoaded(const std::string& regionName) {
    if (m_pGameInterface && IsRegionLoaded_API) {
        FableString fsRegion(regionName.c_str());
        return IsRegionLoaded_API(m_pGameInterface, fsRegion);
    }
    return false;
}

void LuaQuestState::ActivateQuest(const std::string& questName) {
    if (m_pGameInterface && ActivateQuest_API) {
        FableString fsQuest(questName.c_str());
        ActivateQuest_API(m_pGameInterface, fsQuest);
    }
}

void LuaQuestState::AddQuestCard(const std::string& questName, const std::string& questDescription, bool b1, bool b2) {
    if (m_pGameInterface && AddQuestCard_API) {
        FableString fsName(questName.c_str());
        FableString fsDesc(questDescription.c_str());
        AddQuestCard_API(m_pGameInterface, fsName, fsDesc, b1, b2);
    }
}

void LuaQuestState::GiveQuestCardDirectly(const std::string& textDBEntry, const std::string& questName, bool flag) {
    if (m_pGameInterface && GiveHeroQuestCardDirectly_API) {
        FableString fsEntry(textDBEntry.c_str());
        FableString fsQuest(questName.c_str());
        GiveHeroQuestCardDirectly_API(m_pGameInterface, fsEntry, fsQuest, flag);
    }
}

void LuaQuestState::SetQuestGoldReward(const std::string& questName, int amount) {
    if (m_pGameInterface && SetQuestCardGoldReward_API) {
        FableString fsQuest(questName.c_str());
        SetQuestCardGoldReward_API(m_pGameInterface, fsQuest, amount);
    }
}

void LuaQuestState::SetQuestRenownReward(const std::string& questName, int amount) {
    if (m_pGameInterface && SetQuestCardRenownReward_API) {
        FableString fsQuest(questName.c_str());
        SetQuestCardRenownReward_API(m_pGameInterface, fsQuest, amount);
    }
}

void LuaQuestState::SetQuestCardObjective(const std::string& questName, const std::string& objectiveText, const std::string& region1, const std::string& region2) {
    if (m_pGameInterface && SetQuestCardObjective_API) {
        FableString fsQuest(questName.c_str());
        FableString fsObjective(objectiveText.c_str());
        FableString fsRegion1(region1.c_str());
        FableString fsRegion2(region2.c_str());
        SetQuestCardObjective_API(m_pGameInterface, fsQuest, fsObjective, fsRegion1, fsRegion2);
    }
}

void LuaQuestState::KickOffQuestStartScreen(const std::string& questName, bool isStory, bool isGold) {
    if (m_pGameInterface && KickOffQuestStartScreen_API) {
        FableString fsQuest(questName.c_str());
        KickOffQuestStartScreen_API(m_pGameInterface, fsQuest, isStory, isGold);
    }
}

std::string LuaQuestState::GetActiveQuestName() {
    if (m_pGameInterface && GetActiveQuestName_API) {
        CCharString result;
        result.pStringData = nullptr;
        GetActiveQuestName_API(m_pGameInterface, &result);

        // This is a bit of a hack to extract the string content.
        // CCharString's internal structure is { char* text, int length, int capacity }
        if (result.pStringData) {
            char* text = *(char**)result.pStringData;
            if (text) {
                std::string name(text);
                CCharString_Destroy(&result); // Clean up the CCharString memory
                return name;
            }
        }
    }
    return "";
}


// --- STATE MANAGEMENT ---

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

