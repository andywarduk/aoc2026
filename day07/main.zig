const std = @import("std");
const Allocator = std.mem.Allocator;

const aoc = @import("aoc");

const day = 7;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    // Get input
    const text = try aoc.input.read(init.io, gpa, day);
    defer gpa.free(text);

    const input = try aoc.input.parseLines(gpa, text, inputTransform);
    defer gpa.free(input);

    // Run parts
    const p1 = try part1(gpa, input);
    defer gpa.free(p1);

    const p2 = try part2(gpa, input);
    defer gpa.free(p2);

    try aoc.printAnswers(init, p1, p2);
}

pub fn part1(allocator: Allocator, input: []const InputEnt) ![]u8 {
    // Build input map
    var input_map: std.StringHashMapUnmanaged(Locator) = .empty;
    defer input_map.deinit(allocator);

    for (input) |input_ent| {
        try input_map.put(allocator, input_ent.name, input_ent.locator);
    }

    // Find the shovel
    const coord = part1Resolve("SHOVEL", input_map);

    return std.fmt.allocPrint(allocator, "{},{}", .{ coord.x, coord.y });
}

fn part1Resolve(name: []const u8, map: std.StringHashMapUnmanaged(Locator)) Coord {
    const ent = map.get(name).?;

    switch (ent) {
        .position => |coord| {
            return coord;
        },
        .offset => |offset| {
            const from = part1Resolve(offset.from, map);
            const coord: Coord = .{ .x = from.x + offset.offset.x, .y = from.y + offset.offset.y };
            return coord;
        },
        .between => |between| {
            const a = part1Resolve(between.a, map);
            const b = part1Resolve(between.b, map);
            const x = @min(a.x, b.x) + @as(i32, @intCast(@abs(a.x - b.x) / 2));
            const y = @min(a.y, b.y) + @as(i32, @intCast(@abs(a.y - b.y) / 2));
            const coord: Coord = .{ .x = x, .y = y };
            return coord;
        },
    }
}

pub fn part2(allocator: Allocator, input: []const InputEnt) ![]u8 {
    // Assign a column index to each name
    var names: std.StringHashMapUnmanaged(usize) = .empty;
    defer names.deinit(allocator);

    for (input) |ent| {
        _ = try nameIndex(allocator, &names, ent.name);
        switch (ent.locator) {
            .position => {},
            .offset => |o| _ = try nameIndex(allocator, &names, o.from),
            .between => |b| {
                _ = try nameIndex(allocator, &names, b.a);
                _ = try nameIndex(allocator, &names, b.b);
            },
        }
    }

    const vars = names.count();
    const rows = input.len;
    const cols = vars + 2; // coefficients then x and y constants

    // Build the augmented matrix, one equation per input line:
    //   position: n = p
    //   offset:   n - from = d
    //   between:  2n - a - b = 0
    const m = try allocator.alloc(f64, rows * cols);
    defer allocator.free(m);
    @memset(m, 0);

    for (input, 0..) |ent, r| {
        const row = m[r * cols ..][0..cols];
        const n = names.get(ent.name).?;

        switch (ent.locator) {
            .position => |p| {
                row[n] += 1;
                row[vars] = @floatFromInt(p.x);
                row[vars + 1] = @floatFromInt(p.y);
            },
            .offset => |o| {
                row[n] += 1;
                row[names.get(o.from).?] -= 1;
                row[vars] = @floatFromInt(o.offset.x);
                row[vars + 1] = @floatFromInt(o.offset.y);
            },
            .between => |b| {
                row[n] += 2;
                row[names.get(b.a).?] -= 1;
                row[names.get(b.b).?] -= 1;
            },
        }
    }

    // Reduce to reduced row echelon form
    const eps = 1e-9;
    const pivot_cols = try allocator.alloc(usize, rows);
    defer allocator.free(pivot_cols);

    var pivots: usize = 0;

    for (0..vars) |c| {
        if (pivots == rows) break;

        // Partial pivoting: pick the largest magnitude entry in this column
        var best = pivots;
        for (pivots + 1..rows) |r| {
            if (@abs(m[r * cols + c]) > @abs(m[best * cols + c])) best = r;
        }
        if (@abs(m[best * cols + c]) < eps) continue; // free column

        const prow = m[pivots * cols ..][0..cols];
        if (best != pivots) {
            const brow = m[best * cols ..][0..cols];
            for (prow, brow) |*a, *b| std.mem.swap(f64, a, b);
        }

        const scale = prow[c];
        for (prow) |*v| v.* /= scale;

        for (0..rows) |r| {
            if (r == pivots) continue;
            const row = m[r * cols ..][0..cols];
            const f = row[c];
            if (@abs(f) < eps) continue;
            for (row, prow) |*v, p| v.* -= f * p;
        }

        pivot_cols[pivots] = c;
        pivots += 1;
    }

    // Check the system is consistent
    for (pivots..rows) |r| {
        const row = m[r * cols ..][0..cols];
        if (@abs(row[vars]) > eps or @abs(row[vars + 1]) > eps) return error.Inconsistent;
    }

    // Find X's pivot row - it must not depend on any free variable
    const xi = names.get("X") orelse return error.NoX;
    const r = std.mem.indexOfScalar(usize, pivot_cols[0..pivots], xi) orelse return error.Underdetermined;
    const row = m[r * cols ..][0..cols];
    for (row[0..vars], 0..) |v, c| {
        if (c != xi and @abs(v) > eps) return error.Underdetermined;
    }

    const x: i64 = @intFromFloat(@round(row[vars]));
    const y: i64 = @intFromFloat(@round(row[vars + 1]));

    return std.fmt.allocPrint(allocator, "{},{}", .{ x, y });
}

fn nameIndex(allocator: Allocator, names: *std.StringHashMapUnmanaged(usize), name: []const u8) !usize {
    const gop = try names.getOrPut(allocator, name);
    if (!gop.found_existing) gop.value_ptr.* = names.count() - 1;
    return gop.value_ptr.*;
}

// Input parsing

const Coord = struct {
    x: i32,
    y: i32,
};

pub const Locator = union(enum) {
    position: Coord,
    offset: struct {
        offset: Coord,
        from: []const u8,
    },
    between: struct {
        a: []const u8,
        b: []const u8,
    },

    pub fn format(self: Locator, writer: *std.Io.Writer) std.Io.Writer.Error!void {
        switch (self) {
            .position => |p| try writer.print("at {},{}", .{ p.x, p.y }),
            .offset => |o| try writer.print("{},{} from {s}", .{ o.offset.x, o.offset.y, o.from }),
            .between => |b| try writer.print("between {s} and {s}", .{ b.a, b.b }),
        }
    }
};

pub const InputEnt = struct {
    name: []const u8,
    locator: Locator,
};

pub fn inputTransform(line: []const u8) !InputEnt {
    var iter = std.mem.splitScalar(u8, line, ' ');

    const name = iter.next().?;
    _ = iter.next();
    const next = iter.next().?;

    var locator: ?Locator = null;

    if (std.mem.eql(u8, next, "at")) {
        locator = .{ .position = try parse_coord(iter.next().?) };
    } else if (std.mem.eql(u8, next, "between")) {
        const a = iter.next().?;
        _ = iter.next();
        const b = iter.next().?;
        locator = .{ .between = .{ .a = a, .b = b } };
    } else {
        const offset = try parse_coord(next);
        _ = iter.next();
        const from = iter.next().?;
        locator = .{ .offset = .{ .offset = offset, .from = from } };
    }

    return .{ .name = name, .locator = locator.? };
}

fn parse_coord(coord_str: []const u8) !Coord {
    var split = std.mem.splitScalar(u8, coord_str, ',');

    const x = try std.fmt.parseInt(i32, std.mem.trimStart(u8, split.next().?, "+"), 10);
    const y = try std.fmt.parseInt(i32, std.mem.trimStart(u8, split.next().?, "+"), 10);

    return .{ .x = x, .y = y };
}

// Tests

test {
    _ = @import("tests.zig");
}
