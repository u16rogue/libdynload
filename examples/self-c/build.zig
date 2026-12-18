const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{ .default_target = .{ .cpu_arch = .x86_64, .os_tag = .windows, .abi = .gnu } });
    const optimize = b.standardOptimizeOption(.{});

    const dynlib = b.addLibrary(.{
        .name = "dynlib",
        .linkage = .dynamic,
        .root_module = root_module: {
            const m = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libc = true,
            });
            m.addCSourceFile(.{ .file = b.path("dynlib.c") });
            break :root_module m;
        },
    });
    b.installArtifact(dynlib);

    const host = b.addExecutable(.{
        .name = "host",
        .root_module = root_module: {
            const m = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libc = true,
            });
            m.addCSourceFile(.{ .file = b.path("host.c") });
            m.addIncludePath(b.path("../../sdk/include"));
            m.linkLibrary(
                b.dependency("libdynload_windows", .{
                    .target   = target,
                    .optimize = optimize,
                    .build_as = .static,
                    .log_to   = .provided,
                }).artifact("libdynload-windows")
            );
            m.linkSystemLibrary("shlwapi", .{});
            break :root_module m;
        },
    });
    b.installArtifact(host);
}
