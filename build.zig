const std = @import("std");

const BuildAs = enum { none, static };
const LogTo = enum {
    /// Disable all logging
    nothing,
    /// Enable builtin logger
    builtin,
    /// Enabled but the logger is provided
    provided,
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const bopts = .{ // b(uild) options
        .build_as = b.option(
            BuildAs,
            "build_as",
            "library built as. this will also enable the library's extern C api. default: none [none (zig module only), static]"
        ) orelse std.debug.panic("the build option 'build_as' was not set", .{}),

        .log_to = b.option(
            LogTo,
            "log_to",
            "Library logging method"
        ) orelse std.debug.panic("the build option 'log_to' was not set", .{}),
    };

    if (bopts.log_to == .provided and bopts.build_as != .static) {
        std.debug.panic("the build option 'log_to=provided' requires 'build_as=static', the logger is provided through the C api", .{});
    }

    const sopts = sopts: { // s(ource) options
        const sopts = b.addOptions();
        sopts.addOption(std.SemanticVersion, "package_version", std.SemanticVersion.parse(@import("build.zig.zon").version) catch std.debug.panic("cant parse build zon version", .{}));
        sopts.addOption(BuildAs, "build_as", bopts.build_as);
        sopts.addOption(LogTo, "log_to", bopts.log_to);
        break :sopts sopts;
    };

    const module = b.addModule("libdynload-windows", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "options", .module = sopts.createModule(), },
        },
    });

    switch (bopts.build_as) {
        .static => {
            const lib = b.addLibrary(.{
                .name = "libdynload-windows",
                .root_module = module,
                .linkage = .static,
            });
            lib.installHeadersDirectory(b.path("sdk/include"), "", .{});
            b.installArtifact(lib);
        },
        .none => {},
    }

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = module })).step);
}
