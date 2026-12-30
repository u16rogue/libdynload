const std = @import("std");

const BuildAs = enum {
    /// Build nothing and only serve a zig module
    none,
    /// Build a static library
    static,
    /// Build a dynamic libray (dll, so)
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
        ) orelse BuildAs.none,

        .log_to = b.option(
            LogTo,
            "log_to",
            "Library log sink"
        ) orelse LogTo.builtin,
    };

    if (bopts.log_to == .provided and bopts.build_as == .none) {
        std.debug.panic("the build option 'log_to=provided' requires 'build_as' to be 'static' or 'dynamic', the logger is provided through the C api", .{});
        unreachable;
    }

    const sopts = sopts: { // s(ource) options
        const package_version = std.SemanticVersion.parse(@import("build.zig.zon").version) catch std.debug.panic("cant parse build zon version", .{});
        const meta_head = b.fmt(SDK_META_HEADER, .{ package_version.major, package_version.minor, package_version.patch });
        const sopts = b.addOptions();
        const meta = @embedFile("sdk/include/libdynload/meta.h");
        std.testing.expectEqualStrings(meta_head, meta[0..@min(meta.len, meta_head.len)]) catch {
            sopts.step.dependOn(&b.addFail(b.fmt("sdk/include/libdynload/meta.h doesn't match build.zig.zon's version {f}, see the diff above", .{ package_version })).step);
        };
        sopts.addOption(std.SemanticVersion, "package_version", package_version);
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
        const sdk = b.addTranslateC(.{
            .root_source_file = b.path("sdk/include/libdynload/libdynload.h"),
            .target = target,
            .optimize = optimize,
            .link_libc = false,
        });
        module.addImport("sdk", sdk.createModule());
        const lib = b.addLibrary(.{
            .name = if (target.result.os.tag == .windows) "libdynload" else "dynload",
            .root_module = module,
            .linkage = linkage,
        });
        lib.installHeadersDirectory(b.path("sdk/include"), "", .{ .include_extensions = &.{ ".h", ".hh" } });
        b.installArtifact(lib);
        check_step.dependOn(&lib.step);
        break :lib lib;
    };

    const tests = b.addTest(.{ .root_module = module });
    check_step.dependOn(&tests.step);
    test_step.dependOn(&b.addRunArtifact(tests).step);
    _ = .{ lib };
}

const SDK_META_HEADER =
    \\#ifndef __INCGUARD_LIBDYNLOAD_META
    \\#define __INCGUARD_LIBDYNLOAD_META
    \\
    \\// ==== CHECKED_BY_ZIG_BUILD START: DO NOT EDIT ANYTHING FROM THE TOP OF THIS FILE TO THE END MARKER BELOW ====
    \\// Only the 3 numbers change, and only together with build.zig.zon's `.version`.
    \\// Version of the library this sdk ships with, compare against `ldl_metaInfoVer` for the version of the library actually linked.
    \\#define LDL_META_LIB_VERSION_MAJOR {d}
    \\#define LDL_META_LIB_VERSION_MINOR {d}
    \\#define LDL_META_LIB_VERSION_PATCH {d}
    \\// ==== CHECKED_BY_ZIG_BUILD END: EDITING CAN BE DONE BELOW ====
    \\
;
