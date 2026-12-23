const options = @import("options");
const std = @import("std");

pub const DynLoaderWin = @import("LibDynLoadWin.zig");
pub const c_api = switch (options.build_as) {
    .static, .dynamic => @import("c_api.zig"),
    .none => null,
};

fn logFn(comptime message_level: std.log.Level, comptime scope: @EnumLiteral(), comptime format: []const u8, args: anytype) void {
    switch (options.log_to) {
        .nothing => return,
        .builtin => std.log.defaultLog(message_level, scope, format, args),
        .provided => c_api.logFn(message_level, scope, format, args),
    }
}

pub const std_options = std.Options { .logFn = logFn };

test {
    _ = std.testing.refAllDecls(@This());
}

comptime {
    _ = c_api; // forces an eval so if it resolves to the `c_api.zig` import it gets eval'd.
}
