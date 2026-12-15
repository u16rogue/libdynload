//! exported C ABI functions for libraries.
//! 
//! * Functions that are tagged `pub` and have the c calling conventions are automatically exported
//! * Declarations must match the C sdk header

const std = @import("std");
const options = @import("options");

pub const ldlwin_Status = enum (u8) {
    ok  = 0,
    err = 1,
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
