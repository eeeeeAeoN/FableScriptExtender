#include <windows.h>
#include <fstream>
#include <string>
#include <sstream>

// --- 0. Debugging Logger ---
void LogToFile(const std::string& message) {
    std::ofstream logfile("C:/Temp/FableQuestHook.log", std::ios_base::app);
    if (logfile.is_open()) {
        logfile << message << std::endl;
    }
}

// --- 1. Recreated Structures and Enums ---
struct CBasicString_char {
    char* PData;
    unsigned int StringLength;
    unsigned int DataLength;
};

struct CCharStringData {
    CBasicString_char Data;
    int NoRefs;
};

struct CCharString {
    CCharStringData* pStringData;
};

struct CScriptInfo {
    void* pAllocFunc;
    void* pMasterScriptDataAlloc;
    CCharString Name;
    int ID;
    bool MasterScript;
    char padding[3]; // Ensure alignment
};

enum EScriptActiveStatus {
    ESAS_UNSTARTED = 0,
};


// --- 2. Typedefs for Function Pointers ---
typedef void(__thiscall* tCCharString_Constructor_Literal)(CCharString* This, const char* string, int no_chars);
typedef void(__thiscall* tCCharString_Constructor_Copy)(CCharString* This, const CCharString* other);
typedef void(__thiscall* tCCharString_Destructor)(CCharString* This);
typedef void(__thiscall* tCheckSection)(void* This, CCharString name);
typedef void(__thiscall* tAddScript)(void* This, const CScriptInfo* script_info, CCharString section_name);
typedef void(__fastcall* tSetScriptActiveStatus)(const CCharString* script_name, EScriptActiveStatus new_status);

// --- 3. Global Function Pointers (Uninitialized) ---
// We declare them here but will initialize them inside InitializePointers() to avoid race conditions.
bool g_bInitialized = false;
DWORD g_fableBase = 0;

tCCharString_Constructor_Literal CCharString_Construct_Literal = nullptr;
tCCharString_Constructor_Copy    CCharString_Construct_Copy = nullptr;
tCCharString_Destructor          CCharString_Destroy = nullptr;
tCheckSection CheckSection = nullptr;
tAddScript    AddScript = nullptr;
tSetScriptActiveStatus SetScriptActiveStatus_Func = nullptr;
void* pTonyTestScriptsAlloc = nullptr;
void* pSunnyvaleMasterDataAlloc = nullptr;
DWORD jumpBackAddress = 0;

// This function will be called once to safely initialize all our pointers.
void InitializePointers() {
    LogToFile("--- Initializing Pointers ---");
    g_fableBase = (DWORD)GetModuleHandleA(NULL);

    std::stringstream ss;
    ss << "Module Base Address (g_fableBase): 0x" << std::hex << g_fableBase;
    LogToFile(ss.str());

    CCharString_Construct_Literal = (tCCharString_Constructor_Literal)(g_fableBase + 0x59EBF0);
    CCharString_Construct_Copy = (tCCharString_Constructor_Copy)(g_fableBase + 0x59EC30);
    CCharString_Destroy = (tCCharString_Destructor)(g_fableBase + 0x59EAE0);
    CheckSection = (tCheckSection)(g_fableBase + 0x8B5AC0);
    AddScript = (tAddScript)(g_fableBase + 0x8B5C90);
    SetScriptActiveStatus_Func = (tSetScriptActiveStatus)(g_fableBase + 0x8BFAB8);
    pTonyTestScriptsAlloc = (void*)(g_fableBase + 0xAFF770);
    pSunnyvaleMasterDataAlloc = (void*)(g_fableBase + 0x8DD550);
    jumpBackAddress = g_fableBase + 0x8DB359;

    LogToFile("--- Pointers Initialized ---");
    g_bInitialized = true;
}


// --- 4. C++ Logic for Registering Our New Script ---
void RegisterMyNewScript() {
    // Lazy initialization: only run this once, the first time the hook is called.
    if (!g_bInitialized) {
        InitializePointers();
    }

    LogToFile("--- RegisterMyNewScript started ---");
    try {
        void* pScriptInfoManager;
        __asm {
            mov pScriptInfoManager, esi
        }

        std::stringstream ss;
        ss << "CScriptInfoManager 'this' pointer (esi): 0x" << std::hex << pScriptInfoManager;
        LogToFile(ss.str());

        // --- Block 1: Register the Script Blueprint ---
        LogToFile("Block 1: Registering Script Blueprint...");
        const char* newSectionName = "S_TTS2";
        const char* newScriptName = "TonyTestScripts2";
        LogToFile(std::string("  newSectionName: ") + newSectionName);
        LogToFile(std::string("  newScriptName: ") + newScriptName);

        CCharString sectionStr = { 0 }, scriptNameStr = { 0 };
        CScriptInfo newScriptInfo = { 0 };

        LogToFile("  Calling CCharString_Construct_Literal for sectionStr...");
        CCharString_Construct_Literal(&sectionStr, newSectionName, -1);
        LogToFile("  Calling CheckSection...");
        CheckSection(pScriptInfoManager, sectionStr);
        LogToFile("  CheckSection OK.");

        LogToFile("  Calling CCharString_Construct_Literal for scriptNameStr...");
        CCharString_Construct_Literal(&scriptNameStr, newScriptName, -1);
        LogToFile("  Calling CCharString_Construct_Copy for newScriptInfo.Name...");
        CCharString_Construct_Copy(&newScriptInfo.Name, &scriptNameStr);

        newScriptInfo.ID = 1;
        newScriptInfo.MasterScript = false;
        newScriptInfo.pAllocFunc = pTonyTestScriptsAlloc;
        newScriptInfo.pMasterScriptDataAlloc = pSunnyvaleMasterDataAlloc;

        ss.str("");
        ss << "  CScriptInfo dump:\n"
            << "    pAllocFunc: 0x" << std::hex << newScriptInfo.pAllocFunc << "\n"
            << "    pMasterScriptDataAlloc: 0x" << std::hex << newScriptInfo.pMasterScriptDataAlloc << "\n"
            << "    ID: " << std::dec << newScriptInfo.ID;
        LogToFile(ss.str());

        LogToFile("  Calling AddScript...");
        AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);
        LogToFile("  AddScript OK.");

        LogToFile("  Cleaning up strings for Block 1...");
        CCharString_Destroy(&newScriptInfo.Name);
        CCharString_Destroy(&scriptNameStr);
        CCharString_Destroy(&sectionStr);
        LogToFile("  Block 1 OK.");

        // --- Block 2: Set the Script's Initial Status ---
        LogToFile("Block 2: Setting Initial Status...");
        CCharString scriptNameToSet = { 0 };
        LogToFile("  Calling CCharString_Construct_Literal for scriptNameToSet...");
        CCharString_Construct_Literal(&scriptNameToSet, newScriptName, -1);

        LogToFile("  Calling SetScriptActiveStatus_Func...");
        SetScriptActiveStatus_Func(&scriptNameToSet, ESAS_UNSTARTED);
        LogToFile("  SetScriptActiveStatus_Func OK.");

        LogToFile("  Cleaning up string for Block 2...");
        CCharString_Destroy(&scriptNameToSet);
        LogToFile("  Block 2 OK.");

    }
    catch (...) {
        LogToFile("!!!!!!!!!! C++ EXCEPTION CAUGHT IN RegisterMyNewScript !!!!!!!!!!");
    }
    LogToFile("--- RegisterMyNewScript finished ---");
}


// --- 5. The Naked Hook Function ---
void __declspec(naked) MyHook() {
    __asm {
        pushad
        sub esp, 28
        fstenv[esp]

        call RegisterMyNewScript

        fldenv[esp]
        add esp, 28
        popad

        // Execute the original instructions that we overwrote
        pop edi
        pop esi
        pop ebp
        pop ebx

        // Don't jump back - finish the epilogue here
        add esp, 18h
        retn
    }
}


// --- 6. DLL Entry Point ---
void InstallHook() {
    LogToFile("--- InstallHook started ---");
    // Get base address early for hook installation
    DWORD fableBase = (DWORD)GetModuleHandleA(NULL);

    DWORD hookAddress = fableBase + 0x8DB355;
    DWORD hookFunctionAddress = (DWORD)&MyHook;

    std::stringstream ss;
    ss << "Hook Address: 0x" << std::hex << hookAddress;
    LogToFile(ss.str());
    ss << "Hook Function Address: 0x" << std::hex << hookFunctionAddress;
    LogToFile(ss.str());

    DWORD relativeOffset = hookFunctionAddress - hookAddress - 5;

    BYTE patch[5];
    patch[0] = 0xE9;
    memcpy(patch + 1, &relativeOffset, 4);

    DWORD oldProtect;
    LogToFile("Attempting to patch memory...");
    if (VirtualProtect((LPVOID)hookAddress, 5, PAGE_EXECUTE_READWRITE, &oldProtect)) {
        LogToFile("  VirtualProtect success.");
        memcpy((void*)hookAddress, patch, 5);
        LogToFile("  memcpy success (JMP instruction written).");
        VirtualProtect((LPVOID)hookAddress, 5, oldProtect, &oldProtect);
        LogToFile("  Memory protection restored. Hook installed.");
    }
    else {
        LogToFile("  VirtualProtect FAILED!");
    }
    LogToFile("--- InstallHook finished ---");
}


BOOL APIENTRY DllMain(HMODULE hModule, DWORD ul_reason_for_call, LPVOID lpReserved) {
    if (ul_reason_for_call == DLL_PROCESS_ATTACH) {
        std::ofstream("C:/Temp/FableQuestHook.log", std::ofstream::out | std::ofstream::trunc);
        LogToFile("--- DLL Attached ---");
        DisableThreadLibraryCalls(hModule);
        InstallHook();
    }
    return TRUE;
}

