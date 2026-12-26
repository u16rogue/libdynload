//! exported C ABI functions for libraries.
//! 
//! * Functions that are tagged `pub` and have the c calling conventions are automatically exported
//! * Declarations must match the C sdk header
//! * Documentation is in the c header

const std = @import("std");
const options = @import("options");
const Pe64 = @import("Pe64.zig");

pub const ldl_Status = enum (u8) {
    ok       = 0,
    err      = 1,
    disabled = 2,
    invalid  = 3,
};

pub fn ldl_metaInfoVer(
    out_vmajor: ?*u32,
    out_vminor: ?*u32,
    out_vpatch: ?*u32,
) callconv(.c) ldl_Status {
    if (out_vmajor) |p| p.* = options.package_version.major;
    if (out_vminor) |p| p.* = options.package_version.minor;
    if (out_vpatch) |p| p.* = options.package_version.patch;
    return .ok;
}

pub fn ldl_logCallbackSet(
    pfn_logger: ldl_LoggerFnPtr,
) callconv(.c) ldl_Status {
    if (options.log_to != .provided) {
        return .disabled;
    }

    if (provided_logger != null or pfn_logger == null) {
        return .err;
    }

    provided_logger = pfn_logger;
    std.log.debug("log provider is set to provided function => {*}", .{ pfn_logger.? });
    return .ok;
}

const LoaderPe64FromRawInit = extern struct {
    signature: [4]u8,
    instance:  [@sizeOf(Pe64.LoaderFromBuffer)]u8,

    pub const SIGNATURE = [4]u8 { 0xAB, 0xCD, 0xEF, 0x00 };
};

pub fn ldl_loaderPe64FromRawInit(
    out_instance_buffer: ?[*]u8,
    inout_instance_buffer_size: ?*u32,
    in_raw_pe64: ?[*]const u8,
    in_raw_pe64_size: u32,
) callconv(.c) ldl_Status {
    if (out_instance_buffer == null and inout_instance_buffer_size != null) {
        inout_instance_buffer_size.?.* = @sizeOf(LoaderPe64FromRawInit);
        std.log.debug("set inout_instance_buffer_size@{*} = {}", .{ inout_instance_buffer_size.?, inout_instance_buffer_size.?.* });
        return .ok;
    }

    if (out_instance_buffer == null
    or  inout_instance_buffer_size == null
    or  inout_instance_buffer_size.?.* == 0 // only reaches this if it was NOT null otherwise short circuit and never deref'd
    or  inout_instance_buffer_size.?.* < @sizeOf(LoaderPe64FromRawInit)
    or  in_raw_pe64 == null
    or  in_raw_pe64_size == 0
    ){
        std.log.err("invalid args: out_instance_buffer='{*}', inout_instance_buffer_size='{*}' ({?}), in_raw_pe64='{*}', in_raw_pe64_size='{}'", .{
            out_instance_buffer,
            inout_instance_buffer_size,
            if (inout_instance_buffer_size) |p| p.* else null,
            in_raw_pe64,
            in_raw_pe64_size,
        });
        return .invalid;
    }

    const as_instance_buffer = out_instance_buffer.?[0..@sizeOf(LoaderPe64FromRawInit)];
    const as_raw_pe64        = in_raw_pe64.?[0..in_raw_pe64_size];

    const pinstance = std.mem.bytesAsValue(LoaderPe64FromRawInit, as_instance_buffer);
    pinstance.signature = LoaderPe64FromRawInit.SIGNATURE;
    std.mem.bytesAsValue(Pe64.LoaderFromBuffer, &pinstance.instance).*  = Pe64.LoaderFromBuffer.initFromRaw(as_raw_pe64) catch |err| {
        std.log.err("failed to initialize instance: {s}", .{ @errorName(err) });
        return .err;
    };

    std.log.debug("instance of LoaderPe64FromRawInit created @ {*} taking {d} bytes", .{ pinstance, @sizeOf(LoaderPe64FromRawInit) });
    return .ok;
}

pub fn ldl_loaderPe64FromRawDeinit(
    in_instance_buffer: ?[*]u8,
) callconv(.c) ldl_Status {
    if (in_instance_buffer == null or !std.mem.eql(u8, in_instance_buffer.?[0..LoaderPe64FromRawInit.SIGNATURE.len], &LoaderPe64FromRawInit.SIGNATURE)) {
        return .err;
    }
    return .ok;
}

//--- Logging --------------------------------------------------------------------------------------

var provided_logger: ldl_LoggerFnPtr = null;
pub const ldl_LoggerFnPtr = ?*const fn (level: ldl_LogLevel, messagez: [*:0]const u8, length: u32) callconv(.c) void;
pub const ldl_LogLevel = enum (u8) {
    dbg = 0,
    log = 1,
    wrn = 2,
    err = 3,
};

pub fn logFn(comptime message_level: std.log.Level, comptime scope: @EnumLiteral(), comptime format: []const u8, args: anytype) void {
    if (options.log_to != .provided) {
        return;
    }

    // messages logged before the host provides a logger are dropped
    const logger = provided_logger orelse return;

    const level: ldl_LogLevel = comptime switch (message_level) {
        .debug => .dbg,
        .info  => .log,
        .warn  => .wrn,
        .err   => .err,
    };
    const prefix = comptime if (scope == .default) "" else "(" ++ @tagName(scope) ++ "): ";

    var buffer: [1024]u8 = undefined;
    // reserve the last byte for the null terminator, messages that don't fit are truncated
    var writer: std.Io.Writer = .fixed(buffer[0 .. buffer.len - 1]);
    writer.print(prefix ++ format, args) catch {};
    buffer[writer.end] = 0;

    logger(level, buffer[0..writer.end :0], @intCast(writer.end));
}

comptime {
    // a shared library has to export them, a static one keeps them out of whatever it gets linked into
    const visibility: std.builtin.SymbolVisibility = if (options.build_as == .dynamic) .default else .hidden;
    for (@typeInfo(@This()).@"struct".decl_names) |decl_name| {
        const decl_field = @field(@This(), decl_name);
        switch (@typeInfo(@TypeOf(decl_field))) {
            // export all functions that are using the c calling convention
            .@"fn" => |v| {
                if (v.attrs.@"callconv".eql(.c)) {
                    if (!std.mem.startsWith(u8, decl_name, "ldl_")) {
                        @compileError("c api function does not follow the prefixed convention");
                    }
                    @export(&decl_field, .{ .name = decl_name, .linkage = .strong, .visibility = visibility });
                }
            },
            else   => {},
        }
    }
}
