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
    try aoc.printAnswers(init, part1(init.gpa, input), part2(init.gpa, input));
}

fn part1(allocator: Allocator, input: []const InputEnt) u64 {
    // Create a set of integers
    const Map = std.AutoHashMap(u16, u16);
    var countMap = Map.init(allocator);
    defer countMap.deinit();

    for (input) |value| {
        // Check if the value exists in the set
        const entry = countMap.getOrPut(value) catch @panic("OOM");

        if (!entry.found_existing) {
            // Key was not found, insert new value
            entry.value_ptr.* = 1;
        } else {
            // Key existed, update existing value
            entry.value_ptr.* += 1;
        }
    }

    // Dump to array
    var entries: std.ArrayList(Map.KV) = .empty;
    defer entries.deinit(allocator);

    var it = countMap.iterator();

    while (it.next()) |entry| {
        entries.append(allocator, .{
            .key = entry.key_ptr.*,
            .value = entry.value_ptr.*,
        }) catch @panic("OOM");
    }

    // Sort the array by value descending
    std.mem.sort(Map.KV, entries.items, {}, struct {
        fn lessThan(_: void, lhs: Map.KV, rhs: Map.KV) bool {
            return lhs.value > rhs.value;
        }
    }.lessThan);

    // Multiple the top 3 numbers
    const top = entries.items[0..3];

    var answer: u64 = 1;

    for (top) |entry| {
        answer *= @intCast(entry.key);
    }

    return answer;
}

fn part2(allocator: Allocator, input: []const InputEnt) u64 {
    // Create a set of integers
    const Map = std.AutoHashMap(u16, u16);
    var countMap = Map.init(allocator);
    defer countMap.deinit();

    for (input) |value| {
        // Check if the value exists in the set
        const entry = countMap.getOrPut(value) catch @panic("OOM");

        if (!entry.found_existing) {
            // Key was not found, insert new value
            entry.value_ptr.* = 1;
        } else {
            // Key existed, update existing value
            entry.value_ptr.* += 1;
        }
    }

    // Dump to array
    var entries: std.ArrayList(Map.KV) = .empty;
    defer entries.deinit(allocator);

    var it = countMap.iterator();

    while (it.next()) |entry| {
        entries.append(allocator, .{
            .key = entry.key_ptr.*,
            .value = entry.value_ptr.*,
        }) catch @panic("OOM");
    }

    // Sort the array by value descending
    std.mem.sort(Map.KV, entries.items, {}, struct {
        fn lessThan(_: void, lhs: Map.KV, rhs: Map.KV) bool {
            return lhs.value < rhs.value;
        }
    }.lessThan);

    // Multiple the top 3 numbers
    const top = entries.items[0..3];

    var answer: u64 = 1;

    for (top) |entry| {
        answer *= @intCast(entry.key);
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

    try std.testing.expectEqual(186276, part1(gpa, input));
}

test "example 2" {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLines(gpa, example1, inputTransform);
    defer gpa.free(input);

    try std.testing.expectEqual(193050, part2(gpa, input)); // TODO
}
