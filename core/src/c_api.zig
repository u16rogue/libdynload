//! exported C ABI functions for libraries.
//! 
//! Functions that are tagged `pub` and have the c calling conventions are automatically exported

const std = @import("std");

comptime {
    for (@typeInfo(@This()).@"struct".decl_names) |decl_name| {
        const decl_field = @field(@This(), decl_name);
        switch (@typeInfo(@TypeOf(decl_field))) {
            // export all functions that are using the c calling convention
            .@"fn" => |v| if (v.attrs.@"callconv".eql(.c)) @export(&decl_field, .{ .name = decl_name, .linkage = .strong, .visibility = .hidden }),
            else   => @compileError("unhandled decleration inside c_api.zig"),
        }
    }
}

pub fn ldlwin_initFromUnmappedPe(bytes: ?[*]u8, size: usize) callconv(.c) u8 {
    std.debug.assert(bytes != null);
    std.debug.assert(size != 0);
    return 1;
}
