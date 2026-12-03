const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 0; // Set by NewDay.sh

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLines(gpa, text, inputTransform);
    defer gpa.free(input);

    // Run parts
    try aoc.printAnswers(init, try part1(gpa, input), try part2(gpa, input));
}

pub fn part1(allocator: Allocator, input: []const InputEnt) !u64 {
    _ = allocator;
    _ = input;
    return 0; // TODO
}

pub fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
    _ = allocator;
    _ = input;
    return 0; // TODO
}

// Input parsing

pub const InputEnt = []const u8; // TODO

pub fn inputTransform(line: []const u8) !InputEnt {
    // TODO
    return line;
}

// Tests

test {
    _ = @import("tests.zig");
}
