const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

fn testPart1(example: []const u8, acc: i64, expected: i64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example, day.inputTransform);
    defer gpa.free(input);
    try std.testing.expectEqual(expected, day.part1(input, acc));
}

fn testPart2(example: []const u8, target: i64, expected: i64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example, day.inputTransform);
    defer gpa.free(input);
    try std.testing.expectEqual(expected, try day.part2(gpa, input, target));
}

const example_input =
    \\acc = acc + 48 if acc < 460
    \\acc = 1538 - acc
    \\acc = 2109 - acc if acc > 1055
    \\acc = acc + 513
    \\acc = acc + -8 if acc > 1554
    \\acc = 3937 - acc
    \\acc = 4773 - acc if acc > 2385
    \\acc = acc + 1 if acc > 2380
    \\acc = 4765 - acc if acc < 2382
    \\acc = acc + -1 if acc < 2384
    \\acc = 4769 - acc if acc < 2385
    \\acc = acc + -359
;

test "example 1-1" {
    try testPart1(example_input, 2026, 3545);
}

test "example 2-1" {
    for ([_]i64{ 412, 415, 416, 421, 422, 423, 424, 429, 430, 433, 438, 441, 442, 447, 448, 449, 450, 455, 456, 459, 460, 463, 464, 469, 470, 471, 472, 477, 478, 481, 486, 489, 490, 495, 496, 497, 498, 503, 504, 507 }) |acc| {
        try testPart1(example_input, acc, 2026);
    }
}

test "example 2-2" {
    try testPart2(example_input, 2026, 40);
}
