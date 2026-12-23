#ifndef __EXAMPLE_WIN_SELF_C_INFO
#define __EXAMPLE_WIN_SELF_C_INFO

#include <windows.h>

typedef enum {
    ReturnTags_testOf_writeTo_FailCreateFile  = (1 << 0),
    ReturnTags_testOf_writeTo_FailWriteFile   = (1 << 1),
    ReturnTags_testOf_writeTo_FailCloseHandle = (1 << 2),
} ReturnTags_testOf_writeTo_;

typedef DWORD ReturnTags_testOf_writeTo;

#endif // #ifndef __EXAMPLE_WIN_SELF_C_INFO
