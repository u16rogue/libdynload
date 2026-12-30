const windows = @import("std").os.windows;

pub fn DllMain(_: windows.HINSTANCE, _: windows.DWORD, _: windows.LPVOID) windows.BOOL {
    return .TRUE;
}
