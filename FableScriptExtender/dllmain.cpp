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
constexpr int MAX_TOTAL_SCRIPTS = 100;
constexpr int MAX_QUEST_SCRIPTS = 50;
constexpr int MAX_ENTITY_SCRIPTS = 50;

void __fastcall CustomEntityHostDeleter(void* pHostRaw) {
    if (pHostRaw) {
        LuaEntityHost* pHost = static_cast<LuaEntityHost*>(pHostRaw);

        // Log before deleting, so we can confirm it's being called
        LogToFile("    [CustomEntityHostDeleter] Deleting LuaEntityHost at 0x" + std::to_string(reinterpret_cast<uintptr_t>(pHost)));

        // Calling 'delete' will properly invoke the C++ destructor (~LuaEntityHost),
        // which in turn calls our vtable Destructor(true),
        // which contains the RefCount-- fix and the LuaManager unregister.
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
    LogToFile("[EntityAllocator<" + std::to_string(N) + ">] === ENTRY ===");

    if (N >= g_entityScriptFileNames.size()) {
        LogToFile("[EntityAllocator<" + std::to_string(N) + ">] ERROR: Index out of range");
        return nullptr;
    }

    const std::string& scriptName = g_entityScriptFileNames[N];
    LogToFile("[EntityAllocator<" + std::to_string(N) + ">] Script: " + scriptName);

    LuaQuestHost* pParentHost = reinterpret_cast<LuaQuestHost*>(parent);

    LogToFile("[EntityAllocator<" + std::to_string(N) + ">] Creating LuaEntityHost...");

    // We create the object using 'new'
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

            // Based on the analysis of CEntityScriptBinding::CreateActiveEntityScript,
            // the CCountedPointer we return is immediately destructed, decrementing the ref count.
            // By setting the initial count to 2, we ensure our object survives this
            // initial handoff with a final ref count of 1, correctly owned by the engine.
            *pMgmtBlock = 2;

            // --- THIS IS THE FIX ---
            // Instead of the original game deleter, we provide our own.
            pMgmtBlock[1] = (DWORD)&CustomEntityHostDeleter;
            // --- END FIX ---

            pMgmtBlock[2] = (DWORD)pNewEntityHost;
            LogToFile("[EntityAllocator<" + std::to_string(N) + ">] RefCount block created successfully (using CustomEntityHostDeleter).");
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

tScriptAllocFunc g_questAllocatorPool[MAX_QUEST_SCRIPTS] = { &QuestAllocator<0>,    &QuestAllocator<1>,  &QuestAllocator<2>,
&QuestAllocator<3>,  &QuestAllocator<4>,  &QuestAllocator<5>,  &QuestAllocator<6>,  &QuestAllocator<7>,  &QuestAllocator<8>,
&QuestAllocator<9>,  &QuestAllocator<10>, &QuestAllocator<11>, &QuestAllocator<12>, &QuestAllocator<13>, &QuestAllocator<14>,
&QuestAllocator<15>, &QuestAllocator<16>, &QuestAllocator<17>, &QuestAllocator<18>, &QuestAllocator<19>, &QuestAllocator<20>,
&QuestAllocator<21>, &QuestAllocator<22>, &QuestAllocator<23>, &QuestAllocator<24>, &QuestAllocator<25>, &QuestAllocator<26>,
&QuestAllocator<27>, &QuestAllocator<28>, &QuestAllocator<29>, &QuestAllocator<30>, &QuestAllocator<31>, &QuestAllocator<32>,
&QuestAllocator<33>, &QuestAllocator<34>, &QuestAllocator<35>, &QuestAllocator<36>, &QuestAllocator<37>, &QuestAllocator<38>,
&QuestAllocator<39>, &QuestAllocator<40>, &QuestAllocator<41>, &QuestAllocator<42>, &QuestAllocator<43>, &QuestAllocator<44>,
&QuestAllocator<45>, &QuestAllocator<46>, &QuestAllocator<47>, &QuestAllocator<48>, &QuestAllocator<49> };

tEntityScriptAllocFunc g_entityAllocatorPool[MAX_ENTITY_SCRIPTS] = {
    &EntityAllocator<0>, &EntityAllocator<1>, &EntityAllocator<2>, &EntityAllocator<3>, &EntityAllocator<4>, &EntityAllocator<5>,
    &EntityAllocator<6>, &EntityAllocator<7>, &EntityAllocator<8>, &EntityAllocator<9>, &EntityAllocator<10>, &EntityAllocator<11>,
    &EntityAllocator<12>,&EntityAllocator<13>,&EntityAllocator<14>,&EntityAllocator<15>,&EntityAllocator<16>, &EntityAllocator<17>,
    &EntityAllocator<18>,&EntityAllocator<19>,&EntityAllocator<20>,&EntityAllocator<21>,&EntityAllocator<22>, &EntityAllocator<23>,
    &EntityAllocator<24>,&EntityAllocator<25>,&EntityAllocator<26>,&EntityAllocator<27>,&EntityAllocator<28>, &EntityAllocator<29>,
    &EntityAllocator<30>,&EntityAllocator<31>,&EntityAllocator<32>,&EntityAllocator<33>,&EntityAllocator<34>, &EntityAllocator<35>,
    &EntityAllocator<36>,&EntityAllocator<37>,&EntityAllocator<38>,&EntityAllocator<39>,&EntityAllocator<40>, &EntityAllocator<41>,
    &EntityAllocator<42>,&EntityAllocator<43>,&EntityAllocator<44>,&EntityAllocator<45>,&EntityAllocator<46>, &EntityAllocator<47>,
    &EntityAllocator<48>,&EntityAllocator<49> };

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
            // MODIFIED: Read only 'name', 'file', 'id'. Ignore 'master' and 'section'.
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
                g_entityScriptFileNames.push_back(es.file);
            }
        }
        LogToFile("--- Quests.lua definitions read and sorted. ---");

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
                if (questIdx >= MAX_QUEST_SCRIPTS) break;
                LogToFile("    Registering quest '" + q.name + "'...");

                // MODIFIED: Dynamically generate section name
                std::string sectionName = "S_" + q.name;
                FableString& sectionStr = g_scriptStringRegistry.emplace_back(sectionName.c_str());
                FableString& scriptNameStr = g_scriptStringRegistry.emplace_back(q.name.c_str());

                CScriptInfo newScriptInfo = { 0 };
                newScriptInfo.pAllocFunc = g_questAllocatorPool[questIdx++];
                newScriptInfo.pAllocDataFunc = pSunnyvaleDataAlloc_func;
                newScriptInfo.ID = q.id;
                // MODIFIED: Hardcode MasterScript to false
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
                // MODIFIED: Dynamically generate section name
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
        // --- MODIFIED: Path initialization must happen FIRST ---
        InitializeFSEPaths(h);

        // Create the /FSE directory if it doesn't exist
        if (!PathIsDirectoryA(g_fseBasePath.c_str())) {
            _mkdir(g_fseBasePath.c_str());
        }

        // Now it's safe to create/truncate the log file
        std::ofstream(GetLogFilePath(), std::ios::trunc);
        // --- END MODIFICATION ---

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