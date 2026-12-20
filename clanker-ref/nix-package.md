# Nix package

`package.nix` builds the static library by default, with `.static` and `.dynamic` as `passthru` variants. `flake.nix` exposes `libdynload` (built for the build machine) and `libdynload-x86_64-windows` (`pkgsCross.mingw-ucrt-x86_64.callPackage ./package.nix {}`).

* `buildAs`, `logTo` and `zigTarget` are derivation attributes, not function arguments. The variants are `finalAttrs.finalPackage.overrideAttrs { buildAs = ...; }`, so `.override` and `.overrideAttrs` on the base carry over to them. A `callPackage ./package.nix { ... }` in `passthru` would lose them.
* An invalid `buildAs` throws inside `buildPhase`, not before `mkDerivation`. That way only instantiating that one derivation fails, not evaluating the attrset.
* `zigTarget` is `${cpu}-${kernel}-${abi}` from `stdenvNoCC.hostPlatform.parsed`. That gives a valid zig triple for native linux, musl, aarch64 and both mingw sets (all are `gnu` abi, msvcrt vs ucrt is only in `libc`). nixpkgs' zig setup hook never passes `-Dtarget`, and neither does `./do`, so without this the output is always for the build machine.
* zig has to be `buildPackages.zig_0_17`. Taking `zig_0_17` as an argument and using `zig.hook` doesn't splice, because `.hook` is an attribute of the host platform's zig. Under pkgsCross that's a zig for windows, and evaluation fails with "zig-0.17.1 is not available on the requested hostPlatform".
* Cross builds use `stdenvNoCC` with zig doing all the compiling, so `pkgsCross` doesn't build a mingw toolchain. It only provides `hostPlatform`. All four outputs have an empty runtime closure.
* `mingwW64`/`ucrt64` are deprecated aliases in the pinned nixpkgs, use `mingw-ucrt-x86_64`/`mingw-msvcrt-x86_64`. ucrt was picked because zig's own mingw links UCRT (`api-ms-win-crt-*` imports).
* The flake's `packages.<system>` key is the build platform. A future native windows nix would be a new `systems` entry, and the same `package.nix` would produce a windows build there with no changes.
* The header is installed by `build.zig` (`installHeadersDirectory` on the library), not by `package.nix`, so `sdk` has to stay in the `src` fileset. zig puts the `.dll` in `bin/` and the `.a`/`.so`/`.lib` in `lib/`.
* Check carry over without building: `nix eval --impure --raw --expr '((builtins.getFlake (toString ./.)).packages.x86_64-linux.libdynload-x86_64-windows.overrideAttrs { logTo = "provided"; }).dynamic.buildPhase'`.
