#ifndef __INCGUARD_LIBDYNLOAD_WIN
#define __INCGUARD_LIBDYNLOAD_WIN

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif // #ifdef __cplusplus

typedef enum {
    ldlwin_Status_ok  = 0,
    ldlwin_Status_err = 1,
} ldlwin_Status_;

typedef uint8_t ldlwin_Status;

ldlwin_Status ldlwin_metaInfoVer(
    uint32_t* out_vmajor,
    uint32_t* out_vminor,
    uint32_t* out_vpatch
);

#ifdef __cplusplus
} // extern "C" {
#endif // #ifdef __cplusplus
#endif // #ifndef __INCGUARD_LIBDYNLOAD_WIN
