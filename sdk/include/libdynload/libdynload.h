#ifndef __INCGUARD_LIBDYNLOAD
#define __INCGUARD_LIBDYNLOAD

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif // #ifdef __cplusplus

typedef enum {
    ldl_Status_ok       = 0,
    ldl_Status_err      = 1,
    ldl_Status_disabled = 2,
} ldl_Status_;

typedef uint8_t ldl_Status;

ldl_Status ldl_metaInfoVer(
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
ldl_Status ldl_logSetFn(
    ldl_LoggerFnPtr pfn_logger
);

#ifdef __cplusplus
} // extern "C" {
#endif // #ifdef __cplusplus
#endif // #ifndef __INCGUARD_LIBDYNLOAD
