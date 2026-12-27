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
    return std.mem.bytesAsValue(winnt.ImageNtHeaders64, buf[0..@sizeOf(winnt.ImageNtHeaders64)]);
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
    /// The current state of the loader
    loader_state: struct {
        base_address: u64,
        event: union(enum) {
            none: void,
            set_base_address: struct {
                image_size: u64,
                pub fn provide(self: *@This(), base_address: u64) void {
                    const e = eventToInstance(self);
                    e.loader_state.base_address = base_address;
                    e.loader_state.event = .{ .write_dos_header = .{
                        .data = e.raw[0..winnt.pe_pointer_offset + @sizeOf(i32)],
                        .write_at_address = e.loader_state.base_address,
                    } };
                    std.log.debug("emit event .write_dos_header :: data='{*}' data.len='{d}' write_at_address='0x{x}'", .{ e.loader_state.event.write_dos_header.data, e.loader_state.event.write_dos_header.data.len, e.loader_state.event.write_dos_header.write_at_address });
                }
            },
            write_dos_header: struct {
                data: []const u8,
                write_at_address: u64,
                pub fn doneOrSkip(self: *@This()) void {
                    const e = eventToInstance(self);
                    e.loader_state.event = .{ .write_nt_headers = .{
                        .data = e.raw[asDosHeaderPtr(e.raw).e_lfanew..][0..@sizeOf(winnt.ImageNtHeaders64)],
                        .write_at_address = e.loader_state.base_address + asDosHeaderPtr(e.raw).e_lfanew,
                    } };
                    std.log.debug("emit event .write_nt_headers :: data='{*}' data.len='{d}' write_at_address='0x{x}'", .{ e.loader_state.event.write_nt_headers.data, e.loader_state.event.write_nt_headers.data.len, e.loader_state.event.write_nt_headers.write_at_address });
                }
            },
            write_nt_headers: struct {
                data: []const u8,
                write_at_address: u64,
            },
        },

        pub const init: @This() = .{
            .event = .none,
            .base_address = 0,
        };
    },
    //----------------------------------------------------------------------------------------------

    /// Helper function that crawls from an event's `self` pointer back to LoaderFromBuffer.
    fn eventToInstance(event_self: anytype) *LoaderFromBuffer {
        const State = @FieldType(LoaderFromBuffer, "loader_state");
        const Event = @FieldType(State, "event");
        const info  = @typeInfo(Event).@"union";
        const tag   = comptime for (info.field_names, info.field_types) |name, T| {
            if (T == @TypeOf(event_self.*)) break name;
        } else @compileError(@typeName(@TypeOf(event_self)) ++ " is not a pointer to an event payload");

        const event: *Event = @fieldParentPtr(tag, event_self);
        const state: *State = @fieldParentPtr("event", event);
        return @fieldParentPtr("loader_state", state);
    }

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
            .loader_state = .init,
        };
    }

    /// Resolves the image size from its headers. Used for the size of buffer necessary to
    /// contain the mapped image.
    pub fn imageSize(self: LoaderFromBuffer) u64 {
        return self.pntheader.optional_header.size_of_image;
    }

    /// Initializes the loader state machine
    pub fn loaderStart(self: *LoaderFromBuffer) !void {
        std.log.debug("loader state start", .{});
        std.debug.assert(self.loader_state.event == .none);
    }

    /// Restarts the loader state machine and automatically calls `mapperStart`
    pub fn loaderRestart(self: *LoaderFromBuffer, base_address: u64) !void {
        std.log.debug("loader state restart", .{});
        self.loader_state = .init;
        return self.loaderStart(base_address);
    }

    pub const LoaderEvent = *@FieldType(@FieldType(LoaderFromBuffer, "loader_state"), "event");

    /// Read loader events
    pub fn loaderEmit(self: *LoaderFromBuffer) !LoaderEvent {
        switch (self.loader_state.event) {
            .none => {
                self.loader_state.event = .{ .set_base_address = .{ .image_size = self.imageSize() } };
                std.log.debug("emit event .set_base_address :: image_size='{d}'", .{ self.loader_state.event.set_base_address.image_size });
                return &self.loader_state.event;
            },
            .set_base_address, .write_dos_header, .write_nt_headers => return &self.loader_state.event,
        }
    }
};
