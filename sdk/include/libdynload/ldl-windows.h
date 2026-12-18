#ifndef __INCGUARD_LIBDYNLOAD_WIN
#define __INCGUARD_LIBDYNLOAD_WIN

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif // #ifdef __cplusplus

typedef enum {
    ldlwin_Status_ok       = 0,
    ldlwin_Status_err      = 1,
    ldlwin_Status_disabled = 2,
} ldlwin_Status_;

typedef uint8_t ldlwin_Status;

ldlwin_Status ldlwin_metaInfoVer(
    uint32_t* out_vmajor,
    uint32_t* out_vminor,
    uint32_t* out_vpatch
);

typedef enum {
    ldlwin_LogLevel_dbg = 0,
    ldlwin_LogLevel_log = 1,
    ldlwin_LogLevel_wrn = 2,
    ldlwin_LogLevel_err = 3,
} ldlwin_LogLevel_;
typedef uint8_t ldlwin_LogLevel;
typedef void(*ldlwin_LoggerFnPtr)(ldlwin_LogLevel level, const char * messagez, const uint32_t length);

/// Set the logger if ldl was built with `log_to` set to `provided`.
ldlwin_Status ldlwin_logSetFn(
    ldlwin_LoggerFnPtr pfn_logger
);

#ifdef __cplusplus
} // extern "C" {
#endif // #ifdef __cplusplus
#endif // #ifndef __INCGUARD_LIBDYNLOAD_WIN
