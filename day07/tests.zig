const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

fn testPart1(example: []const u8, expected: []const u8) !void {
    const gpa = std.testing.allocator;

    const input = try aoc.input.parseLines(gpa, example, day.inputTransform);
    defer gpa.free(input);

    const answer = try day.part1(gpa, input);
    defer gpa.free(answer);

    try std.testing.expectEqualStrings(expected, answer);
}

test "example 1-1" {
    try testPart1(
        \\A is at 10606,13707
        \\B is +17,-161 from A
        \\C is -91,+60 from D
        \\E is at 10379,13888
        \\G is +0,-0 from H
        \\SHOVEL is between F and C
        \\F is at 9960,13817
        \\D is between E and B
    , "10185,13797");
}
