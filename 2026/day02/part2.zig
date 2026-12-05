const std = @import("std");

fn waypointIndex(instruction: u8) ?usize {
    return switch (instruction) {
        'r' => 0,
        'o' => 1,
        'y' => 2,
        'g' => 3,
        'b' => 4,
        'v' => 5,
        else => null,
    };
}

fn distanceFromInstruction(position: u64, target_index: usize) u64 {
    const current = position % 6;
    const target: u64 = @intCast(target_index);

    const forward = (target + 6 - current) % 6;
    return if (forward == 0) @as(u64, 6) else forward;
}

fn calculate(program: []const u8) ?u64 {
    var counts = [_]usize{ 0, 0, 0, 0, 0, 0 };
    var remaining: usize = 0;

    for (program) |instruction| {
        const target_index = waypointIndex(instruction) orelse return null;
        counts[target_index] += 1;
        remaining += 1;
    }

    var position: u64 = 0;
    var total: u64 = 0;

    while (remaining > 0) {
        var best_index: usize = undefined;
        var best_distance: u64 = 0;

        for (counts, 0..) |count, target_index| {
            if (count == 0) continue;

            const distance = distanceFromInstruction(position, target_index);
            if (distance > best_distance) {
                best_index = target_index;
                best_distance = distance;
            }
        }

        counts[best_index] -= 1;
        remaining -= 1;
        position += best_distance;
        total += best_distance;
    }

    return total;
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

    const program = std.mem.trim(u8, input, " \t\r\n");
    const answer = calculate(program) orelse return error.InvalidInstruction;

    try stdout.print("{d}\n", .{answer});
    try stdout.flush();
}

test "day 2 part 2 examples" {
    try std.testing.expectEqual(@as(u64, 32), calculate("rybryb").?);
    try std.testing.expectEqual(@as(u64, 33), calculate("vrvbvg").?);
    try std.testing.expectEqual(@as(u64, 55), calculate("groovyyoyo").?);
    try std.testing.expectEqual(@as(u64, 103), calculate("roygbvroygbvroygbv").?);
}
