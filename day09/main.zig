const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 9;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLinesWithAllocator(gpa, text, inputTransform);
    defer aoc.input.freeInput(gpa, input);

    // Run parts
    try aoc.printAnswers(init, try part1(gpa, input), try part2(gpa, input));
}

pub fn part1(allocator: Allocator, input: []InputEnt) !u64 {
    // Deduce traces which are certain
    while (true) {
        if (try deduceSquares(allocator, input) == 0) break;
    }

    return sumGrid(input);
}

pub fn part2(allocator: Allocator, input: []InputEnt) !u64 {
    var answer: u64 = 0;

    var damaged: std.ArrayList([2]u8) = .empty;
    defer damaged.deinit(allocator);

    for (input, 0..) |line, uy| {
        for (line, 0..) |*square, ux| {
            if (square.* == .Damaged) {
                try damaged.append(allocator, .{ @intCast(ux), @intCast(uy) });
            }
        }
    }

    printMap(input);

    _ = try fitSquares(allocator, input, damaged.items, 0, &answer);

    return answer;
}

pub fn sumGrid(input: []const InputEnt) u64 {
    var answer: u64 = 0;

    for (input, 0..) |line, y| {
        for (line, 0..) |square, x| {
            var sqcost: u64 = 0;

            switch (square) {
                .Damaged, .Obstruction => continue,
                .NS => sqcost = 2,
                .EW => sqcost = 3,
                .SE => sqcost = 5,
                .SW => sqcost = 7,
                .NE => sqcost = 11,
                .NW => sqcost = 13,
            }

            answer += sqcost * (1 + (x * 1000) + y);
        }
    }

    return answer;
}

pub fn deduceSquares(allocator: Allocator, squares: []InputEnt) !u64 {
    var changed: u64 = 0;

    var fits: std.ArrayListUnmanaged(Square) = .empty;
    defer fits.deinit(allocator);

    for (squares, 0..) |line, uy| {
        const y: isize = @intCast(uy);

        for (line, 0..) |*square, ux| {
            if (square.* != .Damaged) continue;

            const x: isize = @intCast(ux);

            // Get surrounding squares
            const n = getSquare(squares, x, y - 1);
            const e = getSquare(squares, x + 1, y);
            const s = getSquare(squares, x, y + 1);
            const w = getSquare(squares, x - 1, y);

            for ([_]Square{ .NS, .EW, .SE, .SW, .NE, .NW }) |cand| {
                if (checkFitSides(cand, n, e, s, w)) try fits.append(allocator, cand);
            }

            if (fits.items.len == 1) {
                square.* = fits.items[0];
                changed += 1;
            } else if (fits.items.len > 0) {
                for (fits.items) |fit| {
                    if (fitsExactly(fit, n, e, s, w)) {
                        square.* = fit;
                        changed += 1;
                        break;
                    }
                }
            }

            fits.clearRetainingCapacity();
        }
    }

    return changed;
}

fn getSquare(squares: []InputEnt, x: isize, y: isize) Square {
    if (y < 0 or y >= squares.len or x < 0 or x >= squares[0].len) {
        return .Obstruction;
    }

    return squares[@intCast(y)][@intCast(x)];
}

fn checkFitSides(square: Square, n: Square, e: Square, s: Square, w: Square) bool {
    return sideOk(square.hasNorth(), n, n.hasSouth()) and
        sideOk(square.hasEast(), e, e.hasWest()) and
        sideOk(square.hasSouth(), s, s.hasNorth()) and
        sideOk(square.hasWest(), w, w.hasEast());
}

fn sideOk(mine: bool, neighbour: Square, theirs: bool) bool {
    if (neighbour == .Damaged) return true;
    return mine == theirs;
}

fn fitsExactly(square: Square, n: Square, e: Square, s: Square, w: Square) bool {
    if (square.hasNorth()) {
        if (!n.hasSouth()) {
            return false;
        }
    }

    if (square.hasEast()) {
        if (!e.hasWest()) {
            return false;
        }
    }

    if (square.hasSouth()) {
        if (!s.hasNorth()) {
            return false;
        }
    }

    if (square.hasWest()) {
        if (!w.hasEast()) {
            return false;
        }
    }

    return true;
}

pub fn fitSquares(allocator: Allocator, squares: []InputEnt, damaged: [][2]u8, item: usize, answer: *u64) !bool {
    const ux: usize = @intCast(damaged[item][0]);
    const uy: usize = @intCast(damaged[item][1]);
    const x: isize = @intCast(ux);
    const y: isize = @intCast(uy);

    var fits: [6]Square = undefined;
    var fit_cnt: usize = 0;

    // Get surrounding squares
    const n = getSquare(squares, x, y - 1);
    const e = getSquare(squares, x + 1, y);
    const s = getSquare(squares, x, y + 1);
    const w = getSquare(squares, x - 1, y);

    for ([_]Square{ .NS, .EW, .SE, .SW, .NE, .NW }) |cand| {
        if (checkFitSides(cand, n, e, s, w)) {
            fits[fit_cnt] = cand;
            fit_cnt += 1;
        }
    }

    for (0..fit_cnt) |fit| {
        squares[uy][ux] = fits[fit];

        const loop = checkLoop(squares, ux, uy);

        if (item + 1 == damaged.len) {
            if (loop) {
                printMap(squares);
                answer.* = sumGrid(squares);

                return true;
            }
        } else {
            if (!loop and try fitSquares(allocator, squares, damaged, item + 1, answer)) {
                return true;
            }
        }

        squares[uy][ux] = .Damaged;
    }

    return false;
}

fn checkLoop(squares: []InputEnt, start_x: usize, start_y: usize) bool {
    var dir: Dir = .N;

    const start_square = squares[start_y][start_x];

    if (start_square.hasNorth()) {
        dir = .N;
    } else if (start_square.hasEast()) {
        dir = .E;
    } else if (start_square.hasSouth()) {
        dir = .S;
    } else if (start_square.hasWest()) {
        dir = .W;
    }

    var x = start_x;
    var y = start_y;

    // Walk the loop
    while (true) {
        switch (dir) {
            .N => y -= 1,
            .E => x += 1,
            .S => y += 1,
            .W => x -= 1,
        }

        if (x == start_x and y == start_y) {
            break;
        }

        const square = squares[y][x];

        if (square == .Obstruction) {
            @panic("Shouldn't point to obstruction");
        }

        if (square == .Damaged) {
            return false;
        }

        if (square.hasNorth() and dir != .S) {
            dir = .N;
        } else if (square.hasEast() and dir != .W) {
            dir = .E;
        } else if (square.hasSouth() and dir != .N) {
            dir = .S;
        } else if (square.hasWest() and dir != .E) {
            dir = .W;
        }
    }

    return true;
}

fn printMap(squares: []InputEnt) void {
    for (squares) |line| {
        for (line) |square| {
            std.debug.print("{s}", .{square.toChar()});
        }
        std.debug.print("\n", .{});
    }
}

pub const Dir = enum { N, S, E, W };

// Input parsing

pub const Square = enum {
    Damaged,
    Obstruction,
    NS,
    EW,
    SE,
    SW,
    NE,
    NW,

    fn hasNorth(self: Square) bool {
        return switch (self) {
            .NS, .NW, .NE => true,
            else => false,
        };
    }

    fn hasEast(self: Square) bool {
        return switch (self) {
            .NE, .SE, .EW => true,
            else => false,
        };
    }

    fn hasSouth(self: Square) bool {
        return switch (self) {
            .SE, .SW, .NS => true,
            else => false,
        };
    }

    fn hasWest(self: Square) bool {
        return switch (self) {
            .NW, .SW, .EW => true,
            else => false,
        };
    }

    fn toChar(self: Square) []const u8 {
        return switch (self) {
            .Damaged => ".",
            .Obstruction => "#",
            .NS => "│",
            .EW => "─",
            .SE => "┌",
            .SW => "┐",
            .NE => "└",
            .NW => "┘",
        };
    }
};

pub const InputEnt = []Square;

pub fn inputTransform(allocator: Allocator, line: []const u8) !InputEnt {
    var squares: std.ArrayListUnmanaged(Square) = .empty;
    defer squares.deinit(allocator);

    for (line) |c| {
        try squares.append(allocator, switch (c) {
            '.' => .Damaged,
            '#' => .Obstruction,
            '|' => .NS,
            '-' => .EW,
            'F' => .SE,
            '7' => .SW,
            'L' => .NE,
            'J' => .NW,
            else => return error.InvalidCharacter,
        });
    }

    return squares.toOwnedSlice(allocator);
}

// Tests

test {
    _ = @import("tests.zig");
}
