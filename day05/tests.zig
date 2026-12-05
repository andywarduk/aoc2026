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
    try std.testing.expectEqual(expected, try day.part2(input));
}

const example_input = "[9] [*9] [/2] [1->9] [oct] [bksp]";

test "example 1-1" {
    try testPart1(example_input, 4268);
}

test "example 2-1" {
    try testPart2(example_input, 35332647);
}

test "reject divide by zero" {
    try std.testing.expectError(error.InvalidInput, day.inputTransform(std.testing.allocator, "[/0]"));
}

test "reject multi-digit replace" {
    try std.testing.expectError(error.InvalidInput, day.inputTransform(std.testing.allocator, "[1->42]"));
}

test "multiply overflow is an error" {
    try std.testing.expectError(error.Overflow, testPart1("[18446744073709551615] [*2]", 0));
}

test "octal of a large number is an overflow error" {
    // Max u64 has 22 octal digits, too many to read back as a decimal u64
    try std.testing.expectError(error.Overflow, testPart1("[18446744073709551615] [oct]", 0));
}

test "replace that grows past u64 is an overflow error" {
    // Max u64 is 18446744073709551615; swapping 1 -> 9 makes it 98446744073709559695
    try std.testing.expectError(error.Overflow, testPart1("[18446744073709551615] [1->9]", 0));
}

test "part 2 skips overflowing results" {
    // 1 -> append max u64 overflows; only 1, 11, 111, 1111 are reachable
    try testPart2("[1] [18446744073709551615]", 1234);
}

test "reject empty input" {
    try std.testing.expectError(error.InvalidInput, day.part1(std.testing.allocator, &.{}));
    try std.testing.expectError(error.InvalidInput, day.part2(&.{}));
}
