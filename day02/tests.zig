const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

fn testPart1(example: []const u8, expected: u64) !void {
    const input = try aoc.input.firstLine(example);
    try std.testing.expectEqual(expected, day.part1(input));
}

fn testPart2(example: []const u8, expected: u64) !void {
    const input = try aoc.input.firstLine(example);
    try std.testing.expectEqual(expected, try day.part2(std.testing.allocator, input));
}

test "example 1-1" {
    try testPart1("obbvb", 16);
}

test "example 1-2" {
    try testPart1("roygbv", 11);
}

test "example 1-3" {
    try testPart1("vbgyor", 30);
}

test "example 1-4" {
    try testPart1("vvvvvv", 35);
}

test "example 2-1" {
    try testPart2("rybryb", 32);
}

test "example 2-2" {
    try testPart2("vrvbvg", 33);
}

test "example 2-3" {
    try testPart2("groovyyoyo", 55);
}

test "example 2-4" {
    try testPart2("roygbvroygbvroygbv", 103);
}
