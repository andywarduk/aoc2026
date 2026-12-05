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

// Operation.exec unit tests: these call exec directly so each test exercises exactly one operation

const max_u64 = std.math.maxInt(u64);

fn exec(op: day.Operation, acc: u64) !u64 {
    return op.exec(acc);
}

test "append" {
    try std.testing.expectEqual(129, try exec(.{ .append = 9 }, 12));
    try std.testing.expectError(error.Overflow, exec(.{ .append = 9 }, max_u64 / 10));
    try std.testing.expectError(error.Overflow, exec(.{ .append = max_u64 }, 1));
}

test "multiply" {
    try std.testing.expectEqual(108, try exec(.{ .multiply = 9 }, 12));
    try std.testing.expectError(error.Overflow, exec(.{ .multiply = 2 }, max_u64));
}

test "replace" {
    try std.testing.expectEqual(923, try exec(.{ .replace = .{ .from = 1, .to = 9 } }, 123));
    try std.testing.expectEqual(929, try exec(.{ .replace = .{ .from = 1, .to = 9 } }, 121));
    try std.testing.expectEqual(950, try exec(.{ .replace = .{ .from = 1, .to = 5 } }, 910)); // trailing zero kept
    try std.testing.expectEqual(5, try exec(.{ .replace = .{ .from = 0, .to = 5 } }, 0)); // 0 has one digit
    try std.testing.expectEqual(9, try exec(.{ .replace = .{ .from = 1, .to = 0 } }, 109)); // leading zero dropped
    // Max u64 is 18446744073709551615; swapping 1 -> 9 would make it 98446744073709559695
    try std.testing.expectError(error.Overflow, exec(.{ .replace = .{ .from = 1, .to = 9 } }, max_u64));
}

test "octal" {
    try std.testing.expectEqual(0, try exec(.octal, 0));
    try std.testing.expectEqual(7, try exec(.octal, 7));
    try std.testing.expectEqual(10, try exec(.octal, 8)); // trailing zero kept
    try std.testing.expectEqual(144, try exec(.octal, 100));
    try std.testing.expectEqual(7777777777777777777, try exec(.octal, (1 << 57) - 1)); // largest that fits (19 digits)
    // Max u64 has 22 octal digits, too many to read back as a decimal u64
    try std.testing.expectError(error.Overflow, exec(.octal, max_u64));
}

test "part 2 skips overflowing results" {
    // 1 -> append max u64 overflows; only 1, 11, 111, 1111 are reachable
    try testPart2("[1] [18446744073709551615]", 1234);
}

test "reject empty input" {
    try std.testing.expectError(error.InvalidInput, day.part1(std.testing.allocator, &.{}));
    try std.testing.expectError(error.InvalidInput, day.part2(&.{}));
}
