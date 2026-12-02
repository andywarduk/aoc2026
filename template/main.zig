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

fn part1(allocator: Allocator, input: []const InputEnt) !u64 {
    _ = allocator;
    _ = input;
    return 0; // TODO
}

fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
    _ = allocator;
    _ = input;
    return 0; // TODO
}

// Input parsing

const InputEnt = []const u8; // TODO

fn inputTransform(line: []const u8) !InputEnt {
    // TODO
    return line;
}

// Tests

const example1 =
    \\TODO
;

test "example 1" {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example1, inputTransform);
    defer gpa.free(input);

    try std.testing.expectEqual(0, try part1(gpa, input)); // TODO
    try std.testing.expectEqual(0, try part2(gpa, input)); // TODO
}
