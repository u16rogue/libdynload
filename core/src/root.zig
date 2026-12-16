const options = @import("options");
const std = @import("std");

pub const DynLoaderWin = @import("LibDynLoadWin.zig");

comptime {
    if (options.build_as == .static) {
        _ = @import("c_api.zig");
    }
}

test {
    _ = std.testing.refAllDecls(@This());
}
