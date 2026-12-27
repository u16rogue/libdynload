//! A windows library dynamic loader instance for the PE32(+) format.

const std = @import("std");
const winnt = @import("winnt.zig");

pub fn asDosHeaderPtr(base: []const u8) *align(1) const winnt.ImageDosHeader {
    std.debug.assert(base.len >= @sizeOf(winnt.ImageDosHeader));
    return std.mem.bytesAsValue(winnt.ImageDosHeader, base[0..@sizeOf(winnt.ImageDosHeader)]);
}

/// Cast a slice into a Nt header 64 pointer. Slice must have a `len` of >= to the size of nt header struct.
pub fn asNtHeaderPtr(buf: []const u8) *align(1) const winnt.ImageNtHeaders64 {
    std.debug.assert(buf.len >= @sizeOf(winnt.ImageNtHeaders64));
    return std.mem.bytesAsValue(winnt.ImageNtHeaders64, buf[0..winnt.ImageNtHeaders64.SELF_SIZE]);
}

/// Resolve the NT header struct pointer from the base of PE. Works for raw and mapped.
pub fn getNtHeaderPtr(base: []const u8) ?*align(1) const winnt.ImageNtHeaders64 {
    const pdosheader = asDosHeaderPtr(base);
    const e_lfanew = std.math.cast(usize, pdosheader.e_lfanew) orelse {
        std.log.err("e_lfanew has an invalid value", .{});
        return null;
    };
    std.log.debug("{*} :: e_lfanew='{d}'", .{ base, e_lfanew });
    if (base.len < e_lfanew + @sizeOf(winnt.ImageNtHeaders64)) {
        std.log.err("slice is too small to contain IMAGE_NT_HEADERS", .{});
        return null;
    }

    const pntheader = asNtHeaderPtr(base[e_lfanew..]);
    if (!std.mem.eql(u8, &pntheader.signature, winnt.pe_signature[0..4])) {
        std.log.err("resolve nt header has invalid pe signature", .{});
        return null;
    }

    return pntheader;
}

/// Loader instance that derives from a provided buffer
/// of a raw PE32+ (PE64)
pub const LoaderFromBuffer = struct {
    /// Slice to the raw PE32+ to be mapped
    raw: []const u8,
    /// Index to the NT Headers
    pntheader: *align(1) const winnt.ImageNtHeaders64,

    //----------------------------------------------------------------------------------------------

    pub const ErrorInitFromRaw = error {
        InvalidRawPe64,
    };

    /// Initialize the parser `ParserFromBuffer` by providing it the complete raw pe bytes 
    /// in `raw_pe`. The lifetime of the buffer passed in `raw_pe` must outlive the returned
    /// `LoaderFromBuffer` instance.
    pub fn initFromRaw(raw_pe: []const u8) ErrorInitFromRaw!LoaderFromBuffer {
        std.debug.assert(raw_pe.len != 0);

        if (!std.mem.startsWith(u8, raw_pe, "MZ")) {
            std.log.err("raw_pe does not start with PE signature 'MZ'", .{});
            return ErrorInitFromRaw.InvalidRawPe64;
        }
        std.log.debug("{*} :: pe signature ok", .{ raw_pe });

        const pntheader = ntheader_ptr: {
            const pntheader = getNtHeaderPtr(raw_pe) orelse return ErrorInitFromRaw.InvalidRawPe64;
            if (pntheader.optional_header.standard.magic != .@"PE32+") {
                std.log.err("raw_pe is not PE32+ (PE64). ntheaders.optional_header.magic='0x{x}'", .{ @intFromEnum(pntheader.optional_header.standard.magic) });
                return ErrorInitFromRaw.InvalidRawPe64;
            }

            if (pntheader.file_header.machine != .AMD64) {
                std.log.err("raw_pe is not AMD64. ntheaders.file_header.machine='0x{x}'", .{ @intFromEnum(pntheader.file_header.machine) });
                return ErrorInitFromRaw.InvalidRawPe64;
            }

            std.log.debug("{*} :: nt headers ok", .{ raw_pe });
            std.log.debug("{*} :: ntheaders.number_of_sections='0x{x}'", .{ raw_pe, pntheader.file_header.number_of_sections });
            std.log.debug("{*} :: ntheaders.size_of_optional_header='0x{x}'", .{ raw_pe, pntheader.file_header.size_of_optional_header });
            std.log.debug("{*} :: ntheaders.image_base='0x{x}'", .{ raw_pe, pntheader.optional_header.image_base });
            std.log.debug("{*} :: ntheaders.size_of_image='0x{x}'", .{ raw_pe, pntheader.optional_header.size_of_image });
            std.log.debug("{*} :: ntheaders.section_alignment='0x{x}'", .{ raw_pe, pntheader.optional_header.section_alignment });
            std.log.debug("{*} :: ntheaders.checksum='0x{x}'", .{ raw_pe, pntheader.optional_header.checksum });
            break :ntheader_ptr pntheader;
        };

        return .{
            .raw = raw_pe,
            .pntheader = pntheader,
        };
    }
};
