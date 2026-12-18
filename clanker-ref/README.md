# libdynload

Zig library for loading Windows DLLs, optionally exposed as a static lib with a C API (`src/c_api.zig`, header `sdk/include/libdynload/ldl-windows.h`).

## Subtleties
* Zig analyzes lazily. `src/c_api.zig` exports its functions from a `comptime` block, which only runs if the file is referenced. `src/root.zig` has a `comptime { _ = c_api; }` for this. Without it the `.lib` builds fine but contains no `ldlwin_*` symbols, and the problem only shows up when `examples/self-c` fails to link.
* Unused parameter errors are AST-level, so they show up even in code that is never analyzed. A clean build doesn't prove a file was analyzed.
* `root.zig`'s `logFn` must use a plain `switch` on `options.log_to`, not `comptime switch`. The value is comptime-known, so the unused branches are pruned either way, but `comptime switch` forces the runtime log call itself to be comptime and fails.
* To check the exports: `nix shell --inputs-from . nixpkgs#binutils --command nm <prefix>/lib/libdynload.lib | grep ldlwin`.
* `build.zig.zon`'s `.fingerprint` is `(crc32(name) << 32) | id`. Renaming the package means recomputing the high half with `std.hash.Crc32.hash("<name>")` and keeping the low half, the value zig suggests in its error has a new random id instead.
* The project was `libdynload-windows` until 2026-12. Only the project, package, module and artifact names lost the suffix. The windows specific parts kept theirs on purpose: `ldl-windows.h`, the `ldlwin_` prefix, `examples/windows-self-c`.
* `origin` is a forgejo on the local network that the sandbox can't resolve, github (`u16rogue/libdynload`) is reachable. Anything that talks to forgejo has to be a host script.
* The sandbox is `sbx-shell`, its script is readable in the nix store (`/etc/profiles/per-user/user/bin/sbx-shell`). A context keys its refs, covers and mounts by `md5(path + "\n")`, so moving the project directory needs them re-keyed. `.nyx-sbx/share/migrate-sbx.sh` (untracked) did that for the rename.

## File Index
- [nix-package.md](nix-package.md): how the package variants (`.static`) are built and why the default throws
