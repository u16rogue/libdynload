# libdynload

Zig library for loading Windows DLLs (PE32+). It can also be built as a static or shared library with a C API (`src/c_api.zig`, header `sdk/include/libdynload/libdynload.h`). The library itself builds for linux and windows. "Platform Targets" in the user README means the format it loads, not where it runs.

## Subtleties
* Zig analyzes lazily. `src/c_api.zig` exports its functions from a `comptime` block, which only runs if the file is referenced. `src/root.zig` has a `comptime { _ = c_api; }` for this. Without it the library builds fine but has no `ldl_*` symbols, and the problem only shows up when an example fails to link.
* Export visibility depends on `build_as` (`src/c_api.zig`). `dynamic` needs `.default` or the `.so`/`.dll` exports nothing. `static` uses `.hidden`, but `readelf -s` on the `.a` still shows `ldl_*` as `GLOBAL DEFAULT`, so it doesn't actually hide anything there.
* The file names are `libdynload.*` on every platform, like libcurl and libpng do it. Zig only adds the `lib` prefix on non-windows targets, so the artifact (`build.zig`) is named `dynload` there and `libdynload` on windows, and `.artifact(...)` lookups differ the same way. Naming it `libdynload` everywhere gave `liblibdynload.a`. On windows the static `.lib` and the dll's import `.lib` have the same name, which is only a problem if both get installed to one prefix. Windows C consumers link `libdynload.lib` / `-llibdynload`.
* The windows dll also exports mingw CRT symbols (`DllMainCRTStartup`, `_tls_*`) next to `ldl_*`. That's zig's doing, not ours.
* Unused parameter errors are AST-level, so they show up even in code that is never analyzed. A clean build doesn't prove a file was analyzed.
* `root.zig`'s `logFn` must use a plain `switch` on `options.log_to`, not `comptime switch`. The value is comptime-known, so the unused branches are pruned either way, but `comptime switch` forces the runtime log call itself to be comptime and fails.
* To check the exports: `nix shell --inputs-from . nixpkgs#binutils --command nm -D --defined-only <prefix>/lib/libdynload.so` for linux, `objdump -p <prefix>/bin/libdynload.dll` (export table) for windows.
* The user formats by hand on purpose (aligned `=`, multi-line calls, their own naming like `SDK_META_HEADER`). `zig fmt` is not run anywhere, `./do check` dropped it. Never reformat their code or run `zig fmt` on it, and match their layout in what you write.
* The user doesn't want explanatory comments in code they didn't ask for (2026-12-22, said bluntly). Don't add comments that narrate what the code does or why a change was made.
* `build.zig.zon`'s `.paths` has to include `sdk`. The header is installed from it, and a `zig fetch`ed copy only contains `.paths`. The examples use a `.path` dependency and don't notice when it's missing.
* `build.zig.zon`'s `.fingerprint` is `(crc32(name) << 32) | id`. Renaming the package means recomputing the high half with `std.hash.Crc32.hash("<name>")` and keeping the low half, the value zig suggests in its error has a new random id instead. A new zon gets its value by leaving the field out and building once.
* The project was `libdynload-windows` until 2026-12. Only the project, package, module and artifact names lost the suffix. `examples/windows-self-c` kept its prefix on purpose.
* `origin` is a forgejo on the local network that the sandbox can't resolve, github (`u16rogue/libdynload`) is reachable. Anything that talks to forgejo has to be a host script.
* The sandbox is `sbx-shell`, its script is readable in the nix store (`/etc/profiles/per-user/user/bin/sbx-shell`). A context keys its refs, covers and mounts by `md5(path + "\n")`, so moving the project directory needs them re-keyed. `.nyx-sbx/share/migrate-sbx.sh` (untracked) did that for the rename.
* There's no python in the sandbox.
* The version lives in `build.zig.zon`. `package.nix` regex-matches it out of the file and `build.zig` imports it. `sdk/include/libdynload/meta.h` repeats it by hand (`LDL_META_LIB_VERSION_*`) so the headers work straight from source. `build.zig` holds the expected head of the header as a format string and, if the file doesn't start with it, prints a diff with `std.testing.expectEqualStrings` (works outside tests, prints at configure time) and fails the options step (`b.addFail`), so the layout of that head is fixed and a comment change there has to be made in both. Parsing the defines at comptime was dropped, it needed `@setEvalBranchQuota`. `LDL_META_SDK_VERSION_*` is the headers' own version and isn't checked.
* A new file is only in the flake source once jj has added it to the git index, which happens on any `jj` command (`jj status` is enough). If you `nix build` right after creating a file, the source is missing it, and zig fails with e.g. `adding build_root <file> to cache failed: FileSystemFailure`.

## File Index
- [nix-package.md](nix-package.md): package variants (`.static`, `.dynamic`), how the zig target follows `hostPlatform`, cross compiling to windows
- [examples.md](examples.md): how the windows-self-c example is laid out, linked and run
