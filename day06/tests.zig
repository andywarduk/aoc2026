const std = @import("std");

const aoc = @import("aoc");

const day = @import("main.zig");

fn testPart1(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;

    const input = try aoc.input.parseLinesWithAllocator(gpa, example, day.inputTransform);
    defer aoc.input.freeInput(gpa, input);

    var adj = try day.resolveAdjacency(gpa, input);
    defer day.freeAdjacency(gpa, &adj);

    try std.testing.expectEqual(expected, try day.part1(gpa, adj));
}

fn testPart2(example: []const u8, anchors: [3]day.Coord, target: u16, expected: []const u8) !void {
    const gpa = std.testing.allocator;

    const input = try aoc.input.parseLinesWithAllocator(gpa, example, day.inputTransform);
    defer aoc.input.freeInput(gpa, input);

    var adj = try day.resolveAdjacency(gpa, input);
    defer day.freeAdjacency(gpa, &adj);

    const answer = try day.part2(gpa, adj, anchors, target);
    defer gpa.free(answer);

    try std.testing.expectEqualStrings(expected, answer);
}

const example_input =
    \\7-8
    \\6-9,8
    \\1-4,6
    \\5-7,6,2
    \\9-2,4
    \\3-1
    \\8-3
;

test "example 1-1" {
    try testPart1(example_input, 6);
}

test "example 2-1" {
    const p2anchors = [3]day.Coord{ day.Coord{ .x = 11, .y = 20 }, day.Coord{ .x = 10, .y = 22 }, day.Coord{ .x = 12, .y = 20 } };

    try testPart2(example_input, p2anchors, 7, "12,22");
}
