#ifndef __INCGUARD_LIBDYNLOAD
#define __INCGUARD_LIBDYNLOAD

#include <stdint.h>
#include "meta.h"

// define LDL_DYNAMIC when linking against the shared library (libdynload.dll), on windows the calls then
// go through the import table directly instead of the import library's thunks
#if defined(_WIN32) && defined(LDL_DYNAMIC)
    #define LDL_API __declspec(dllimport)
#else
    #define LDL_API
#endif

#ifdef __cplusplus
extern "C" {
#endif // #ifdef __cplusplus

typedef enum {
    ldl_Status_ok       = 0,
    ldl_Status_err      = 1,
    ldl_Status_disabled = 2,
    ldl_Status_invalid  = 3,
} ldl_Status_;

typedef uint8_t ldl_Status;

LDL_API ldl_Status ldl_metaInfoVer(
    uint32_t* out_vmajor,
    uint32_t* out_vminor,
    uint32_t* out_vpatch
);

typedef enum {
    ldl_LogLevel_dbg = 0,
    ldl_LogLevel_log = 1,
    ldl_LogLevel_wrn = 2,
    ldl_LogLevel_err = 3,
} ldl_LogLevel_;
typedef uint8_t ldl_LogLevel;
typedef void(*ldl_LoggerFnPtr)(ldl_LogLevel level, const char * messagez, const uint32_t length);

/// Set the logger if ldl was built with `log_to` set to `provided`.
LDL_API ldl_Status ldl_logCallbackSet(
    ldl_LoggerFnPtr pfn_logger
);

/// Alignment in bytes that every instance buffer must have. `malloc` satisfies it, a buffer on the
/// stack needs `_Alignas(LDL_INSTANCE_BUFFER_ALIGN)`. A misaligned buffer is rejected with `invalid`
/// on init, passing one to anything else is undefined.
#define LDL_INSTANCE_BUFFER_ALIGN 8

/// Initialize a loader for PE64 from its raw bytes where the instance is stored on the memory
/// provided by `out_instance_buffer` and should therefore have enough or more space to store said
/// instance and be aligned to `LDL_INSTANCE_BUFFER_ALIGN`, the size of said buffer should be
/// provided via `inout_instance_buffer_size`. To
/// determine the number of bytes necessary, set `out_instance_buffer` to `NULL` and the value will
/// be provided via `inout_instance_buffer_size` in which it will immediately return with `ok` with
/// this use case both the `in_raw_pe64*` args can be set to 0 and `NULL`. `in_raw_pe64` should be
/// the raw bytes of the PE64, its lifetime should outlive `out_instance_buffer`. When initialized
/// the value/pointer provided to `out_instance_buffer` is the instance of the PE64 loader itself
/// and can be treated as the handle.
LDL_API ldl_Status ldl_loaderPe64FromRawInit(
    void*       out_instance_buffer,
    uint32_t*   inout_instance_buffer_size,
    const void* in_raw_pe64,
    uint32_t    in_raw_pe64_size
);

/// Deinitializes a PE64 loader instance.
/// REMARK: currently does nothing significant but will still perform checks (null and signature)
/// it is recommended to deinitializes but at the moment unecessary.
LDL_API ldl_Status ldl_loaderPe64FromRawDeinit(
    void* in_instance_buffer
);

/// Get the image size of the from the initialized raw pe64
LDL_API ldl_Status ldl_loaderPe64FromRawImageSizeGet(
    void* in_instance_buffer,
    uint64_t* out_image_size
);

/// Initialize the loader state machine
LDL_API ldl_Status ldl_loaderPe64FromRawLoaderStart(
    void* in_instance_buffer
);

typedef enum {
    ldl_loaderPe64FromRawLoaderEventKind_none             = 0,
    ldl_loaderPe64FromRawLoaderEventKind_set_base_address = 1,
    ldl_loaderPe64FromRawLoaderEventKind_write_dos_header = 2,
    ldl_loaderPe64FromRawLoaderEventKind_write_nt_headers = 3,
} ldl_loaderPe64FromRawLoaderEventKind_;

typedef uint8_t ldl_loaderPe64FromRawLoaderEventKind;

/// Emit a loader event
LDL_API ldl_Status ldl_loaderPe64FromRawLoaderEmit(
    void* in_instance_buffer,
    ldl_loaderPe64FromRawLoaderEventKind* out_event_kind
);

#ifdef __cplusplus
} // extern "C" {
#endif // #ifdef __cplusplus
#endif // #ifndef __INCGUARD_LIBDYNLOAD
