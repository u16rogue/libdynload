const std = @import("std");
const ldl = @import("libdynload");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const host_dir = try std.process.executableDirPathAlloc(init.io, arena);
    const dynlib_path = try std.fs.path.join(arena, &.{ host_dir, "dynlib.dll" });
    const raw = try std.Io.Dir.cwd().readFileAlloc(init.io, dynlib_path, arena, .unlimited);

    var loader = try ldl.Pe64.LoaderFromBuffer.initFromRaw(raw);
    const image = try arena.alloc(u8, @intCast(loader.imageSize()));

    try loader.loaderStart();
    while (true) {
        const event = try loader.loaderEmit();
        switch (event.*) {
            .set_base_address => |*e| e.provide(@intFromPtr(image.ptr)),
            else => {
                std.log.info("stopped at event '{s}'", .{ @tagName(event.*) });
                break;
            },
        }
    }
}
