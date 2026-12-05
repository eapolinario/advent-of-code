const std = @import("std");

fn increment(comptime K: type, counts: *std.AutoHashMap(K, usize), key: K) !void {
    const entry = try counts.getOrPut(key);
    if (!entry.found_existing) {
        entry.value_ptr.* = 0;
    }
    entry.value_ptr.* += 1;
}

fn countLines(counts: *std.AutoHashMap(u32, usize), reader: *std.Io.Reader) !void {
    while (try reader.takeDelimiter('\n')) |raw_line| {
        const line = std.mem.trim(u8, raw_line, " \t\r");
        if (line.len == 0) continue;

        const value = try std.fmt.parseInt(u32, line, 10);
        try increment(u32, counts, value);
    }
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.arena.allocator();

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(io, &stdout_buffer);
    const stdout = &stdout_writer.interface;

    const args = try init.minimal.args.toSlice(allocator);

    // Accumulate values (something like python `Counter`)
    var counts = std.AutoHashMap(u32, usize).init(allocator);
    defer counts.deinit();

    if (args.len > 1) {
        const file = try std.Io.Dir.cwd().openFile(io, args[1], .{});
        defer file.close(io);

        var file_buffer: [64]u8 = undefined;
        var file_reader = file.reader(io, &file_buffer);
        try countLines(&counts, &file_reader.interface);
    } else {
        var stdin_buffer: [64]u8 = undefined;
        var stdin_reader = std.Io.File.stdin().reader(io, &stdin_buffer);
        try countLines(&counts, &stdin_reader.interface);
    }

    // Sort by frequency
    const Entry = struct {
        key: u32,
        count: usize,
    };
    var entries: std.ArrayList(Entry) = .empty;
    defer entries.deinit(allocator);

    var it = counts.iterator();
    while (it.next()) |entry| {
        try entries.append(allocator, .{
            .key = entry.key_ptr.*,
            .count = entry.value_ptr.*,
        });
    }

    const byCount = struct {
        fn lessThan(_: void, a: Entry, b: Entry) bool {
            if (a.count != b.count) return a.count < b.count;
            return a.key < b.key;
        }
    };
    std.mem.sort(Entry, entries.items, {}, byCount.lessThan);

    // Multiply up to the top 3
    var product: usize = 1;
    const top_count = @min(entries.items.len, 3);
    for (entries.items[0..top_count]) |entry| {
        product *= @as(usize, entry.key);
    }
    try stdout.print("{d}\n", .{product});
    try stdout.flush();
}
