const std = @import("std");

const Point = struct {
    r: usize,
    c: usize,
};

fn shiftedPoint(
    point: Point,
    dr: isize,
    dc: isize,
    height: usize,
    width: usize,
) ?Point {
    const shifted_r = @as(isize, @intCast(point.r)) + dr;
    const shifted_c = @as(isize, @intCast(point.c)) + dc;

    if (shifted_r < 0 or shifted_c < 0) return null;

    const r: usize = @intCast(shifted_r);
    const c: usize = @intCast(shifted_c);

    if (r >= height or c >= width) return null;

    return .{ .r = r, .c = c };
}

fn lessThan(_: void, a: usize, b: usize) bool {
    return a < b;
}

fn calculate(allocator: std.mem.Allocator, input: []const u8) std.mem.Allocator.Error!?u64 {
    const map = std.mem.trim(u8, input, "\r\n");
    if (map.len == 0) return 0;

    var rows: std.ArrayList([]const u8) = .empty;
    defer rows.deinit(allocator);

    var width: ?usize = null;
    var lines = std.mem.splitScalar(u8, map, '\n');
    while (lines.next()) |raw_row| {
        const row = std.mem.trim(u8, raw_row, "\r");
        if (row.len == 0) return null;

        if (width) |expected_width| {
            if (row.len != expected_width) return null;
        } else {
            width = row.len;
        }

        for (row) |cell| {
            if (cell != '.' and cell != '#') return null;
        }

        try rows.append(allocator, row);
    }

    const height = rows.items.len;
    const grid_width = width orelse return null;

    var trees: std.ArrayList(Point) = .empty;
    defer trees.deinit(allocator);

    for (rows.items, 0..) |row, r| {
        for (row, 0..) |cell, c| {
            if (cell == '#') {
                try trees.append(allocator, .{ .r = r, .c = c });
            }
        }
    }

    var seen = std.AutoHashMap([4]usize, void).init(allocator);
    defer seen.deinit();

    var count: u64 = 0;

    for (trees.items, 0..) |p, p_index| {
        for (trees.items[p_index + 1 ..]) |q| {
            const dr: isize = @as(isize, @intCast(q.r)) -
                @as(isize, @intCast(p.r));
            const dc: isize = @as(isize, @intCast(q.c)) -
                @as(isize, @intCast(p.c));

            const perpendiculars = [_][2]isize{
                .{ -dc, dr },
                .{ dc, -dr },
            };

            for (perpendiculars) |perpendicular| {
                const ur = perpendicular[0];
                const uc = perpendicular[1];

                const s = shiftedPoint(p, ur, uc, height, grid_width) orelse continue;
                const r = shiftedPoint(q, ur, uc, height, grid_width) orelse continue;

                if (rows.items[s.r][s.c] != '#' or
                    rows.items[r.r][r.c] != '#')
                {
                    continue;
                }

                var key = [_]usize{
                    p.r * grid_width + p.c,
                    q.r * grid_width + q.c,
                    s.r * grid_width + s.c,
                    r.r * grid_width + r.c,
                };
                std.mem.sort(usize, &key, {}, lessThan);

                const entry = try seen.getOrPut(key);
                if (!entry.found_existing) {
                    entry.value_ptr.* = {};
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

    const answer = (try calculate(allocator, input)) orelse return error.InvalidMap;

    try stdout.print("{d}\n", .{answer});
    try stdout.flush();
}

test "rotated maps contain one square" {
    const examples = [_][]const u8{
        "#...#\n.....\n.....\n.....\n#...#",
        ".#...\n....#\n.....\n#....\n...#.\n",
        "..#..\n.....\n#...#\n.....\n..#..",
    };

    for (examples) |map| {
        const result = try calculate(std.testing.allocator, map);
        try std.testing.expectEqual(@as(u64, 1), result.?);
    }
}

test "rotated maps contain six squares" {
    const examples = [_][]const u8{
        "#..#..#\n.......\n.......\n#..#..#\n.......\n.......\n#..#..#",
        "..#....\n....#..\n.#....#\n...#...\n#....#.\n..#....\n....#..",
    };

    for (examples) |map| {
        const result = try calculate(std.testing.allocator, map);
        try std.testing.expectEqual(@as(u64, 6), result.?);
    }
}

test "rotated map containing five squares" {
    const result = try calculate(
        std.testing.allocator,
        "#.###\n.##.#\n##.##\n.#.#.\n.##.#",
    );
    try std.testing.expectEqual(@as(u64, 5), result.?);
}

test "all-trees map contains 196 squares" {
    const map = "#######\n#######\n#######\n#######\n#######\n#######\n#######";
    const result = try calculate(std.testing.allocator, map);
    try std.testing.expectEqual(@as(u64, 196), result.?);
}
