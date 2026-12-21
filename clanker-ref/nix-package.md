# Nix package

`package.nix` builds the dynamic library for the package set's `hostPlatform` by default, with `.static`, `.dynamic` and `.windows` as `passthru` variants. `flake.nix` only exposes `libdynload`, windows is `.#libdynload.windows` (`.#libdynload.windows.dynamic`, `.#libdynload.dynamic.windows` work too).

* `.windows` is `pkgsCross.mingw-ucrt-x86_64.callPackage ./package.nix {}` with `buildAs`/`logTo` copied from `finalAttrs`. It can't be derived from `finalAttrs.finalPackage` like the other variants: the platform is the stdenv's, which `overrideAttrs` can't swap, and `finalPackage` has no `.override` (only the outer `callPackage` result does). So arbitrary `overrideAttrs` on the base don't reach `.windows`, only those two knobs do. `pkgsCross` is the one from the calling package set, so `.windows.windows` is the same windows build.

* `buildAs`, `logTo` and `zigTarget` are derivation attributes, not function arguments. The variants are `finalAttrs.finalPackage.overrideAttrs { buildAs = ...; }`, so `.override` and `.overrideAttrs` on the base carry over to them. A `callPackage ./package.nix { ... }` in `passthru` would lose them.
* An invalid `buildAs` throws inside `buildPhase`, not before `mkDerivation`. That way only instantiating that one derivation fails, not evaluating the attrset.
* `zigTarget` is `${cpu}-${kernel}-${abi}` from `stdenvNoCC.hostPlatform.parsed`. That gives a valid zig triple for native linux, musl, aarch64 and both mingw sets (all are `gnu` abi, msvcrt vs ucrt is only in `libc`). nixpkgs' zig setup hook never passes `-Dtarget`, and neither does `./do`, so without this the output is always for the build machine.
* zig has to be `buildPackages.zig_0_17`. Taking `zig_0_17` as an argument and using `zig.hook` doesn't splice, because `.hook` is an attribute of the host platform's zig. Under pkgsCross that's a zig for windows, and evaluation fails with "zig-0.17.1 is not available on the requested hostPlatform".
* Cross builds use `stdenvNoCC` with zig doing all the compiling, so `pkgsCross` doesn't build a mingw toolchain. It only provides `hostPlatform`. All four outputs have an empty runtime closure.
* `mingwW64`/`ucrt64` are deprecated aliases in the pinned nixpkgs, use `mingw-ucrt-x86_64`/`mingw-msvcrt-x86_64`. ucrt was picked because zig's own mingw links UCRT (`api-ms-win-crt-*` imports).
* The flake's `packages.<system>` key is the build platform. A future native windows nix would be a new `systems` entry, and the same `package.nix` would produce a windows build there with no changes.
* The header is installed by `build.zig` (`installHeadersDirectory` on the library), not by `package.nix`, so `sdk` has to stay in the `src` fileset. zig puts the `.dll` in `bin/` and the `.a`/`.so`/`.lib` in `lib/`.
* Check carry over without building: `nix eval --impure --raw --expr '((builtins.getFlake (toString ./.)).packages.x86_64-linux.libdynload.windows.overrideAttrs { logTo = "provided"; }).dynamic.buildPhase'`.
