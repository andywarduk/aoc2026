const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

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
    try testPart1(
        \\TODO
    , 0); // TODO
}

test "example 2-1" {
    try testPart2(
        \\TODO
    , 0); // TODO
}
