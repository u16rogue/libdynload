#include <assert.h>
#include <memoryapi.h>
#include <stdlib.h>
#include <windows.h>
#include <shlwapi.h>

#include <stdint.h>
#include <stdio.h>

#include <libdynload/libdynload.h>
#include <winnt.h>

#define printDbg(fmt, ...) fprintf(stderr, "dbg.hst: "fmt"\n" __VA_OPT__(,) __VA_ARGS__)
#define printLog(fmt, ...) fprintf(stderr, "log.hst: "fmt"\n" __VA_OPT__(,) __VA_ARGS__)
#define printWrn(fmt, ...) fprintf(stderr, "wrn.hst: "fmt"\n" __VA_OPT__(,) __VA_ARGS__)
#define printErr(fmt, ...) fprintf(stderr, "err.hst: "fmt"\n" __VA_OPT__(,) __VA_ARGS__)

void ldlLogCallback(ldl_LogLevel level, const char * messagez, const uint32_t length) {
    const char* pfx = "unk";
    switch (level) {
        case ldl_LogLevel_dbg: pfx = "dbg"; break;
        case ldl_LogLevel_log: pfx = "log"; break;
        case ldl_LogLevel_wrn: pfx = "wrn"; break;
        case ldl_LogLevel_err: pfx = "err"; break;
    }
    fprintf(stderr, "%s.ldl: %s\n", pfx, messagez);
}

int main(void) {
    const char * const dynlib_filename = "\\dynlib.dll";
    const uint32_t dynlib_filename_len = strlen(dynlib_filename);

    if (ldl_logCallbackSet(ldlLogCallback) != ldl_Status_ok) {
        printErr("failed to set ldl-win logger");
        return 1;
    }

    int      ret_code   = 1;
    DWORD    last_error = ERROR_SUCCESS;
    uint32_t major      = UINT32_MAX;
    uint32_t minor      = UINT32_MAX;
    uint32_t patch      = UINT32_MAX;

    if (ldl_metaInfoVer(&major, &minor, &patch) != ldl_Status_ok) {
        printErr("ldl_metaInfoVer: failed");
        return 1;
    }

    printLog("ldl_metaInfoVer: %d.%d.%d", major, minor, patch);

    if (major == UINT32_MAX
    ||  minor == UINT32_MAX
    ||  patch == UINT32_MAX
    ){
        printWrn("ldl_metaInfoVer: querying did not fill in the fields properly");
        return 2;
    }

    char path_buffer[MAX_PATH];
    memset(path_buffer, 0, sizeof(path_buffer));
    DWORD path_len = GetModuleFileNameA(NULL, path_buffer, ARRAYSIZE(path_buffer));
    if ((last_error = GetLastError()) != ERROR_SUCCESS || path_len == 0) {
        printErr("failed to obtain self file. path_len='%lu', last_error='%lu'", path_len, last_error);
        return 1;
    }
    printDbg("path_buffer='%s', path_len='%lu'", path_buffer, path_len);

    if (PathRemoveFileSpecA(path_buffer) != TRUE) {
        printErr("PathRemoveFileSpecA: failed to trim path");
        return 1;
    }

    path_len = strlen(path_buffer);
    printDbg("path_buffer(trimmed)='%s', path_len='%lu'", path_buffer, path_len);

    if (path_len + dynlib_filename_len + 1 >= ARRAYSIZE(path_buffer)) {
        printErr("path_len='%lu' + %d + '\\0' >= %d :: cant append '%s' to target path as buffer is too small", path_len, dynlib_filename_len, ARRAYSIZE(path_buffer), dynlib_filename);
        return 1;
    }

    strcat(path_buffer, dynlib_filename);
    path_len = strlen(path_buffer);
    printDbg("path_buffer(substitute)='%s', path_len='%lu'", path_buffer, path_len);

    HANDLE dynlib_hfile = CreateFileA(path_buffer, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (dynlib_hfile == INVALID_HANDLE_VALUE) {
        printErr("path_buffer='%s', last_error='%lu' :: failed to open file", path_buffer, GetLastError());
        return 1;
    }

    const DWORD dynlib_filesz = GetFileSize(dynlib_hfile, NULL);
    if (dynlib_filesz == 0 || dynlib_filesz == INVALID_FILE_SIZE) {
        printErr("dynlib_filesz='%lu', last_error='%lu' :: failed to read dynlib file", dynlib_filesz, GetLastError());
        goto err_lastdefer_dynlib_hfile;
    }
    printDbg("dynlib_filesz='%lu'", dynlib_filesz);

    void * const dynlib_buffer = malloc(dynlib_filesz);
    if (dynlib_buffer == NULL) {
        printErr("dynlib_filesz='%lu' :: failed to allocate dynlib_buffer", dynlib_filesz);
        goto err_lastdefer_dynlib_hfile;
    }

    DWORD dynlib_nread = 0;
    if (ReadFile(dynlib_hfile, dynlib_buffer, dynlib_filesz, &dynlib_nread, NULL) != TRUE || dynlib_nread != dynlib_filesz) {
        printErr("path_buffer='%s', dynlib_nread='%lu', last_error='%lu' :: failed to read file", path_buffer, dynlib_nread, GetLastError());
        goto err_lastdefer_dynlib_buffer;
    }

    if (*(const uint16_t* const)dynlib_buffer != *(const uint16_t* const)"MZ") {
        printErr("dynlib_buffer[0..1]='%x' :: failed to read file", *(const uint16_t* const)dynlib_buffer);
        goto err_lastdefer_dynlib_buffer;
    }
    printDbg("dynlib_buffer[0..1]='%x'", *(const uint16_t* const)dynlib_buffer);

    _Alignas(LDL_INSTANCE_BUFFER_ALIGN) char instance_buffer[1024];
    uint32_t instance_size = UINT32_MAX;
    if (ldl_loaderPe64FromRawInit(NULL, &instance_size, NULL, 0) != ldl_Status_ok) {
        printErr("ldl_loaderPe64FromRawInit: querying instance size failed");
        goto err_lastdefer_dynlib_buffer;
    }
    printDbg("instance_size='%d'", instance_size);

    if (instance_size == UINT32_MAX) {
        printErr("instance_size was not set by ldl query");
        goto err_lastdefer_dynlib_buffer;
    }

    void * pinstance = NULL;
    if (instance_size <= sizeof(instance_buffer)) {
        pinstance = &instance_buffer;
    } else {
        pinstance = malloc(instance_size);
    }

    if (ldl_loaderPe64FromRawInit(pinstance, &instance_size, dynlib_buffer, dynlib_filesz) != ldl_Status_ok) {
        printErr("ldl_loaderPe64FromRawInit: failed to create instance");
        goto err_lastdefer_pinstance_alloc;
    }

    uint64_t image_size = UINT64_MAX;
    if (ldl_loaderPe64FromRawImageSizeGet(pinstance, &image_size) != ldl_Status_ok) {
        printErr("ldl_loaderPe64FromRawImageSizeGet: failed to query image size");
        goto err_lastdefer_pinstance_alloc;
    }
    printDbg("image_size='%llu'", image_size);

    if (image_size == UINT64_MAX) {
        printErr("image_size was not set by ldl query");
        goto err_lastdefer_pinstance_alloc;
    }

    LPVOID image_map = VirtualAlloc(NULL, image_size, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
    if (image_map == NULL) {
        printErr("failed to allocate RWX buffer to map image.");
        goto err_lastdefer_pinstance_alloc;
    }
    printDbg("image_map='%p'", image_map);

    if (ldl_loaderPe64FromRawLoaderStart(pinstance) != ldl_Status_ok) {
        printErr("ldl_loaderPe64FromRawLoaderStart: failed to initialize loader state machine");
        goto err_lastdefer_mapped_image;
    }

    ldl_loaderPe64FromRawLoaderEventKind ekind = ldl_loaderPe64FromRawLoaderEventKind_none;
    while (ldl_loaderPe64FromRawLoaderEmit(pinstance, &ekind) == ldl_Status_ok) {
        break;
    }

    assert(ret_code == 1); // ret_code must be pre set to an error status before reaching this point for our err_lastdefer labels
    ret_code = 0; // set to success with no error
    err_lastdefer_mapped_image: VirtualFree(image_map, 0, MEM_RELEASE);
    err_lastdefer_pinstance_init: if (ldl_loaderPe64FromRawDeinit(pinstance) != ldl_Status_ok) {
        printErr("ldl_loaderPe64FromRawDeinit: failed to deinit instance");
        ret_code = 2;
    }
    err_lastdefer_pinstance_alloc: if (pinstance && pinstance != &instance_buffer) {
        free(pinstance);
    }
    err_lastdefer_dynlib_buffer: free(dynlib_buffer);
    err_lastdefer_dynlib_hfile: CloseHandle(dynlib_hfile);

    return ret_code;
}
