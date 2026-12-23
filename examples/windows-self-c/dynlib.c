#include <errhandlingapi.h>
#include <fileapi.h>
#include <handleapi.h>
#include <processthreadsapi.h>
#include <windows.h>
#include <winerror.h>
#include <winnt.h>

#include "info.h"

HINSTANCE my_handle   = NULL;
LPVOID    my_reserved = NULL;

__declspec(dllexport)
DWORD WINAPI
testOf_retrieveEntryValues(DWORD retval, HINSTANCE* out_handle, LPVOID* out_reserved) {
    *out_handle = my_handle; 
    *out_reserved = my_reserved;
    return retval;
}

__declspec(dllexport)
ReturnTags_testOf_writeTo WINAPI
testOf_writeTo(LPCSTR file_path, LPCVOID contents, DWORD size) {
    ReturnTags_testOf_writeTo ret_bits = 0;
    HANDLE houtfile = CreateFileA(file_path, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, NULL);
    if (houtfile == INVALID_HANDLE_VALUE || GetLastError() != ERROR_SUCCESS) {
        ret_bits |= ReturnTags_testOf_writeTo_FailCreateFile;
    }

    DWORD nwritten = 0;
    if (ret_bits == 0 && (WriteFile(houtfile, contents, size, &nwritten, NULL) != TRUE || nwritten != size)) {
        ret_bits |= ReturnTags_testOf_writeTo_FailWriteFile;
    }

    if (!(ret_bits & ReturnTags_testOf_writeTo_FailCreateFile) && CloseHandle(houtfile) != TRUE) {
        ret_bits |= ReturnTags_testOf_writeTo_FailCloseHandle;
    }

    return ret_bits;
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

