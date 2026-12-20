#include <handleapi.h>
#include <processthreadsapi.h>
#include <windows.h>

HINSTANCE my_handle   = NULL;
LPVOID    my_reserved = NULL;

__declspec(dllexport)
DWORD WINAPI
testOf_retrieveEntryValues(DWORD retval, HINSTANCE* out_handle, LPVOID* out_reserved) {
    *out_handle = my_handle; 
    *out_reserved = my_reserved;
    return retval;
}

DWORD WINAPI onInit(LPVOID args) {
    MessageBoxA(NULL, "dynlib", "Hello, World.", MB_OK);
    return 0;
}

BOOL WINAPI
DllMain(HINSTANCE hinstDLL, DWORD fdwReason, LPVOID lpvReserved) {
    if (fdwReason == DLL_PROCESS_ATTACH) {
        my_handle = hinstDLL;
        my_reserved = lpvReserved;
        CloseHandle(CreateThread(NULL, 0, &onInit, NULL, 0, NULL));
    }
    return TRUE;
}

