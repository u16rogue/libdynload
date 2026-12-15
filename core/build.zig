const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const sopts = b.addOptions(); // s(ource) options
    sopts.addOption(
        std.SemanticVersion,
        "package_version",
        std.SemanticVersion.parse(@import("build.zig.zon").version) catch @panic("cant parse build zon version")
    );

    const bopt_build_static = b.option(bool, "build_static", "build a static library. this will also enable the library's extern C api. (default: false)") orelse false;
    sopts.addOption(bool, "build_static", bopt_build_static);

    const module = b.addModule("libdynload-windows", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "options", .module = sopts.createModule(), },
        },
    });

    if (bopt_build_static) {
        const lib_static = b.addLibrary(.{
            .name = "libdynload-windows",
            .root_module = module,
            .linkage = .static,
        });

        b.installArtifact(lib_static);
    }

    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = module })).step);
}
