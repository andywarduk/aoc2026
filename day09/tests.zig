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

    _ = try day.part1(gpa, input);

    try std.testing.expectEqual(expected, try day.part2(gpa, input));
}

test "example 1-1" {
    try testPart1(
        \\...#..
        \\......
        \\F...F.
        \\L..7..
        \\......
        \\...#..
    , 290521);
}

test "example 1-2" {
    try testPart1(
        \\..........
        \\.|.F..|...
        \\..|....-..
        \\...L.F-..J
        \\L...#...-.
        \\.....-...|
        \\..7#L..|..
        \\|.........
        \\..||..-.-.
        \\..........
    , 1853455);
}

test "example 2-1" {
    try testPart2(
        \\...#..
        \\......
        \\F...F.
        \\L..7..
        \\......
        \\...#..
    , 662985);
}

test "example 2-2" {
    try testPart2(
        \\..........
        \\.|.F..|...
        \\..|....-..
        \\...L.F-..J
        \\L...#...-.
        \\.....-...|
        \\..7#L..|..
        \\|.........
        \\..||..-.-.
        \\..........
    , 2663193);
}
