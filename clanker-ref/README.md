# libdynload-windows

Zig library for loading Windows DLLs, optionally exposed as a static lib with a C API (`src/c_api.zig`, header `sdk/include/libdynload/ldl-windows.h`).

## Subtleties
* Zig analyzes lazily. `src/c_api.zig` exports its functions from a `comptime` block, which only runs if the file is referenced. `src/root.zig` has a `comptime { _ = c_api; }` for this. Without it the `.lib` builds fine but contains no `ldlwin_*` symbols, and the problem only shows up when `examples/self-c` fails to link.
* Unused parameter errors are AST-level, so they show up even in code that is never analyzed. A clean build doesn't prove a file was analyzed.
* `root.zig`'s `logFn` must use a plain `switch` on `options.log_to`, not `comptime switch`. The value is comptime-known, so the unused branches are pruned either way, but `comptime switch` forces the runtime log call itself to be comptime and fails.
* To check the exports: `nix shell --inputs-from . nixpkgs#binutils --command nm <prefix>/lib/libdynload-windows.lib | grep ldlwin`.

## File Index
- [nix-package.md](nix-package.md): how the package variants (`.static`) are built and why the default throws
