const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

fn testPart1(example: []const u8, expected: []const u8) !void {
    const gpa = std.testing.allocator;

    const input = try day.parseInput(example);

    const answer = try day.part1(gpa, input);
    defer gpa.free(answer);

    try std.testing.expectEqualStrings(expected, answer);
}

fn testPart2(example: []const u8, addition: u64, expected: []const u8) !void {
    const gpa = std.testing.allocator;

    const input = try day.parseInput(example);

    const answer = try day.part2(gpa, input, addition);
    defer gpa.free(answer);

    try std.testing.expectEqualStrings(expected, answer);
}

const example_input =
    \\Seed: abcde
    \\Password start: 60
    \\Password length: 8
;

test "example 1-1" {
    try testPart1(example_input, "dceacbed");
}

test "example 2-1" {
    try testPart2(example_input, 0, "dceacbed");
}

test "example 2-2" {
    try testPart2(example_input, day.part2_addition, "edebcaac");
}
