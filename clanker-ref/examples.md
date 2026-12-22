# Examples

`examples/windows-self-c` is a zig package with a `.path = "../.."` dependency on libdynload. `host.c` sets the logger, queries the version and reads its own `dynlib.dll` from disk (`<exe dir>\dynlib.dll`), checking the `MZ` magic. Nothing calls the loader yet, this is the baseline until it exists.

* Static vs dynamic is chosen by `-Dlink=static|dynamic`, not by separate directories. The host code is the same for both linkages.
* With `-Dlink=dynamic` the host gets `LDL_DYNAMIC` (dllimport), and `b.installArtifact` on the dependency's `libdynload` artifact so `libdynload.dll` lands in `bin/` next to `host.exe`, where the loader looks first.
* It can't run in the sandbox (no wine). Check it with `objdump -p .build/debug/bin/host.exe | grep "DLL Name"`, the dynamic host lists `libdynload.dll`.
* Its `do` has `gen-compile-commands` (the user's) for clangd. The flags in it are hand-synced with `build.zig`. Both builds share the `.build/debug` prefix, so a `libdynload.dll` from an earlier dynamic build stays there after switching back to static.
