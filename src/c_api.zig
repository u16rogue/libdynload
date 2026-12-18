//! exported C ABI functions for libraries.
//! 
//! * Functions that are tagged `pub` and have the c calling conventions are automatically exported
//! * Declarations must match the C sdk header

const std = @import("std");
const options = @import("options");

var provided_logger: ldlwin_LoggerFnPtr = null;

pub fn logFn(comptime message_level: std.log.Level, comptime scope: @EnumLiteral(), comptime format: []const u8, args: anytype) void {
    std.debug.assert(provided_logger != null);
    if (options.log_to != .provided) {
        return;
    }
}

pub const ldlwin_LoggerFnPtr = ?*fn (level: ldlwin_LogLevel, messagez: [*:0]const u8, length: u32) callconv(.c) void;

pub const ldlwin_Status = enum (u8) {
    ok       = 0,
    err      = 1,
    disabled = 2,
};

pub const ldlwin_LogLevel = enum (u8) {
    dbg = 0,
    log = 1,
    wrn = 2,
    err = 3,
};

pub fn ldlwin_metaInfoVer(
    out_vmajor: ?*u32,
    out_vminor: ?*u32,
    out_vpatch: ?*u32,
) callconv(.c) ldlwin_Status {
    if (out_vmajor) |p| p.* = options.package_version.major;
    if (out_vminor) |p| p.* = options.package_version.minor;
    if (out_vpatch) |p| p.* = options.package_version.patch;
    return .ok;
}

pub fn ldlwin_logSetFn(
    pfn_logger: ldlwin_LoggerFnPtr,
) callconv(.c) ldlwin_Status {
    if (options.log_to != .provided) {
        return .disabled;
    }

    if (logFn != null) {
        return .err;
    }

    provided_logger = pfn_logger;
    std.log.debug("log provider is set to provided function => {p}", .{ pfn_logger });
    return .ok;
}

comptime {
    for (@typeInfo(@This()).@"struct".decl_names) |decl_name| {
        const decl_field = @field(@This(), decl_name);
        switch (@typeInfo(@TypeOf(decl_field))) {
            // export all functions that are using the c calling convention
            .@"fn" => |v| {
                if (v.attrs.@"callconv".eql(.c)) {
                    if (!std.mem.startsWith(u8, decl_name, "ldlwin_")) {
                        @compileError("c api function does not follow the prefixed convention");
                    }
                    @export(&decl_field, .{ .name = decl_name, .linkage = .strong, .visibility = .hidden });
                }
            },
            else   => {},
        }
    }
}
