const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

fn testPart1(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLinesWithAllocator(gpa, example, day.inputTransform);
    defer aoc.input.freeInput(gpa, input);
    try std.testing.expectEqual(expected, day.part1(input));
}

fn testPart2(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLinesWithAllocator(gpa, example, day.inputTransform);
    defer aoc.input.freeInput(gpa, input);
    try std.testing.expectEqual(expected, try day.part2(gpa, input));
}

test "example 1-1" {
    try testPart1(
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    , 1);
}

test "example 1-2" {
    try testPart1(
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....
    , 1);
}

test "example 1-3" {
    try testPart1(
        \\.....
        \\.....
        \\.##..
        \\.##..
        \\.....
    , 1);
}

test "example 1-4" {
    try testPart1(
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    , 1);
}

test "example 1-5" {
    try testPart1(
        \\#..#
        \\.##.
        \\.##.
        \\#..#
    , 2);
}

test "example 1-6" {
    try testPart1(
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
    , 2);
}

test "example 1-7" {
    try testPart1(
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
    , 2);
}

test "example 1-8" {
    try testPart1(
        \\.##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
    , 2);
}

test "example 1-9" {
    try testPart1(
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    , 5);
}

test "example 1-10" {
    try testPart1(
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    , 30);
}

test "example 2-1" {
    try testPart2(
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    , 1);
}

test "example 2-2" {
    try testPart2(
        \\.#...
        \\....#
        \\.....
        \\#....
        \\...#.
    , 1);
}

test "example 2-3" {
    try testPart2(
        \\..#..
        \\.....
        \\#...#
        \\.....
        \\..#..
    , 1);
}

test "example 2-4" {
    try testPart2(
        \\....#..
        \\.......
        \\#......
        \\.......
        \\......#
        \\.......
        \\..#....
    , 1);
}

test "example 2-5" {
    try testPart2(
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
    , 6);
}

test "example 2-6" {
    try testPart2(
        \\..#....
        \\....#..
        \\.#....#
        \\...#...
        \\#....#.
        \\..#....
        \\....#..
    , 6);
}

test "example 2-7" {
    try testPart2(
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    , 5);
}

test "example 2-8" {
    try testPart2(
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
    , 196);
}
