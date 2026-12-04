#include "FableAPI.h"
#include "GameInterface.h"
#include "LuaManager.h"
#include "LuaQuestHost.h"
#include "LuaEntityHost.h"
#include "LuaQuestState.h"
#include <Windows.h>
#include <vector>
#include <unordered_map>
#include <algorithm>
#include <sstream>
#include <Shlwapi.h> 
#include <direct.h>  

static int g_loadCount = 0;
struct EntityScriptDefinition { std::string name, file; int id; };
struct QuestDefinition {
    std::string name;
    std::string file;
    std::string section;
    int id = 0;
    bool isMaster = false;
    bool noMasterData = false;
    std::vector<EntityScriptDefinition> entityScripts;
};
std::vector<QuestDefinition> g_questDefinitions;
std::vector<std::string> g_questScriptFileNames;
std::vector<std::string> g_entityScriptFileNames;
std::unordered_map<std::string, size_t> g_entityScriptIndexMap;
constexpr int MAX_TOTAL_SCRIPTS = 2000;
constexpr int MAX_QUEST_SCRIPTS = 500;
constexpr int MAX_ENTITY_SCRIPTS = 1500;

typedef void(__thiscall* tRegisterScripts)(void* pMan);
static void* g_pRegisterScriptsTrampoline = nullptr;

static PVOID g_pVeh = nullptr;

static bool SafeReadDword(const DWORD* addr, DWORD* outVal) {
    __try {
        *outVal = *addr;
        return true;
    }
    __except (EXCEPTION_EXECUTE_HANDLER) {
        return false;
    }
}

static LONG WINAPI FSE_VectoredExceptionHandler(PEXCEPTION_POINTERS pExceptionInfo) {
    if (!g_fseConfig.enableLogging) {
        return EXCEPTION_CONTINUE_SEARCH;
    }
    if (!pExceptionInfo || !pExceptionInfo->ExceptionRecord) {
        return EXCEPTION_CONTINUE_SEARCH;
    }

    DWORD code = pExceptionInfo->ExceptionRecord->ExceptionCode;

    // Filter for fatal crash exception codes
    if (code == EXCEPTION_ACCESS_VIOLATION ||
        code == EXCEPTION_ILLEGAL_INSTRUCTION ||
        code == EXCEPTION_DATATYPE_MISALIGNMENT ||
        code == EXCEPTION_ARRAY_BOUNDS_EXCEEDED ||
        code == EXCEPTION_STACK_OVERFLOW ||
        code == EXCEPTION_PRIV_INSTRUCTION ||
        code == EXCEPTION_INT_DIVIDE_BY_ZERO ||
        code == 0xC0000008 /* EXCEPTION_INVALID_HANDLE */) 
    {
        static int s_crashCount = 0;
        if (++s_crashCount > 10) {
            return EXCEPTION_CONTINUE_SEARCH;
        }

        void* faultAddr = pExceptionInfo->ExceptionRecord->ExceptionAddress;
        HMODULE hMod = NULL;
        char modName[MAX_PATH] = "UnknownModule";
        DWORD rva = 0;

        if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
            (LPCSTR)faultAddr, &hMod) && hMod) {
            GetModuleFileNameA(hMod, modName, sizeof(modName));
            char* pLastSlash = strrchr(modName, '\\');
            if (pLastSlash) {
                memmove(modName, pLastSlash + 1, strlen(pLastSlash) + 1);
            }
            rva = (DWORD)faultAddr - (DWORD)hMod;
        }

        std::stringstream ss;
        ss << "\n!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n";
        ss << "!!! CRASH DETECTED by FSE Exception Handler !!!\n";
        ss << "  Exception Code   : 0x" << std::hex << code << "\n";
        ss << "  Fault Address    : 0x" << std::hex << (DWORD)faultAddr << " (" << modName << " + 0x" << std::hex << rva << ")\n";

        if (code == EXCEPTION_ACCESS_VIOLATION && pExceptionInfo->ExceptionRecord->NumberParameters >= 2) {
            ULONG_PTR accessType = pExceptionInfo->ExceptionRecord->ExceptionInformation[0];
            ULONG_PTR targetAddr = pExceptionInfo->ExceptionRecord->ExceptionInformation[1];
            ss << "  Access Type      : " << (accessType == 0 ? "READ" : (accessType == 1 ? "WRITE" : "EXECUTE")) << "\n";
            ss << "  Target Address   : 0x" << std::hex << targetAddr << "\n";
        }

        if (pExceptionInfo->ContextRecord) {
            PCONTEXT ctx = pExceptionInfo->ContextRecord;
            ss << "  Registers:\n";
            ss << "    EIP: 0x" << std::hex << ctx->Eip << "  ESP: 0x" << ctx->Esp << "  EBP: 0x" << ctx->Ebp << "\n";
            ss << "    EAX: 0x" << std::hex << ctx->Eax << "  EBX: 0x" << ctx->Ebx << "  ECX: 0x" << ctx->Ecx << "  EDX: 0x" << ctx->Edx << "\n";
            ss << "    ESI: 0x" << std::hex << ctx->Esi << "  EDI: 0x" << ctx->Edi << "  EFL: 0x" << ctx->EFlags << "\n";

            const DWORD* pStack = (const DWORD*)ctx->Esp;
            ss << "  Stack top:\n";
            for (int i = 0; i < 8; ++i) {
                DWORD val = 0;
                if (SafeReadDword(&pStack[i], &val)) {
                    ss << "    [ESP+" << std::dec << (i * 4) << "]: 0x" << std::hex << val << "\n";
                }
                else {
                    break;
                }
            }
        }
        ss << "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n";
        LogToFile(ss.str());
    }

    return EXCEPTION_CONTINUE_SEARCH;
}

void __fastcall CustomEntityHostDeleter(void* pHostRaw) {
    if (pHostRaw) {
        LuaEntityHost* pHost = static_cast<LuaEntityHost*>(pHostRaw);

        LogVerboseToFile("    [CustomEntityHostDeleter] Deleting LuaEntityHost at 0x" + std::to_string(reinterpret_cast<uintptr_t>(pHost)));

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
    auto it = g_entityScriptIndexMap.find(scriptName);
    if (it != g_entityScriptIndexMap.end()) {
        size_t index = it->second;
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

void InjectCustomScripts(void* pMan) {
    if (!pMan) {
        LogToFile("!!! CRITICAL: InjectCustomScripts called with null CScriptInfoManager*! !!!");
        return;
    }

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

    LogVerboseToFile("--- Lua systems initialized successfully. ---");

    try {
        LogVerboseToFile("--- Reading quests.lua definitions... ---");

        sol::state lua;
        lua.open_libraries(sol::lib::base, sol::lib::string, sol::lib::table);

        std::string questsConfigPath = GetQuestsConfigPath();
        if (GetFileAttributesA(questsConfigPath.c_str()) == INVALID_FILE_ATTRIBUTES) {
            LogToFile("--- No quests.lua found at " + questsConfigPath + "; skipping Lua script registration. ---");
            return;
        }
        LogVerboseToFile("    Loading config from: " + questsConfigPath);
        lua.script_file(questsConfigPath);

        sol::table qTable = lua["Quests"];
        if (!qTable) {
            LogToFile("!!! ERROR: Could not find 'Quests' table in quests.lua");
            return;
        }

        g_questDefinitions.clear();
        g_questScriptFileNames.clear();
        g_entityScriptFileNames.clear();
        g_entityScriptIndexMap.clear();

        for (auto kvp : qTable) {
            sol::table qd = kvp.second;
            std::string qName = qd["name"];
            bool isMaster = qd["is_master"].get_or(false) || (qName == "Q_SunnyvaleMaster");
            bool noMasterData = qd["no_master_data"].get_or(false);
            sol::optional<std::string> optSection = qd["section"];
            std::string sectionName = optSection.has_value()
                ? *optSection
                : ((isMaster || noMasterData) ? "" : ("S_" + qName));

            QuestDefinition qdef;
            qdef.name = qName;
            qdef.file = qd["file"].get_or(std::string());
            qdef.section = sectionName;
            qdef.id = qd["id"].get_or(0);
            qdef.isMaster = isMaster;
            qdef.noMasterData = noMasterData;
            g_questDefinitions.push_back(std::move(qdef));

            sol::table es = qd["entity_scripts"];
            if (es) {
                for (auto es_kvp : es) {
                    sol::table ed = es_kvp.second;
                    std::string esName = ed["name"].get_or(std::string());
                    if (esName.empty() && es_kvp.first.is<std::string>()) {
                        esName = es_kvp.first.as<std::string>();
                    }
                    g_questDefinitions.back().entityScripts.emplace_back(
                        EntityScriptDefinition{ esName, ed["file"], ed["id"] }
                    );
                }
            }
        }

        std::sort(g_questDefinitions.begin(), g_questDefinitions.end(),
            [](const QuestDefinition& a, const QuestDefinition& b) {
                return a.id < b.id;
            });

        for (const auto& q : g_questDefinitions) {
            g_questScriptFileNames.push_back(q.file);
            for (const auto& es : q.entityScripts) {
                if (g_entityScriptIndexMap.find(es.file) == g_entityScriptIndexMap.end()) {
                    size_t idx = g_entityScriptFileNames.size();
                    g_entityScriptFileNames.push_back(es.file);
                    g_entityScriptIndexMap.emplace(es.file, idx);
                }
            }
        }
        LogToFile("--- Quests.lua definitions loaded (" + std::to_string(g_questScriptFileNames.size()) + " quests, " + std::to_string(g_entityScriptFileNames.size()) + " unique entity scripts). ---");
    }
    catch (const std::exception& e) {
        std::string errorMsg = "C++ EXCEPTION in InjectCustomScripts (reading quests.lua): " + std::string(e.what());
        LogToFile(errorMsg);
        MessageBoxA(NULL, errorMsg.c_str(), "FSE LUA ERROR", MB_OK | MB_ICONERROR);
        return;
    }

    try {
        size_t registeredCount = 0;
        for (size_t questIdx = 0; questIdx < g_questDefinitions.size(); ++questIdx) {
            if (questIdx >= MAX_QUEST_SCRIPTS) {
                LogToFile("!!! WARNING: Max quest scripts reached (" + std::to_string(MAX_QUEST_SCRIPTS) + "), skipping remaining quests!");
                break;
            }

            const QuestDefinition& q = g_questDefinitions[questIdx];
            if (!g_fseConfig.useLuaScripts && q.isMaster) {
                LogToFile("    [INFO] Skipping Lua master quest '" + q.name + "' because UseLuaScripts=0 (vanilla Q_SunnyvaleMaster is already master).");
                continue;
            }

            LogVerboseToFile("    Registering quest '" + q.name + "' (section='" + q.section + "')" + (q.isMaster ? " (MASTER)" : "") + "...");

            CScriptInfo scriptInfo = { 0 };
            scriptInfo.pAllocFunc = g_questAllocatorPool[questIdx];
            scriptInfo.pAllocDataFunc = q.noMasterData ? nullptr : pSunnyvaleDataAlloc_func;
            scriptInfo.ID = q.id;
            scriptInfo.MasterScript = q.isMaster;
            CCharString_Construct_Literal(&scriptInfo.Name, q.name.c_str(), -1);

            if (!q.isMaster && !q.section.empty()) {
                CheckSection(pMan, MakeOwnedCCharString(q.section.c_str()));
            }
            AddScript(pMan, &scriptInfo, MakeOwnedCCharString(q.section.c_str()));
            if (!q.isMaster) {
                SetScriptActiveStatus_Func(&scriptInfo.Name, ESAS_UNSTARTED);
            }
            CCharString_Destroy(&scriptInfo.Name);
            registeredCount++;
        }
        LogToFile("--- Registered " + std::to_string(registeredCount) + " Lua scripts with CScriptInfoManager. ---");
    }
    catch (const std::exception& e) {
        LogToFile("C++ EXCEPTION in InjectCustomScripts (registration): " + std::string(e.what()));
    }
}

void __fastcall Hooked_RegisterScripts_Trampoline(void* pMan, void* /*unusedEdx*/) {
    LoadFSEConfig();
    LogToFile("--- UseLuaScripts=1: skipping vanilla C++ script registration (Lua-only mode). ---");
    InjectCustomScripts(pMan);
}

void __stdcall OnRegisterScriptsEpilogue(void* pMan) {
    LoadFSEConfig();
    LogToFile("--- UseLuaScripts=0: vanilla CScriptInfoManager::RegisterScripts completed (epilogue hook), injecting custom Lua scripts... ---");
    InjectCustomScripts(pMan);
}

void __declspec(naked) Hooked_RegisterScripts_Epilogue() {
    __asm {
        pushad
        sub esp, 28h
        fstenv [esp]
        push esi
        call OnRegisterScriptsEpilogue
        fldenv [esp]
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

    if (!g_fseConfig.useLuaScripts) {
        DWORD hookAddr = ASLR<DWORD>(0xCDB355);
        DWORD hookFuncAddr = reinterpret_cast<DWORD>(&Hooked_RegisterScripts_Epilogue);
        DWORD relOffset = hookFuncAddr - hookAddr - 5;
        BYTE patch[5] = { 0xE9, 0, 0, 0, 0 };
        memcpy(patch + 1, &relOffset, 4);

        DWORD oldProtect = 0;
        if (VirtualProtect(reinterpret_cast<LPVOID>(hookAddr), 5, PAGE_EXECUTE_READWRITE, &oldProtect)) {
            memcpy(reinterpret_cast<void*>(hookAddr), patch, 5);
            VirtualProtect(reinterpret_cast<LPVOID>(hookAddr), 5, oldProtect, &oldProtect);
            FlushInstructionCache(GetCurrentProcess(), reinterpret_cast<LPCVOID>(hookAddr), 5);
            LogToFile("--- Installed RegisterScripts epilogue hook at 0xCDB355 (UseLuaScripts=0) ---");
        }
        else {
            LogToFile("!!! CRITICAL: VirtualProtect failed at 0xCDB355! !!!");
        }
        return;
    }

    DWORD hookAddr = ASLR<DWORD>(0xCD52D0);
    const BYTE expectedPrologue[5] = { 0x83, 0xEC, 0x18, 0x53, 0x55 };
    const BYTE* pTargetBytes = reinterpret_cast<const BYTE*>(hookAddr);

    if (memcmp(pTargetBytes, expectedPrologue, 5) != 0) {
        std::stringstream ss;
        ss << "!!! CRITICAL: Unexpected prologue bytes at 0xCD52D0 (ASLR 0x" << std::hex << hookAddr << "): ";
        for (int i = 0; i < 5; ++i) {
            ss << std::hex << (int)pTargetBytes[i] << " ";
        }
        ss << "- Aborting hook installation! !!!";
        LogToFile(ss.str());
        return;
    }

    BYTE* pTrampoline = static_cast<BYTE*>(VirtualAlloc(nullptr, 16, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE));
    if (!pTrampoline) {
        LogToFile("!!! CRITICAL: VirtualAlloc failed for RegisterScripts trampoline! !!!");
        return;
    }

    memcpy(pTrampoline, pTargetBytes, 5);
    DWORD resumeAddr = hookAddr + 5;
    DWORD trampolineJumpRel = resumeAddr - (reinterpret_cast<DWORD>(pTrampoline) + 5) - 5;
    pTrampoline[5] = 0xE9;
    memcpy(pTrampoline + 6, &trampolineJumpRel, 4);
    FlushInstructionCache(GetCurrentProcess(), pTrampoline, 10);
    g_pRegisterScriptsTrampoline = pTrampoline;

    DWORD hookAddrRel = reinterpret_cast<DWORD>(&Hooked_RegisterScripts_Trampoline) - hookAddr - 5;
    BYTE patch[5] = { 0xE9, 0, 0, 0, 0 };
    memcpy(patch + 1, &hookAddrRel, 4);

    DWORD oldProtect = 0;
    if (VirtualProtect(reinterpret_cast<LPVOID>(hookAddr), 5, PAGE_EXECUTE_READWRITE, &oldProtect)) {
        memcpy(reinterpret_cast<void*>(hookAddr), patch, 5);
        VirtualProtect(reinterpret_cast<LPVOID>(hookAddr), 5, oldProtect, &oldProtect);
        FlushInstructionCache(GetCurrentProcess(), reinterpret_cast<LPCVOID>(hookAddr), 5);
        LogToFile("--- Installed RegisterScripts trampoline hook at 0xCD52D0 (UseLuaScripts=1) ---");
    }
    else {
        LogToFile("!!! CRITICAL: VirtualProtect failed at 0xCD52D0! !!!");
    }
}

BOOL APIENTRY DllMain(HMODULE h, DWORD r, LPVOID lp) {
    if (r == DLL_PROCESS_ATTACH) {
        g_pVeh = AddVectoredExceptionHandler(1, FSE_VectoredExceptionHandler);

        InitializeFSEPaths(h);

        if (!PathIsDirectoryA(g_fseBasePath.c_str())) {
            _mkdir(g_fseBasePath.c_str());
        }

        LoadFSEConfig();
        InitializeLogger();

        LogToFile("--- Fable Custom Quest DLL Attached (UseLuaScripts=" +
            std::string(g_fseConfig.useLuaScripts ? "1" : "0") +
            ", EnableLogging=" + std::string(g_fseConfig.enableLogging ? "1" : "0") + ") ---");

        std::stringstream ss;
        ss << "g_LuaEntityHostVTable = 0x" << std::hex << (DWORD)g_LuaEntityHostVTable;
        LogVerboseToFile(ss.str());

        for (int i = 0; i < 7; i++) {
            std::stringstream ss_entry;
            ss_entry << "    [" << i << "] = 0x" << std::hex << (DWORD)g_LuaEntityHostVTable[i];
            LogVerboseToFile(ss_entry.str());
        }

        DisableThreadLibraryCalls(h);
        InstallHook();
    }
    else if (r == DLL_PROCESS_DETACH) {
        if (g_pVeh) {
            RemoveVectoredExceptionHandler(g_pVeh);
            g_pVeh = nullptr;
        }
        ShutdownLogger();
        if (g_pRegisterScriptsTrampoline) {
            VirtualFree(g_pRegisterScriptsTrampoline, 0, MEM_RELEASE);
            g_pRegisterScriptsTrampoline = nullptr;
        }
    }
    return TRUE;
}