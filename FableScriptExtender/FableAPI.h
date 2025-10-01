#pragma once

// Add protection macros to prevent conflicts with the standard library.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX

// Standard library headers first
#include <string>
#include <fstream>
#include <sstream>
#include <ostream>
#include <vector>

// Windows header last
#include <windows.h>


// --- 0. Shared Helper Functions & Globals ---

// The logger is now an inline function in the header, available to all files.
inline void LogToFile(const std::string& message) {
    std::ofstream logfile("C:/Temp/FableQuestHook.log", std::ios_base::app);
    if (logfile.is_open()) {
        logfile << message << std::endl;
    }
}

// Declare g_fableBase as an external variable. It will be defined once in FableAPI.cpp.
extern DWORD g_fableBase;

// The ASLR helper is now an inline template in the header, available to all files.
template<typename T>
inline T ASLR(DWORD absoluteAddress) {
    DWORD defaultFableBase = 0x400000;
    return (T)(g_fableBase + (absoluteAddress - defaultFableBase));
}

// --- 1. Recreated Game Structures ---
class CGameScriptInterfaceBase;
struct MyCustomQuestScript;
struct CScriptBase_Retail;
class CScriptDataBase;
struct CScriptThing;

class CGameScriptInterfaceBase {
public:
    void** pVTable;
};

struct CScriptBase_Retail {
    void** pVTable;
    char unknown_padding[60];
};

// --- MODIFIED: pOwnerScript is now the more generic CScriptBase_Retail* ---
// This allows ANY script class (MyCustomQuestScript, CLuaQuestHost, etc.) to be the owner.
struct CSpawnedFunc {
    void** pVTable;
    char unknown_padding1[48];
    void* pThunkToMain;
    CScriptBase_Retail* pOwnerScript; // Formerly MyCustomQuestScript*
};

struct CCharString {
    void* pStringData;
};

// --- NEW: Typedef for script allocator functions ---
// This defines the standard signature for functions that create script objects.
typedef CScriptBase_Retail* (__fastcall* tScriptAllocFunc)(CScriptDataBase* pData, CGameScriptInterfaceBase* pInterface);

struct CScriptInfo {
    tScriptAllocFunc pAllocFunc;
    tScriptAllocFunc pAllocDataFunc;
    CCharString Name;
    int ID;
    bool MasterScript;
    char padding[3];
};

enum EScriptActiveStatus {
    ESAS_UNSTARTED = 0,
};


// --- 2. Typedefs for Game Functions ---
typedef void* (*t_malloc)(size_t size);
typedef void(__thiscall* tCCharString_Constructor_Literal)(CCharString* This, const char* string, int no_chars);
typedef void(__thiscall* tCCharString_Constructor_Copy)(CCharString* This, const CCharString* other);
typedef void(__thiscall* tCCharString_Destructor)(CCharString* This);
typedef void(__thiscall* tCheckSection)(void* This, CCharString name);
typedef void(__thiscall* tAddScript)(void* This, const CScriptInfo* script_info, CCharString section_name);
typedef void(__fastcall* tSetScriptActiveStatus)(const CCharString* script_name, EScriptActiveStatus new_status);
typedef void(__thiscall* tCScriptBase_Constructor)(CScriptBase_Retail* This);
typedef void(__thiscall* tCSpawnedFunc_Constructor)(CSpawnedFunc* This, const CCharString* name, int unknown_zero);
typedef void(__thiscall* tAddSpawnedFunction)(CScriptBase_Retail* This, CSpawnedFunc* pFunc, const CCharString* sectionName);
typedef void(__thiscall* tShowMessageAndSuspend)(CGameScriptInterfaceBase* This, const CCharString* pMessage, float duration);


// --- 3. Global Function Pointer Declarations (Extern) ---
extern t_malloc                         Game_malloc;
extern tCCharString_Constructor_Literal CCharString_Construct_Literal;
extern tCCharString_Constructor_Copy    CCharString_Construct_Copy;
extern tCCharString_Destructor          CCharString_Destroy;
extern tCheckSection                    CheckSection;
extern tAddScript                       AddScript;
extern tSetScriptActiveStatus           SetScriptActiveStatus_Func;
extern tCScriptBase_Constructor         CScriptBase_Construct;
extern tCSpawnedFunc_Constructor        CSpawnedFunc_Construct;
extern tAddSpawnedFunction              AddSpawnedFunction_func;
extern void* pEmptyDataAlloc;
extern tScriptAllocFunc                 pSunnyvaleDataAlloc_func;
extern CGameScriptInterfaceBase** g_pDSTGame;


// --- NEW: FableString RAII Wrapper ---
// This class automatically manages the lifecycle of a CCharString
// to prevent memory leaks and simplify script registration code.
class FableString {
public:
    CCharString m_charString;

    // Constructor: Creates a CCharString from a C-style string literal.
    FableString(const char* literal) {
        m_charString = { 0 }; // Important to zero-initialize
        if (CCharString_Construct_Literal)
            CCharString_Construct_Literal(&m_charString, literal, -1);
    }

    // Destructor: Automatically destroys the CCharString when the object goes out of scope.
    ~FableString() {
        if (m_charString.pStringData && CCharString_Destroy) {
            CCharString_Destroy(&m_charString);
        }
    }

    // Allow the class to be passed directly to functions expecting a CCharString
    operator CCharString() const {
        return m_charString;
    }

    // Allow the class to be passed where a pointer is needed
    operator const CCharString* () const {
        return &m_charString;
    }

    // For clarity when a non-const pointer is needed
    CCharString* get() {
        return &m_charString;
    }

    // Delete copy and assignment to prevent unintended ownership transfers.
    // If a copy is needed, it should be done explicitly using CCharString_Construct_Copy.
    FableString(const FableString&) = delete;
    FableString& operator=(const FableString&) = delete;
};

// --- 4. API Initialization Function ---
void InitializeFableAPI();

