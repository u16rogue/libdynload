const std = @import("std");

const BuildAs = enum {
    none,
    static,
    dynamic,
};

const LogTo = enum {
    /// Disable all logging
    nothing,
    /// Enable builtin logger
    builtin,
    /// Enabled but the logger is provided
    provided,
};

pub fn build(b: *std.Build) void {
    const target     = b.standardTargetOptions(.{});
    const optimize   = b.standardOptimizeOption(.{});
    const check_step = b.step("check", "Compile without installing");
    const test_step  = b.step("test", "Run tests");

    const bopts = .{ // b(uild) options
        .build_as = b.option(
            BuildAs,
            "build_as",
            "library built as. anything but none also enables the library's extern C api. [none (zig module only), static, dynamic]"
        ) orelse std.debug.panic("the build option 'build_as' was not set", .{}),

        .log_to = b.option(
            LogTo,
            "log_to",
            "Library log sink"
        ) orelse std.debug.panic("the build option 'log_to' was not set", .{}),
    };

    if (bopts.log_to == .provided and bopts.build_as == .none) {
        std.debug.panic("the build option 'log_to=provided' requires 'build_as' to be 'static' or 'dynamic', the logger is provided through the C api", .{});
        unreachable;
    }

    const sopts = sopts: { // s(ource) options
        const sopts = b.addOptions();
        sopts.addOption(std.SemanticVersion, "package_version", std.SemanticVersion.parse(@import("build.zig.zon").version) catch std.debug.panic("cant parse build zon version", .{}));
        sopts.addOption(BuildAs, "build_as", bopts.build_as);
        sopts.addOption(LogTo, "log_to", bopts.log_to);
        break :sopts sopts;
    };

    const module = b.addModule("libdynload", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "options", .module = sopts.createModule(), },
        },
    });

    const lib = lib: {
        const linkage: std.builtin.LinkMode = switch (bopts.build_as) {
            .none    => break :lib null,
            .static  => .static,
            .dynamic => .dynamic,
        };
        const lib = b.addLibrary(.{
            .name = "dynload",
            .root_module = module,
            .linkage = linkage,
        });
        lib.installHeadersDirectory(b.path("sdk/include"), "", .{});
        b.installArtifact(lib);
        check_step.dependOn(&lib.step);
        break :lib lib;
    };

    const tests = b.addTest(.{ .root_module = module });
    check_step.dependOn(&tests.step);
    test_step.dependOn(&b.addRunArtifact(tests).step);
    _ = .{ lib };
}
