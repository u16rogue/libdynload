# Nix package variants

`package.nix` serves the dynamic build as the default and `.static` as a `passthru` variant. Dynamic doesn't exist yet in `build.zig`, so the default throws on purpose.

* `buildAs` and `logTo` are derivation attributes, not function arguments. `passthru.static` is `finalAttrs.finalPackage.overrideAttrs { buildAs = "static"; }`, so both `.override` and `.overrideAttrs` on the base carry over to the variant. A `callPackage ./package.nix { ... }` in `passthru` would lose them.
* The throw lives inside `buildPhase`. An `assert` or throw before `mkDerivation` would also fire when reaching for `.static`, since that evaluates the base attrset.
* Anything that instantiates the base fails by design: `nix build .#default`, `nix flake check`, and `inputsFrom` in a shell. `shell.nix` uses `.static` for that reason. There is no top level alias for the static variant, the user did not want one.
* The build passes no `-Dtarget`, so the output is a host (linux ELF) archive `lib/liblibdynload-windows.a`, not a windows `.lib`. The header is installed by `build.zig` (`installHeadersDirectory` on the static library), not by `package.nix`, so `sdk` has to stay in the `src` fileset.
* Check carry over without building: `nix eval --impure --raw --expr '((builtins.getFlake (toString ./.)).packages.x86_64-linux.libdynload-windows.overrideAttrs { logTo = "provided"; }).static.buildPhase'`.
