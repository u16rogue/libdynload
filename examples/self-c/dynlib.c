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

BOOL WINAPI
DllMain(HINSTANCE hinstDLL, DWORD fdwReason, LPVOID lpvReserved) {
    if (fdwReason == DLL_PROCESS_ATTACH) {
        my_handle = hinstDLL;
        my_reserved = lpvReserved;
    }
    return TRUE;
}

