const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{
        .default_target = .{ .cpu_arch = .x86_64, .os_tag = .windows, .abi = .gnu },
    });
    const optimize = b.standardOptimizeOption(.{});

    const libdynload = b.dependency("libdynload_windows", .{
        .target = target,
        .optimize = optimize,
        .build_static = true,
    }).artifact("libdynload-windows");

    const dynlib = b.addLibrary(.{
        .name = "dynlib",
        .linkage = .dynamic,
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    dynlib.root_module.addCSourceFile(.{ .file = b.path("dynlib.c") });
    b.installArtifact(dynlib);

    const host = b.addExecutable(.{
        .name = "host",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    host.root_module.addCSourceFile(.{ .file = b.path("host.c") });
    host.root_module.addIncludePath(b.path("../../sdk/include"));
    host.root_module.linkLibrary(libdynload);
    b.installArtifact(host);
}
