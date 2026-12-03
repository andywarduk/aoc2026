const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 2;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.firstLine(text);

    // Run parts
    try aoc.printAnswers(init, part1(input), try part2(gpa, input));
}

const order = "roygbvroygbv";

pub fn part1(input: []const u8) u64 {
    var cur_pos: u8 = 'r';
    var answer: u64 = 0;

    for (input) |next_pos| {
        const idx = std.mem.findScalar(u8, order, cur_pos) orelse @panic("Invalid color");
        const movement = std.mem.findScalar(u8, order[idx + 1 ..], next_pos) orelse @panic("Invalid movement");
        answer += movement + 1;
        cur_pos = next_pos;
    }

    return answer;
}

pub fn part2(allocator: Allocator, input: []const u8) !u64 {
    // Count occurrences of each color
    const Map = std.AutoHashMap(u8, u16);
    var count_map = Map.init(allocator);
    defer count_map.deinit();

    for (input) |value| {
        const entry = try count_map.getOrPutValue(value, 0);
        entry.value_ptr.* += 1;
    }

    var answer: u64 = 0;
    var cur_pos: u8 = 'r';

    while (count_map.count() > 0) {
        const idx = std.mem.findScalar(u8, order, cur_pos) orelse @panic("Invalid color");

        var dist: usize = 6;

        while (dist > 0) {
            const look = order[idx + dist];

            if (count_map.fetchRemove(look)) |entry| {
                answer += dist + (6 * (entry.value - 1));
                cur_pos = look;
                break;
            }

            dist -= 1;
        }
    }

    return answer;
}

// Tests

test {
    _ = @import("tests.zig");
}
