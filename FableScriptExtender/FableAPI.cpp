#include "FableAPI.h"
#include <Shlwapi.h>
#include <sstream>
#include <memory>
#include <mutex>
#include "EntityScriptingAPI.h"
#pragma comment(lib, "shlwapi.lib")

std::string g_fseDllDir = "";
std::string g_fseBasePath = "";
FSEConfig g_fseConfig;

static std::ofstream g_logFile;
static std::mutex g_logMutex;

void InitializeFSEPaths(HMODULE hMod) {
    char dllPath[MAX_PATH] = { 0 };
    GetModuleFileNameA(hMod, dllPath, MAX_PATH);
    PathRemoveFileSpecA(dllPath);

    g_fseDllDir = std::string(dllPath);
    g_fseBasePath = g_fseDllDir + "/FSE";
}

void LoadFSEConfig() {
    g_fseConfig = FSEConfig{};

    std::string iniPath;
    if (!g_fseDllDir.empty()) {
        std::string candidate = g_fseDllDir + "/FableScriptExtender.ini";
        if (GetFileAttributesA(candidate.c_str()) != INVALID_FILE_ATTRIBUTES) {
            iniPath = candidate;
        }
    }

    if (!iniPath.empty()) {
        g_fseConfig.useLuaScripts =
            (GetPrivateProfileIntA("General", "UseLuaScripts", 1, iniPath.c_str()) != 0);
        g_fseConfig.enableLogging =
            (GetPrivateProfileIntA("General", "EnableLogging", 0, iniPath.c_str()) != 0);
    }
    if (!g_fseConfig.enableLogging) {
        ShutdownLogger();
    }
}

void InitializeLogger() {
    if (!g_fseConfig.enableLogging) {
        return;
    }
    std::lock_guard<std::mutex> lock(g_logMutex);
    if (g_logFile.is_open()) {
        g_logFile.flush();
        g_logFile.close();
    }
    std::string logPath = GetLogFilePath();
    if (!logPath.empty()) {
        g_logFile.open(logPath, std::ios::out | std::ios::trunc);
    }
}

void ShutdownLogger() {
    std::lock_guard<std::mutex> lock(g_logMutex);
    if (g_logFile.is_open()) {
        g_logFile.flush();
        g_logFile.close();
    }
}

void LogToFile(const std::string& message) {
    if (!g_fseConfig.enableLogging) {
        return;
    }
    std::lock_guard<std::mutex> lock(g_logMutex);
    if (!g_logFile.is_open()) {
        std::string logPath = GetLogFilePath();
        if (logPath.empty()) return;
        g_logFile.open(logPath, std::ios::out | std::ios::app);
        if (!g_logFile.is_open()) return;
    }

    g_logFile << message << '\n';

    bool shouldFlush =
        message.find("!!!") != std::string::npos ||
        message.find("ERROR") != std::string::npos ||
        message.find("CRASH") != std::string::npos ||
        message.find("CRITICAL") != std::string::npos ||
        message.find("EXCEPTION") != std::string::npos;
    if (shouldFlush) {
        g_logFile.flush();
    }
}

void LogVerboseToFile(const std::string& message) {
    if (!g_fseConfig.enableLogging) return;
    LogToFile(message);
}

void LogCScriptThingDetails(const std::string& context, CScriptThing* pThing) {
    std::stringstream ss;
    ss << context << ": CScriptThing* = 0x" << std::hex << reinterpret_cast<uintptr_t>(pThing);
    if (!pThing) {
        ss << " (NULL)";
        LogToFile(ss.str());
        return;
    }

    ss << ", pVTable = 0x" << std::hex << reinterpret_cast<uintptr_t>(pThing->pVTable);
    if (pThing->pVTable == g_pCScriptThingVTable) {
        ss << " (Matches Known VTable)";
    }
    else {
        ss << " (!!! MISMATCH !!! Expected: 0x" << std::hex << reinterpret_cast<uintptr_t>(g_pCScriptThingVTable) << ")";
    }

    ss << ", pImp.Data = 0x" << std::hex << reinterpret_cast<uintptr_t>(pThing->pImp.Data);
    ss << ", pImp.Info = 0x" << std::hex << reinterpret_cast<uintptr_t>(pThing->pImp.Info);

    if (pThing->pImp.Info) {
        ss << ", Info->RefCount = " << std::dec << pThing->pImp.Info->RefCount;
        ss << ", Info->DeleteFunc = 0x" << std::hex << reinterpret_cast<uintptr_t>(pThing->pImp.Info->DeleteFunc);
        ss << ", Info->Data = 0x" << std::hex << reinterpret_cast<uintptr_t>(pThing->pImp.Info->Data);
        if (pThing->pImp.Info->Data != pThing->pImp.Data) {
            ss << " (!!! Info->Data != pImp.Data !!!)";
        }
    }
    else {
        ss << ", Info = NULL";
    }
    LogToFile(ss.str());
}

std::string GetLogFilePath() {
    if (g_fseBasePath.empty()) return "C:/Temp/FableQuestHook_fallback.log";
    return g_fseBasePath + "/FableScriptExtender.log";
}

std::string GetQuestsConfigPath() {
    return g_fseBasePath + "/quests.lua";
}

std::string GetScriptPath(const std::string& scriptFile) {
    return g_fseBasePath + "/" + scriptFile + ".lua";
}

std::shared_ptr<CScriptThing> WrapScriptThingOutput(CScriptThing* pThingBuffer) {
    if (!pThingBuffer) return nullptr;

    // We must validate the result. IsNull check is safest.
    if (pThingBuffer->pVTable) {
        // --- THIS IS THE CORRECTED LINE ---
        auto* pVTable = reinterpret_cast<CScriptThingVTable*>(pThingBuffer->pVTable);
        // --- END CORRECTION ---

        if (pVTable->IsNull && pVTable->IsNull(pThingBuffer)) {
            Game_free(pThingBuffer); // Free the buffer, it's a null object
            return nullptr;
        }
    }
    else {
        // No VTable, invalid.
        Game_free(pThingBuffer);
        return nullptr;
    }

    // The thing is valid. Increment its ref count.
    if (pThingBuffer->pImp.Info) {
        pThingBuffer->pImp.Info->RefCount++;
    }
    else {
        LogToFile("!!! WARNING: WrapScriptThingOutput - Thing has no pImp.Info! Cannot increment ref count.");
    }

    // Return a shared_ptr that manages the heap-allocated buffer
    // and decrements the game's ref count on deletion.
    return std::shared_ptr<CScriptThing>(pThingBuffer, [](CScriptThing* p) {
        if (p && p->pImp.Info && p->pImp.Info->RefCount > 0) {
            p->pImp.Info->RefCount--;
        }
        if (p && Game_free) {
            Game_free(p);
        }
        });
}

DWORD g_fableBase = 0;

void* pEmptyDataAlloc = nullptr;
void** g_pEntityScriptBindingVTable = nullptr;
void** g_pCScriptThingVTable = nullptr;
void** g_pCScriptGameResourceObjectScriptedThingBaseVTable = nullptr;
void** g_pMovieObjectVTable = nullptr;
t_malloc                                Game_malloc = nullptr;
t_free                                  Game_free = nullptr;
tCCharString_Constructor_Literal        CCharString_Construct_Literal = nullptr;
tCCharString_Constructor_Copy           CCharString_Construct_Copy = nullptr;
tCCharString_Destructor                 CCharString_Destroy = nullptr;
tCheckSection                           CheckSection = nullptr;
tAddScript                              AddScript = nullptr;
tSetScriptActiveStatus                  SetScriptActiveStatus_Func = nullptr;
tCScriptBase_Constructor                CScriptBase_Construct = nullptr;
tCScriptBase_Destructor                 CScriptBase_Destruct = nullptr;
tCSpawnedFunc_Constructor               CSpawnedFunc_Construct = nullptr;
tAddSpawnedFunction                     AddSpawnedFunction_func = nullptr;
tMasterDataAllocFunc                    pSunnyvaleDataAlloc_func = nullptr;
CGameScriptInterfaceBase** g_pDSTGame = nullptr;
tRunCutsceneMacro                       RunCutsceneMacro_Func = nullptr;
tAddEntityScriptBinding                 AddEntityScriptBinding_API = nullptr;
tPostAddScriptedEntities_CScriptBase    PostAddScriptedEntities_CScriptBase_API = nullptr;
tIsActiveThreadTerminating_Entity       IsActiveThreadTerminating_Entity_API = nullptr;
tIsActiveThreadTerminating_Quest        IsActiveThreadTerminating_Quest_API = nullptr;
tStdMap_Constructor                     StdMap_Construct_API = nullptr;
tStdMap_OperatorBracket                 StdMap_OperatorBracket_API = nullptr;
tStdMap_Bool_OperatorBracket            StdMap_Bool_OperatorBracket_API = nullptr;
tStdMap_Bool_Destructor                 StdMap_Bool_Destroy_API = nullptr;
tStdMap_Destructor                      StdMap_Destroy_API = nullptr;
tStdMap_String_Constructor              StdMap_String_Construct_API = nullptr;
tStdMap_String_Destructor               StdMap_String_Destroy_API = nullptr;
tStdMap_String_OperatorBracket          StdMap_String_OperatorBracket_API = nullptr;
tCCharString_AssignFromChar             CCharString_AssignFromChar_API = nullptr;
tCBaseObject_Constructor                CBaseObject_Construct_API = nullptr;
tCBaseObject_AssignmentOperator         CBaseObject_Assign_API = nullptr;
tCBaseObject_Destructor                 CBaseObject_Destroy_API = nullptr;
tCleanupPImp                            CleanupMoviePImp_API = nullptr;
int                                     g_ActiveMovieSequenceCount = 0;
tInitScriptObjectHelper1                InitScriptObjectHelper1_API = nullptr;
tInitScriptObjectHelper2                InitScriptObjectHelper2_API = nullptr;
tCCharString_AssignmentOperator         CCharString_Assign_API = nullptr;
tCCharString_ToConstChar                CCharString_ToConstChar_API = nullptr;
tCCharString_OperatorPlus               CCharString_OperatorPlus_API = nullptr;
tGFCharStringToInt                      GFCharStringToInt_API = nullptr;
tGFIntToCharString                      GFIntToCharString_API = nullptr;
tIsDistanceBetweenThingsUnder           IsDistanceBetweenThingsUnder_API = nullptr;
tCPersistContext_Transfer_bool          CPersistContext_Transfer_bool_API = nullptr;
tCPersistContext_Transfer_int           CPersistContext_Transfer_int_API = nullptr;
tCPersistContext_Transfer_string        CPersistContext_Transfer_string_API = nullptr;
tCPersistContext_Transfer_float         CPersistContext_Transfer_float_API = nullptr;
tCPersistContext_Transfer_uint          CPersistContext_Transfer_uint_API = nullptr;
tCSGROSTB_Destructor                    CSGROSTB_Destroy_API = nullptr;
tFadeOutAndKillEntity                   FadeOutAndKillEntity_API = nullptr;
tAddLogbookStoryEntry                   AddLogbookStoryEntry_API = nullptr;
tAddLogbookStoryEntryString             AddLogbookStoryEntryString_API = nullptr;
tAddLogbookTutorialEntry                AddLogbookTutorialEntry_API = nullptr;
tAddLogbookTutorialEntryPC              AddLogbookTutorialEntryPC_API = nullptr;
tCCharString_ToWideString               CCharString_ToWideString_API = nullptr;
tCWideString_DefaultCtor                CWideString_DefaultCtor_API = nullptr;
tCWideString_Assign                     CWideString_Assign_API = nullptr;
tCWideString_AssignWChar                CWideString_AssignWChar_API = nullptr;
tCWideString_Destructor                 CWideString_Destructor_API = nullptr;
CWideString*                            g_pHackGameInfoString = nullptr;

void InitializeFableAPI() {
    LogVerboseToFile("--- Initializing Fable API Pointers ---");
    g_fableBase = (DWORD)GetModuleHandleA(NULL);
    if (!g_fableBase) {
        LogToFile("!!! CRITICAL: GetModuleHandleA failed! Can't initialize API. !!!");
        return;
    }

    std::stringstream ss;
    ss << "Module Base Address (g_fableBase): 0x" << std::hex << g_fableBase;
    LogVerboseToFile(ss.str());

    Game_malloc = ASLR<t_malloc>(0xBFEA0E);
    Game_free = ASLR<t_free>(0xBFEA14);
    CCharString_Construct_Literal = ASLR<tCCharString_Constructor_Literal>(0x99EBF0);
    CCharString_Construct_Copy = ASLR<tCCharString_Constructor_Copy>(0x99EC30);
    CCharString_Destroy = ASLR<tCCharString_Destructor>(0x99EAE0);
    CheckSection = ASLR<tCheckSection>(0xCB5AC0);
    AddScript = ASLR<tAddScript>(0xCB5C90);
    SetScriptActiveStatus_Func = ASLR<tSetScriptActiveStatus>(0xCBFAB8);
    CScriptBase_Construct = ASLR<tCScriptBase_Constructor>(0xCB8110);
    CScriptBase_Destruct = ASLR<tCScriptBase_Destructor>(0xCBD510);
    CSpawnedFunc_Construct = ASLR<tCSpawnedFunc_Constructor>(0xCDD450);
    AddSpawnedFunction_func = ASLR<tAddSpawnedFunction>(0xCB7E50);
    pEmptyDataAlloc = ASLR<void*>(0xCD4AC0);
    pSunnyvaleDataAlloc_func = ASLR<tMasterDataAllocFunc>(0xCDBD20);
    g_pDSTGame = ASLR<CGameScriptInterfaceBase**>(0x143E8F8);
    AddEntityScriptBinding_API = ASLR<tAddEntityScriptBinding>(0xCB8230);
    PostAddScriptedEntities_CScriptBase_API = ASLR<tPostAddScriptedEntities_CScriptBase>(0xCB8930);
    g_pEntityScriptBindingVTable = ASLR<void**>(0x12EA57C);
    IsActiveThreadTerminating_Entity_API = ASLR<tIsActiveThreadTerminating_Entity>(0xF35B30);
    IsActiveThreadTerminating_Quest_API = ASLR<tIsActiveThreadTerminating_Quest>(0xCB7940);
    RunCutsceneMacro_Func = ASLR<tRunCutsceneMacro>(0xCBFB7D);
    StdMap_Construct_API = ASLR<tStdMap_Constructor>(0xCDBF70);
    StdMap_Destroy_API = ASLR<tStdMap_Destructor>(0xCDBFB0);
    StdMap_OperatorBracket_API = ASLR<tStdMap_OperatorBracket>(0xCD3D2E);
    StdMap_Bool_OperatorBracket_API = ASLR<tStdMap_Bool_OperatorBracket>(0x008ADF10);
    StdMap_Bool_Destroy_API = ASLR<tStdMap_Bool_Destructor>(0x007ADD50);
    StdMap_String_Construct_API = ASLR<tStdMap_String_Constructor>(0x009AC2D0);
    StdMap_String_Destroy_API = ASLR<tStdMap_String_Destructor>(0x009AC310);
    StdMap_String_OperatorBracket_API = ASLR<tStdMap_String_OperatorBracket>(0x009AC700);
    CCharString_AssignFromChar_API = ASLR<tCCharString_AssignFromChar>(0x0099EFE0);
    CBaseObject_Construct_API = ASLR<tCBaseObject_Constructor>(0x99A380);
    // NOTE: 0x99A3B0 was a generic/wrong CBaseObject assignment operator instantiation.
    // Verified against real Fable.exe disasm of EmptyGrave::Main: the actual call used to
    // assign a CScriptGameResourceObjectScriptedThingBase handle into the
    // std::map<CCharString,CScriptGameResourceObjectScriptedThingBase> actor slot is at 0x8ABD10.
    CBaseObject_Assign_API = ASLR<tCBaseObject_AssignmentOperator>(0x8ABD10);
    CBaseObject_Destroy_API = ASLR<tCBaseObject_Destructor>(0x99A430);
    g_pMovieObjectVTable = ASLR<void**>(0x1260EF4);
    CleanupMoviePImp_API = ASLR<tCleanupPImp>(0x6E7AB0);
    InitScriptObjectHelper1_API = ASLR<tInitScriptObjectHelper1>(0xCD23B9);
    InitScriptObjectHelper2_API = ASLR<tInitScriptObjectHelper2>(0xCD2770);
    g_pCScriptGameResourceObjectScriptedThingBaseVTable = ASLR<void**>(0x127094C);
    g_pCScriptThingVTable = ASLR<void**>(0x1238C8C);
    CCharString_Assign_API = ASLR<tCCharString_AssignmentOperator>(0x99EFB0);
    CCharString_ToConstChar_API = ASLR<tCCharString_ToConstChar>(0x99E4C0);
    GFCharStringToInt_API = ASLR<tGFCharStringToInt>(0x99E7F0);
    GFIntToCharString_API = ASLR<tGFIntToCharString>(0x99F830);
    CCharString_OperatorPlus_API = ASLR<tCCharString_OperatorPlus>(0x99F690);
    IsDistanceBetweenThingsUnder_API = ASLR<tIsDistanceBetweenThingsUnder>(0xCBE2FF);
    CPersistContext_Transfer_bool_API = ASLR<tCPersistContext_Transfer_bool>(0x4045C0);
    CPersistContext_Transfer_int_API = ASLR<tCPersistContext_Transfer_int>(0x410BE0);
    CPersistContext_Transfer_string_API = ASLR<tCPersistContext_Transfer_string>(0x4109A0);
    CPersistContext_Transfer_float_API = ASLR<tCPersistContext_Transfer_float>(0x410620);
    CPersistContext_Transfer_uint_API = ASLR<tCPersistContext_Transfer_uint>(0x4106F0);
    CSGROSTB_Destroy_API = ASLR<tCSGROSTB_Destructor>(0x7E74D0);
    FadeOutAndKillEntity_API = ASLR<tFadeOutAndKillEntity>(0x00CBE716);
    AddLogbookStoryEntry_API = ASLR<tAddLogbookStoryEntry>(0x00CBE87F);
    AddLogbookStoryEntryString_API = ASLR<tAddLogbookStoryEntryString>(0x00CBE960);
    AddLogbookTutorialEntry_API = ASLR<tAddLogbookTutorialEntry>(0x00CBE9EE);
    AddLogbookTutorialEntryPC_API = ASLR<tAddLogbookTutorialEntryPC>(0x00CBEA81);
    CCharString_ToWideString_API = ASLR<tCCharString_ToWideString>(0x0099E480);
    CWideString_DefaultCtor_API = ASLR<tCWideString_DefaultCtor>(0x0099AED0);
    CWideString_Assign_API = ASLR<tCWideString_Assign>(0x0099B7D0);
    CWideString_AssignWChar_API = ASLR<tCWideString_AssignWChar>(0x0099B800);
    CWideString_Destructor_API = ASLR<tCWideString_Destructor>(0x0099B510);
    g_pHackGameInfoString = ASLR<CWideString*>(0x0143E908);

    LogVerboseToFile("--- Fable API Pointers Initialized ---");
}