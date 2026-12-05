const std = @import("std");

fn waypointIndex(instruction: u8) ?u64 {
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

fn calculate(program: []const u8) ?u64 {
    var position: u64 = 0;
    var total: u64 = 0;

    for (program) |instruction| {
        const target = waypointIndex(instruction) orelse return null;
        const current = position % 6;

        const forward = (target + 6 - current) % 6;
        const distance = if (forward == 0) @as(u64, 6) else forward;

        position += distance;
        total += distance;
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

test "day 2 examples" {
    try std.testing.expectEqual(@as(u64, 16), calculate("obbvb").?);
    try std.testing.expectEqual(@as(u64, 11), calculate("roygbv").?);
    try std.testing.expectEqual(@as(u64, 30), calculate("vbgyor").?);
    try std.testing.expectEqual(@as(u64, 35), calculate("vvvvvv").?);
}
