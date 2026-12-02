const std = @import("std");
const aoc = @import("aoc");
const Allocator = std.mem.Allocator;

const day = 1;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLines(gpa, text, inputTransform);
    defer gpa.free(input);

    // Run parts
    try aoc.printAnswers(init, try part1(gpa, input), try part2(gpa, input));
}

fn part1(allocator: Allocator, input: []const InputEnt) !u64 {
    return solve(allocator, input, true);
}

fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
    return solve(allocator, input, false);
}

fn solve(allocator: Allocator, input: []const InputEnt, comptime most_common: bool) !u64 {
    // Create a map of integers to counts
    const Map = std.AutoHashMap(u16, u16);
    var count_map = Map.init(allocator);
    defer count_map.deinit();

    for (input) |value| {
        const entry = try count_map.getOrPutValue(value, 0);
        entry.value_ptr.* += 1;
    }

    // Dump to array
    var entries: std.ArrayList(Map.KV) = .empty;
    defer entries.deinit(allocator);

    var it = count_map.iterator();

    while (it.next()) |entry| {
        try entries.append(allocator, .{
            .key = entry.key_ptr.*,
            .value = entry.value_ptr.*,
        });
    }

    // Sort the array by value
    std.mem.sort(Map.KV, entries.items, {}, struct {
        fn lessThan(_: void, lhs: Map.KV, rhs: Map.KV) bool {
            return if (most_common) lhs.value > rhs.value else lhs.value < rhs.value;
        }
    }.lessThan);

    // Multiply the top 3 numbers
    const top = entries.items[0..3];

    var answer: u64 = 1;

    for (top) |entry| {
        answer *= entry.key;
    }

    return answer;
}

// Input parsing

const InputEnt = u16;

fn inputTransform(line: []const u8) !InputEnt {
    return std.fmt.parseInt(u16, line, 10);
}

// Tests

const example1 =
    \\57
    \\57
    \\55
    \\57
    \\76
    \\78
    \\57
    \\45
    \\43
    \\78
    \\43
    \\76
    \\43
    \\78
    \\57
    \\45
    \\57
    \\76
    \\43
    \\43
    \\76
;

test "example 1" {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example1, inputTransform);
    defer gpa.free(input);

    try std.testing.expectEqual(186276, try part1(gpa, input));
}

test "example 2" {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example1, inputTransform);
    defer gpa.free(input);

    try std.testing.expectEqual(193050, try part2(gpa, input));
}
