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
    try aoc.printAnswers(init, try part1(input), try part2(gpa, input));
}

fn part1(input: []const InputEnt) !u64 {
    var answer: u64 = 0;

    // Find a top left tree
    for (input, 0..) |top_line, top_row| {
        for (top_line, 0..) |topleft_square, left_col| {
            if (topleft_square == Square.Tree) {
                // Look for top right tree on this row
                for (top_line[left_col + 1 ..], left_col + 1..) |topright_square, right_col| {
                    if (topright_square == Square.Tree) {
                        // Look for bottom left and bottom right trees
                        const length = right_col - left_col;
                        const bottom_row = top_row + length;

                        if (bottom_row < input.len) {
                            const bottom_line = input[bottom_row];

                            if (bottom_line[left_col] == Square.Tree and bottom_line[right_col] == Square.Tree) {
                                answer += 1;
                            }
                        }
                    }
                }
            }
        }
    }

    return answer;
}

const Coord = struct {
    row: i16,
    col: i16,
};

fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
    var answer: u64 = 0;

    var coords: std.ArrayList(Coord) = .empty;
    defer coords.deinit(allocator);

    var coords_set: std.AutoHashMap(Coord, void) = std.AutoHashMap(Coord, void).init(allocator);
    defer coords_set.deinit();

    for (input, 0..) |line, row| {
        for (line, 0..) |square, col| {
            if (square == Square.Tree) {
                const coord = Coord{ .row = @intCast(row), .col = @intCast(col) };
                try coords.append(allocator, coord);
                try coords_set.put(coord, {});
            }
        }
    }

    while (coords.pop()) |coord| {
        _ = coords_set.remove(coord);
        var touched: std.AutoHashMap(Coord, void) = std.AutoHashMap(Coord, void).init(allocator);

        for (coords.items) |other| {
            if (touched.contains(other)) continue;
            try touched.put(other, {});

            const dx: i16 = other.col - coord.col;
            const dy: i16 = other.row - coord.row;

            const other1_1 = Coord{ .row = coord.row - dx, .col = coord.col + dy };

            if (coords_set.contains(other1_1)) {
                try touched.put(other1_1, {});

                const other1_2 = Coord{ .row = other.row - dx, .col = other.col + dy };

                if (coords_set.contains(other1_2)) {
                    try touched.put(other1_2, {});

                    answer += 1;
                }
            }

            const other2_1 = Coord{ .row = coord.row + dx, .col = coord.col - dy };

            if (coords_set.contains(other2_1)) {
                try touched.put(other2_1, {});

                const other2_2 = Coord{ .row = other.row + dx, .col = other.col - dy };

                if (coords_set.contains(other2_2)) {
                    try touched.put(other2_2, {});

                    answer += 1;
                }
            }
        }

        touched.deinit();
    }

    return answer;
}

// Input parsing

const Square = enum {
    Open,
    Tree,
};

const InputEnt = []const Square;

fn inputTransform(allocator: Allocator, line: []const u8) !InputEnt {
    var list: std.ArrayList(Square) = .empty;
    errdefer list.deinit(allocator);

    for (line) |c| {
        switch (c) {
            '.' => try list.append(allocator, Square.Open),
            '#' => try list.append(allocator, Square.Tree),
            else => @panic("Invalid character"),
        }
    }

    return list.toOwnedSlice(allocator);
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
    try std.testing.expectEqual(expected, try part1(input));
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
