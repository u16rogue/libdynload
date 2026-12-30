# libdynload
A library dynamic loader

## Loader Platform Targets
* PE32+ (windows)

## Using

### Build Options

* Build As - Determines how the library is utilized and consumed.
    * Values
        * `none` - Build nothing. Only available as a zig module. (default: build.zig)
        * `static` - Build a static library
        * `dynamic` - Build a shared library (default: nix)
    * Zig: `build_as` ex. `-Dbuild_as=static`, `.{ .build_as = .static }`
    * Nix: `buildAs` ex. `(libdynload.overrideAttrs { buildAs = "static"; })`, or the `.static` and `.dynamic` variants
* Log to - Library log message sink
    * Values
        * `nothing` - disables all logging
        * `builtin` - uses the builtin logger (default: nix, build.zig)
        * `provided` - logger sink is provided to the library
    * Zig: `log_to` ex. `-Dlog_to=provided`, `.{ .log_to = .provided }`
    * Nix: `logTo` ex. `(libdynload.overrideAttrs { logTo = "provided"; })`

### Using libdynload as a zig module

<!-- TODO: add update for release -->
1. Fetch the package (`zig fetch --save git+https://<platform>/u16rogue/libdynload`)
    ```sh
    zig fetch --save git+https://github.com/u16rogue/libdynload
    ```

2. Include it to your project's `build.zig`
    ```zig
    b.createModule(.{
        .imports = &.{
            .{
                .name = "libdynload",
                .module = b.dependency("libdynload", .{
                    .target   = target,
                    .optimize = optimize,
                    .build_as = .none,
                    .log_to   = .builtin,
                }).module("libdynload"),
            },
        },
    });
    ```

3. Use it
    ```zig
    const ldl = @import("libdynload");
    ```

### Using libdynload as a static or shared library

1. Prerequisite for dependencies. You can manually source these yourself or just [use nix to enter a development shell](#developing-libdynload-with-nix).
    * Zig - see [build.zig.zon](./build.zig.zon)'s `minimum_zig_version` field for the version. Assume `0.17.x`
    * Git

2. Build the library, `-Dtarget` picks the platform (ex. `x86_64-windows-gnu`, `x86_64-linux-gnu`), the host's by default
    ```sh
    zig build --prefix .build/release -Doptimize=ReleaseSafe -Dbuild_as=static -Dlog_to=builtin
    ```

3. Use it with the provided [C headers](./sdk/include/) (as is or as a reference). Define `LDL_DYNAMIC` when linking against the shared library
    ```c
    // -Isdk/include
    #include <libdynload/libdynload.h>
    ```

    For C++20 there's a header only wrapper on top of it, shaped after the zig api. It doesn't need a C++ standard library, build with `-fno-exceptions` if there's no C++ runtime to link either
    ```cpp
    #include <libdynload/libdynload.hh>

    ldl::Pe64::InstanceBuffer instance;
    auto loader = ldl::Pe64::LoaderFromBuffer::initFromRaw(instance, raw);
    ```

### Using libdynload with nix

1. Add the flake to your inputs
    ```nix
    inputs.libdynload.url = "git+https://github.com/u16rogue/libdynload";
    ```

2. Add it to your package. It's the dynamic library by default, `.static` and `.dynamic` pick one explicitly
    ```nix
    buildInputs = [ inputs.libdynload.packages.${system}.libdynload ];
    ```
    * The package builds for its package set's `hostPlatform`, so `pkgsCross.<platform>.callPackage` on the flake's `package.nix` cross compiles it
    * `.windows` is the windows build (`pkgsCross.mingw-ucrt-x86_64`) and combines with the others ex. `inputs.libdynload.packages.${system}.libdynload.windows.dynamic`
        ```nix
        let ldlDll = "${inputs.libdynload.packages.${system}.libdynload.windows.dynamic}/bin/libdynload.dll"; in {}
        ```

## Developing libdynload with nix
Use [nix](https://nixos.org/download/) to setup the environment and enter it via the development shell.
```sh
nix --extra-experimental-features 'nix-command flakes' develop
```

## [Examples](./examples/)
* [windows-self-c](./examples/windows-self-c/) - C host that links libdynload and reads its own dll. `./do build -Dlink=<static|dynamic>`
* [windows-self-cpp](./examples/windows-self-cpp/) - The same with the C++ wrapper. `./do build -Dlink=<static|dynamic>`
* [windows-self-zig](./examples/windows-self-zig/) - The same in zig, using libdynload as a zig module. `./do build`

## AI Disclosure and Usage
* For disclosure and AI usage it is part of the workflow detailed with [AGENTS.md](./AGENTS.md). Any commits with a `[clanker]` prefix is 100% written by AI and it is enforced to stay that way therefore a human should not directly interact with that commit, only an AI (including revisions).
* Utilities are included with the repo's [Jujutsu VCS config](./.jj.toml) for both AI and humans.
    * `jj clank-*` - For your AI agents
    * `jj who <file>` - Show AI usage for a file
    * `jj spot` - Find all AI usage in the codebase
    * `jj lgtm <commit>` - Mark an AI change as "passing review"
* For usage itself please follow the detailed [AGENTS.md](./AGENTS.md) as it already tells your AI how to interact with the repo.

## License
[LGPL v2.1](./LICENSE)
