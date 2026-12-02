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
    try aoc.printAnswers(init, part1(input), part2(init.gpa, input));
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

fn part2(allocator: Allocator, input: []const u8) u64 {
    // Count occurrences of each color
    const Map = std.AutoHashMap(u8, u16);
    var countMap = Map.init(allocator);
    defer countMap.deinit();

    for (input) |value| {
        // Check if the value exists in the set
        const entry = countMap.getOrPut(value) catch @panic("OOM");

        if (!entry.found_existing) {
            // Key was not found, insert new value
            entry.value_ptr.* = 1;
        } else {
            // Key existed, update existing value
            entry.value_ptr.* += 1;
        }
    }

    var answer: u64 = 0;
    var cur_pos: u8 = 'r';

    while (countMap.count() > 0) {
        const idx = std.mem.findScalar(u8, order, cur_pos) orelse @panic("Invalid color");

        var dist: usize = 6;

        while (dist > 0) {
            const look = order[idx + dist];

            if (countMap.fetchRemove(look)) |entry| {
                answer += dist + (6 * (entry.value - 1));
                cur_pos = look;
                break;
            }

            dist -= 1;
        }
    }

    return answer;
}

// Input parsing

const InputEnt = []const u8;

fn inputTransform(line: []const u8) !InputEnt {
    return line;
}

// Tests
const Part1Tester = struct {
    fn run(example: []const u8, expected: u64) !void {
        const input = try aoc.input.firstLine(example);
        try std.testing.expectEqual(expected, part1(input));
    }
};

const Part2Tester = struct {
    fn run(example: []const u8, expected: u64) !void {
        const input = try aoc.input.firstLine(example);
        try std.testing.expectEqual(expected, part2(std.testing.allocator, input));
    }
};

test "example 1-1" {
    try Part1Tester.run("obbvb", 16);
}

test "example 1-2" {
    try Part1Tester.run("roygbv", 11);
}

test "example 1-3" {
    try Part1Tester.run("vbgyor", 30);
}

test "example 1-4" {
    try Part1Tester.run("vvvvvv", 35);
}

test "example 2-1" {
    try Part2Tester.run("rybryb", 32);
}

test "example 2-2" {
    try Part2Tester.run("vrvbvg", 33);
}

test "example 2-3" {
    try Part2Tester.run("groovyyoyo", 55);
}

test "example 2-4" {
    try Part2Tester.run("roygbvroygbvroygbv", 103);
}
