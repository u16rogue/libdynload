# libdynload (windows)
A library dynamic loader for windows

## Using

### Build Options

* Build As - Determines how the library is utilized and consumed.
    * Values
        * `none` - Build nothing. Only available as a zig module.
        * `static` - Build a static library.
    * Zig: `build_as` ex. `-Dbuild_as=static`, `.{ .build_as = .static }`
    * Nix: `buildAs` ex. `(libdynload-windows.overrideAttrs { buildAs = "static"; })`
* Log to - Library log message sink
    * Values
        * `nothing` - disables all logging
        * `builtin` - uses the builtin logger
        * `provided` - logger sink is provided to the library
    * Zig: `log_to` ex. `-Dlog_to=provided`, `.{ .log_to = .provided }`
    * Nix: `logTo` ex. `(libdynload-windows.overrideAttrs { logTo = "provided"; })`

### Using ldl-windows as a zig module

<!-- TODO: add update for release -->
1. Fetch the package (`zig fetch --save git+https://<platform>/u16rogue/libdynload-windows`)
    ```sh
    zig fetch --save git+https://github.com/u16rogue/libdynload-windows
    ```

2. Include it to your project's `build.zig`
    ```zig
    b.createModule(.{
        .imports = &.{
            .{
                .name = "libdynload-windows",
                .module = b.dependency("libdynload_windows", .{
                    .target   = target,
                    .optimize = optimize,
                    .build_as = .none,
                    .log_to   = .builtin,
                }).module("libdynload-windows"),
            },
        },
    });
    ```

3. Use it
    ```zig
    const ldl_win = @import("libdynload-windows");
    ```

### Using ldl-windows as a static library

1. Prerequisite for dependencies. You can manually source these yourself or just [use nix to enter a development shell](#developing-ldl-windows-with-nix).
    * Zig - see [build.zig.zon](./build.zig.zon)'s `minimum_zig_version` field for the version. Assume `0.17.x`
    * Git

2. Build the library
    ```sh
    zig build --prefix .build/release -Doptimize=ReleaseSafe -Dbuild_as=static -Dlog_to=builtin "$@" ;;
    ```

3. Use it with the provided [C headers](./sdk/include/) (as is or as a reference)
    ```c
    // -Isdk/include
    #include <libdynload/ldl-windows.h>
    ```

### Using ldl-windows with nix

1. Add the flake to your inputs
    ```nix
    inputs.libdynload-windows.url = "git+https://github.com/u16rogue/libdynload-windows";
    ```

2. Add it to your package. Only the static library is available for now and has to be explicitly picked with `.static`
    ```nix
    buildInputs = [ inputs.libdynload-windows.packages.${system}.libdynload-windows.static ];
    ```

## Developing ldl-windows with nix
Use [nix](https://nixos.org/download/) to setup the environment and enter it via the development shell.
    ```sh
    nix --extra-experimental-features 'nix-command flakes' develop
    ```

## [Examples](./examples/)

## License
[LGPL v2.1](./LICENSE)
