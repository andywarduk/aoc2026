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

fn part1(input: []const u8) u64 {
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

fn part2(allocator: Allocator, input: []const u8) !u64 {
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
fn part1Tester(example: []const u8, expected: u64) !void {
    const input = try aoc.input.firstLine(example);
    try std.testing.expectEqual(expected, part1(input));
}

fn part2Tester(example: []const u8, expected: u64) !void {
    const input = try aoc.input.firstLine(example);
    try std.testing.expectEqual(expected, try part2(std.testing.allocator, input));
}

test "example 1-1" {
    try part1Tester("obbvb", 16);
}

test "example 1-2" {
    try part1Tester("roygbv", 11);
}

test "example 1-3" {
    try part1Tester("vbgyor", 30);
}

test "example 1-4" {
    try part1Tester("vvvvvv", 35);
}

test "example 2-1" {
    try part2Tester("rybryb", 32);
}

test "example 2-2" {
    try part2Tester("vrvbvg", 33);
}

test "example 2-3" {
    try part2Tester("groovyyoyo", 55);
}

test "example 2-4" {
    try part2Tester("roygbvroygbvroygbv", 103);
}
