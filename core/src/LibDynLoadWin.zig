//! A windows library dynamic loader instance.

const ErrorInitFromUnmappedPe = error{
    /// raw pe doesn't contain a valid mz header
    InvalidHeader,
};

/// Create an instance from a raw unmapped PE executable.
pub fn initFromUnmappedPe(bytes: []const u8) ErrorInitFromUnmappedPe!Self {
    std.debug.assert(bytes.len != 0);
    if (!std.mem.startsWith(u8, bytes, "MZ")) {
        return ErrorInitFromUnmappedPe.InvalidHeader;
    }

    return Self {};
}

const Self = @This();
const std = @import("std");
