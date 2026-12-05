const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

fn testPart1(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLinesWithAllocator(gpa, example, day.inputTransform);
    defer aoc.input.freeInput(gpa, input);
    try std.testing.expectEqual(expected, try day.part1(gpa, input));
}

fn testPart2(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLinesWithAllocator(gpa, example, day.inputTransform);
    defer aoc.input.freeInput(gpa, input);
    try std.testing.expectEqual(expected, try day.part2(gpa, input));
}

const example_input = "[9] [*9] [/2] [1->9] [oct] [bksp]";

test "example 1-1" {
    try testPart1(example_input, 4268);
}

test "example 2-1" {
    try testPart2(example_input, 35332647);
}
