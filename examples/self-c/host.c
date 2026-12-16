#include <stdint.h>
#include <stdio.h>

#include <libdynload/ldl-windows.h>

int main(int argc, const char ** argv) {
    uint32_t major = UINT32_MAX;
    uint32_t minor = UINT32_MAX;
    uint32_t patch = UINT32_MAX;

    if (ldlwin_metaInfoVer(&major, &minor, &patch) != ldlwin_Status_ok) {
        fprintf(stderr, "[err] ldlwin_metaInfoVer: failed\n");
        return 1;
    }

    printf("ldlwin_metaInfoVer: %d.%d.%d\n", major, minor, patch);

    if (major == UINT32_MAX
    ||  minor == UINT32_MAX
    ||  patch == UINT32_MAX
    ){
        fprintf(stderr, "[wrn] ldlwin_metaInfoVer: querying did not fill in the fields properly\n");
        return 2;
    }

    return 0;
}
