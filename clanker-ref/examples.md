# Examples

`examples/windows-self-c` is a zig package with a `.path = "../.."` dependency on libdynload. `host.c` sets the logger, queries the version and reads its own `dynlib.dll` from disk (`<exe dir>\dynlib.dll`), checking the `MZ` magic.

`examples/windows-self-cpp` does it through `libdynload.hh` and `examples/windows-self-zig` through the zig module (`build_as = .none`, so no `-Dlink`). Both are minimal on purpose and only go as far as the loader does. Their hosts have no windows code, so they run on linux next to a `dynlib.dll` from a windows build. The zig one builds with `-Dtarget=native`. The C++ one doesn't, its `dynlib.cc` needs `windows.h` and the artifact is named `dynload` there, compile `host.cc` with `zig c++` against a linux `libdynload.a` instead.

* Static vs dynamic is chosen by `-Dlink=static|dynamic`, not by separate directories. The host code is the same for both linkages.
* With `-Dlink=dynamic` the host gets `LDL_DYNAMIC` (dllimport), and `b.installArtifact` on the dependency's `libdynload` artifact so `libdynload.dll` lands in `bin/` next to `host.exe`, where the loader looks first.
* To check them without running them (no windows or wine): `objdump -p .build/debug/bin/host.exe | grep "DLL Name"`, the dynamic host lists `libdynload.dll`.
* The `do` of the C and C++ ones has `gen-compile-commands` for clangd. The flags in it are hand-synced with `build.zig`. The C++ one asks zig per file, `zig c++` for `host.cc` and `zig cc` for `dynlib.cc`, since only the host has libc++. Both builds share the `.build/debug` prefix, so a `libdynload.dll` from an earlier dynamic build stays there after switching back to static.
