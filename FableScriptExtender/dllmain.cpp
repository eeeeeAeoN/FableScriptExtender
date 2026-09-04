#include "FableAPI.h"
#include "GameInterface.h"
#include "LuaManager.h"
#include "LuaQuestHost.h"
#include "LuaEntityHost.h"
#include "LuaQuestState.h"
#include <Windows.h>
#include <vector>
#include <list>
#include <algorithm>
#include <sstream>
#include <Shlwapi.h> 
#include <direct.h>  

static bool g_bHookInitialized = false;
static bool g_bScriptsRegisteredWithGame = false;
static int g_loadCount = 0;
struct EntityScriptDefinition { std::string name, file; int id; };
struct QuestDefinition { std::string name, file; int id; std::vector<EntityScriptDefinition> entityScripts; };
std::vector<QuestDefinition> g_questDefinitions;
std::vector<std::string> g_questScriptFileNames;
std::vector<std::string> g_entityScriptFileNames;
std::vector<CScriptInfo> g_scriptInfos;
std::list<FableString> g_scriptStringRegistry;
constexpr int MAX_TOTAL_SCRIPTS = 2000;
constexpr int MAX_QUEST_SCRIPTS = 500;
constexpr int MAX_ENTITY_SCRIPTS = 1500;

void __fastcall CustomEntityHostDeleter(void* pHostRaw) {
    if (pHostRaw) {
        LuaEntityHost* pHost = static_cast<LuaEntityHost*>(pHostRaw);

        LogToFile("    [CustomEntityHostDeleter] Deleting LuaEntityHost at 0x" + std::to_string(reinterpret_cast<uintptr_t>(pHost)));

        delete pHost;
    }
}

template<int N>
void* __fastcall QuestAllocator(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    if (N >= g_questScriptFileNames.size()) return nullptr;
    const std::string& scriptName = g_questScriptFileNames[N];
    return static_cast<void*>(&(new LuaQuestHost(pData, pInterface, scriptName))->base);
}

template<int N>
void* __fastcall EntityAllocator(void* a1, CScriptBase_Retail* parent, CScriptDataBase* pdata, const CScriptThing* thing) {
    if (N >= g_entityScriptFileNames.size()) {
        LogToFile("[EntityAllocator<" + std::to_string(N) + ">] ERROR: Index out of range");
        return nullptr;
    }

    const std::string& scriptName = g_entityScriptFileNames[N];
    LuaQuestHost* pParentHost = reinterpret_cast<LuaQuestHost*>(parent);

    LuaEntityHost* pNewEntityHost = new LuaEntityHost(pdata, pParentHost, thing, scriptName);

    int* pResult = static_cast<int*>(a1);
    *pResult = (int)pNewEntityHost;

    if (pNewEntityHost) {
        DWORD* pMgmtBlock = (DWORD*)Game_malloc(0x0C);

        if (pMgmtBlock) {
            pResult[1] = (int)pMgmtBlock;
            *pMgmtBlock = 1;
            pMgmtBlock[1] = (DWORD)&CustomEntityHostDeleter;
            pMgmtBlock[2] = (DWORD)pNewEntityHost;
        }
        else {
            LogToFile("[EntityAllocator<" + std::to_string(N) + ">] ERROR: RefCount malloc failed!");
            pResult[1] = 0;
        }
    }
    else {
        LogToFile("[EntityAllocator<" + std::to_string(N) + ">] ERROR: LuaEntityHost construction failed!");
        pResult[1] = 0;
    }

    return a1;
}

#define QA(n) &QuestAllocator<n>
#define QA_10(b) QA(b+0), QA(b+1), QA(b+2), QA(b+3), QA(b+4), QA(b+5), QA(b+6), QA(b+7), QA(b+8), QA(b+9)
#define QA_100(b) QA_10(b+0), QA_10(b+10), QA_10(b+20), QA_10(b+30), QA_10(b+40), QA_10(b+50), QA_10(b+60), QA_10(b+70), QA_10(b+80), QA_10(b+90)

tScriptAllocFunc g_questAllocatorPool[MAX_QUEST_SCRIPTS] = {
    QA_100(0),
    QA_100(100),
    QA_100(200),
    QA_100(300),
    QA_100(400)
};

#define EA(n) &EntityAllocator<n>
#define EA_10(b) EA(b+0), EA(b+1), EA(b+2), EA(b+3), EA(b+4), EA(b+5), EA(b+6), EA(b+7), EA(b+8), EA(b+9)
#define EA_100(b) EA_10(b+0), EA_10(b+10), EA_10(b+20), EA_10(b+30), EA_10(b+40), EA_10(b+50), EA_10(b+60), EA_10(b+70), EA_10(b+80), EA_10(b+90)

tEntityScriptAllocFunc g_entityAllocatorPool[MAX_ENTITY_SCRIPTS] = {
    EA_100(0),    EA_100(100),  EA_100(200),  EA_100(300),  EA_100(400),
    EA_100(500),  EA_100(600),  EA_100(700),  EA_100(800),  EA_100(900),
    EA_100(1000), EA_100(1100), EA_100(1200), EA_100(1300), EA_100(1400)
};

tEntityScriptAllocFunc GetEntityAllocatorForScript(const std::string& scriptName) {
    auto it = std::find(g_entityScriptFileNames.begin(), g_entityScriptFileNames.end(), scriptName);
    if (it != g_entityScriptFileNames.end()) {
        size_t index = std::distance(g_entityScriptFileNames.begin(), it);
        if (index < MAX_ENTITY_SCRIPTS) {
            return g_entityAllocatorPool[index];
        }
        else {
            LogToFile("!!! ERROR: Entity script index " + std::to_string(index) + " exceeds MAX_ENTITY_SCRIPTS (" + std::to_string(MAX_ENTITY_SCRIPTS) + ") for '" + scriptName + "'");
        }
    }
    return nullptr;
}

void* g_LuaQuestHostVTable[] = {
    GetMemberFunctionAddress(&LuaQuestHost::Destructor),
    GetMemberFunctionAddress(&LuaQuestHost::RegisterMain),
    GetMemberFunctionAddress(&LuaQuestHost::Main),
    GetMemberFunctionAddress(&LuaQuestHost::Init),
    GetMemberFunctionAddress(&LuaQuestHost::OnPersist)
};

void* g_LuaEntityHostVTable[] = {
    GetMemberFunctionAddress(&LuaEntityHost::Destructor),
    GetMemberFunctionAddress(&LuaEntityHost::Main),
    GetMemberFunctionAddress(&LuaEntityHost::Init),
    GetMemberFunctionAddress(&LuaEntityHost::GetParentScript_Stub),
    GetMemberFunctionAddress(&LuaEntityHost::OnPersist),
    GetMemberFunctionAddress(&LuaEntityHost::OnPredicateFail_Stub),
    GetMemberFunctionAddress(&LuaEntityHost::OnInterrupted_Stub)
};

void InjectCustomScripts() {
    void* pMan;
    __asm { mov pMan, esi }

    g_loadCount++;
    LogToFile("--- Load count: " + std::to_string(g_loadCount) + " ---");

    InitializeFableAPI();

    if (!g_pDSTGame || !*g_pDSTGame) {
        LogToFile("!!! CRITICAL: Could not initialize systems. g_pDSTGame is null. !!!");
        return;
    }

    InitializeGameInterface(*g_pDSTGame);

    if (g_loadCount == 1) {
        LuaManager::GetInstance().Initialize();
    }
    else {
        LuaManager::GetInstance().Reinitialize();
    }

    LogToFile("--- Lua systems initialized successfully. ---");

    try {
        LogToFile("--- Reading quests.lua definitions... ---");

        sol::state lua;
        lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::table);

        std::string questsConfigPath = GetQuestsConfigPath();
        LogToFile("    Loading config from: " + questsConfigPath);
        lua.script_file(questsConfigPath);

        sol::table qTable = lua["Quests"];
        if (!qTable) {
            LogToFile("!!! ERROR: Could not find 'Quests' table in quests.lua");
            return;
        }

        g_questDefinitions.clear();
        g_questScriptFileNames.clear();
        g_entityScriptFileNames.clear();

        for (auto kvp : qTable) {
            sol::table qd = kvp.second;
            g_questDefinitions.emplace_back(QuestDefinition{
                qd["name"], qd["file"], qd["id"]
                });
            sol::table es = qd["entity_scripts"];
            if (es) {
                for (auto es_kvp : es) {
                    sol::table ed = es_kvp.second;
                    g_questDefinitions.back().entityScripts.emplace_back(
                        EntityScriptDefinition{ ed["name"], ed["file"], ed["id"] }
                    );
                }
            }
        }

        std::sort(g_questDefinitions.begin(), g_questDefinitions.end(),
            [](const QuestDefinition& a, const QuestDefinition& b) {
                return a.id < b.id;
            });

        for (auto& q : g_questDefinitions) {
            g_questScriptFileNames.push_back(q.file);
            for (auto& es : q.entityScripts) {
                if (std::find(g_entityScriptFileNames.begin(), g_entityScriptFileNames.end(), es.file) == g_entityScriptFileNames.end()) {
                    g_entityScriptFileNames.push_back(es.file);
                }
            }
        }
        LogToFile("--- Quests.lua definitions read and sorted (" + std::to_string(g_questScriptFileNames.size()) + " quests, " + std::to_string(g_entityScriptFileNames.size()) + " unique entity scripts). ---");

    }
    catch (const std::exception& e) {
        std::string errorMsg = "C++ EXCEPTION in InjectCustomScripts (reading quests.lua): " + std::string(e.what());
        LogToFile(errorMsg);
        MessageBoxA(NULL, errorMsg.c_str(), "FSE LUA ERROR", MB_OK | MB_ICONERROR);
        return;
    }

    if (!g_bScriptsRegisteredWithGame)
    {
        LogToFile("--- First-time script registration (populating g_scriptInfos)... ---");
        try {
            g_scriptInfos.reserve(g_questScriptFileNames.size());

            size_t questIdx = 0;
            for (auto& q : g_questDefinitions) {
                if (questIdx >= MAX_QUEST_SCRIPTS) {
                    LogToFile("!!! WARNING: Max quest scripts reached (" + std::to_string(MAX_QUEST_SCRIPTS) + "), skipping remaining quests!");
                    break;
                }
                LogToFile("    Registering quest '" + q.name + "'...");

                std::string sectionName = "S_" + q.name;
                FableString& sectionStr = g_scriptStringRegistry.emplace_back(sectionName.c_str());
                FableString& scriptNameStr = g_scriptStringRegistry.emplace_back(q.name.c_str());

                CScriptInfo newScriptInfo = { 0 };
                newScriptInfo.pAllocFunc = g_questAllocatorPool[questIdx++];
                newScriptInfo.pAllocDataFunc = pSunnyvaleDataAlloc_func;
                newScriptInfo.ID = q.id;
                newScriptInfo.MasterScript = false;
                CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);

                g_scriptInfos.push_back(newScriptInfo);
                CScriptInfo& newScriptInfoInVector = g_scriptInfos.back();

                CheckSection(pMan, sectionStr);
                AddScript(pMan, &newScriptInfoInVector, sectionStr);
                SetScriptActiveStatus_Func(&newScriptInfoInVector.Name, ESAS_UNSTARTED);
            }
            g_bScriptsRegisteredWithGame = true;
            LogToFile("--- Custom scripts registered with the game. ---");
        }
        catch (const std::exception& e) {
            LogToFile("C++ EXCEPTION in InjectCustomScripts (First-time registration): " + std::string(e.what()));
        }
    }
    else
    {
        LogToFile("--- Re-registering scripts (re-creating all strings)... ---");
        try {
            size_t questIdx = 0;
            for (auto& scriptInfo : g_scriptInfos) {

                const std::string& scriptName = g_questDefinitions[questIdx].name;
                const std::string sectionName = "S_" + scriptName;

                CCharString_Destroy(&scriptInfo.Name);
                CCharString_Construct_Literal(&scriptInfo.Name, scriptName.c_str(), -1);

                FableString tempSectionStr(sectionName.c_str());

                AddScript(pMan, &scriptInfo, tempSectionStr);
                SetScriptActiveStatus_Func(&scriptInfo.Name, ESAS_UNSTARTED);

                questIdx++;
            }
            LogToFile("--- Scripts re-added to manager. Activation should now work. ---");
        }
        catch (const std::exception& e) {
            LogToFile("C++ EXCEPTION in InjectCustomScripts (Re-registering): " + std::string(e.what()));
        }
    }
}

void __declspec(naked) MyHook() {
    __asm {
        pushad
        sub esp, 28h
        fstenv[esp]
        call InjectCustomScripts
        fldenv[esp]
        add esp, 28h
        popad
        pop edi
        pop esi
        pop ebp
        pop ebx
        add esp, 18h
        retn
    }
}

void InstallHook() {
    InitializeFableAPI();
    DWORD hA = ASLR<DWORD>(0xCDB355);
    DWORD hFA = (DWORD)&MyHook;
    DWORD rO = hFA - hA - 5;
    BYTE p[5] = { 0xE9, 0, 0, 0, 0 };
    memcpy(p + 1, &rO, 4);
    DWORD oP;
    if (VirtualProtect((LPVOID)hA, 5, PAGE_EXECUTE_READWRITE, &oP)) {
        memcpy((void*)hA, p, 5);
        VirtualProtect((LPVOID)hA, 5, oP, &oP);
    }
}

BOOL APIENTRY DllMain(HMODULE h, DWORD r, LPVOID lp) {
    if (r == DLL_PROCESS_ATTACH) {
        InitializeFSEPaths(h);

        if (!PathIsDirectoryA(g_fseBasePath.c_str())) {
            _mkdir(g_fseBasePath.c_str());
        }

        std::ofstream(GetLogFilePath(), std::ios::trunc);

        LogToFile("--- Fable Custom Quest DLL Attached ---");

        std::stringstream ss;
        ss << "g_LuaEntityHostVTable = 0x" << std::hex << (DWORD)g_LuaEntityHostVTable;
        LogToFile(ss.str());

        for (int i = 0; i < 7; i++) {
            std::stringstream ss_entry;
            ss_entry << "    [" << i << "] = 0x" << std::hex << (DWORD)g_LuaEntityHostVTable[i];
            LogToFile(ss_entry.str());
        }

        DisableThreadLibraryCalls(h);
        InstallHook();
    }
    return TRUE;
}