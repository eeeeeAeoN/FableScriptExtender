#pragma once

// Add protection macros to prevent conflicts with the standard library.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX

// Standard library headers first
#include <string>
#include <fstream>
#include <sstream>
#include <ostream>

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

class CGameScriptInterfaceBase {
public:
    void** pVTable;
};

struct CScriptBase_Retail {
    void** pVTable;
    char unknown_padding[60];
};

struct CSpawnedFunc {
    void** pVTable;
    char unknown_padding1[48];
    void* pThunkToMain;
    MyCustomQuestScript* pOwnerScript;
};

struct CCharString {
    void* pStringData;
};

struct CScriptInfo {
    void* pAllocFunc;
    void* pAllocDataFunc;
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


// --- 4. API Initialization Function ---
void InitializeFableAPI();

