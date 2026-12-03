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

pub fn part1(input: []const InputEnt) u64 {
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

pub fn part2(allocator: Allocator, input: []const InputEnt) !u64 {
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

pub const InputEnt = []const Square;

pub fn inputTransform(allocator: Allocator, line: []const u8) !InputEnt {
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

test {
    _ = @import("tests.zig");
}
