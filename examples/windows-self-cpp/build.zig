const std = @import("std");

const Link = enum { static, dynamic };

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{ .default_target = .{ .cpu_arch = .x86_64, .os_tag = .windows, .abi = .gnu } });
    const optimize = b.standardOptimizeOption(.{});
    const link = b.option(Link, "link", "how host links libdynload. default: static [static, dynamic]") orelse .static;

    const dynlib = b.addLibrary(.{
        .name = "dynlib",
        .linkage = .dynamic,
        .root_module = root_module: {
            const m = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libc = true,
            });
            m.addCSourceFile(.{ .file = b.path("dynlib.cc"), .flags = &.{ "-std=c++20" } });
            break :root_module m;
        },
    });
    b.installArtifact(dynlib);

    const libdynload = b.dependency("libdynload", .{
        .target   = target,
        .optimize = optimize,
        .build_as = link,
        .log_to   = .builtin,
    }).artifact("libdynload");

    const host = b.addExecutable(.{
        .name = "host",
        .root_module = root_module: {
            const m = b.createModule(.{
                .target = target,
                .optimize = optimize,
                .link_libcpp = true,
            });
            m.addCSourceFile(.{ .file = b.path("host.cc"), .flags = &.{ "-std=c++20" } });
            m.addIncludePath(b.path("../../sdk/include"));
            if (link == .dynamic) {
                m.addCMacro("LDL_DYNAMIC", "1");
            }
            m.linkLibrary(libdynload);
            break :root_module m;
        },
    });
    b.installArtifact(host);

    // libdynload.dll lands in bin next to host.exe, where the loader looks first
    if (link == .dynamic) {
        b.installArtifact(libdynload);
    }
}
