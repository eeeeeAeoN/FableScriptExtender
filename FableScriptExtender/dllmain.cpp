#include <windows.h>
#include <fstream>
#include <string>
#include <sstream>

// --- 0. Debugging Logger ---
// We're switching to OutputDebugStringA for a more lightweight and stable logger.
// You will need to use a tool like DebugView to see these log messages.
void Log(const std::string& message) {
    OutputDebugStringA((message + "\n").c_str());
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

// --- Inferred RETAIL CScriptBase Structure ---
struct CScriptBase_Retail {
    void** vftable;
    char unknown_data[0x3C];
}; // Total size = 0x40 bytes

// --- 2. Typedefs for Function Pointers ---
typedef void(__thiscall* tCScriptBase_Constructor)(CScriptBase_Retail* This);
typedef void(__thiscall* tCCharString_Constructor_Literal)(CCharString* This, const char* string, int no_chars);
typedef void(__thiscall* tCCharString_Constructor_Copy)(CCharString* This, const CCharString* other);
typedef void(__thiscall* tCCharString_Destructor)(CCharString* This);
typedef void(__thiscall* tCheckSection)(void* This, CCharString name);
typedef void(__thiscall* tAddScript)(void* This, const CScriptInfo* script_info, CCharString section_name);
typedef void(__fastcall* tSetScriptActiveStatus)(const CCharString* script_name, EScriptActiveStatus new_status);

// --- 3. Global Function Pointers (Uninitialized) ---
bool g_bInitialized = false;
DWORD g_fableBase = 0;

tCScriptBase_Constructor CScriptBase_Construct = nullptr;
tCCharString_Constructor_Literal CCharString_Construct_Literal = nullptr;
tCCharString_Constructor_Copy    CCharString_Construct_Copy = nullptr;
tCCharString_Destructor          CCharString_Destroy = nullptr;
tCheckSection CheckSection = nullptr;
tAddScript    AddScript = nullptr;
tSetScriptActiveStatus SetScriptActiveStatus_Func = nullptr;
void* pSunnyvaleMasterDataAlloc = nullptr;
DWORD jumpBackAddress = 0;

// --- 4. Our New Custom Quest Script Class ---
class CMyNewQuestScript : public CScriptBase_Retail {
public:
    void* pGameInterface;       // at offset +40h
    void* pMasterScriptData;    // at offset +44h

    virtual void RegisterMain() {
        Log("SUCCESS: CMyNewQuestScript::RegisterMain() CALLED!");
    }

    virtual void Main() {
        Log("SUCCESS: CMyNewQuestScript::Main() CALLED!");
    }

    virtual void Init() {
        Log("SUCCESS: CMyNewQuestScript::Init() CALLED!");
    }
};

// Our custom factory function for our new script.
CScriptBase_Retail* __fastcall MyNewQuestScript_Alloc(void* master_script_data, void* game) {
    Log("--- MyNewQuestScript_Alloc called ---");

    // Step 1: Allocate raw memory, just like the original function.
    CMyNewQuestScript* pScript = (CMyNewQuestScript*)::operator new(sizeof(CMyNewQuestScript));
    if (!pScript) {
        Log("  ERROR: operator new failed!");
        return nullptr;
    }
    Log("  1. Raw memory allocated.");

    // Step 2: Call the original game's CScriptBase constructor.
    CScriptBase_Construct(pScript);
    Log("  2. Original CScriptBase constructor called.");

    // Step 3: Overwrite the vftable with our custom one.
    {
        CMyNewQuestScript temp_obj_for_vftable;
        pScript->vftable = temp_obj_for_vftable.vftable;
    }
    Log("  3. Vftable pointer overwritten with CMyNewQuestScript's vftable.");

    // Step 4: Set the member variables for our derived class.
    pScript->pGameInterface = game;
    pScript->pMasterScriptData = master_script_data;
    Log("  4. Member variables (GameInterface, MasterScriptData) set.");

    Log("  New script object created successfully.");
    return pScript;
}

// This function will be called once to safely initialize all our pointers.
void InitializePointers() {
    Log("--- Initializing Pointers ---");
    g_fableBase = (DWORD)GetModuleHandleA(NULL);

    std::stringstream ss;
    ss << "Module Base Address (g_fableBase): 0x" << std::hex << g_fableBase;
    Log(ss.str());

    // Address of the retail CScriptBase constructor you found!
    CScriptBase_Construct = (tCScriptBase_Constructor)(g_fableBase + 0x8B8110); // 0xCB8110

    CCharString_Construct_Literal = (tCCharString_Constructor_Literal)(g_fableBase + 0x59EBF0);
    CCharString_Construct_Copy = (tCCharString_Constructor_Copy)(g_fableBase + 0x59EC30);
    CCharString_Destroy = (tCCharString_Destructor)(g_fableBase + 0x59EAE0);
    CheckSection = (tCheckSection)(g_fableBase + 0x8B5AC0);
    AddScript = (tAddScript)(g_fableBase + 0x8B5C90);
    SetScriptActiveStatus_Func = (tSetScriptActiveStatus)(g_fableBase + 0x8BFAB8);
    pSunnyvaleMasterDataAlloc = (void*)(g_fableBase + 0x8DD550);
    jumpBackAddress = g_fableBase + 0x8DB359;

    Log("--- Pointers Initialized ---");
    g_bInitialized = true;
}


// --- 5. C++ Logic for Registering Our New Script ---
void __stdcall RegisterMyNewScript(void* pScriptInfoManager) {
    if (!g_bInitialized) {
        InitializePointers();
    }

    Log("--- RegisterMyNewScript started ---");
    try {
        std::stringstream ss;
        ss << "CScriptInfoManager 'this' pointer (esi): 0x" << std::hex << pScriptInfoManager;
        Log(ss.str());

        // --- Block 1: Register the Script Blueprint ---
        Log("Block 1: Registering Script Blueprint...");
        const char* newSectionName = "S_MyQuest";
        const char* newScriptName = "MyNewQuest";
        Log(std::string("  newSectionName: ") + newSectionName);
        Log(std::string("  newScriptName: ") + newScriptName);

        CCharString sectionStr = { 0 }, scriptNameStr = { 0 };
        CScriptInfo newScriptInfo = { 0 };

        CCharString_Construct_Literal(&sectionStr, newSectionName, -1);
        CheckSection(pScriptInfoManager, sectionStr);

        CCharString_Construct_Literal(&scriptNameStr, newScriptName, -1);
        CCharString_Construct_Copy(&newScriptInfo.Name, &scriptNameStr);

        newScriptInfo.ID = 1;
        newScriptInfo.MasterScript = false;
        newScriptInfo.pAllocFunc = (void*)&MyNewQuestScript_Alloc;
        newScriptInfo.pMasterScriptDataAlloc = pSunnyvaleMasterDataAlloc;

        AddScript(pScriptInfoManager, &newScriptInfo, sectionStr);

        CCharString_Destroy(&newScriptInfo.Name);
        CCharString_Destroy(&scriptNameStr);
        CCharString_Destroy(&sectionStr);

        // --- Block 2: Set the Script's Initial Status ---
        Log("Block 2: Setting Initial Status...");
        CCharString scriptNameToSet = { 0 };
        CCharString_Construct_Literal(&scriptNameToSet, newScriptName, -1);
        SetScriptActiveStatus_Func(&scriptNameToSet, ESAS_UNSTARTED);
        CCharString_Destroy(&scriptNameToSet);
        Log("  Block 2 OK.");

    }
    catch (...) {
        Log("!!!!!!!!!! C++ EXCEPTION CAUGHT IN RegisterMyNewScript !!!!!!!!!!");
    }
    Log("--- RegisterMyNewScript finished ---");
}


// --- 6. The Naked Hook Function ---
void __declspec(naked) MyHook() {
    __asm {
        pushad
        sub esp, 28
        fstenv[esp]

        push esi
        call RegisterMyNewScript

        fldenv[esp]
        add esp, 28
        popad

        pop edi
        pop esi
        pop ebp
        pop ebx

        add esp, 18h
        retn
    }
}


// --- 7. DLL Entry Point ---
void InstallHook() {
    Log("--- InstallHook started ---");
    DWORD fableBase = (DWORD)GetModuleHandleA(NULL);

    DWORD hookAddress = fableBase + 0x8DB355;
    DWORD hookFunctionAddress = (DWORD)&MyHook;

    DWORD relativeOffset = hookFunctionAddress - hookAddress - 5;

    BYTE patch[5];
    patch[0] = 0xE9;
    memcpy(patch + 1, &relativeOffset, 4);

    DWORD oldProtect;
    if (VirtualProtect((LPVOID)hookAddress, 5, PAGE_EXECUTE_READWRITE, &oldProtect)) {
        memcpy((void*)hookAddress, patch, 5);
        VirtualProtect((LPVOID)hookAddress, 5, oldProtect, &oldProtect);
        Log("  Hook installed successfully.");
    }
    else {
        Log("  VirtualProtect FAILED!");
    }
    Log("--- InstallHook finished ---");
}


BOOL APIENTRY DllMain(HMODULE hModule, DWORD ul_reason_for_call, LPVOID lpReserved) {
    if (ul_reason_for_call == DLL_PROCESS_ATTACH) {
        // We no longer need to clear a file
        Log("--- DLL Attached ---");
        DisableThreadLibraryCalls(hModule);
        InstallHook();
    }
    return TRUE;
}

