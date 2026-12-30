const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{ .default_target = .{ .cpu_arch = .x86_64, .os_tag = .windows, .abi = .gnu } });
    const optimize = b.standardOptimizeOption(.{});

    const dynlib = b.addLibrary(.{
        .name = "dynlib",
        .linkage = .dynamic,
        .root_module = b.createModule(.{
            .root_source_file = b.path("dynlib.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    b.installArtifact(dynlib);

    const host = b.addExecutable(.{
        .name = "host",
        .root_module = b.createModule(.{
            .root_source_file = b.path("host.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{
                    .name = "libdynload",
                    .module = b.dependency("libdynload", .{
                        .target   = target,
                        .optimize = optimize,
                        .build_as = .none,
                    }).module("libdynload"),
                },
            },
        }),
    });
    b.installArtifact(host);
}
