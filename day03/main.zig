const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 3;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLinesWithAllocator(gpa, text, inputTransform);
    defer aoc.input.freeInput(gpa, input);

    // Run parts
    try aoc.printAnswers(init, part1(input), try part2(gpa, input));
}

fn part1(input: []const InputEnt) u64 {
    var answer: u64 = 0;

    // Find a top left tree
    for (input, 0..) |top_line, top_row| {
        for (top_line, 0..) |topleft_square, left_col| {
            if (topleft_square == .tree) {
                // Look for top right tree on this row
                for (top_line[left_col + 1 ..], left_col + 1..) |topright_square, right_col| {
                    if (topright_square == .tree) {
                        // Look for bottom left and bottom right trees
                        const length = right_col - left_col;
                        const bottom_row: isize = @intCast(top_row + length);

                        if (isTree(input, .{ .row = bottom_row, .col = @intCast(left_col) }) and
                            isTree(input, .{ .row = bottom_row, .col = @intCast(right_col) }))
                        {
                            answer += 1;
                        }
                    }
                }
            }
        }
    }

    return answer;
}

const Coord = struct {
    row: isize,
    col: isize,
};

fn isTree(input: []const InputEnt, coord: Coord) bool {
    if (coord.row < 0 or coord.row >= input.len) return false;

    const line = input[@intCast(coord.row)];

    if (coord.col < 0 or coord.col >= line.len) return false;

    return line[@intCast(coord.col)] == .tree;
}

fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
    var trees: std.ArrayList(Coord) = .empty;
    defer trees.deinit(allocator);

    for (input, 0..) |line, row| {
        for (line, 0..) |square, col| {
            if (square == .tree) {
                try trees.append(allocator, .{ .row = @intCast(row), .col = @intCast(col) });
            }
        }
    }

    // Treat each ordered pair (a, b) as a side of a square and rotate it 90 degrees to find the other two corners
    var count: u64 = 0;

    for (trees.items) |a| {
        for (trees.items) |b| {
            const dr = b.row - a.row;
            const dc = b.col - a.col;

            // Skip self
            if (dr == 0 and dc == 0) continue;

            if (isTree(input, .{ .row = b.row - dc, .col = b.col + dr }) and
                isTree(input, .{ .row = a.row - dc, .col = a.col + dr }))
            {
                count += 1;
            }
        }
    }

    // Each square is counted 4 times, once for each corner, so divide by 4
    return count / 4;
}

// Input parsing

const Square = enum {
    open,
    tree,
};

const InputEnt = []const Square;

fn inputTransform(allocator: Allocator, line: []const u8) !InputEnt {
    const out = try allocator.alloc(Square, line.len);
    errdefer allocator.free(out);

    for (line, out) |c, *sq| sq.* = switch (c) {
        '.' => .open,
        '#' => .tree,
        else => return error.InvalidCharacter,
    };

    return out;
}

// Tests

const example1_1 =
    \\#...#
    \\.....
    \\.....
    \\.....
    \\#...#
;

const example1_2 =
    \\.#..#
    \\.....
    \\.....
    \\.#..#
    \\.....
;

const example1_3 =
    \\.....
    \\.....
    \\.##..
    \\.##..
    \\.....
;

const example1_4 =
    \\#.###
    \\.##.#
    \\##.##
    \\.#.#.
    \\.##.#
;

const example1_5 =
    \\#..#
    \\.##.
    \\.##.
    \\#..#
;

const example1_6 =
    \\#...#
    \\.....
    \\..#.#
    \\.....
    \\#.#.#
;

const example1_7 =
    \\#...#..
    \\.......
    \\..#...#
    \\.......
    \\#...#..
    \\.......
    \\..#...#
;

const example1_8 =
    \\.##..
    \\.##.#
    \\.....
    \\#.##.
    \\..##.
;

const example1_9 =
    \\#.#.#
    \\.....
    \\#.#.#
    \\.....
    \\#.#.#
;

const example1_10 =
    \\#####
    \\#####
    \\#####
    \\#####
    \\#####
;

const example2_1 =
    \\#...#
    \\.....
    \\.....
    \\.....
    \\#...#
;

const example2_2 =
    \\.#...
    \\....#
    \\.....
    \\#....
    \\...#.
;

const example2_3 =
    \\..#..
    \\.....
    \\#...#
    \\.....
    \\..#..
;

const example2_4 =
    \\....#..
    \\.......
    \\#......
    \\.......
    \\......#
    \\.......
    \\..#....
;

const example2_5 =
    \\#..#..#
    \\.......
    \\.......
    \\#..#..#
    \\.......
    \\.......
    \\#..#..#
;

const example2_6 =
    \\..#....
    \\....#..
    \\.#....#
    \\...#...
    \\#....#.
    \\..#....
    \\....#..
;

const example2_7 =
    \\#.###
    \\.##.#
    \\##.##
    \\.#.#.
    \\.##.#
;

const example2_8 =
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
;

fn testExample1(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLinesWithAllocator(gpa, example, inputTransform);
    defer aoc.input.freeInput(gpa, input);
    try std.testing.expectEqual(expected, part1(input));
}

fn testExample2(example: []const u8, expected: u64) !void {
    const gpa = std.testing.allocator;
    const input = try aoc.input.parseLinesWithAllocator(gpa, example, inputTransform);
    defer aoc.input.freeInput(gpa, input);
    try std.testing.expectEqual(expected, try part2(gpa, input));
}

test "example 1-1" {
    try testExample1(example1_1, 1);
}

test "example 1-2" {
    try testExample1(example1_2, 1);
}

test "example 1-3" {
    try testExample1(example1_3, 1);
}

test "example 1-4" {
    try testExample1(example1_4, 1);
}

test "example 1-5" {
    try testExample1(example1_5, 2);
}

test "example 1-6" {
    try testExample1(example1_6, 2);
}

test "example 1-7" {
    try testExample1(example1_7, 2);
}

test "example 1-8" {
    try testExample1(example1_8, 2);
}

test "example 1-9" {
    try testExample1(example1_9, 5);
}

test "example 1-10" {
    try testExample1(example1_10, 30);
}

test "example 2-1" {
    try testExample2(example2_1, 1);
}

test "example 2-2" {
    try testExample2(example2_2, 1);
}

test "example 2-3" {
    try testExample2(example2_3, 1);
}

test "example 2-4" {
    try testExample2(example2_4, 1);
}

test "example 2-5" {
    try testExample2(example2_5, 6);
}

test "example 2-6" {
    try testExample2(example2_6, 6);
}

test "example 2-7" {
    try testExample2(example2_7, 5);
}

test "example 2-8" {
    try testExample2(example2_8, 196);
}
