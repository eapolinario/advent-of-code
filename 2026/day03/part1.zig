const std = @import("std");

fn calculate(input: []const u8) ?u64 {
    const map = std.mem.trim(u8, input, " \t\r\n");
    if (map.len == 0) return 0;

    const width = std.mem.findScalar(u8, map, '\n') orelse map.len;

    var height: usize = 0;
    var lines = std.mem.splitScalar(u8, map, '\n');
    while (lines.next()) |raw_row| {
        const row = std.mem.trim(u8, raw_row, " \t\r");
        if (row.len != width) return null;

        for (row) |cell| {
            if (cell != '.' and cell != '#') return null;
        }

        height += 1;
    }

    if (height == 0) return null;

    var count: u64 = 0;

    var side: usize = 1;
    while (side < @min(width, height)) : (side += 1) {
        var row: usize = 0;
        while (row + side < height) : (row += 1) {
            var column: usize = 0;
            while (column + side < width) : (column += 1) {
                const top_left = map[row * (width + 1) + column];
                const top_right = map[row * (width + 1) + column + side];
                const bottom_left = map[(row + side) * (width + 1) + column];
                const bottom_right = map[(row + side) * (width + 1) + column + side];

                if (top_left == '#' and
                    top_right == '#' and
                    bottom_left == '#' and
                    bottom_right == '#')
                {
                    count += 1;
                }
            }
        }
    }

    return count;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.arena.allocator();

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(io, &stdout_buffer);
    const stdout = &stdout_writer.interface;

    const args = try init.minimal.args.toSlice(allocator);
    const input = if (args.len > 1)
        try std.Io.Dir.cwd().readFileAlloc(io, args[1], allocator, .unlimited)
    else blk: {
        var stdin_reader = std.Io.File.stdin().reader(io, &.{});
        break :blk try stdin_reader.interface.allocRemaining(allocator, .unlimited);
    };

    const answer = calculate(input) orelse return error.InvalidMap;

    try stdout.print("{d}\n", .{answer});
    try stdout.flush();
}

test "small maps contain one square" {
    try std.testing.expectEqual(
        @as(u64, 1),
        calculate("#...#\n.....\n.....\n.....\n#...#").?,
    );

    try std.testing.expectEqual(
        @as(u64, 1),
        calculate(".#..#\n.....\n.....\n.#..#\n.....").?,
    );
}

test "map containing 5 squares" {
    try std.testing.expectEqual(
        @as(u64, 5),
        calculate("#.#.#\n.....\n#.#.#\n.....\n#.#.#").?,
    );
}

test "all-trees map contains 30 squares" {
    try std.testing.expectEqual(
        @as(u64, 30),
        calculate("#####\n#####\n#####\n#####\n#####").?,
    );
}
