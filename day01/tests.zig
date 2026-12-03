const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

const example1 =
    \\57
    \\57
    \\55
    \\57
    \\76
    \\78
    \\57
    \\45
    \\43
    \\78
    \\43
    \\76
    \\43
    \\78
    \\57
    \\45
    \\57
    \\76
    \\43
    \\43
    \\76
;

fn testPart1(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example, day.inputTransform);
    defer gpa.free(input);
    try std.testing.expectEqual(expected, try day.part1(gpa, input));
}

fn testPart2(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example, day.inputTransform);
    defer gpa.free(input);
    try std.testing.expectEqual(expected, try day.part2(gpa, input));
}

test "example 1-1" {
    try testPart1(example1, 186276);
}

test "example 2-1" {
    try testPart2(example1, 193050);
}
