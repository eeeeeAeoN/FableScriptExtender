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
#include <sstream> // Required for hex logging

// --- Global Flags ---
static bool g_bHookInitialized = false;

// --- Forward Declarations ---
void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName, int scriptId, bool isMaster, void* allocFunc);


struct EntityScriptDefinition { std::string name, file; int id; };
struct QuestDefinition { std::string name, file, section; int id; bool master; std::vector<EntityScriptDefinition> entityScripts; };

// --- Global Data for Script Registration ---
std::vector<QuestDefinition> g_questDefinitions;
std::vector<std::string> g_questScriptFileNames;
std::vector<std::string> g_entityScriptFileNames;
std::vector<CScriptInfo> g_scriptInfos;
std::list<FableString> g_scriptStringRegistry;
constexpr int MAX_TOTAL_SCRIPTS = 100;
constexpr int MAX_QUEST_SCRIPTS = 50;
constexpr int MAX_ENTITY_SCRIPTS = 50;

template<int N>
void* __fastcall QuestAllocator(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface) {
    if (N >= g_questScriptFileNames.size()) return nullptr;
    const std::string& scriptName = g_questScriptFileNames[N];
    return static_cast<void*>(&(new LuaQuestHost(pData, pInterface, scriptName))->base);
}

template<int N>
void* __fastcall EntityAllocator(void* a1, CScriptBase_Retail* parent, CScriptDataBase* pdata, const CScriptThing* thing) {
    LogToFile("[EntityAllocator<" + std::to_string(N) + ">] === ENTRY ===");

    if (N >= g_entityScriptFileNames.size()) {
        LogToFile("[EntityAllocator<" + std::to_string(N) + ">] ERROR: Index out of range");
        return nullptr;
    }

    const std::string& scriptName = g_entityScriptFileNames[N];
    LogToFile("[EntityAllocator<" + std::to_string(N) + ">] Script: " + scriptName);

    LuaQuestHost* pParentHost = reinterpret_cast<LuaQuestHost*>(parent);

    // *** THE COMPLETE FIX ***
    // 1. Check if the parent quest host has a null master data pointer. This will be
    //    true for all variation quests (`master = false`) initially.
    if (pParentHost && !pParentHost->GetMasterData())
    {
        // 2. If the game engine has provided a valid pointer (`pdata`), we "back-fill" it
        //    into the parent quest host. This patches the parent with the correct pointer
        //    that all its entities (and their shared LuaQuestState) will now be able to access.
        if (pdata) {
            LogToFile("    [EntityAllocator] Parent quest '" + pParentHost->GetScriptName() + "' has null master data. Back-filling with pointer from engine.");
            pParentHost->SetMasterData(pdata);
        }
    }


    LogToFile("[EntityAllocator<" + std::to_string(N) + ">] Creating LuaEntityHost...");
    LuaEntityHost* pNewEntityHost = new LuaEntityHost(pdata, pParentHost, thing, scriptName);

    std::stringstream ss;
    ss << "[EntityAllocator<" + std::to_string(N) + ">] LuaEntityHost created: this = 0x" << std::hex << (DWORD)pNewEntityHost;
    LogToFile(ss.str());

    int* pResult = static_cast<int*>(a1);
    *pResult = (int)pNewEntityHost;

    if (pNewEntityHost) {
        LogToFile("[EntityAllocator<" + std::to_string(N) + ">] Allocating RefCount block...");
        DWORD* pMgmtBlock = (DWORD*)Game_malloc(0x0C);

        if (pMgmtBlock) {
            pResult[1] = (int)pMgmtBlock;

            // ** THE FIX **
            // Based on the analysis of CEntityScriptBinding::CreateActiveEntityScript,
            // the CCountedPointer we return is immediately destructed, decrementing the ref count.
            // By setting the initial count to 2, we ensure our object survives this
            // initial handoff with a final ref count of 1, correctly owned by the engine.
            *pMgmtBlock = 2;

            pMgmtBlock[1] = ASLR<DWORD>(0x992B20); // Deleter function pointer
            pMgmtBlock[2] = (DWORD)pNewEntityHost;
            LogToFile("[EntityAllocator<" + std::to_string(N) + ">] RefCount block created successfully.");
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

    LogToFile("[EntityAllocator<" + std::to_string(N) + ">] === EXIT ===");
    return a1;
}


tScriptAllocFunc g_questAllocatorPool[MAX_QUEST_SCRIPTS] = { &QuestAllocator<0>, &QuestAllocator<1>, &QuestAllocator<2>, &QuestAllocator<3>, &QuestAllocator<4>, &QuestAllocator<5>, &QuestAllocator<6> /* ... */ };
tEntityScriptAllocFunc g_entityAllocatorPool[MAX_ENTITY_SCRIPTS] = { &EntityAllocator<0>, &EntityAllocator<1>, &EntityAllocator<2>, &EntityAllocator<3>, &EntityAllocator<4>, &EntityAllocator<5>, &EntityAllocator<6>, &EntityAllocator<7>, &EntityAllocator<8>, &EntityAllocator<9>, &EntityAllocator<10> /* ... */ };


tEntityScriptAllocFunc GetEntityAllocatorForScript(const std::string& scriptName) {
    auto it = std::find(g_entityScriptFileNames.begin(), g_entityScriptFileNames.end(), scriptName);
    if (it != g_entityScriptFileNames.end()) {
        size_t index = std::distance(g_entityScriptFileNames.begin(), it);
        if (index < MAX_ENTITY_SCRIPTS) {
            return g_entityAllocatorPool[index];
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
    GetMemberFunctionAddress(&LuaEntityHost::Destructor),        // Index 0
    GetMemberFunctionAddress(&LuaEntityHost::Main),              // Index 1
    GetMemberFunctionAddress(&LuaEntityHost::Init),              // Index 2
    GetMemberFunctionAddress(&LuaEntityHost::GetParentScript_Stub),// Index 3
    GetMemberFunctionAddress(&LuaEntityHost::OnPersist_Stub),    // Index 4
    GetMemberFunctionAddress(&LuaEntityHost::OnPredicateFail_Stub),// Index 5
    GetMemberFunctionAddress(&LuaEntityHost::OnInterrupted_Stub) // Index 6
};


void RegisterNewScript(void* pScriptInfoManager, const char* sectionName, const char* scriptName, int scriptId, bool isMaster, void* allocFunc) {
    FableString& sectionStr = g_scriptStringRegistry.emplace_back(sectionName);
    FableString& scriptNameStr = g_scriptStringRegistry.emplace_back(scriptName);
    CheckSection(pScriptInfoManager, sectionStr);
    g_scriptInfos.emplace_back();
    CScriptInfo& newScriptInfo = g_scriptInfos.back();
    newScriptInfo.pAllocFunc = allocFunc;
    newScriptInfo.pAllocDataFunc = isMaster ? pSunnyvaleDataAlloc_func : (tScriptAllocFunc)pEmptyDataAlloc;
    newScriptInfo.ID = scriptId;
    newScriptInfo.MasterScript = isMaster;
    CCharString_Construct_Copy(&newScriptInfo.Name, scriptNameStr);
    AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);
    SetScriptActiveStatus_Func(&newScriptInfo.Name, ESAS_UNSTARTED);
}

void InjectCustomScripts() {
    void* pMan;
    __asm { mov pMan, esi }

    if (!g_bHookInitialized) {
        LogToFile("--- Hook triggered for the first time. Initializing systems... ---");
        InitializeFableAPI();
        if (g_pDSTGame && *g_pDSTGame) {
            InitializeGameInterface(*g_pDSTGame);
            LuaManager::GetInstance().Initialize();
            g_bHookInitialized = true;
            LogToFile("--- All systems initialized successfully. ---");
        }
        else { LogToFile("!!! CRITICAL: Could not initialize systems. g_pDSTGame is null. !!!"); return; }
    }

    try {
        sol::state lua;
        lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::table);
        lua.script_file("C:/Temp/quests.lua");
        sol::table qTable = lua["Quests"];
        if (!qTable) { LogToFile("!!! ERROR: Could not find 'Quests' table in quests.lua"); return; }

        g_scriptStringRegistry.clear();
        g_questDefinitions.clear();
        g_questScriptFileNames.clear();
        g_entityScriptFileNames.clear();
        g_scriptInfos.clear();

        for (auto kvp : qTable) {
            sol::table qd = kvp.second;
            g_questDefinitions.emplace_back(QuestDefinition{ qd["name"], qd["file"], qd["section"], qd["id"], qd["master"] });
            sol::table es = qd["entity_scripts"];
            if (es) {
                for (auto es_kvp : es) {
                    sol::table ed = es_kvp.second;
                    g_questDefinitions.back().entityScripts.emplace_back(EntityScriptDefinition{ ed["name"], ed["file"], ed["id"] });
                }
            }
        }

        for (auto& q : g_questDefinitions) {
            g_questScriptFileNames.push_back(q.file);
            for (auto& es : q.entityScripts) {
                g_entityScriptFileNames.push_back(es.file);
            }
        }

        g_scriptInfos.reserve(g_questScriptFileNames.size());

        size_t questIdx = 0;
        for (auto& q : g_questDefinitions) {
            if (questIdx >= MAX_QUEST_SCRIPTS) break;

            RegisterNewScript(pMan, q.section.c_str(), q.name.c_str(), q.id, q.master, g_questAllocatorPool[questIdx++]);
        }
        LogToFile("--- Custom scripts registered with the game. ---");
    }
    catch (const std::exception& e) {
        LogToFile("C++ EXCEPTION in InjectCustomScripts: " + std::string(e.what()));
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
        std::ofstream("C:/Temp/FableQuestHook.log", std::ios::trunc);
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