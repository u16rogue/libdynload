//! A windows library dynamic loader instance for the PE32(+) format.

const std = @import("std");

/// Loader instance that derives from a provided buffer
/// of a raw PE32+ (PE64)
pub const LoaderFromBuffer = struct {
    /// Slice to the raw PE32+ to be mapped
    raw: []const u8,

    //----------------------------------------------------------------------------------------------

    pub const ErrorInitFromRaw = error {
        InvalidRawPe64,
    };

    /// Initialize the parser `ParserFromBuffer` by providing it the complete raw pe bytes 
    /// in `raw_pe`. The lifetime of the buffer passed in `raw_pe` must outlive the returned
    /// `Pe64LoaderFromBuffer` instance.
    pub fn initFromRaw(raw_pe: []const u8) ErrorInitFromRaw!LoaderFromBuffer {
        std.debug.assert(raw_pe.len != 0);

        if (!std.mem.startsWith(u8, raw_pe, "MZ")) {
            std.log.err("raw pe64 does not contain 'MZ' signature", .{});
            return ErrorInitFromRaw.InvalidRawPe64;
        }

        return .{
            .raw = raw_pe,
        };
    }
};
